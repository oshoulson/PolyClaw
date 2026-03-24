---
title: Utility module pattern for shared code
category: functions
tags: [functions, utilities, shared-code, imports, python]
---

# Utility Module Pattern

When multiple flows need the same logic, extract it to a shared utility module (global function).

## The Pattern

Utility modules have a **decorated stub** (required by the platform) plus **undecorated helper functions** that other code imports.

```python
@func_description('Phone utilities — not callable directly')
def phone_utils(conv: Conversation):
    """Stub for platform registration. Import helpers from this module instead."""
    return "This is a utility module."


# --- Helpers below (NO decorators) ---

def format_phone(number: str, country: str = "US") -> str:
    cleaned = "".join(c for c in number if c.isdigit())
    if country == "US" and len(cleaned) == 10:
        return f"({cleaned[:3]}) {cleaned[3:6]}-{cleaned[6:]}"
    return cleaned


def validate_phone(number: str) -> bool:
    cleaned = "".join(c for c in number if c.isdigit())
    return 7 <= len(cleaned) <= 15
```

## Using the Helpers

Import helpers in your flow functions:

```python
from functions.phone_utils import format_phone, validate_phone

@func_description('Process the provided phone number')
@func_parameter('phone_number', 'The phone number')
def phone_number_provided(conv: Conversation, flow: Flow, phone_number: str):
    if not validate_phone(phone_number):
        return "That doesn't look right. Ask for the number again."

    conv.state.phone = format_phone(phone_number)
    flow.goto_step("Phone Confirmed")
    return f"Phone number: {conv.state.phone}"
```

## Wrong

```python
# Wrong: duplicating the same logic in two flow functions
def validate_booking_phone(...):
    cleaned = "".join(c for c in number if c.isdigit())  # duplicated
    ...

def validate_support_phone(...):
    cleaned = "".join(c for c in number if c.isdigit())  # duplicated
    ...
```

## Key Points

- **Decorated stub is required** — the platform needs one decorated function per module
- **Helper functions must NOT have decorators** — decorating them crashes imports
- **Import with `from functions.module_name import helper`** — standard Python imports
- **Name modules with `_utils` suffix** — makes the purpose clear (e.g., `phone_utils`, `date_utils`)

## See Also

- [Function Types and Structure](function-file-structure.md) — function types, decorators, and naming
- [Common Anti-Patterns](common-anti-patterns.md) — decorator mistakes that crash imports
