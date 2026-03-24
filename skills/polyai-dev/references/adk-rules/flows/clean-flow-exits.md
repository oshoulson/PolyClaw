---
title: Clean Flow Exits
category: flows
tags: [exit-flow, best-practices, flow-structure]
---

# Clean Flow Exits

When a flow completes, use an exit condition with a clear prompt. Don't create dedicated "anything else" steps.

## Why This Matters

Creating a separate step just to ask "anything else" adds unnecessary complexity:
- Extra step to maintain
- Extra condition logic
- More cluttered flow diagram

## Wrong

```yaml
# ❌ flows/booking/steps/anything_else.yaml — unnecessary extra step
step_type: default_step
name: Anything Else
prompt: |-
  Ask if there's anything else you can help with.
# Then adding conditions: Yes → back to start, No → exit flow
```

## Right

Include "anything else" in the final step's prompt, then exit directly:

```yaml
# ✅ flows/booking/steps/confirm_booking.yaml — wrap-up in final step
step_type: default_step
name: Confirm Booking
prompt: |-
  The booking has been confirmed.

  Confirm the details with the user:
  - Date: {{vrbl:VARIABLE-DATE}}
  - Time: {{vrbl:VARIABLE-TIME}}
  - Party size: {{vrbl:VARIABLE-PARTY}}

  After confirming, ask if there's anything else you can help with.
conditions:
  - name: Booking Confirmed
    condition_type: exit_flow_condition
    description: User has acknowledged the booking confirmation
    required_entities: []
```

## The Pattern

1. **Final step prompt includes the wrap-up** — "After X, ask if there's anything else"
2. **Exit condition ends the flow** — No separate step needed
3. **General conversation handles follow-up** — Post-exit, the main handler takes over

## When You DO Need a Dedicated Step

Only create a separate step if you need:
- Specific entity collection based on the "anything else" response
- Complex branching logic (different flows based on what they need next)
- Special ASR biasing for the response

In most cases, including "anything else" in the final prompt and using an exit condition is cleaner.

## See Also

- [Default Step Structure](default-step-structure.md) — condition configuration and exit conditions
- [Flow Navigation and Transitions](flow-navigation-and-transitions.md) — exit flow conditions in detail
