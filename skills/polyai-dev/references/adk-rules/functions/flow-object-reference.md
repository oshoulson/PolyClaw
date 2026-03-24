---
title: "Flow Object Reference"
category: functions
tags: [functions, flow, navigation, reference]
---

# Flow Object Reference

The `flow` object controls navigation within the current flow. It is passed to every function alongside `conv`.

## Flow Object (`flow`)

### Properties

| Property | Type | Description |
|----------|------|-------------|
| `flow.current_step` | `str` | Name of the current step |
| `flow.functions` | `FlowFunctionExecutor` | Call flow functions programmatically |

### Methods

```python
# Navigate to a step within this flow
flow.goto_step("Step Name")
flow.goto_step("Step Name", "reason label")  # Label shown in logs

# Call another flow function programmatically
flow.functions.my_flow_function(arg1, arg2)
```

## Quick Reference Table

| Need | Code |
|------|------|
| Get entity value | `conv.entities.name.value` |
| Check entity exists | `if conv.entities.name:` |
| Read state | `conv.state.key` |
| Write state | `conv.state.key = value` |
| Speak exact phrase | `conv.say("text")` |
| Go to another flow | `conv.goto_flow("flow_name")` |
| Exit flow | `conv.exit_flow()` |
| Go to step | `flow.goto_step("Step Name", "reason")` |
| Write metric | `conv.write_metric("NAME")` |
| Log error | `conv.log.error("msg", error=str(e))` |
| Handoff | `conv.call_handoff(destination="queue", reason="CODE")` |
| Get caller number | `conv.caller_number` |
| Get config value | `conv.real_time_config["key"]` |
| Get variant attr | `conv.variant.attribute` |

## See Also

- [State and Entity Access](conv-state-and-entities.md) — state and entity access
- [Output Methods and Flow Control](conv-output-and-control.md) — output methods and flow control
- [Platform Services Reference](conv-services-reference.md) — platform services, logging, metrics
