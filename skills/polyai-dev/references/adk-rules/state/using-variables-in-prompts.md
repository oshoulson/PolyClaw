---
title: Using Variables in Prompts
category: state
tags: [variables, prompts, dynamic-content]
---

# Using Variables in Prompts

Reference variables in step prompts to include dynamic data. Use the `{{vrbl:VARIABLE-ID}}` syntax to insert variable values.

## Why This Matters

Variables make flows reusable and dynamic:
- Same flow can handle different data
- Prompts adapt to the current conversation state
- No need to hard-code specific values

## Wrong

```yaml
# ❌ Hard-coded values
prompt: |-
  The user's name is John Smith.
  Their insurance carrier is Geico.
```

```yaml
# ❌ Wrong variable syntax
prompt: |-
  The user's name is $name.
  The user's name is {name}.
```

## Right

```yaml
# Correct variable references
prompt: |-
  # Current record
  Our current record for the user's insurance has the following fields:
  - insurance_carrier = {{vrbl:VARIABLE-E1876A09}}
  - insured_timeframe = {{vrbl:VARIABLE-DF1F68E8}}

  If either of these details is missing ('unknown'), ask the user.
```

```yaml
# Variables in context
prompt: |-
  You need to ask the caller a specific question.
  
  Question: "{{vrbl:VARIABLE-D4BA8669}}"
  
  This is question {{vrbl:VARIABLE-15CCB9DF}} of {{vrbl:VARIABLE-D776753A}}.
```

When creating a step that uses variables, include them in the references:

In ADK, variables referenced via `{{vrbl:}}` in the prompt YAML are automatically resolved — no separate references map is needed:

```yaml
# flows/insurance/steps/collect_insurance.yaml
step_type: default_step
name: Collect Insurance
prompt: |-
  # Current record
  Our current record for the user's insurance has the following fields:
  - insurance_carrier = {{vrbl:VARIABLE-E1876A09}}
  - insured_timeframe = {{vrbl:VARIABLE-DF1F68E8}}

  If either of these details is missing ('unknown'), ask the user.
```

## Variable Reference Patterns

| Pattern | Usage |
|---------|-------|
| Show current value | "Current insurance: {{vrbl:VAR-ID}}" |
| Conditional logic | "If {{vrbl:VAR-ID}} is unknown, ask the user" |
| Dynamic content | "Ask: {{vrbl:QUESTION-VAR}}" |

## Checking Variable State in Prompts

Guide the agent on how to handle different variable states:

```yaml
prompt: |-
  # Current record
  - vehicle_count = {{vrbl:VARIABLE-11C9B250}}
  - own_home = {{vrbl:VARIABLE-1ABF6F95}}
  
  If *all* these fields are present (with values like 'Yes', 'No' or 
  integers), do not ask the user any questions.
  
  If any field shows 'unknown', collect that information from the user.
```

## Key Points

- **Use the correct syntax** — `{{vrbl:VARIABLE-ID}}`
- **Reference by ID** — use the variable's unique ID, not its name
- **`$variable_name` works but is legacy** — limited to simple values, not visible in UI. Use `{{vrbl:VARIABLE-ID}}` for new flows
- **Handle missing values** — tell the agent what to do if a variable is empty
- **Context matters** — show the agent what data is already collected

## See Also

- [Template Reference Syntax](../deployment/template-reference-syntax.md) — all `{{...}}` template types
- [Managing Variables](managing-variables.md) — entities vs variables and when to use each
- [State and Entity Access](../functions/conv-state-and-entities.md) — accessing variables in Python functions
