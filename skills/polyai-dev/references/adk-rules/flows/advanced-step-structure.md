---
title: Advanced step structure and configuration
category: flows
tags: [flows, advanced-step, transition-functions]
---

# Advanced Step Structure

Advanced steps are LLM-driven steps that support transition function calls (via `{{ft:}}`), custom ASR biasing, and DTMF collection. Use them when a step needs to call a Python function based on conversation context.

## Creating an Advanced Step

Create a step YAML at `flows/{flow_name}/steps/{step_name}.yaml` with `step_type: advanced_step`:

```yaml
step_type: advanced_step
name: Ask Account Type
prompt: |-
  # Task
  Determine which account the user wants to use for payment.

  ## If using brand account
  Call {{ft:using_brand_account}} immediately.

  ## If using different account
  Call {{ft:using_different_account}} immediately.
asr_biasing:
  is_enabled: false
dtmf_config:
  is_enabled: false
```

## Prompt Format with `{{ft:}}`

The key difference from default steps: advanced step prompts reference **transition functions** with `{{ft:function_name}}`. The LLM decides which function to call based on conversation context.

```
# Task
Assess the user's financial situation.

## If user can afford full payment
Call {{ft:select_full_payment}}.

## If user can only afford partial payment
Call {{ft:select_partial_payment}}.

## If user cannot make any payment
Call {{ft:no_payment_possible}}.
```

## Transition Functions

Transition functions are Python functions that receive `conv` and `flow` and control navigation.

Create a Python file at `flows/{flow_name}/functions/{function_name}.py`:

```python
from _gen import *  # <AUTO GENERATED>


@func_description("User selected full payment")
def select_full_payment(conv: Conversation, flow: Flow):
    conv.state.payment_type = "full"
    flow.goto_step("Confirm Payment")
    return "User wants to pay the full amount."
```

## State Variables in Prompts

Reference variables to give the prompt context about what's already known:

```
# Current record
- Payment amount: {{vrbl:VARIABLE-AMOUNT}}
- Account type: {{vrbl:VARIABLE-ACCOUNT}}

If both are known, call {{ft:confirm_details}}.
Otherwise, collect the missing information.
```

## Key Points

- **Use `{{ft:function_name}}`** to reference transition functions — the LLM decides which to call
- **Transition functions** control navigation via `flow.goto_step()`
- **ASR biasing and DTMF** are configured at the step level — see [ASR and DTMF Config](asr-and-dtmf-config.md)
- **Prompts use markdown headers** — `##` sections map to different conversation paths

## See Also

- [ASR and DTMF Configuration](asr-and-dtmf-config.md) — ASR biasing fields and DTMF setup
- [Step Types](step-types.md) — when to use advanced vs default vs function steps
- [Function Types and Structure](../functions/function-file-structure.md) — function types, decorators, and naming
