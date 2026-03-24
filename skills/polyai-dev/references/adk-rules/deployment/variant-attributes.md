---
title: Variant Attributes
category: deployment
tags: [variants, attributes, multi-brand, localization, configuration]
---

# Variant Attributes

Variant attributes let a single agent serve multiple brands, languages, or locations. Define variants and their attributes, then reference them everywhere with `{{attr:attribute_name}}`.

## When to Use

- Multi-brand agents (e.g. NatWest / RBS / Ulster Bank)
- Localized agents (e.g. English / Bosnian)
- Multi-location agents (e.g. different hotel properties, timezones)
- Any case where behavior or content differs per deployment context

## Structure

```yaml
variants:
  - name: NatWest
    is_default: true
  - name: RBS
  - name: Ulster Bank

attributes:
  - name: brand_name
    values:
      NatWest: NatWest
      RBS: RBS
      Ulster Bank: Ulster Bank

  - name: support_url
    values:
      NatWest: https://www.natwest.com/support
      RBS: https://www.rbs.co.uk/support
      Ulster Bank: https://www.ulsterbank.co.uk/support

  - name: timezone
    values:
      NatWest: Europe/London
      RBS: Europe/London
      Ulster Bank: Europe/Dublin
```

## Attribute Types

| Type | Example |
|------|---------|
| Simple string | Brand name, timezone |
| URL | Links to resources, forms |
| Utterance | Translated agent speech |
| Behavioral instruction | Conditional logic with function calls |

Behavioral attributes can contain multi-line instructions:

```yaml
  - name: breathing_space_behaviour
    values:
      NatWest: |-
        Tell the user they will need to complete an income form.
        Call start_sms_flow with sms_id="ie_form".
      Ulster Bank: |-
        Ask the user if there's anything else you can do for them today.
```

## Referencing Attributes

In topics, rules, personality, and role settings:

```
Welcome to {{attr:brand_name}}. How can I help?
```

In Python functions:

```python
brand = conv.variant.brand_name
tz = conv.variant.timezone
```

To switch variant at runtime:

```python
conv.set_variant("RBS")
```

## Key Points

- **One variant must be `is_default: true`** — used when no variant is explicitly set
- **Every attribute must have a value for every variant** — missing values cause runtime errors
- **Use `{{attr:name}}` in topics and prompts** — keeps content DRY across variants
- **Use `conv.variant.name` in functions** — attribute access on the variant object

## See Also

- [Template Reference Syntax](template-reference-syntax.md) — all `{{...}}` template types
- [Setting Current Date and Time](../functions/set-current-datetime.md) — using variants for timezone
- [Agent Settings](agent-settings.md) — where `{{attr:...}}` can be used
