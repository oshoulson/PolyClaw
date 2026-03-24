---
title: Using Entities in Flow Steps
category: entities
tags: [entities, flows, conditions, extraction]
---

# Using Entities in Flow Steps

Entities connect user speech to flow logic. Configure them in step definitions to gate transitions and collect structured data.

## Entity Extraction in Steps

Use `extracted_entities` in step YAML to tell the platform which entities to listen for:

```yaml
# flows/booking/steps/collect_phone.yaml
step_type: default_step
name: Collect Phone
prompt: |-
  Ask the user for their phone number.
extracted_entities:
  - phone_number
```

## Entity-Gated Conditions

Use `required_entities` on conditions to ensure data is collected before transitioning:

```yaml
# In the step YAML conditions list
conditions:
  - name: Phone Collected
    condition_type: step_condition
    description: User provided their phone number
    required_entities:
      - phone_number
    child_step: confirm
```

The agent stays on the step until the required entity is filled.

## Referencing Entities in Prompts

Use `{{entity:name}}` to show the extracted value in a prompt:

```
The user provided phone number: {{entity:phone_number}}
Confirm this is correct before proceeding.
```

## Accessing Entities in Functions

```python
# Check and use entity value
if conv.entities.phone_number:
    phone = conv.entities.phone_number.value  # Always a string
    party_size = int(conv.entities.party_size.value)  # Cast if needed

# Reset entity (force re-collection)
conv.entities.postal_code.value = None
```

## Key Points

- **`extracted_entities`** in step YAML tells the platform what to listen for in this step
- **`required_entities`** on conditions gates transitions until entities are filled
- **Entity values are always strings** — cast in Python when needed
- **Reset entities** by setting `.value = None` to force re-collection

## See Also

- [Entity Types Reference](entity-types-reference.md) — available entity types and `config/entities.yaml` examples
- [Default Step Structure](../flows/default-step-structure.md) — step configuration with entity references
- [Template Reference Syntax](../deployment/template-reference-syntax.md) — `{{entity:name}}` syntax
