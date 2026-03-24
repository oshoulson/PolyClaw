---
title: Managing Variables
category: state
tags: [variables, data-persistence, entity-extraction]
---

# Managing Variables

Variables store data that persists across the conversation. Use entities for data collected from users, and variables for computed or derived values.

## Why Variables Matter

Variables enable:
- Data persistence across flow steps
- Dynamic prompts that reference collected information
- Conditional logic based on conversation state
- Tracking progress through multi-step processes

## Entities vs Variables

| Concept | Purpose | Example |
|---------|---------|---------|
| **Entities** | Data extracted from user speech | first_name, phone_number, date |
| **Variables** | Computed or system-set values | vendor_count, current_question, is_authenticated |

## Using Variables in Step Prompts

```yaml
# Reference variables to show current state
prompt: |-
  # Current record
  - insurance_carrier = {{vrbl:VARIABLE-E1876A09}}
  - insured_timeframe = {{vrbl:VARIABLE-DF1F68E8}}
  
  If these are already filled, confirm with the user.
  If any are 'unknown', collect that information.
```

## Tracking Progress with Variables

For multi-step processes, use variables to track progress:

```yaml
# Question counter pattern
prompt: |-
  This is question {{vrbl:VARIABLE-15CCB9DF}} of {{vrbl:VARIABLE-D776753A}}.
```

## Conditional Logic Based on Variables

Guide the agent's behavior based on variable state:

```yaml
prompt: |-
  If {{vrbl:VARIABLE-HOME-OWNER}} is 'No', skip the bundling question
  and set auto_home_bundle to 'No' automatically.
```

## Key Points

- **Entities** are for user-provided data (collected via speech recognition)
- **Variables** are for tracking state and computed values
- **Reference in prompts** using `{{vrbl:VARIABLE-ID}}` syntax
- **Guide conditional logic** by telling the agent what to do based on variable values

## See Also

- [Using Variables in Prompts](using-variables-in-prompts.md) — `{{vrbl:VARIABLE-ID}}` syntax for prompts
- [Template Reference Syntax](../deployment/template-reference-syntax.md) — all `{{...}}` template types
- [State and Entity Access](../functions/conv-state-and-entities.md) — accessing state in Python functions
