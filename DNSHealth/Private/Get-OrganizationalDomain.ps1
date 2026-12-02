function Get-OrganizationalDomain {
    <#
    .SYNOPSIS
    Returns the organizational (registrable) domain for a name

    .DESCRIPTION
    Uses the bundled Public Suffix List to find the public suffix, then returns the suffix plus one label.
    Returns nothing when the name is itself a public suffix.

    .PARAMETER Domain
    Domain name to evaluate

    .EXAMPLE
    PS> Get-OrganizationalDomain -Domain 'mail.example.co.za'
    example.co.za
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Domain
    )

    if (-not $script:PublicSuffixRules) {
        $ModuleBase = $MyInvocation.MyCommand.Module.ModuleBase
        $Idn = [System.Globalization.IdnMapping]::new()
        $Rules = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($Line in [System.IO.File]::ReadLines((Join-Path $ModuleBase 'public_suffix_list.dat'))) {
            $Rule = $Line.Trim()
            if (-not $Rule -or $Rule.StartsWith('//')) { continue }
            # Rules are stored in punycode so they match queried names.
            $Prefix = ''
            if ($Rule.StartsWith('!')) { $Prefix = '!'; $Rule = $Rule.Substring(1) }
            elseif ($Rule.StartsWith('*.')) { $Prefix = '*.'; $Rule = $Rule.Substring(2) }
            $null = $Rules.Add($Prefix + $Idn.GetAscii($Rule))
        }
        $script:PublicSuffixRules = $Rules
    }

    $Labels = $Domain.Trim('.').Split('.')
    # An unlisted TLD is a public suffix on its own.
    $SuffixLabels = 1
    for ($i = 0; $i -lt $Labels.Count; $i++) {
        $Candidate = $Labels[$i..($Labels.Count - 1)] -join '.'
        $Remaining = $Labels.Count - $i
        if ($script:PublicSuffixRules.Contains("!$Candidate")) { $SuffixLabels = $Remaining - 1; break }
        if ($script:PublicSuffixRules.Contains($Candidate)) { $SuffixLabels = $Remaining; break }
        if ($Remaining -gt 1 -and $script:PublicSuffixRules.Contains('*.' + ($Labels[($i + 1)..($Labels.Count - 1)] -join '.'))) { $SuffixLabels = $Remaining; break }
    }

    if ($Labels.Count -gt $SuffixLabels) {
        $Labels[($Labels.Count - $SuffixLabels - 1)..($Labels.Count - 1)] -join '.'
    }
}
