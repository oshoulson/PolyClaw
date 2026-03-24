---
title: "Output Methods and Flow Control"
category: functions
tags: [functions, conv, flow-control, conv-say, reference]
---

# Output Methods and Flow Control

Methods on the `conv` and `flow` objects for speaking to the caller, sending messages, navigating between flows and steps, and handing off to agents.

## Output

```python
# Speak exact phrase (side effect only — do NOT return the result)
conv.say("Your booking is confirmed for tomorrow at 2pm.")

# Send SMS
conv.send_sms(to_number="+15551234567", from_number="+15559876543", content="Your booking...")
conv.send_sms_template(to_number="+15551234567", template="booking_confirmation")

# Send email
conv.send_email(to="user@example.com", body="Details...", subject="Booking Confirmation")
```

## Flow Control

```python
conv.goto_flow("payment_flow")        # Enter another flow at its start step
conv.exit_flow()                       # Exit current flow (return to topic routing)
conv.goto_csat_flow()                  # Enter CSAT survey (voice only)
```

## Handoff

```python
conv.call_handoff(
    destination="billing",             # Handoff destination name
    reason="BILLING_INQUIRY",          # Reason code
    utterance="Transferring you now.", # What to say during transfer
)
```

## Important: Don't Combine `conv.exit_flow()` with `flow.goto_step()`

```python
# Wrong — goto_step overrides the exit
conv.exit_flow()
flow.goto_step("Next Step", "reason")  # This wins, exit is ignored

# Right — one or the other
flow.goto_step("Next Step", "reason")
# OR
conv.exit_flow()
```

## Important: `conv.say()` is a Side Effect

`conv.say()` enqueues speech as a side effect. Never return its result — it does not produce a meaningful return value. If your function needs to both speak and return data, call `conv.say()` first, then return separately.

```python
# Wrong
return conv.say("Done!")

# Right
conv.say("Done!")
return "Booking confirmed"
```

See [Function Return Values](function-return-values.md) for full guidance on what functions should return.

## See Also

- [State and Entity Access](conv-state-and-entities.md) — state and entity access
- [Platform Services Reference](conv-services-reference.md) — platform services, logging, metrics
- [Function Return Values](function-return-values.md) — what functions should return
- [Common Anti-Patterns](common-anti-patterns.md) — common mistakes to avoid
