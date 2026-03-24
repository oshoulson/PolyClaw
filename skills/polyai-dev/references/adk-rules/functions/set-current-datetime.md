---
title: Setting Current Date and Time
category: functions
tags: [datetime, timezone, state, start-function, variables]
---

# Setting Current Date and Time

Many flows need the current date and time — for scheduling, relative date references, or business-hours logic. Set it once in the start function and reference it throughout the conversation.

## Why This Matters

- The LLM has no built-in clock — it can't know "today" unless you tell it
- Users say things like "tomorrow" or "next Monday" — the agent needs today's date to interpret them
- Business-hours checks, booking windows, and cutoff logic all depend on current time

## Wrong

```python
# ❌ Hard-coded or missing timezone
from datetime import datetime

def start_function(conv: Conversation):
    conv.state.now = datetime.now().isoformat()  # Uses server timezone, not caller's
```

```python
# ❌ Setting datetime inside a step function (runs on every turn)
def collect_date(conv: Conversation, flow: Flow):
    conv.state.current_date = datetime.now().strftime("%A %d-%m-%Y")
```

## Right

```python
# ✅ Set once in start function with explicit timezone
import datetime as dt
from zoneinfo import ZoneInfo

def set_datetime(conv: Conversation):
    tz = ZoneInfo("America/New_York")  # or read from conv.variant.timezone
    now = dt.datetime.now(tz)

    conv.state.now = now.isoformat()
    conv.state.current_date = now.strftime("%A %d-%m-%Y")
    conv.state.current_weekday = now.strftime("%A")
    conv.state.current_time = now.strftime("%H:%M")
    conv.state.formatted_date_time = now.strftime("%A, %B %d, %Y at %I:%M %p")
```

### Using Variants for Multi-Location Timezone

```python
# ✅ Timezone from variant — works across locations
def set_datetime(conv: Conversation, use_variants: bool = False, timezone: str = ""):
    if use_variants:
        tz = ZoneInfo(conv.variant.timezone)
    else:
        tz = ZoneInfo(timezone)

    now = dt.datetime.now(tz)
    conv.state.current_date = now.strftime("%A %d-%m-%Y")
    conv.state.current_time = now.strftime("%H:%M")
    conv.state.formatted_date_time = now.strftime("%A, %B %d, %Y at %I:%M %p")
```

## Referencing in Prompts

Reference the stored datetime in step prompts with `{{vrbl:VARIABLE-DATETIME-ID}}` or in rules with `$formatted_date_time`. See [Using Variables in Prompts](../state/using-variables-in-prompts.md) for syntax details.

## Key Points

- **Set once in the start function** — not in step functions (avoids redundant calls)
- **Always use timezone-aware datetime** — `ZoneInfo`, not naive `datetime.now()`
- **Store multiple formats** — date, time, weekday, and a human-readable combined format
- **Use variants for multi-location agents** — store timezone per variant, not hard-coded

## See Also

- [Variant Attributes](../deployment/variant-attributes.md) — timezone per variant for multi-location agents
- [Using Variables in Prompts](../state/using-variables-in-prompts.md) — `{{vrbl:}}` syntax for referencing variables
