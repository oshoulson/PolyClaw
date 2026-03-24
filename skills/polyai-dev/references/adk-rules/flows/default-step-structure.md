---
title: Default step structure and configuration
category: flows
tags: [flows, default-step, conditions, entities, low-code]
---

# Default Step Structure

Default steps are LLM-driven, no-code steps using prompts, entity extraction, and condition-based branching.

## Basic Structure

A default step has a name, prompt, entity references, and conditions that define navigation.

Create a step YAML file at `flows/{flow_name}/steps/{step_name}.yaml`:

```yaml
step_type: default_step
name: Collect Email
prompt: |-
  Ask the user for their email address so you can send them a confirmation.
extracted_entities:
  - email
conditions:
  - name: Email Collected
    condition_type: step_condition
    description: User provided a valid email address
    required_entities:
      - email
    child_step: confirm_details
```

## Key Fields

- **`name`**: Human-readable step name for condition labels and flow diagrams.
- **`prompt`**: Instructions for the LLM. Use `{{entity:name}}`, `{{vrbl:VARIABLE-ID}}`, `{{attr:name}}` for dynamic values.
- **`extracted_entities`**: List of entity names the LLM should collect.
- **`conditions`**: List of objects with `name`, `description`, `child_step`, and `required_entities`.

## Condition Types

### Navigate to Another Step

Use `step_condition`:

```yaml
conditions:
  - name: Ready to Confirm
    condition_type: step_condition
    description: User provided all required information
    required_entities:
      - date
      - time
    child_step: confirm
```

### Exit the Flow

Use `exit_flow_condition`:

```yaml
conditions:
  - name: User Cancelled
    condition_type: exit_flow_condition
    description: User no longer wants to proceed
    required_entities: []
```

### Transition to a Function Step

Use `step_condition` pointing to a function step:

```yaml
conditions:
  - name: Process Booking
    condition_type: step_condition
    description: User confirmed the booking details
    required_entities:
      - date
      - time
      - guests
    child_step: process_booking
```

## Prompt Writing

Use markdown headers for structure, include format guidance, and reference entities. For detailed prompt guidelines, see [Step Prompt Structure](../prompting/step-prompt-structure.md).

Always include an exit condition on collection steps so users can abandon mid-flow. See [Clean Flow Exits](clean-flow-exits.md) for patterns.

## See Also

- [Step Types](step-types.md) — when to choose default vs advanced vs function steps
- [Advanced Step Structure](advanced-step-structure.md) — transition functions for complex routing
- [Clean Flow Exits](clean-flow-exits.md) — exit condition patterns for collection steps
- [Entity Types Reference](../entities/entity-types-reference.md) — available entity types
- [Flow Navigation and Transitions](flow-navigation-and-transitions.md) — condition syntax and navigation patterns
