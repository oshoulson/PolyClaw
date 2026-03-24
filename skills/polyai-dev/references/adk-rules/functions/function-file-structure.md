---
title: Function types and structure
category: functions
tags: [functions, decorators, flow-functions, function-steps, python]
---

# Function Types and Structure

Functions come in three types, each with different rules for decorators and how they're invoked.

## Three Function Types

| Type | Decorators | Called By | Reference Syntax |
|------|------------|-----------|------------------|
| Transition functions | Yes | LLM via prompt | `{{ft:name}}` |
| Function steps | No | Platform (conditions) | `flow.goto_step()` |
| Global functions | Yes | LLM via prompt | `{{fn:name}}` |

## Transition Functions (with decorators)

Called by the LLM from advanced step prompts. Must have `@func_description` and `@func_parameter` decorators.

```python
@func_description('Validate the provided phone number')
@func_parameter('phone_number', 'The phone number to validate')
def validate_phone(conv: Conversation, flow: Flow, phone_number: str):
    flow.goto_step("Phone Confirmed")
    return "Phone number validated."
```

In the ADK, create a Python file at `flows/{flow_name}/functions/{function_name}.py`:

```python
# flows/booking/functions/validate_phone.py
from _gen import *  # <AUTO GENERATED>

@func_description('Validate the provided phone number')
@func_parameter('phone_number', 'The phone number to validate')
def validate_phone(conv: Conversation, flow: Flow, phone_number: str):
    flow.goto_step("Phone Confirmed")
    return "Phone number validated."
```

## Function Steps (no decorators)

Deterministic Python logic, no LLM involvement. Called by the platform via conditions or `flow.goto_step()`.

```python
def check_availability(conv: Conversation, flow: Flow):
    date = conv.entities.date.value if conv.entities.date else None
    flow.goto_step("Show Results", "availability checked")
    return "Found 3 available slots."
```

## Critical Rules

### Function name must match the identifier

The function name in the `def` line must match the registered name. Mismatches cause runtime errors.

### One decorated function per code block

Only the main function gets decorators. Helper functions must NOT have decorators.

```python
# Wrong: decorating a helper crashes imports
@func_description('Format a phone number')
def format_phone(number):  # This will break!
    return f"+1{number}"

# Right: only the main function is decorated
@func_description('Validate the provided phone number')
@func_parameter('phone_number', 'The phone number to validate')
def validate_phone(conv: Conversation, flow: Flow, phone_number: str):
    formatted = format_phone(phone_number)
    ...

def format_phone(number):
    return f"+1{number}"
```

## Key Points

- **Function name = registered name** — mismatches cause errors
- **One decorated function per block** — decorating helpers crashes imports
- **Function steps have no decorators** — they're called by the platform, not the LLM
- **`Conversation` and `Flow` types** are auto-provided by the platform — never import from `poly_platform` directly

## See Also

- [Utility Module Pattern](utility-module-pattern.md) — shared helper code across flows
- [Common Anti-Patterns](common-anti-patterns.md) — decorator mistakes and other pitfalls
- [Function Return Values](function-return-values.md) — what functions should return
