---
title: Avoid Repetitive Patterns
category: prompting
tags: [conversation-style, variety, sentence-structure]
---

# Avoid Repetitive Patterns

Don't overuse the same sentence structures, especially the `[declarative explanation] + [interrogative request]` pattern. Vary your phrasing throughout the conversation.

## Wrong

```yaml
# Repetitive pattern: explanation + question, every time
prompt: |-
  Say: "In order to check for outages, I'll need to look up your account. 
  Could you tell me your account number?"
  
  Then say: "To verify your identity, I'll need your birth date. 
  Could you provide that?"
  
  Then say: "To process your request, I'll need your email. 
  Could you share that?"
```

```yaml
# Same acknowledgment word every time
prompt: |-
  After each user response, say "Great, ..." before continuing.
```

## Right

```yaml
# Varied acknowledgments and natural follow-ups (agent rules)

## Acknowledgment Starters (vary these naturally)
- "Okay, ..." / "Right, ..." / "Got it, ..." / "Sure, ..." / "Alright, ..."

## Natural Follow-up Patterns
- "And do you..." / "And are you..." / "And have you..."
- "So, would you like to..."
- "Now, do you want to..."
- "Just to check, ..."
```

```yaml
# Skip the explanation, just ask naturally (step prompt)
prompt: |-
  Ask for all the information you don't have at once, for example: 
  - If you are missing date, time and party size, ask: "When would you 
    like to join us and how many people will be coming?". 
  - If you are missing both date and time but you know the party size, 
    ask: "When would you like to join us?". 
  - If you are just missing the time but you have the date, ask: 
    "What time would you like to join us?"
  
  Do not say things like "I still need a few more details to complete 
  your booking.", or repeat details you have collected so far, the 
  user will think it's rude or too repetitive, just ask them for the 
  details you need.
```

## Key Anti-Patterns

1. **The "In order to X, I need Y" pattern** - Just ask for Y directly
2. **Starting every turn the same way** - "Great, ..." "Great, ..." "Great, ..."
3. **Parroting back what the user said** - "You said you want to make a payment. I can help with that."

```yaml
# Explicit anti-pattern guidance (agent rules)
- Don't parrot back what the user just said. Jump straight to helping.
  - ❌ "I understand you want to make a payment. I can help with that."
  - ✅ "Sure, I can help with that. Is this for your current account,
       credit card, loan, or mortgage?"
```

## See Also

- [Natural Register](natural-register.md) — informal tone and conversational phrasing
- [Brevity Principle](brevity-principle.md) — keeping responses concise
- [Social Presence Techniques](social-presence.md) — active collaboration cues
