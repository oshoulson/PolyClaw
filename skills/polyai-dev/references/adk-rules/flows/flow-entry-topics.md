---
title: Creating Flow Entry Points with Topics
category: flows
tags: [topics, knowledge-base, entry-points]
---

# Creating Flow Entry Points with Topics

When you create a flow, also create a knowledge base topic to serve as the entry point. Topics let users trigger flows with natural language.

## The Pattern

Create the flow directory structure and a topic YAML:

Flow config at `flows/table_reservation/flow_config.yaml`:

```yaml
name: table_reservation
description: Handle table booking requests
start_step: ask_party_size
```

Step at `flows/table_reservation/steps/ask_party_size.yaml`:

```yaml
step_type: default_step
name: Ask Party Size
prompt: |-
  Ask how many people will be dining.
```

Topic at `topics/table_reservation_entry.yaml`:

```yaml
enabled: true
content: User wants to make a restaurant reservation or book a table for dining.
actions: send the user to this start_table_reservation
example_queries:
  - I want to book a table
  - Can I make a reservation?
  - Table for two please
  - I'd like to reserve a table for dinner
```

## Wrong

```yaml
# ❌ Vague content, few example queries — topics/booking.yaml
enabled: true
content: Booking stuff
actions: go to booking flow
example_queries:
  - book
```

## Right

```yaml
# ✅ topics/auto_insurance_quote_entry.yaml
enabled: true
content: >-
  User is interested in getting an auto insurance quote. They may be looking
  to compare rates, switch providers, or get coverage for the first time.
actions: send the user to this start_lead_qualification
example_queries:
  - I need auto insurance
  - Can I get a car insurance quote?
  - I want to compare insurance rates
  - Looking for vehicle coverage
  - How much is car insurance?
  - I need to insure my car
```

## Example Queries Best Practices

- **Variety**: Include different phrasings of the same intent
- **Natural language**: Use how real users would speak
- **5-10 queries** (max 20): Enough to train, not so many it's overwhelming
- **No duplicates**: Each query should be distinct

## Key Points

- **Flows triggered from general conversation need an entry topic** — without one, users can't discover the flow naturally. Flows entered via `conv.goto_flow()` don't require a topic.
- **`actions` references the flow** — use `start_{flow_name}` pattern
- **Example queries train the RAG** — more variety = better matching

## See Also

- [Topic Structure and Content](../prompting/topic-structure.md) — content vs actions field guidance
- [Template Reference Syntax](../deployment/template-reference-syntax.md) — all `{{...}}` template types
