---
title: Entity Types and Configuration
category: entities
tags: [entities, validation, types]
---

# Entity Types and Configuration

Choose the appropriate entity type for validation and ASR biasing. Entities represent structured information the agent collects.

Define entities in `config/entities.yaml` with the appropriate `entity_type` for validation and ASR biasing. Entities represent structured information the agent collects.

## Available Entity Types

### Numeric
Numbers with optional range validation:

```yaml
# config/entities.yaml
entities:
  - name: loan_amount
    description: The amount the customer wishes to borrow, in GBP
    entity_type: numeric
    config:
      has_decimal: true
      has_range: true
      min: 1000
      max: 50000
```

### Enum
Predefined options for controlled vocabulary:

```yaml
# config/entities.yaml
entities:
  - name: employment_status
    description: "Customer's current employment status"
    entity_type: enum
    config:
      options:
        - employed full-time
        - employed part-time
        - self-employed
        - retired
        - unemployed
        - student
```

### Date
Calendar dates with optional relative date support:

```yaml
# config/entities.yaml
entities:
  - name: date_of_birth
    description: "Customer's date of birth. Format: DD-MM-YYYY"
    entity_type: date
    config:
      relative_date: false
```

### Time
Time of day with optional restrictions:

```yaml
# config/entities.yaml
entities:
  - name: pickup_time
    description: Preferred pickup time
    entity_type: time
    config:
      start_time: "09:00"
      end_time: "17:00"
```

### Free Text

Unstructured text, no validation. Use `entity_type: free_text` with an empty `config: {}`.

## Best Practices

| Practice | Example |
|----------|---------|
| Descriptive names | `loan_amount` not `amount` |
| Clear descriptions | LLM uses these to understand what to collect |
| Format guidance | Include examples: "Format: DD-MM-YYYY" |
| Appropriate validation | Don't make it so strict legitimate inputs fail |

## Key Points

- **Choose the right type** — it determines validation rules and ASR biasing
- **Entity entries in `config/entities.yaml` define entities** — `entity_type` and `config` control validation
- **Entity values are always strings** — `.value` returns a string even for numeric types

## See Also

- [Using Entities in Flow Steps](entity-usage-in-steps.md) — `extracted_entities`, `required_entities`, and entity-gated conditions
- [Template Reference Syntax](../deployment/template-reference-syntax.md) — `{{entity:name}}` syntax in prompts
