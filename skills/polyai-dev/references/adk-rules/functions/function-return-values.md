---
title: Function return values
category: functions
tags: [functions, return-values, conv-say, python, best-practices]
---

# Function Return Values

Functions return a string that gets fed back to the LLM as context. Getting this wrong causes silent bugs.

## Always Return a String

The return value is shown to the LLM as the function result. It must be human-readable text.

```python
# Wrong: returning a dict
return {"status": "success", "account": account_id}

# Right: return a formatted string
return f"Account {account_id} found. Name: {account_name}."
```

## Never Return `conv.say()`

`conv.say()` speaks a hard-coded utterance and returns `None`. If you return it, the LLM gets `None` instead of useful context.

```python
# Wrong: returns None to the LLM
return conv.say("Goodbye and thank you for calling!")

# Right: speak the utterance, then return separately
conv.say("Goodbye and thank you for calling!")
return "Call ended. Goodbye utterance played."

# Right: conv.say() at the end of a flow (return is optional)
conv.say("Great, the agent is ready for you. You'll be connected after the beep...")
return
```

Use `conv.say()` when you need a specific hard-coded utterance (goodbyes, transfer messages) — just don't use it as the return value.

## Handoff Returns

For transferring to a human agent:

```python
return conv.functions.handoff("BILLING_ISSUE")
```

## Format Data Inline

Don't return structured data — format it as readable text:

```python
# Wrong
return {"date": "March 15", "time": "2:00 PM", "party": 4}

# Right
return f"Reservation: March 15 at 2:00 PM for 4 guests."
```

## Key Points

- **Always return a string** — the LLM needs readable text
- **Use `conv.say()` for hard-coded utterances** — goodbyes, transfer messages, confirmations
- **Never return `conv.say()`** — it returns `None`, starving the LLM of context
- **Format data inline** — the return value is a prompt, not an API response

## See Also

- [Common Anti-Patterns](common-anti-patterns.md) — returning conv.say() and other mistakes
- [Output Methods and Flow Control](conv-output-and-control.md) — conv.say() behavior and flow control
