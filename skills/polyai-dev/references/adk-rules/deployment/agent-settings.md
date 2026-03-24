---
title: Agent settings - personality, role, and rules
category: deployment
tags: [agent-settings, personality, role, rules]
---

# Agent Settings

Agent settings define the agent's identity and behavioral rules — personality, role, and rules.

Agent settings define the agent's identity and behavioral rules. Configure them via YAML and text files in the `agent_settings/` directory.

## Personality

Controls the agent's conversational tone. Edit `agent_settings/personality.yaml`.

- **adjectives**: Map of traits to booleans. Allowed: `Polite`, `Calm`, `Kind`, `Funny`, `Energetic`, `Thoughtful`, `Other`. If `Other` is `true`, no other adjective can be selected.
- **custom**: Free-text personality description. Supports `{{attr:...}}` and `{{vrbl:...}}`.

```yaml
# agent_settings/personality.yaml
adjectives:
  Polite: true
  Calm: true
  Kind: true
custom: ""
```

## Role

Defines what the agent is (job title / purpose). Edit `agent_settings/role.yaml`.

- **value**: Role name (e.g. `Customer Service Representative`). If `other`, the `custom` field is used.
- **additional_info**: Extra context about the role.
- **custom**: Free-text role description, only valid when `value` is `other`. Supports `{{attr:...}}` and `{{vrbl:...}}`.

```yaml
# agent_settings/role.yaml
value: Customer Service Representative
additional_info: Handles customer inquiries and bookings
custom: ""
```

## Rules

Plain-text behavioral instructions the agent follows on every turn. Edit `agent_settings/rules.txt`.

Supported references:
- `{{fn:function_name}}` -- global functions
- `{{twilio_sms:template_name}}` -- SMS templates
- `{{ho:handoff_name}}` -- handoffs
- `{{attr:attribute_name}}` -- variant attributes
- `{{vrbl:variable_name}}` -- variables

```text
# agent_settings/rules.txt
Be helpful and professional at all times.
Use {{fn:validate_email}} when the user provides an email address.
For complex issues, use {{ho:escalation_handoff}} to transfer to a specialist.
```

Keep rules concise and actionable. Use references instead of hard-coding values. Avoid encoding branching logic here -- use flows/functions for conditional behavior.

## See Also

- [Template Reference Syntax](template-reference-syntax.md) — all `{{...}}` syntax for rules, personality, role
- [Variant Attributes](variant-attributes.md) — `{{attr:...}}` for multi-brand configuration
