---
title: "Flow Navigation and Transitions"
category: flows
tags: [navigation, transitions, conditions, flow-structure, entities]
---

# Flow Navigation and Transitions

Flows define conversation paths through connected steps. Structure navigation using conditions, entity requirements, and descriptive labels.

## How Navigation Works

1. User reaches a step
2. Agent follows the step's prompt
3. User responds (or entities are collected)
4. Condition is matched based on entity requirements and description
5. Agent moves to the next step defined by that condition

## Wrong: Condition Definition

```yaml
# ❌ Vague name, no description, no entity requirements
conditions:
  - name: Continue
    condition_type: step_condition
    child_step: step_002
```

## Right: Condition with Entities

```yaml
# ✅ Descriptive name, clear description, entity requirements
conditions:
  - name: Name Collected
    condition_type: step_condition
    description: User has provided their first and last name
    required_entities:
      - first_name
      - last_name
    child_step: collect_insurance
```

## Entity-Driven Transitions

Use entity requirements to gate transitions. The agent stays on the step until all listed entities are filled:

```yaml
- name: Insurance Collected
  condition_type: step_condition
  description: User provided current insurance carrier and duration
  required_entities:
    - insurance_carrier
    - insured_timeframe
  child_step: collect_postal
```

## Exit Flow Conditions

Use `exit_flow_condition` type when a flow completes:

```yaml
conditions:
  - name: Booking Complete
    condition_type: exit_flow_condition
    description: User has confirmed all booking details
    required_entities: []
```

## Complete Flow Example

Flow config at `flows/lead_qualification/flow_config.yaml`:

```yaml
name: lead_qualification
description: Qualify users for auto insurance quotes
start_step: check_interest
```

Step at `flows/lead_qualification/steps/check_interest.yaml`:

```yaml
step_type: default_step
name: Check Interest
prompt: |-
  Confirm the user is interested in auto insurance.
conditions:
  - name: User Interested
    condition_type: step_condition
    description: User confirmed interest
    required_entities: []
    child_step: collect_name
  - name: User Not Interested
    condition_type: step_condition
    description: User declined - not interested
    required_entities: []
    child_step: hangup
```

## Key Points

- **Every step needs conditions** — without them, the flow is a dead end
- **Condition labels/names** appear in the flow diagram — make them descriptive, not vague
- **Descriptions** guide the LLM — be specific about when each path applies
- **Entity requirements** gate transitions — agent stays on step until entities are filled

- **`child_step`** defines navigation — must reference an existing step filename (without extension)
- **`condition_type`** determines behavior: `step_condition` or `exit_flow_condition`

## See Also

- [Default Step Structure](default-step-structure.md) — condition configuration for default steps
- [Step Types](step-types.md) — when to use conditions vs transition functions vs function steps
