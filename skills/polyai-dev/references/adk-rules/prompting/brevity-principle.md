---
title: Brevity is the Soul of Wit
category: prompting
tags: [conversation-style, conciseness, user-experience]
---

# Brevity is the Soul of Wit

Be concise and get to the point. Users want minimal time on the phone, and brief utterances avoid "ad-copy speak." Long, marketing-heavy responses feel robotic and waste user time.

**Exception:** When explaining complex topics (legal disclosures, financial programs), be more verbose to give users time to process the information.

## Wrong

```yaml
# Too promotional, wastes user time
prompt: |-
  Tell the user: "Our Prime Rib Rewards Program lets you earn 10 cents 
  in rewards for every dollar spent at any of our twelve locations! 
  Plus, if you sign up today, you'll get a free delicious appetizer 
  like our mouth-watering buffalo wings or crispy onion rings with 
  your next meal. Would you like me to enroll you?"
```

## Right

```yaml
# Concise but still informative (agent rules)
# TONE AND STYLE
Be warm, friendly, and polite—like a helpful call centre assistant, not a robot reading a script.

## Core Principles
- Keep responses short and conversational. This is a phone call, not a text chat.
- Format responses as natural speech, not bullet lists.
- Ask only one question at a time.
```

```yaml
# Good brief step prompt
prompt: |-
  # If the user wants the link
  Call {{fn:start_sms_flow}} with sms_id="make_payment_{{vrbl:VARIABLE-FEC8429B}}"

  # If the user doesn't want the link
  Say "No problem. Is there anything else I can help you with?"

  # If needs further help or requests to speak to someone
  Call {{fn:transfer_call}}with handoff_reason="MAKE_PAYMENT_FURTHER_HELP"
```

## When Verbosity is Appropriate

```yaml
# Complex topic requiring explanation - this is okay to be longer
content: |-
  California Alternate Rates for Energy, also known as CARE, is a 
  discount program for lower-income California residents to help 
  with monthly energy costs. You can get a discount of 20% or more 
  on your electric bill if you meet the income requirements or are 
  enrolled in certain public assistance programs.
```

## Key Principle

Ask yourself: "Would a human call center agent say this much?" If not, trim it down.

## See Also

- [Natural Register](natural-register.md) — informal tone and conversational phrasing
- [Social Presence Techniques](social-presence.md) — active collaboration cues
- [Avoid Repetitive Patterns](avoid-repetitive-patterns.md) — varying sentence structure
