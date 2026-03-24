---
title: Common function anti-patterns
category: functions
tags: [functions, anti-patterns, bugs, python, best-practices]
---

# Common Function Anti-Patterns

These patterns cause real bugs in production. Each one has broken a deployed agent at least once.

## Don't combine `conv.exit_flow()` with `flow.goto_step()`

The `goto_step` overrides the exit, so the exit never happens. Choose one or the other.

```python
# Wrong
conv.exit_flow()
flow.goto_step("Next Step")  # This wins, exit is ignored

# Right
conv.exit_flow()
return "Flow complete."
```

See [Output Methods and Flow Control](conv-output-and-control.md) for full details.

## Don't use `end_turn=False` for questions

`end_turn=False` is only for agent-initiated immediate actions. Using it for questions means the user never gets a chance to respond.

```python
# Wrong: user can't respond
conv.say("What's your name?", end_turn=False)

# Right: let the LLM handle the question via the return value
return "Ask the user for their name."
```

## Don't decorate helper functions

Only the main function gets decorators. Decorating helpers crashes imports at deploy time. See [Function Types and Structure](function-file-structure.md) for the full rule.

## Don't hard-code business values

Use `conv.variant` or `conv.real_time_config` instead:

```python
# Wrong
if party_size > 8:
    return "We can't accommodate parties larger than 8."

# Right
max_party = conv.variant.get("max_party_size", 8)
if party_size > max_party:
    return f"We can't accommodate parties larger than {max_party}."
```

## Don't return `conv.say()`

`conv.say()` returns `None`. Return a separate string for LLM context. See [Function Return Values](function-return-values.md) for details.

## See Also

- [Function Types and Structure](function-file-structure.md) — function types, decorators, and naming
- [Function Return Values](function-return-values.md) — what to return from functions
- [Output Methods and Flow Control](conv-output-and-control.md) — conv.say(), exit_flow, goto_step
