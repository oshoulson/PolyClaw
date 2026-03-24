---
description: Use Datadog MCP to search for call logs when a call SID is provided
alwaysApply: true
---

# Call Diagnostics via Datadog MCP

**This rule takes precedence over `call-diagnostics-trigger` and `call-diagnostics` when the Datadog MCP server is available.**

When the user pastes a **call SID**, use the Datadog MCP `search_datadog_logs` tool to fetch call logs. Do not ask — just do it.

## Call SID Patterns

- `AS_CHAT_xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`
- `KAxxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`
- `OUT-xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`
- `TESTING_CHAT_xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`
- Any UUID that looks like a conversation identifier

## How to Search

Use the `search_datadog_logs` tool with these parameters:

```
query: @call_sid:<call_sid>
from: now-30d
to: now
```

### Example

```json
{
  "query": "@call_sid:KA50592f7c-ebb1-4a46-af90-12703ea997ea",
  "from": "now-30d",
  "to": "now",
  "telemetry": {
    "intent": "Fetch call diagnostics for user-provided call SID"
  }
}
```

## Fallback

If the Datadog MCP is not available or returns an authentication error, fall back to the `call-diagnostics` script:

```bash
python scripts/get_call_diagnostics.py <call_sid> \
  --account-id <account> --project-id <project> [--region us-1]
```

## Analysis

After fetching logs, analyze for:
- Agent responses and problematic text
- Function calls — check arguments, results, state changes
- Errors or unexpected values
- Turn sequence and conversation flow
