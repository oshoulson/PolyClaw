---
title: TTS-Friendly Prompting
category: prompting
tags: [tts, speech, formatting, lists, voice]
---

# TTS-Friendly Prompting

When the agent speaks data (lists, numbers, dates), guide it to format for natural speech. The agent generates the actual words, but your prompt shapes how.

## Why This Matters

Text-to-speech engines read what the agent says. Bullet points, raw numbers, and data formats sound awkward when spoken aloud.

## Wrong

```yaml
# ❌ Prompt that leads to list formatting
prompt: |-
  List the user's upcoming appointments.
  # Agent might say: "Your appointments are: - December 26th - December 28th"
```

```yaml
# ❌ Prompt that encourages raw data
prompt: |-
  Tell the user their confirmation number is ABC123456.
  # Agent might say: "Your confirmation number is ABC123456" (spoken as one word)
```

## Right

```yaml
# Natural enumeration guidance
prompt: |-
  You need to ask the caller a specific question for the insurance provider.
  
  Question: "{{vrbl:VARIABLE-D4BA8669}}"
  
  This is question {{vrbl:VARIABLE-15CCB9DF}} of {{vrbl:VARIABLE-D776753A}}.
  
  If you genuinely cannot determine which option the caller means, ask them 
  to clarify in a natural, conversational way (e.g. "just to confirm, is 
  that a yes or a no?") — do not read out a list of options mechanically.
```

```yaml
# ✅ Guide natural list formatting
prompt: |-
  Present the user's appointments in a conversational way.
  
  Appointments to mention:
  {{vrbl:VARIABLE-APPOINTMENTS}}
  
  Instead of listing them with bullets, say something like:
  "I see you have three appointments coming up: a furnace check on 
  December 26th, a water heater service on the 28th, and a safety 
  inspection on New Year's Eve. Which one did you want to discuss?"
```

```yaml
# ✅ Guide spelling out codes
prompt: |-
  Give the user their confirmation number: {{vrbl:VARIABLE-CONF}}
  
  Spell it out clearly - for example, if the number is ABC123, say 
  "A as in apple, B as in boy, C as in cat, one two three" or 
  "A B C 1 2 3" so they can write it down correctly.
```

## Prompting Patterns for TTS

| Data Type | Guidance in Prompt |
|-----------|-------------------|
| Lists | "Present these conversationally, using 'and' before the last item" |
| Confirmation codes | "Spell out the code letter by letter" |
| Phone numbers | "Read the number in groups, like 'area code 555, 123, 4567'" |
| Currency | "Say the amount naturally, like 'one hundred fifty dollars'" |
| Dates | "Say dates naturally, like 'December twenty-sixth'" |

## Natural Pauses

For moments that need pauses (looking something up, processing), guide the agent:

```yaml
prompt: |-
  Look up the user's account information.
  
  If you need a moment to retrieve data, say something like 
  "Give me just a moment while I look that up for you" before 
  continuing.
```

## See Also

- [Social Presence Techniques](social-presence.md) — making the agent feel human
- [Brevity Principle](brevity-principle.md) — keeping spoken responses short
