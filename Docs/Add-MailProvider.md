---
external help file: DNSHealth-help.xml
Module Name: DNSHealth
online version:
schema: 2.0.0
---

# Add-MailProvider

## SYNOPSIS
Adds a custom mail provider configuration

## SYNTAX

### Provider (Default)
```
Add-MailProvider -Provider <Object[]> [-Force] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

### Named
```
Add-MailProvider -Name <String> -MxMatch <String> [-SpfInclude <String>] [-SpfMatch <String>]
 [-SpfReplace <String[]>] [-Selectors <String[]>] [-MinimumSelectorPass <Int32>] [-MxComment <String>]
 [-SpfComment <String>] [-DkimComment <String>] [-Force] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Adds or updates a custom mail provider configuration that can be used for mail provider detection.
Custom providers are stored in module scope and take precedence over built-in providers.

## EXAMPLES

### EXAMPLE 1
```
Add-MailProvider -Name "Custom Provider" -MxMatch "mail\.customprovider\.com" -SpfInclude "spf.customprovider.com" -Selectors @("selector1", "selector2")
```

Adds a simple custom mail provider configuration.

### EXAMPLE 2
```
Add-MailProvider -Name "Custom Provider" -MxMatch "(?<Prefix>[a-z]{2})-mail\.customprovider\.com" -SpfInclude "{0}.spf.customprovider.com" -SpfReplace @("Prefix") -Selectors @("default")
```

Adds a custom provider with dynamic SPF include based on a regex capture group.

### EXAMPLE 3
```
@{ Name = "Provider1"; MxMatch = "mx\.provider1\.com"; SpfInclude = "spf.provider1.com"; Selectors = @("default") } | Add-MailProvider
```

Adds a provider using pipeline input from a hashtable.

### EXAMPLE 4
```
$Rows = @(
>>     @{ Name = "Provider1"; MxMatch = "mx\.provider1\.com"; SpfInclude = "spf.provider1.com"; Selectors = @("default") }
>>     @{ Name = "Provider2"; MxMatch = "mx\.provider2\.com"; SpfInclude = "spf.provider2.com" }
>> )
PS> Add-MailProvider -Provider $Rows -Force
```

Adds several providers in one call; -Force overwrites existing custom providers with the same names.

## PARAMETERS

### -Name
The name of the mail provider

```yaml
Type: String
Parameter Sets: Named
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -MxMatch
Regular expression pattern to match against MX record hostnames.
Can use named capture groups for dynamic SPF includes.

```yaml
Type: String
Parameter Sets: Named
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -SpfInclude
The SPF include domain for this provider.
Use {0}, {1}, etc.
for string formatting with SpfReplace values.

```yaml
Type: String
Parameter Sets: Named
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -SpfMatch
Optional regular expression matched against the SPF record's include domains, for providers whose include varies per customer.
When it matches, the expected include counts as present.

```yaml
Type: String
Parameter Sets: Named
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -SpfReplace
Array of variable names to replace in SpfInclude.
Can reference named capture groups from MxMatch or reserved variables like 'DomainNameDashNotation'.

```yaml
Type: String[]
Parameter Sets: Named
Aliases:

Required: False
Position: Named
Default value: @()
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Selectors
Array of default DKIM selector names for this provider

```yaml
Type: String[]
Parameter Sets: Named
Aliases:

Required: False
Position: Named
Default value: @()
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -MinimumSelectorPass
Minimum number of DKIM selectors that must pass validation

```yaml
Type: Int32
Parameter Sets: Named
Aliases:

Required: False
Position: Named
Default value: 1
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -MxComment
URL to documentation for MX record configuration

```yaml
Type: String
Parameter Sets: Named
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -SpfComment
URL to documentation for SPF configuration

```yaml
Type: String
Parameter Sets: Named
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -DkimComment
URL to documentation for DKIM configuration

```yaml
Type: String
Parameter Sets: Named
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Provider
One or more providers to add, as hashtables or objects using the same property names as the other parameters.
Name and MxMatch are required per entry.
An invalid entry is reported as an error and skipped; the rest are still added.

```yaml
Type: Object[]
Parameter Sets: Provider
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: True (ByValue)
Accept wildcard characters: False
```

### -Force
Overwrites an existing custom provider with the same name (applies to every entry with -Provider)

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -WhatIf
Shows what would happen if the cmdlet runs.
The cmdlet is not run.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: wi

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Confirm
Prompts you for confirmation before running the cmdlet.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: cf

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES
Custom providers are stored in module scope for the current session.
They take precedence over built-in providers and work in serverless environments.

## RELATED LINKS
