---
title: "Flow blueprint: linear data collection"
category: flows
tags: [flows, blueprints, patterns, linear-collection, step-types]
---

# Flow Blueprint: Linear Data Collection

Collect a series of values from the user, confirm, then submit.

## When to Use

- Lead qualification (name, contact, preferences)
- Booking details (date, time, party size, name, phone)
- Registration or onboarding forms
- Any sequential data gathering

## Structure

```
[Collect Field 1] -> [Collect Field 2] -> ... -> [Confirm Details] -> [Submit via API]
                                                        |
                                                   (corrections)
                                                        |
                                                  [Collect Field N]
```

## Step Type Guidance

| Step | Recommended Type | Why |
|------|-----------------|-----|
| Collect text (name, address) | default_step | LLM handles variations naturally |
| Collect choice (yes/no, category) | default_step | Entity extraction works well for enums |
| Collect number (phone, ID) | advanced_step | ASR biasing + DTMF + multi-turn validation |
| Confirm all details | default_step | Simple yes/no routing with entity echo |
| Submit to API | function_step | Deterministic API call, no LLM needed |

## Key Patterns

### Group related fields together

Collect first + last name in one step, date + time in another. Don't create a separate step for every single field.

### Exit conditions on every collection step

Users must be able to abandon at any point. Add `exit_flow_condition` to each step.

### Always confirm before submitting

Read back all collected data before the API call. Use entity references to echo values:

```yaml
prompt: |-
  Confirm the booking details with the user:
  - Date: {{vrbl:VARIABLE-DATE-ID}}
  - Time: {{vrbl:VARIABLE-TIME-ID}}
  - Party size: {{vrbl:VARIABLE-PARTY-ID}}

  If anything is wrong, ask which detail to correct.
```

### Handle API failures in function steps

The submit step should use the error handling pattern: try/except + log + metric + handoff.

### Write metrics at milestones

Track: flow started, details collected, submission attempted, submission succeeded/failed.

## See Also

- [Step Types](step-types.md) — when to use default, advanced, or function steps
- [Error Handling Pattern](../functions/error-handling-pattern.md) — try/except + log + metric + handoff
- [Metrics Best Practices](../state/metrics-best-practices.md) — naming conventions for milestone metrics
