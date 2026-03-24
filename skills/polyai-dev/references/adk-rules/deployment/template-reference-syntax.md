---
title: Template Reference Syntax
category: deployment
tags: [variables, functions, references, templates, prompts]
---

# Template Reference Syntax

All `{{...}}` template types available in prompts, rules, and topic actions.

## Quick Reference

| Syntax | Resolves To | Where Valid |
|--------|-------------|-------------|
| `{{fn:name}}` | Global function call | Prompts, rules, topic actions |
| `{{ft:name}}` | Transition function call | Advanced step prompts only |
| `{{vrbl:VARIABLE-ID}}` | State variable value | Prompts, rules, personality, role |
| `{{attr:name}}` | Variant attribute value | Prompts, rules, personality, role |
| `{{ho:name}}` | Handoff trigger | Rules, topic actions |
| `{{twilio_sms:name}}` | SMS template send | Rules, topic actions |
| `{{entity:name}}` | Collected entity value | Default step prompts only |

## `{{fn:name}}` — Global Functions

Global functions callable by the LLM from any prompt, rule, or topic action.

```text
Use {{fn:validate_email}} when the user provides an email address.
```

See [Function Types and Structure](../functions/function-file-structure.md) for details.

## `{{ft:name}}` — Transition Functions

Transition functions called by the LLM from advanced step prompts. Handle navigation via `flow.goto_step()`.

```text
Call {{ft:validate_account}}(account_number=the number they provided).
```

See [Advanced Step Structure](../flows/advanced-step-structure.md) for transition function details.

## `{{vrbl:VARIABLE-ID}}` — State Variables

Injects a variable's current value at runtime. IDs use the format `VARIABLE-XXXXXXXX`.

```text
Right now is {{vrbl:VARIABLE-DATE-TIME}}.
```

See [Using Variables in Prompts](../state/using-variables-in-prompts.md).

## `{{attr:name}}` — Variant Attributes

Injects deployment-variant-specific values. Used in personality, role, and rules configuration.

```text
Welcome to {{attr:business_name}}.
```

See [Agent Settings](agent-settings.md) for supported locations.

## `{{ho:name}}` — Handoffs

Triggers a handoff (transfer to human or external system). Used in rules and topic actions.

```text
For complex issues, use {{ho:escalation_handoff}} to transfer to a specialist.
```

## `{{twilio_sms:name}}` — SMS Templates

Sends a pre-configured SMS. Used in rules and topic actions.

```text
Send confirmation via {{twilio_sms:booking_confirmation}}.
```

## `{{entity:name}}` — Entity Values

References a collected entity value in default step prompts. Not available in advanced steps.

```text
You'd like {{entity:date}} at {{entity:time}}, is that right?
```

See [Entity Types Reference](../entities/entity-types-reference.md) for entity types.

## See Also

- [Variant Attributes](variant-attributes.md) — defining and using `{{attr:...}}` values
- [Using Variables in Prompts](../state/using-variables-in-prompts.md) — `{{vrbl:...}}` in step prompts
- [Agent Settings](agent-settings.md) — where template references are used in configuration
