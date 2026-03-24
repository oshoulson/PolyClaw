---
title: "Flow blueprint: lookup and manage records"
category: flows
tags: [flows, blueprints, patterns, lookup, management, step-types]
---

# Flow Blueprint: Lookup and Manage Records

Find existing records, present them, and allow view/modify/cancel.

## When to Use

- Booking management (confirm, modify, cancel)
- Order status checking
- Appointment management
- Account management

## Structure

```
[Collect Lookup Key] -> [Search API] -> [Route by Count]
                                              |
                            +-----------------+-----------------+
                            |                 |                 |
                         [None]          [Single]          [Multiple]
                            |                 |                 |
                      [Try Alt Key]      [Present]       [Disambiguate]
                                              |                 |
                                       [Choose Action]   [Select One] -> [Present]
                                              |
                            +-----------------+-----------------+
                            |                 |                 |
                        [Confirm]         [Modify]          [Cancel]
```

## Step Type Guidance

| Step | Recommended Type | Why |
|------|-----------------|-----|
| Collect phone/ID for lookup | Advanced | ASR + DTMF for accuracy |
| Search API | Function (from advanced step or function_step) | Deterministic API call |
| Route by result count | Function step | Python if/else is truly deterministic |
| Present single record | Default | LLM reads back details naturally |
| Disambiguate multiple records | Default | LLM matches user's description to a record |
| Choose action (view/modify/cancel) | Default | Natural language intent matching |
| Confirm destructive action | Default | Yes/no decision |
| Submit changes via API | Function step | Deterministic API call |

## Key Patterns

### Route by count in Python

Don't let the LLM decide how many results there are. Use a function step:

```python
def route_by_results(conv: Conversation, flow: Flow):
    count = conv.state.result_count or 0
    if count == 0:
        flow.goto_step("No Results Found", "no results")
    elif count == 1:
        flow.goto_step("Present Record", "single result")
    else:
        flow.goto_step("Disambiguate Records", "multiple results")
    return f"Found {count} records."
```

### Help users identify records

When presenting multiple records, include enough detail to tell them apart:

```yaml
prompt: |-
  The user has {{vrbl:VARIABLE-COUNT}} upcoming appointments:
  {{vrbl:VARIABLE-APPOINTMENT-LIST}}

  Ask which appointment they'd like to manage. Help them identify it
  by date, time, or ordinal ("the first one", "the Tuesday one").
```

### Read ALL details when presenting

Don't summarize — users rely on completeness. Include date, time, location, parties, and status.

### Confirm destructive actions

Always confirm before cancelling or modifying. Never cancel without explicit yes. Add two conditions to the confirmation step — one to proceed, one to go back:

```yaml
# In the confirmation step YAML
conditions:
  - name: User Confirms Cancel
    condition_type: step_condition
    description: User explicitly confirms they want to cancel
    child_step: process_cancel
  - name: User Changes Mind
    condition_type: step_condition
    description: User decides not to cancel
    child_step: choose_action
```

### Handle "not found"

Offer to try a different lookup key (e.g., "Try a different phone number?" or "Try looking up by name instead?").

## See Also

- [Step Types](step-types.md) — when to use default, advanced, or function steps
- [Error Handling Pattern](../functions/error-handling-pattern.md) — try/except + log + metric + handoff
- [Let Conditions Handle Routing](../prompting/no-deterministic-logic-in-prompts.md) — route by count in Python, not prompts
