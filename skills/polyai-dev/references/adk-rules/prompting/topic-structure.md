---
title: Topic Structure and Content
category: prompting
tags: [topics, knowledge-base, content, actions]
---

# Topic Structure and Content

Structure topic `content` and `actions` fields appropriately. Content provides factual information for RAG; actions define agent behavior.

When defining a topic YAML file at `topics/{name}.yaml`, structure the `content` and `actions` fields appropriately. Content provides factual information for RAG; actions define agent behavior.

## Topic Fields

| Field | Purpose |
|-------|---------|
| `name` | Internal identifier (snake_case) — also the filename |
| `content` | Factual information for RAG retrieval |
| `actions` | Behavioral instructions for the agent |
| `example_queries` | Training phrases (5-10 recommended, max 20) |
| `enabled` | Enable/disable without deleting |

## Content Field

Put **factual information** here. This is used for RAG retrieval:

```yaml
# topics/payment_options.yaml
enabled: true
content: |-
  We offer quick and easy payment options online or by phone.
  To pay by phone there will be a $2.50 transaction fee.
  Online payments are free. Payment can be made with credit card,
  debit card, or bank transfer.
actions: |-
  Explain the available payment options.
  If user wants to pay by phone, call {{fn:start_phone_payment}}.
  If user wants to pay online, provide the website URL.
example_queries:
  - how can I pay my bill?
  - payment options
  - can I pay by phone?
  - I want to make a payment
```

## Actions Field

Put **behavioral instructions** here. This is where function references go:

```yaml
# topics/check_balance.yaml
enabled: true
content: |-
  Customers can check their current account balance and payment history at any time.
actions: |-
  To check balance, call {{fn:lookup_balance}}. After retrieving the balance,
  inform the user of their current amount due and payment due date.
  If they have a past-due balance, mention it clearly.
```

## Wrong: Mixing Content and Actions

```yaml
# ❌ Instructions in content field
content: "If user wants to pay, call the payment function."
actions: ""
```

## Right: Separated Content and Actions

```yaml
# ✅ Facts in content, behavior in actions
content: |-
  Payments can be made online, by phone, or by mail. Online payments process within 24 hours.
actions: |-
  Explain payment options based on user preference. For phone payment,
  call {{fn:phone_payment}}. For online, provide URL.
```

## See Also

- [Creating Flow Entry Points with Topics](../flows/flow-entry-topics.md) — creating topics as flow entry points
- [Template Reference Syntax](../deployment/template-reference-syntax.md) — all `{{...}}` template types
