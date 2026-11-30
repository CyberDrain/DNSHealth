function Add-MailProvider {
    <#
    .SYNOPSIS
    Adds a custom mail provider configuration

    .DESCRIPTION
    Adds or updates a custom mail provider configuration that can be used for mail provider detection.
    Custom providers are stored in module scope and take precedence over built-in providers.

    .PARAMETER Name
    The name of the mail provider

    .PARAMETER MxMatch
    Regular expression pattern to match against MX record hostnames. Can use named capture groups for dynamic SPF includes.

    .PARAMETER SpfInclude
    The SPF include domain for this provider. Use {0}, {1}, etc. for string formatting with SpfReplace values.

    .PARAMETER SpfMatch
    Optional regular expression matched against the SPF record's include domains, for providers whose include varies per customer. When it matches, the expected include counts as present.

    .PARAMETER SpfReplace
    Array of variable names to replace in SpfInclude. Can reference named capture groups from MxMatch or reserved variables like 'DomainNameDashNotation'.

    .PARAMETER Selectors
    Array of default DKIM selector names for this provider

    .PARAMETER MinimumSelectorPass
    Minimum number of DKIM selectors that must pass validation

    .PARAMETER MxComment
    URL to documentation for MX record configuration

    .PARAMETER SpfComment
    URL to documentation for SPF configuration

    .PARAMETER DkimComment
    URL to documentation for DKIM configuration

    .PARAMETER Provider
    One or more providers to add, as hashtables or objects using the same property names as the other parameters.
    Name and MxMatch are required per entry. An invalid entry is reported as an error and skipped; the rest are still added.

    .PARAMETER Force
    Overwrites an existing custom provider with the same name (applies to every entry with -Provider)

    .EXAMPLE
    PS> Add-MailProvider -Name "Custom Provider" -MxMatch "mail\.customprovider\.com" -SpfInclude "spf.customprovider.com" -Selectors @("selector1", "selector2")

    Adds a simple custom mail provider configuration.

    .EXAMPLE
    PS> Add-MailProvider -Name "Custom Provider" -MxMatch "(?<Prefix>[a-z]{2})-mail\.customprovider\.com" -SpfInclude "{0}.spf.customprovider.com" -SpfReplace @("Prefix") -Selectors @("default")

    Adds a custom provider with dynamic SPF include based on a regex capture group.

    .EXAMPLE
    PS> @{ Name = "Provider1"; MxMatch = "mx\.provider1\.com"; SpfInclude = "spf.provider1.com"; Selectors = @("default") } | Add-MailProvider

    Adds a provider using pipeline input from a hashtable.

    .EXAMPLE
    PS> $Rows = @(
    >>     @{ Name = "Provider1"; MxMatch = "mx\.provider1\.com"; SpfInclude = "spf.provider1.com"; Selectors = @("default") }
    >>     @{ Name = "Provider2"; MxMatch = "mx\.provider2\.com"; SpfInclude = "spf.provider2.com" }
    >> )
    PS> Add-MailProvider -Provider $Rows -Force

    Adds several providers in one call; -Force overwrites existing custom providers with the same names.

    .NOTES
    Custom providers are stored in module scope for the current session.
    They take precedence over built-in providers and work in serverless environments.
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Provider')]
    param(
        [Parameter(ParameterSetName = 'Named', Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [string]$Name,

        [Parameter(ParameterSetName = 'Named', Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [string]$MxMatch,

        [Parameter(ParameterSetName = 'Named', Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [string]$SpfInclude = '',

        [Parameter(ParameterSetName = 'Named', Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [string]$SpfMatch = '',

        [Parameter(ParameterSetName = 'Named', Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [string[]]$SpfReplace = @(),

        [Parameter(ParameterSetName = 'Named', Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [string[]]$Selectors = @(),

        [Parameter(ParameterSetName = 'Named', Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [int]$MinimumSelectorPass = 1,

        [Parameter(ParameterSetName = 'Named', Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [string]$MxComment = '',

        [Parameter(ParameterSetName = 'Named', Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [string]$SpfComment = '',

        [Parameter(ParameterSetName = 'Named', Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [string]$DkimComment = '',

        [Parameter(ParameterSetName = 'Provider', Mandatory = $true, ValueFromPipeline = $true)]
        [object[]]$Provider,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    begin {
        # Ensure CustomMailProviders is initialized
        Initialize-MailProviders
    }

    process {
        # Normalize both parameter sets to a list of hashtables
        $Entries = [System.Collections.Generic.List[hashtable]]::new()
        if ($PSCmdlet.ParameterSetName -eq 'Provider') {
            foreach ($Item in $Provider) {
                $Entry = @{}
                if ($Item -is [System.Collections.IDictionary]) {
                    foreach ($Key in $Item.Keys) { $Entry[[string]$Key] = $Item[$Key] }
                } else {
                    foreach ($Prop in $Item.PSObject.Properties) { $Entry[$Prop.Name] = $Prop.Value }
                }
                $Entries.Add($Entry)
            }
        } else {
            $Entries.Add(@{
                    Name = $Name; MxMatch = $MxMatch; SpfInclude = $SpfInclude; SpfMatch = $SpfMatch; SpfReplace = $SpfReplace
                    Selectors = $Selectors; MinimumSelectorPass = $MinimumSelectorPass
                    MxComment = $MxComment; SpfComment = $SpfComment; DkimComment = $DkimComment
                })
        }

        foreach ($Entry in $Entries) {
            $EntryName = [string]$Entry.Name
            if (-not $EntryName -or -not $Entry.MxMatch) {
                Write-Error "Provider entry '$EntryName' is missing Name or MxMatch."
                continue
            }
            try { [void][regex]::new([string]$Entry.MxMatch) } catch {
                Write-Error "Provider '$EntryName' has an invalid MxMatch regex: $($_.Exception.InnerException.Message)"
                continue
            }
            if ($Entry.SpfMatch) {
                try { [void][regex]::new([string]$Entry.SpfMatch) } catch {
                    Write-Error "Provider '$EntryName' has an invalid SpfMatch regex: $($_.Exception.InnerException.Message)"
                    continue
                }
            }

            # Check if provider already exists
            if ($script:CustomMailProviders.ContainsKey($EntryName) -and -not $Force) {
                Write-Error "A custom provider named '$EntryName' already exists. Use -Force to overwrite."
                continue
            }

            $NewProvider = [PSCustomObject]@{
                Name                = $EntryName
                MxMatch             = [string]$Entry.MxMatch
                SpfInclude          = [string]$Entry.SpfInclude
                SpfMatch            = [string]$Entry.SpfMatch
                SpfReplace          = [string[]]@($Entry.SpfReplace | Where-Object { $_ })
                Selectors           = [string[]]@($Entry.Selectors | Where-Object { $_ })
                MinimumSelectorPass = if ($null -ne $Entry.MinimumSelectorPass) { [int]$Entry.MinimumSelectorPass } else { 1 }
                # Provider objects from Get-MailProvider or the JSON files name the comments with a leading underscore
                _MxComment          = [string]($Entry.MxComment ?? $Entry._MxComment)
                _SpfComment         = [string]($Entry.SpfComment ?? $Entry._SpfComment)
                _DkimComment        = [string]($Entry.DkimComment ?? $Entry._DkimComment)
            }

            if ($PSCmdlet.ShouldProcess($EntryName, 'Add custom mail provider')) {
                $script:CustomMailProviders[$EntryName] = $NewProvider
                Write-Verbose "Custom mail provider '$EntryName' added to module scope"
                $NewProvider
            }
        }
    }
}
