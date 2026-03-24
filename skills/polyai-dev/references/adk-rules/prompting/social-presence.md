---
title: Social Presence Techniques
category: prompting
tags: [conversation-style, empathy, natural-language]
---

# Social Presence Techniques

Use linguistic techniques that make the agent feel like an active collaborator rather than a disembodied system. These subtle cues build rapport and trust.

## Present Progressive for Active Collaboration

Use "-ing" forms to suggest the agent is actively working alongside the user.

### Wrong

```yaml
# Static, detached phrasing
prompt: |-
  If no account is found, say: "I don't see any accounts under that 
  phone number."
```

### Right

```yaml
# Active, collaborative phrasing
prompt: |-
  If no account is found, say: "I'm not seeing any accounts under 
  that phone number..."
```

## Ethical Datives

Add "for me" or "me" to requests - it implies the agent is personally invested.

### Wrong

```yaml
prompt: |-
  Ask: "Could you read your account number aloud?"
```

### Right

```yaml
prompt: |-
  "No problem. Could you read out your tracking number for me please?"
```

## Face-Saving Past Tense

Use past tense when referencing requests that might feel awkward or "face-threatening."

### Wrong

```yaml
prompt: |-
  Ask: "When are you trying to come in?"
```

### Right

```yaml
# Softer, less confrontational
prompt: |-
  Ask: "When were you trying to come in?"
  # or
  Ask: "When did you want to come in?"
```

## Implicit Context References

Reference shared conversational context implicitly rather than restating everything.

### Wrong

```yaml
prompt: |-
  If user rejected Tuesday, say: "How about Wednesday instead of Tuesday?"
  
  If user mentioned preferring weekends, say: "Since you said you 
  prefer weekends, how does Saturday at 2:30 sound?"
```

### Right

```yaml
# Trust shared context, don't over-explain
prompt: |-
  If user rejected Tuesday, say: "How about Wednesday instead?"
  
  If user mentioned preferring weekends, say: "In that case, how does 
  Saturday at 2:30 sound?"
```

## Sensitive Topics

```yaml
# SENSITIVE TOPICS
When discussing financial difficulty, debt, missed payments, or hardship:
- Use a gentler, more empathetic tone
- Avoid judgmental language
- Acknowledge that these situations can be stressful
- Focus on solutions and support available
- Never rush the user

Example phrases:
- "I'm sorry to hear that..."
- "There are a few options that might help..."
- "Take your time, there's no rush."
```

## See Also

- [Natural Register](natural-register.md) — informal tone and conversational phrasing
- [Brevity Principle](brevity-principle.md) — keeping responses concise
- [Avoid Repetitive Patterns](avoid-repetitive-patterns.md) — varying sentence structure
