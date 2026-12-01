---
external help file: DNSHealth-help.xml
Module Name: DNSHealth
online version:
schema: 2.0.0
---

# Get-MailProvider

## SYNOPSIS
Gets mail provider configurations

## SYNTAX

```
Get-MailProvider [[-Name] <String>] [<CommonParameters>]
```

## DESCRIPTION
Retrieves mail provider configurations including both built-in and custom providers.
Custom providers from module scope take precedence over built-in providers with the same name.

## EXAMPLES

### EXAMPLE 1
```
Get-MailProvider
```

Lists all available mail providers (built-in and custom).

### EXAMPLE 2
```
Get-MailProvider -Name "Microsoft 365"
```

Gets the configuration for Microsoft 365 mail provider.

## PARAMETERS

### -Name
Optional name filter to retrieve a specific mail provider

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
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

## RELATED LINKS
