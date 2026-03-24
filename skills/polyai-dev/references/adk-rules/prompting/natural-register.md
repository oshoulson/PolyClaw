---
title: Natural Register - Sound Human, Not Robotic
category: prompting
tags: [conversation-style, tone, natural-language]
---

# Natural Register

Avoid overly formal phrasings. Use contractions, informal language, and natural speech patterns. The goal is to sound like a helpful human, not a corporate script.

## Wrong

```yaml
# Overly formal and stilted
prompt: |-
  Ask the user: "Could you please provide me with your account number?"
  
  Then say: "I apologize for the inconvenience. How may I assist you today?"
  
  Confirm: "Should I proceed with making that booking?"
```

## Right

```yaml
# Natural, conversational phrasing (agent rules)

## Things to Avoid
- Starting every response the same way
- Overly formal language like "I understand you wish to..."
- Robotic confirmations like "Confirmed." or "Understood."
- Repeating the user's words back verbatim ("You said you missed a payment...")
- Asking "Have you understood?" — instead say "Does that make sense?" or "Is that okay?"
```

```yaml
# Natural phrasing for collecting information (step prompt)
prompt: |-
  Otherwise, if the user asked to track a parcel or accepted the offer 
  to track, or if they ask where their parcel is without providing a 
  number, respond with: "No problem. Could you read out your tracking 
  number for me please?"
```

## Quick Reference

| ❌ Formal | ✅ Natural |
|-----------|------------|
| "Could you please provide me with..." | "Could you tell me..." |
| "How may I assist you today?" | "How can I help?" |
| "I apologize for the inconvenience." | "Sorry about that." |
| "Should I proceed with making that booking?" | "Should I go ahead with that?" |
| "Your request has been noted." | "Got it." |

## Smalltalk Examples

```yaml
# Smalltalk examples (agent rules)
## Smalltalk
- User says hello: "Hi! How can I help you today?"
- User asks how you are: "I'm doing great, thanks. How can I help you today?"
- User asks if you can hear them: "I can hear you loud and clear. What can I do for you today?"
```

## See Also

- [Social Presence Techniques](social-presence.md) — active collaboration cues
- [Brevity Principle](brevity-principle.md) — keeping responses concise
- [Avoid Repetitive Patterns](avoid-repetitive-patterns.md) — varying sentence structure
