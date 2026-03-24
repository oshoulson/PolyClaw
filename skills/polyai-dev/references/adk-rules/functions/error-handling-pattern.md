---
title: Error handling pattern for functions
category: functions
tags: [functions, error-handling, logging, metrics, handoff, python]
---

# Error Handling Pattern

Every function that calls an API or performs business logic must handle errors. The standard pattern is: try/except + log + metric + handoff.

## The Pattern

```python
@func_description('Look up the customer account')
@func_parameter('account_number', 'The account number to look up')
def lookup_account(conv: Conversation, flow: Flow, account_number: str):
    try:
        response = requests.get(f"{API_URL}/accounts/{account_number}")
        conv.log.info("Account lookup", status=response.status_code)

        if response.status_code != 200:
            conv.log.error("Account lookup failed", status=response.status_code)
            conv.write_metric("ERROR_ACCOUNT_LOOKUP")
            return conv.functions.handoff("ACCOUNT_LOOKUP_FAILED")

        account = response.json()
        conv.state.account_name = account["name"]
        conv.write_metric("ACCOUNT_FOUND")
        flow.goto_step("Account Found")
        return f"Found account for {account['name']}."

    except Exception as e:
        conv.log.error("Account lookup exception", error=str(e))
        conv.write_metric("ERROR_ACCOUNT_LOOKUP")
        return conv.functions.handoff("ACCOUNT_LOOKUP_FAILED")
```

## Wrong

```python
# Never silently swallow errors
try:
    result = api_call()
except:
    pass  # User gets no feedback, no logging, no recovery

# Never skip error handling on API calls
response = requests.get(url)  # Unhandled network errors crash the function
data = response.json()
```

## Right

Every error path must:

1. **Log** — `conv.log.error("description", error=str(e), ...)` with enough context to debug
2. **Metric** — `conv.write_metric("ERROR_*")` so failures are tracked in production
3. **Recover** — either retry, return an error message for the LLM, or handoff to a human

## Validation with Retry

For input validation, use a retry counter instead of immediate handoff:

```python
MAX_RETRIES = 3

@func_description('Validate the provided email address')
@func_parameter('email', 'The email address to validate')
def validate_email(conv: Conversation, flow: Flow, email: str):
    if not conv.state.email_retries:
        conv.state.email_retries = 0

    if not is_valid_email(email):
        conv.state.email_retries += 1
        if conv.state.email_retries >= MAX_RETRIES:
            conv.write_metric("VALIDATION_FAILED_EMAIL")
            return conv.functions.handoff("EMAIL_VALIDATION_FAILED")
        return "That doesn't look like a valid email. Ask the user to try again."

    conv.state.email = email
    conv.write_metric("EMAIL_VALIDATED")
    flow.goto_step("Email Confirmed")
    return "Email validated."
```

## Key Points

- **Never `except: pass`** — always log, write a metric, and recover
- **Wrap every API call** in try/except
- **Log enough context** — error message, relevant state, status codes
- **Use retry counters** for validation — don't handoff on the first failure
- **Handoff is the last resort** — try graceful recovery first

## See Also

- [Error Handling Strategy](../state/error-handling-overview.md) — the three-layer error handling approach
- [Metrics Best Practices](../state/metrics-best-practices.md) — naming conventions for error metrics
- [Platform Services Reference](conv-services-reference.md) — `conv.log` and `conv.write_metric` API
