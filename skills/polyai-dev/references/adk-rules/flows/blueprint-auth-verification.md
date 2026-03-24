---
title: "Flow blueprint: authentication and verification"
category: flows
tags: [flows, blueprints, patterns, authentication, verification, step-types]
---

# Flow Blueprint: Authentication / Verification

Verify user identity before allowing account operations.

## When to Use

- Account lookup requiring identity verification
- Password reset or account unlock
- Secure operations (payments, cancellations)
- Multi-factor authentication

## Structure

```
[Collect Identifier] -> [Validate via API] -> [Collect Verification]
       ^  (retry)             | (not found)          | (verified)
       |                      v                      v
       +----------------  [Handoff]          [Proceed to Task]
```

## Step Type Guidance

| Step | Recommended Type | Why |
|------|-----------------|-----|
| Collect ID / account number | advanced_step | ASR + DTMF for numeric input, multi-turn retry |
| Validate against API | function (called from advanced step) | Deterministic API call + routing |
| Confirm identity | default_step | Simple yes/no confirmation |
| Collect MFA code | advanced_step | Numeric DTMF for 6-digit codes |

## Key Patterns

### Advanced steps for identifiers

Collect, validate, and retry all within one advanced step. The transition function handles validation and either retries or moves forward:

```python
@func_description('Validate the account number')
@func_parameter('account_number', 'The account number provided')
def validate_account(conv: Conversation, flow: Flow, account_number: str):
    if not conv.state.account_retries:
        conv.state.account_retries = 0

    try:
        account = lookup_account(account_number)
    except Exception as e:
        conv.log.error("Account lookup failed", error=str(e))
        conv.write_metric("ERROR_ACCOUNT_LOOKUP")
        return conv.functions.handoff("ACCOUNT_LOOKUP_ERROR")

    if not account:
        conv.state.account_retries += 1
        if conv.state.account_retries >= 3:
            conv.write_metric("ACCOUNT_NOT_FOUND_MAX_RETRIES")
            return conv.functions.handoff("ACCOUNT_NOT_FOUND")
        return "No account found. Ask them to try again."

    conv.state.account_id = account["id"]
    conv.state.account_name = account["name"]
    conv.write_metric("ACCOUNT_FOUND")
    flow.goto_step("Verify Identity")
    return f"Found account for {account['name']}."
```

### Max 3 retry attempts

After 3 failed attempts, handoff to a human. Don't leave users in an infinite retry loop.

### Validate incrementally

Check the identifier first (account number, phone), then verify the person (name, date of birth) against the API result. Don't ask for everything upfront.

### Always have a handoff escape

Users who can't authenticate must be able to reach a human. Include exit conditions and handoff paths at every stage.

## See Also

- [Step Types](step-types.md) — when to use default, advanced, or function steps
- [Error Handling Pattern](../functions/error-handling-pattern.md) — try/except + log + metric + handoff
- [ASR and DTMF Configuration](asr-and-dtmf-config.md) — ASR biasing for numeric input
