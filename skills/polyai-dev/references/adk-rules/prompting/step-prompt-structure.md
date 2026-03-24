---
title: Step Prompt Structure
category: prompting
tags: [flows, step-prompts, structure]
---

# Step Prompt Structure

Step prompts guide the LLM through a specific task. They should be clear, use markdown headers for branching, and focus on collecting user input or presenting information—not deterministic logic.

## Basic Structure

```
# Primary Task
Brief description of what to do in this step.

## Condition/Branch 1
Instructions for this scenario.
Call {{ft:function_name}} if applicable.

## Condition/Branch 2
Instructions for this alternative scenario.
```

## Good Examples

### Simple Collection Step

```
# Only if the user has responded with whether or not a text can be sent to their number
Call {{ft:should_collect_sms_number}}.

# Otherwise
- Answer the user's questions
- Respond with a context-appropriate, conversational variation of: 
  "Can I send a text to this phone number?"
```

### Intent Disambiguation Step

```
# Task
Assess what the user wants to do. Once you have assessed this, 
take the appropriate action from those listed below.

Use all previous messages in the conversation. The user may have 
already shared relevant information.

# Actions

## If the user would like to make a payment today
Call {{fn:start_make_payment}}

## If the user would like to talk about an existing arrangement
Call {{ft:user_wants_to_amend_arrangement}}

## If the user would like to do something else
Call {{ft:user_wants_something_else}}
```

### Multi-Value Collection Step

```
Referring to the conversation so far, if the user has explicitly 
given you the date, time, and party size of the user's booking, 
call {{ft:start_checking_availability}} immediately.

Otherwise, you must ask for these details. Collect any of the 
following that you do not already know:
- Date of the booking
- Time of the booking
- Party size

Ask for all the information you don't have at once, for example: 
- If you are missing date, time and party size, ask: "When would 
  you like to join us and how many people will be coming?".
```

## Key Guidelines

For all `{{...}}` template syntax, see [Template Reference Syntax](../deployment/template-reference-syntax.md).

### Don't Expose Internal Routing State

```
# ❌ Wrong - asking model to branch on internal state
If the intent is "make_payment": go to payment step
If the intent is "check_balance": go to balance step

# ✅ Right - route deterministically in Python, each step has clear purpose
# (See no-deterministic-logic-in-prompts.md)
```

### Include Parsing Rules When Needed

```
Rules for name parsing:
- If user spelled their name using NATO phonetic alphabet, convert 
  from NATO first before passing name to the function
- If the user used words to help you understand their name 
  ("A for apple"), convert to letters first
- ONLY if user didn't give spelling, use the name they gave you
  as a last resort
```

## See Also

- [Effective Step Prompts](../flows/effective-step-prompts.md) — writing prompts for step definitions
- [Template Reference Syntax](../deployment/template-reference-syntax.md) — all `{{...}}` template types
