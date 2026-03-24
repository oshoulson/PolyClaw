---
title: Step types - default, advanced, and function steps
category: flows
tags: [flows, steps, default-step, advanced-step, function-step, step-types]
---

# Step Types

There are three types of flow steps, each suited to different use cases.

## Overview

| Type | LLM Involved | Prompting | Code |
|------|--------------|-----------|------|
| **Default** | Yes | Prompt + conditions | No |
| **Advanced** | Yes | Prompt + function calls | Yes (transition functions) |
| **Function** | No | None | Yes (deterministic Python) |

## Default Steps

LLM-driven steps using conditions and entity requirements. Best for straightforward data collection with predefined paths.

Create a step YAML file at `flows/{flow_name}/steps/{step_name}.yaml`:

```yaml
step_type: default_step
name: Collect Phone Number
prompt: |-
  Ask the user for their phone number so you can look up their account.
extracted_entities:
  - phone_number
conditions:
  - name: Phone Collected
    condition_type: step_condition
    description: User provided their phone number
    required_entities:
      - phone_number
    child_step: verify_account
```

## Advanced Steps

LLM-driven steps that can call transition functions (`{{ft:...}}`). Best for complex routing or when you need custom ASR/DTMF handling.

```yaml
step_type: advanced_step
name: Route By Intent
prompt: |-
  Based on the user's response:

  ## User wants to make a payment
  Call {{ft:route_to_payment}}

  ## User wants to check their balance
  Call {{ft:route_to_balance}}

  ## User wants to speak to someone
  Call {{ft:route_to_handoff}}
asr_biasing:
  is_enabled: false
dtmf_config:
  is_enabled: false
```

## Function Steps

Deterministic Python steps with no LLM involvement. Best for API calls, business logic, and state manipulation.

Create a Python file at `flows/{flow_name}/function_steps/{function_name}.py`:

```python
def verify_account(conv: Conversation, flow: Flow):
    phone = conv.entities.phone_number.value

    account = lookup_account(phone)

    if not account:
        flow.goto_step('Account Not Found', 'no matching account')
        return "No account found for that phone number."

    conv.state.account_id = account.id
    conv.state.account_name = account.name

    flow.goto_step('Account Found', 'account verified')
    return f"Found account for {account.name}."
```

## Choosing the Right Step Type

**In practice, most production agents use advanced steps for nearly everything.** Default steps work for simple linear collection, but the moment you need ASR biasing, DTMF, validation with retry, or multi-turn logic within a step, you need advanced. Function steps are used across the board for deterministic routing and API calls.

| Scenario | Step Type | Why |
|----------|-----------|-----|
| Simple text collection (name, email) | Default or Advanced | Default if no ASR needed; Advanced if name spelling |
| Numeric input (phone, ID, amount) | Advanced | ASR biasing + optional DTMF |
| Yes/no confirmation | Default or Advanced | Default for simple; Advanced if retry/function needed |
| Intent-based routing | Advanced | Multiple `{{ft:...}}` function calls |
| DTMF collection (PIN, menu) | Advanced | Requires dtmf_config |
| API call | Function | Deterministic, no LLM needed |
| Route by count or data value | Function | Python if/else, not LLM interpretation |
| Calculate or transform values | Function | Deterministic logic |

## Transitioning Between Types

- **Default → Default**: Use `child_step` in conditions
- **Default → Function**: Use condition with function step name

- **Advanced → Any**: Call `{{ft:function_name}}` which handles `flow.goto_step()`
- **Function → Any**: Call `flow.goto_step("Step Name", "reason")`

## See Also

- [Default Step Structure](default-step-structure.md) — conditions, entities, and prompt configuration
- [Advanced Step Structure](advanced-step-structure.md) — transition functions and `{{ft:}}` syntax
- [ASR and DTMF Configuration](asr-and-dtmf-config.md) — ASR biasing and keypad input
- [Function Types and Structure](../functions/function-file-structure.md) — function types, decorators, and naming
