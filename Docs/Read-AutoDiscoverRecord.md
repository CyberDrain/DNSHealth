---
external help file: DNSHealth-help.xml
Module Name: DNSHealth
online version:
schema: 2.0.0
---

# Read-AutoDiscoverRecord

## SYNOPSIS
Check AutoDiscover DNS records for a domain

## SYNTAX

```
Read-AutoDiscoverRecord [-Domain] <String> [[-ExpectedTarget] <String>]
 [<CommonParameters>]
```

## DESCRIPTION
Resolves AutoDiscover DNS records (CNAME, A, and SRV) and validates the configuration.
For Microsoft 365, the expected setup is a CNAME pointing to autodiscover.outlook.com.

## EXAMPLES

### EXAMPLE 1
```
Read-AutoDiscoverRecord -Domain example.com
```

### EXAMPLE 2
```
Read-AutoDiscoverRecord -Domain example.com -ExpectedTarget 'autodiscover.custom.com'
```

## PARAMETERS

### -Domain
Domain to check AutoDiscover records for

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: True
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -ExpectedTarget
Expected CNAME/SRV target to validate against.
Defaults to autodiscover.outlook.com

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 2
Default value: Autodiscover.outlook.com
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS
