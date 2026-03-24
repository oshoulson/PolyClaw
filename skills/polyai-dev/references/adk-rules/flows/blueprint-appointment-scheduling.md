---
title: "Flow blueprint: appointment scheduling"
category: flows
tags: [flows, blueprints, patterns, appointment, scheduling, step-types]
---

# Flow Blueprint: Appointment Scheduling

Query available slots, progressively narrow by user preference, and confirm.

## When to Use

- Medical appointment scheduling
- Restaurant reservation (date/time selection)
- Service appointments (repair, consultation)
- Any slot-based booking with availability checks

## Structure

```
[Collect Preferences] -> [Query Availability API] -> [Present Options]
                                                          |
                                          +---------------+---------------+
                                          |               |               |
                                     [Slots Found]  [None at Time]  [Fully Booked]
                                          |               |               |
                                     [Select Slot]  [Offer Alts]    [Try Alt Day]
                                          |               |
                                     [Confirm Slot] <-----+
                                          |
                                     [Collect Details] -> [Book via API] -> EXIT
```

## Step Type Guidance

| Step | Recommended Type | Why |
|------|-----------------|-----|
| Collect date/time preferences | Advanced | ASR biasing for dates/times, multi-value collection |
| Query availability API | Function (called from advanced step) | Deterministic API call |
| Present available slots | Advanced | Complex conditional prompting based on result count |
| Select specific slot | Advanced | User may reference by ordinal, time, or description |
| Confirm appointment | Advanced or Default | Confirmation with details echo |
| Collect customer details | Advanced | ASR biasing for names, DTMF for phone |
| Book via API | Function step | Deterministic API call + error handling |

## Key Patterns

### Progressive narrowing

Don't ask for all preferences upfront. Start broad, then narrow:

1. Ask for preferred **date** (or accept "next available")
2. Show available **times** for that date
3. If multiple options (table types, locations, providers), present those
4. Confirm the specific slot

### Present options naturally

Use temporal references instead of raw dates. Let the LLM present options conversationally:

```python
# In the function that prepares availability data for the prompt:
conv.state.llm_facing_slots = format_slots_for_llm(available_slots)
# e.g., "Tomorrow at 2pm, Thursday at 10am, or next Monday at 3pm"
```

```yaml
prompt: |-
  Available appointments:
  {{vrbl:VARIABLE-FORMATTED-SLOTS}}

  Present the options naturally. If the user asked for a specific time
  that isn't available, acknowledge that and offer the closest alternatives.

  Once the user selects a slot, call {{ft:slot_selected}} with the date and time.
```

### Handle "not available" gracefully

When the requested time isn't available:

1. Acknowledge the preference: "I don't have anything at 2pm on Tuesday."
2. Offer 2-3 closest alternatives (sorted by proximity to requested time)
3. If all declined, offer a different day
4. If still no match, offer the first available slot regardless of preference

### Collect related details together

After slot selection, collect customer details (name, phone) in as few steps as possible. Group related fields — don't create a separate step for each.

### Separate availability check from booking

The availability query and the actual booking should be **separate API calls** in **separate function steps**. This allows the user to change their mind between seeing options and confirming.

## Common Variations

| Variation | Handling |
|-----------|----------|
| Multiple locations | Add a "Select Location" step before querying availability |
| Existing appointment modification | Combine with Lookup & Manage blueprint — find existing, then reschedule |
| Waitlist / callback | If no slots available, offer to add to waitlist instead of dead-ending |
| Feature-gated experiences | Present optional add-ons (dining experiences, premium services) after slot selection |

## See Also

- [Step Types](step-types.md) — when to use default, advanced, or function steps
- [Error Handling Pattern](../functions/error-handling-pattern.md) — try/except + log + metric + handoff
- [ASR and DTMF Configuration](asr-and-dtmf-config.md) — ASR biasing for date/time collection
