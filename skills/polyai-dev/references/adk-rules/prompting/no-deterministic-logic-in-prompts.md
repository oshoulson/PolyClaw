---
title: Let Conditions Handle Routing
category: prompting
tags: [flows, routing, conditions, best-practices]
---

# Let Conditions Handle Routing

Don't put deterministic logic in step prompts. Use conditions and entity requirements to handle routing. The prompt should focus on conversation, not if/else logic.

## Why This Matters

When you put routing logic in prompts:
- **Unreliable** - LLMs can misinterpret conditions
- **Harder to visualize** - Logic hidden in text, not flow diagram
- **Expensive** - Wasting tokens on simple comparisons

## Wrong

```yaml
# ❌ Deterministic logic in prompt
prompt: |-
  If the user has 0 appointments, go to "Offer Make Appointment".
  If the user has 1 appointment, go to "Recite Details".
  If the user has multiple appointments, ask which one.
```

## Right

Create a step with a conversational prompt, then add conditions for branching:

```yaml
# flows/appointments/steps/check_appointments.yaml
step_type: default_step
name: Check Appointments
prompt: |-
  Check how many appointments the user has scheduled.

  Present the information naturally based on what you find.
conditions:
  - name: No Appointments
    condition_type: step_condition
    description: User has no scheduled appointments
    child_step: offer_make_appointment
  - name: Single Appointment
    condition_type: step_condition
    description: User has exactly one appointment
    child_step: recite_details
  - name: Multiple Appointments
    condition_type: step_condition
    description: User has more than one appointment
    child_step: ask_which
```

## Prompt vs Condition Responsibilities

| Prompt Should | Conditions Should |
|---------------|-------------------|
| Guide conversation | Route to next step |
| Explain what to ask | Define path criteria |
| Handle nuance | Handle branching |
| Interpret intent | Enforce entity requirements |

## When Prompts Can Include Logic

Prompts CAN include conversational guidance — just not routing decisions:

```yaml
# ✅ OK - Conversational guidance, not routing logic
prompt: |-
  If the user seems confused, offer to explain the process.
  If they ask about pricing, mention we'll discuss that later.
  Focus on collecting their insurance information first.
```

## For Truly Deterministic Routing: Use Function Steps

Conditions are better than prompt logic, but condition descriptions are still LLM-interpreted. For data-driven routing based on counts, numeric comparisons, or API results, use a **function step** with Python logic:

```python
def route_by_appointment_count(conv: Conversation, flow: Flow):
    count = conv.state.appointment_count or 0
    if count == 0:
        flow.goto_step("Offer Make Appointment", "no appointments")
    elif count == 1:
        flow.goto_step("Recite Details", "single appointment")
    else:
        flow.goto_step("Ask Which Appointment", "multiple appointments")
    return f"Found {count} appointments."
```

## See Also

- [Step Prompt Structure](step-prompt-structure.md) — how to structure step prompts
- [Step Types](../flows/step-types.md) — when to use function steps for deterministic routing
- [Default Step Structure](../flows/default-step-structure.md) — condition configuration
