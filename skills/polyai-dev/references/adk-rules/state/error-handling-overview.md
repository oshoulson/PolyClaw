---
title: Error handling strategy for flows
category: state
tags: [error-handling, reliability, handoff, best-practices]
---

# Error Handling Strategy

Every flow needs an error handling strategy. Without one, API failures crash silently and users get stuck.

## Error Scenarios to Cover

| Scenario | Detection | Response |
|----------|-----------|----------|
| API failure | try/except in function | Log + metric + handoff |
| Invalid input (first attempt) | Validation in function | Helpful error message, ask again |
| Invalid input (max retries) | Retry counter in state | Metric + handoff |
| Unexpected state | Missing entity/variable check | Log + graceful fallback |
| User wants to stop | Exit flow condition on step | Clean exit, return to general conversation |

## The Three Layers

### 1. Function-Level: try/except + log + metric + handoff

Every function that calls an API or does business logic must follow the standard pattern. See [Error Handling Pattern](../functions/error-handling-pattern.md) for code examples and the retry pattern.

### 2. Step-Level: Exit Conditions

Every collection step should have an `exit_flow_condition` so users can gracefully leave. Add both a progression condition and an exit condition in the step YAML:

```yaml
# In the step YAML conditions list
conditions:
  - name: Info Collected
    condition_type: step_condition
    description: User provided the required information
    required_entities:
      - phone_number
    child_step: next_step
  - name: User Wants to Stop
    condition_type: exit_flow_condition
    description: User wants to stop or asks for a human
```

### 3. Flow-Level: Handoff as Last Resort

Common handoff reasons:
- `API_ERROR` — external service unavailable
- `VALIDATION_FAILED` — max retries exceeded
- `USER_REQUEST` — user explicitly asks for a human
- `UNEXPECTED_STATE` — flow reached an impossible state

## Key Points

- **Every API call needs try/except** — unhandled exceptions crash the function
- **Every collection step needs an exit condition** — users must be able to leave
- **Never silently swallow errors** — always log + metric + recover or handoff
- **Handoff is the last resort** — try helpful error messages and retries first

## See Also

- [Error Handling Pattern](../functions/error-handling-pattern.md) — the standard try/except + log + metric + handoff code pattern
- [Metrics Best Practices](metrics-best-practices.md) — naming conventions for error metrics
- [Clean Flow Exits](../flows/clean-flow-exits.md) — exit condition patterns
