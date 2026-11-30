# Pester 5. Imports the module straight from source (DNSHealth.psm1 dot-sources Public/Private); DNS is mocked.
BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\DNSHealth\DNSHealth.psd1') -Force

    function Set-MxAnswer {
        param([string[]]$MxHost)
        $script:Answer = @($MxHost | ForEach-Object { [pscustomobject]@{ Data = "10 $_" } })
        Mock -ModuleName DNSHealth Resolve-DnsHttpsQuery { [pscustomobject]@{ Status = 0; AD = $true; Answer = $script:Answer } }
    }
    function Clear-Custom {
        foreach ($P in @(Get-MailProvider | Where-Object Source -eq 'Custom')) { Remove-MailProvider -Name $P.Name -Force }
    }
}

AfterAll { Clear-Custom }

Describe 'Read-MXRecord provider detection' {
    BeforeEach { Clear-Custom }

    It 'detects a built-in provider with no custom providers' {
        Set-MxAnswer 'contoso-com.mail.protection.outlook.com.'
        $R = Read-MXRecord -Domain 'contoso.com'
        $R.MailProvider.Name | Should -Be 'Microsoft 365'
        $R.ExpectedInclude | Should -Be 'spf.protection.outlook.com'
    }

    It 'detects a custom provider with a plain SPF include' {
        Add-MailProvider -Name 'Acme Mail' -MxMatch '\.acme-mail\.example\.$' -SpfInclude 'spf.acme-mail.example' -Selectors 'sel1' | Out-Null
        Set-MxAnswer 'mx1.acme-mail.example.'
        $R = Read-MXRecord -Domain 'contoso.com'
        $R.MailProvider.Name | Should -Be 'Acme Mail'
        $R.ExpectedInclude | Should -Be 'spf.acme-mail.example'
        $R.Selectors | Should -Contain 'sel1'
    }

    It 'applies a named-capture SpfReplace on a custom provider' {
        Add-MailProvider -Name 'Region Mail' -MxMatch '^(?<Region>[a-z]{2})-mx\.regionmail\.example\.$' -SpfInclude '{0}.spf.regionmail.example' -SpfReplace 'Region' | Out-Null
        Set-MxAnswer 'eu-mx.regionmail.example.'
        (Read-MXRecord -Domain 'contoso.com').ExpectedInclude | Should -Be 'eu.spf.regionmail.example'
    }

    It 'lets a custom provider override a built-in of the same name, until removed' {
        Add-MailProvider -Name 'Microsoft 365' -MxMatch 'protection\.outlook\.com\.$' -SpfInclude 'custom.spf.example' | Out-Null
        Set-MxAnswer 'contoso-com.mail.protection.outlook.com.'
        (Read-MXRecord -Domain 'contoso.com').ExpectedInclude | Should -Be 'custom.spf.example'

        Remove-MailProvider -Name 'Microsoft 365' -Force
        (Read-MXRecord -Domain 'contoso.com').ExpectedInclude | Should -Be 'spf.protection.outlook.com'
    }
}

Describe 'Add-MailProvider -Provider' {
    BeforeEach { Clear-Custom }

    It 'adds a list of hashtables' {
        $Rows = @(
            @{ Name = 'H1'; MxMatch = 'h1\.example'; SpfInclude = 'spf.h1.example'; Selectors = @('a', 'b') }
            @{ Name = 'H2'; MxMatch = 'h2\.example' }
        )
        $Out = Add-MailProvider -Provider $Rows
        @($Out).Count | Should -Be 2
        (Get-MailProvider -Name 'H1').Selectors | Should -Be @('a', 'b')
        (Get-MailProvider -Name 'H2').MinimumSelectorPass | Should -Be 1
    }

    It 'adds a list of pscustomobjects' {
        $Rows = @(
            [pscustomobject]@{ Name = 'O1'; MxMatch = 'o1\.example'; SpfInclude = 'spf.o1.example' }
            [pscustomobject]@{ Name = 'O2'; MxMatch = 'o2\.example'; MinimumSelectorPass = 2 }
        )
        Add-MailProvider -Provider $Rows | Out-Null
        (Get-MailProvider -Name 'O1').SpfInclude | Should -Be 'spf.o1.example'
        (Get-MailProvider -Name 'O2').MinimumSelectorPass | Should -Be 2
    }

    It 'accepts piped hashtables' {
        @{ Name = 'P1'; MxMatch = 'p1\.example' }, @{ Name = 'P2'; MxMatch = 'p2\.example' } | Add-MailProvider | Out-Null
        (Get-MailProvider | Where-Object Source -eq 'Custom').Name | Should -Contain 'P1'
        (Get-MailProvider | Where-Object Source -eq 'Custom').Name | Should -Contain 'P2'
    }

    It 'still accepts piped objects by property name' {
        [pscustomobject]@{ Name = 'N1'; MxMatch = 'n1\.example' } | Add-MailProvider | Out-Null
        Get-MailProvider -Name 'N1' | Should -Not -BeNullOrEmpty
    }

    It 'reports an invalid regex, skips that entry and adds the rest' {
        $Rows = @(
            @{ Name = 'Good1'; MxMatch = 'good1\.example' }
            @{ Name = 'Bad'; MxMatch = '(unclosed' }
            @{ Name = 'Good2'; MxMatch = 'good2\.example' }
        )
        $Out = Add-MailProvider -Provider $Rows -ErrorVariable Err -ErrorAction SilentlyContinue
        @($Out).Count | Should -Be 2
        # ErrorVariable also records the caught regex-constructor exception, so filter on ours
        @($Err | Where-Object { "$_" -like "Provider 'Bad'*" }).Count | Should -Be 1
        Get-MailProvider -Name 'Bad' | Should -BeNullOrEmpty
        Get-MailProvider -Name 'Good2' | Should -Not -BeNullOrEmpty
    }

    It 'errors on duplicates without -Force and overwrites with it' {
        Add-MailProvider -Provider @(@{ Name = 'D'; MxMatch = 'd1' }) | Out-Null
        Add-MailProvider -Provider @(@{ Name = 'D'; MxMatch = 'd2' }) -ErrorVariable Err -ErrorAction SilentlyContinue | Out-Null
        $Err.Count | Should -Be 1
        Add-MailProvider -Provider @(@{ Name = 'D'; MxMatch = 'd2' }) -Force | Out-Null
        (Get-MailProvider -Name 'D').MxMatch | Should -Be 'd2'
    }

    It 'keeps SpfMatch, validates it, and keeps it when a built-in is piped back in to override' {
        $Out = Add-MailProvider -Provider @(
            @{ Name = 'WithSpfMatch'; MxMatch = 'wsm\.example'; SpfMatch = '^spf\.wsm\.example$' }
            @{ Name = 'BadSpfMatch'; MxMatch = 'bsm\.example'; SpfMatch = '(unclosed' }
        ) -ErrorAction SilentlyContinue
        @($Out).Name | Should -Be @('WithSpfMatch')
        (Get-MailProvider -Name 'WithSpfMatch').SpfMatch | Should -Be '^spf\.wsm\.example$'

        $Sophos = Get-MailProvider -Name 'Sophos' | Select-Object -First 1
        $Sophos.SpfMatch | Should -Not -BeNullOrEmpty
        $Sophos | Add-MailProvider -Force | Out-Null
        (Get-MailProvider -Name 'Sophos' | Where-Object Source -EQ 'Custom').SpfMatch | Should -Be $Sophos.SpfMatch
    }
}
