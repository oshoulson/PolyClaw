---
title: "State and Entity Access"
category: functions
tags: [functions, conv, state, entities, reference]
---

# State and Entity Access

Access conversation state and extracted entities through the `conv` object, which is passed to every function.

## Entities (`conv.entities`)

Entities are values extracted from user speech by the platform's entity extractors. Access them in function code after the platform has collected them.

### Access Patterns

```python
# Attribute access (when entity name is a valid Python identifier)
phone = conv.entities.phone_number.value

# Dictionary access (when entity name has spaces or special chars)
date = conv.entities["appointment date"].value

# Check if entity exists and is valid
if conv.entities.phone_number:
    phone = conv.entities.phone_number.value

if "appointment time" in conv.entities and conv.entities["appointment time"].valid:
    time = conv.entities["appointment time"].value
```

### Entity Properties

Each entity is an `EntityValidationResult` with these properties:

| Property | Type | Description |
|----------|------|-------------|
| `.value` | `str` | The extracted value (always a string) |
| `.valid` | `bool` | Whether the value passed validation |
| `.error` | `Optional[str]` | Error message if validation failed |

`.value` is **always a string**, even for numeric entities. Cast it when you need a different type:

```python
party_size = int(conv.entities.party_size.value)
amount = float(conv.entities.payment_amount.value)
```

### Common Patterns

```python
# Required entity — fail if missing
def process_booking(conv: Conversation, flow: Flow):
    if not conv.entities.phone_number:
        flow.goto_step("Collect Phone", "phone missing")
        return "Phone number not collected yet."

    phone = conv.entities.phone_number.value
    # ... use phone

# Optional entity — use default
date = conv.entities["appointment date"].value if conv.entities.get("appointment date") else None

# Reset an entity (force re-collection)
conv.entities.postal_code.value = None
```

## State (`conv.state`)

Persistent key-value store that survives across turns within a single call. Use it to pass data between steps and functions.

### Access Patterns

```python
# Write
conv.state.user_name = "John"
conv.state["payment_amount"] = 150.00

# Read (returns None if not set — no KeyError)
name = conv.state.user_name
amount = conv.state.get("payment_amount", 0)

# Check existence
if conv.state.account_id:
    # ...
```

### Key Points

- Attribute access returns `None` for unset keys (no `KeyError`)
- Store strings, numbers, booleans, lists, and dicts
- Stringify complex objects before referencing in prompts — prompt templating does NOT support `$variable.attribute`
- State resets between calls (not persistent across separate conversations)

### Referencing State in Prompts

In step prompts, reference state with `{{vrbl:VARIABLE-ID}}` (recommended) or `$variable_name` (legacy). See [Using Variables in Prompts](../state/using-variables-in-prompts.md).

```python
# Prepare data for prompt consumption
conv.state.formatted_slots = "Tomorrow at 2pm, Thursday at 10am, or next Monday at 3pm"
# Then in the prompt: {{vrbl:VARIABLE-FORMATTED-SLOTS}}
```

## See Also

- [Output Methods and Flow Control](conv-output-and-control.md) — output methods and flow control
- [Platform Services Reference](conv-services-reference.md) — platform services, logging, metrics
- [Using Variables in Prompts](../state/using-variables-in-prompts.md) — prompt variable syntax
