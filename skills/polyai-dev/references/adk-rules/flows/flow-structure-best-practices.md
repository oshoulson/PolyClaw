---
title: Flow Structure Best Practices
category: flows
tags: [flows, structure, organization, naming]
---

# Flow Structure Best Practices

Well-structured flows are easier to understand, maintain, and debug. Follow these conventions for clear, professional flow design.

## Naming Conventions

Use clear, descriptive names:

| Component | Convention | Example |
|-----------|------------|---------|
| Flow name | snake_case, describes purpose | `table_reservation`, `lead_qualification` |
| Step name | Title Case, action-oriented | `Collect Name`, `Check Interest`, `Confirm Details` |
| Condition label | Describes outcome | `User Interested`, `Details Collected` |

## Wrong

```yaml
# ❌ flows/flow1/flow_config.yaml — vague name, empty description
name: flow1
description: ""
start_step: step1
```

## Right

```yaml
# ✅ flows/lead_qualification/flow_config.yaml
name: lead_qualification
description: Qualify users for auto insurance quotes
start_step: check_interest
```

Steps at `flows/lead_qualification/steps/`:

```yaml
# check_interest.yaml
step_type: default_step
name: Check Interest
prompt: |-
  Confirm the user is interested in auto insurance.
```

```yaml
# collect_name.yaml
step_type: default_step
name: Collect Name
prompt: |-
  Collect the user's first and last name.
```

## Flow Configuration

Every flow needs:

| Field | Purpose |
|-------|---------|
| `name` | Internal identifier (snake_case) |
| `description` | Human-readable purpose (cannot be empty) |
| `start_step` | First step when flow begins (step filename without extension) |

## Step Organization

Structure steps in a logical sequence:

```
1. Entry step (greeting/context)
2. Collection steps (gather required info)
3. Processing steps (validate/lookup)
4. Confirmation steps (verify with user)
5. Completion (action + exit)
```

## Key Points

- **Flow names** describe the purpose (`lead_qualification`, not `flow1`)
- **Step names** describe the action (`Collect Insurance`, not `Step 3`)
- **Descriptions** are required and should be meaningful
- **Start step** must be an actual step in the flow
- **Logical ordering** makes flows easier to understand

## See Also

- [Flow Entry Topics](flow-entry-topics.md) — creating topics to trigger flows
- [Step Types](step-types.md) — choosing the right step type for each task
