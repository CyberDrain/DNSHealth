# Pester 5. Imports the module straight from source; DNS is mocked.
BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\DNSHealth\DNSHealth.psd1') -Force

    # Fake DNS: TXT answers keyed by query name; anything else is NXDOMAIN.
    $script:Txt = @{}
    function New-Answer($Name) {
        if ($script:Txt.ContainsKey($Name)) { [pscustomobject]@{ Status = 0; Answer = @([pscustomobject]@{ data = $script:Txt[$Name] }) } }
        else { [pscustomobject]@{ Status = 3; Answer = @() } }
    }
}

Describe 'Get-OrganizationalDomain' {
    It 'returns <Expected> for <Domain>' -ForEach @(
        @{ Domain = 'contoso.com'; Expected = 'contoso.com' }
        @{ Domain = 'mail.eu.contoso.com'; Expected = 'contoso.com' }
        @{ Domain = 'mail.example.co.za'; Expected = 'example.co.za' }
        @{ Domain = 'example.gov.uk'; Expected = 'example.gov.uk' }
        @{ Domain = 'a.b.example.ck'; Expected = 'b.example.ck' }
        @{ Domain = 'a.www.ck'; Expected = 'www.ck' }
        @{ Domain = 'host.example.unlistedtld'; Expected = 'example.unlistedtld' }
        @{ Domain = 'mail.example.xn--55qx5d.cn'; Expected = 'example.xn--55qx5d.cn' }
        @{ Domain = 'co.za'; Expected = $null }
    ) {
        InModuleScope DNSHealth -Parameters @{ Domain = $Domain } { Get-OrganizationalDomain -Domain $Domain } | Should -Be $Expected
    }
}

Describe 'Read-DmarcPolicy parent fallback' {
    BeforeEach {
        $script:Txt = @{}
        Mock Resolve-DnsHttpsQuery -ModuleName DNSHealth { New-Answer $Domain }
    }

    It 'inherits from a parent inside the organizational domain' {
        $script:Txt['_dmarc.contoso.com'] = 'v=DMARC1; p=reject; sp=quarantine'
        $Result = Read-DmarcPolicy -Domain 'mail.contoso.com'
        $Result.InheritedFrom | Should -Be 'contoso.com'
        $Result.Policy | Should -Be 'quarantine'
    }

    It 'does not inherit a record published on a public suffix' {
        $script:Txt['_dmarc.co.za'] = 'v=DMARC1; p=none'
        $Result = Read-DmarcPolicy -Domain 'example.co.za'
        $Result.InheritedFrom | Should -BeNullOrEmpty
        $Result.Record | Should -BeNullOrEmpty
        $Result.ValidationFails | Should -Contain 'This domain does not have a DMARC record.'
        Should -Invoke Resolve-DnsHttpsQuery -ModuleName DNSHealth -Times 0 -ParameterFilter { $Domain -eq '_dmarc.co.za' }
    }

    It 'stops at the organizational domain for a subdomain under a public suffix' {
        $script:Txt['_dmarc.gov.uk'] = 'v=DMARC1; p=reject'
        $Result = Read-DmarcPolicy -Domain 'mail.example.gov.uk'
        $Result.InheritedFrom | Should -BeNullOrEmpty
        $Result.ValidationFails | Should -Contain 'This domain does not have a DMARC record.'
    }
}

Describe 'Read-DmarcPolicy report domains' {
    BeforeEach {
        $script:Txt = @{}
        Mock Resolve-DnsHttpsQuery -ModuleName DNSHealth { New-Answer $Domain }
    }

    It 'does not ask for an authorization record inside the same organizational domain' {
        $script:Txt['_dmarc.contoso.co.za'] = 'v=DMARC1; p=reject; rua=mailto:dmarc@reports.contoso.co.za'
        $Result = Read-DmarcPolicy -Domain 'contoso.co.za'
        $Result.ValidationWarns | Where-Object { $_ -match 'Report DMARC policy' } | Should -BeNullOrEmpty
        Should -Invoke Resolve-DnsHttpsQuery -ModuleName DNSHealth -Times 0 -ParameterFilter { $Domain -like '*._report._dmarc.*' }
    }

    It 'still asks for an authorization record on another organization under the same public suffix' {
        $script:Txt['_dmarc.contoso.co.za'] = 'v=DMARC1; p=reject; rua=mailto:dmarc@fabrikam.co.za'
        $Result = Read-DmarcPolicy -Domain 'contoso.co.za'
        $Result.ValidationWarns | Where-Object { $_ -match "contoso.co.za._report._dmarc.fabrikam.co.za" } | Should -Not -BeNullOrEmpty
    }

    It 'accepts an external report domain that publishes the authorization record' {
        $script:Txt['_dmarc.contoso.com'] = 'v=DMARC1; p=reject; rua=mailto:dmarc@fabrikam.com'
        $script:Txt['contoso.com._report._dmarc.fabrikam.com'] = 'v=DMARC1;'
        $Result = Read-DmarcPolicy -Domain 'contoso.com'
        $Result.ValidationWarns | Where-Object { $_ -match 'Report DMARC policy' } | Should -BeNullOrEmpty
    }
}
