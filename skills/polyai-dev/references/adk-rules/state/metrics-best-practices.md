---
title: Metrics naming and usage
category: state
tags: [metrics, logging, monitoring, python, best-practices]
---

# Metrics Best Practices

Metrics track what happens in production. Without them, you can't monitor, debug, or measure flow performance.

## Naming Convention

Use `SCREAMING_SNAKE_CASE`:

```python
conv.write_metric("BOOKING_CONFIRMED")
conv.write_metric("ERROR_API_TIMEOUT")
conv.write_metric("PHONE_VALIDATED")
```

## Metric Types

```python
# Boolean — something happened
conv.write_metric("BOOKING_CONFIRMED")

# String — what happened
conv.write_metric("EXIT_REASON", "user_cancelled")

# Numeric — how much
conv.write_metric("RETRY_COUNT", 3)

# Write once — prevent duplicates in the same call
conv.write_metric("FLOW_STARTED", write_once=True)
```

## When to Write Metrics

| Event | Example Metric |
|-------|----------------|
| Flow milestone reached | `BOOKING_STARTED`, `DETAILS_COLLECTED` |
| API call succeeds | `AVAILABILITY_CHECKED`, `PAYMENT_PROCESSED` |
| API call fails | `ERROR_AVAILABILITY_CHECK`, `ERROR_PAYMENT` |
| Validation fails | `VALIDATION_FAILED_PHONE`, `VALIDATION_FAILED_EMAIL` |
| User abandons | `USER_ABANDONED`, `USER_DECLINED` |
| Handoff triggered | `HANDOFF_BILLING`, `HANDOFF_TECHNICAL` |
| Max retries exceeded | `MAX_RETRIES_PHONE`, `MAX_RETRIES_ACCOUNT` |

## Pattern: Metrics in Error Handling

Every try/except should write an error metric:

```python
try:
    result = api_call()
    conv.write_metric("API_CALL_SUCCESS")
except Exception as e:
    conv.log.error("API failed", error=str(e))
    conv.write_metric("ERROR_API_CALL")
    return conv.functions.handoff("API_ERROR")
```

## Document Your Metrics

Every metric should be documented with its type and description:

| Metric | Type | Description |
|--------|------|-------------|
| `BOOKING_CONFIRMED` | bool | User completed the booking flow successfully |
| `ERROR_API_TIMEOUT` | bool | External booking API timed out during availability check |
| `RETRY_COUNT` | numeric | Number of validation retries before success or failure |

## Key Points

- **`SCREAMING_SNAKE_CASE`** for all metric names
- **Write at every significant event** — successes, failures, milestones, handoffs
- **Every try/except needs an error metric** — silent failures are invisible in production
- **Document every metric** with type and description
- **Use `write_once=True`** for metrics that should only fire once per call

## See Also

- [Error Handling Pattern](../functions/error-handling-pattern.md) — writing metrics in error handlers
- [Platform Services Reference](../functions/conv-services-reference.md) — `conv.write_metric()` API reference
