---
name: datadog
description: Query Datadog logs, APM traces, and metrics for PolyAI debugging. Use for call diagnostics, error investigation, and system monitoring. Triggers on "datadog", "logs", "APM", "traces", "metrics", "call logs", "error logs".
---

# Datadog Integration

Access PolyAI's Datadog (EU region) for logs, APM, and metrics.

## Quick Reference

```bash
source ~/.openclaw/workspace/skills/datadog/.env
```

## Query Logs

### Basic log search (last 15 minutes)

```bash
source ~/.openclaw/workspace/skills/datadog/.env
curl -s -X POST "https://api.$DD_SITE/api/v2/logs/events/search" \
  -H "DD-API-KEY: $DD_API_KEY" \
  -H "DD-APPLICATION-KEY: $DD_APP_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "filter": {
      "query": "service:your-service @level:error",
      "from": "now-15m",
      "to": "now"
    },
    "page": {"limit": 10}
  }' | jq '.data[] | {timestamp: .attributes.timestamp, message: .attributes.message}'
```

### Search by call SID

```bash
curl -s -X POST "https://api.$DD_SITE/api/v2/logs/events/search" \
  -H "DD-API-KEY: $DD_API_KEY" \
  -H "DD-APPLICATION-KEY: $DD_APP_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "filter": {
      "query": "@call_sid:OUT-fc57147c-bda9-40ce-936e-31bebd1d3d15",
      "from": "now-7d",
      "to": "now"
    },
    "sort": "timestamp",
    "page": {"limit": 100}
  }' | jq '.data[] | {timestamp: .attributes.timestamp, message: .attributes.message, level: .attributes.status}'
```

### Search errors for a project

```bash
curl -s -X POST "https://api.$DD_SITE/api/v2/logs/events/search" \
  -H "DD-API-KEY: $DD_API_KEY" \
  -H "DD-APPLICATION-KEY: $DD_APP_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "filter": {
      "query": "service:jupiter @project_id:apple-maps-euwp @level:error",
      "from": "now-1h",
      "to": "now"
    },
    "page": {"limit": 20}
  }' | jq '.data[] | {timestamp: .attributes.timestamp, message: .attributes.message}'
```

## APM Traces

### Get trace by trace ID

```bash
curl -s -X GET "https://api.$DD_SITE/api/v2/traces/{trace_id}" \
  -H "DD-API-KEY: $DD_API_KEY" \
  -H "DD-APPLICATION-KEY: $DD_APP_KEY" | jq .
```

### Search traces

```bash
curl -s -X POST "https://api.$DD_SITE/api/v2/spans/events/search" \
  -H "DD-API-KEY: $DD_API_KEY" \
  -H "DD-APPLICATION-KEY: $DD_APP_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "filter": {
      "query": "service:jupiter @http.status_code:500",
      "from": "now-1h",
      "to": "now"
    },
    "page": {"limit": 10}
  }' | jq '.data[] | {trace_id: .attributes.trace_id, resource: .attributes.resource}'
```

## Metrics

### Query metric values

```bash
curl -s -X GET "https://api.$DD_SITE/api/v1/query?from=$(date -v-1H +%s)&to=$(date +%s)&query=avg:system.cpu.user{*}" \
  -H "DD-API-KEY: $DD_API_KEY" \
  -H "DD-APPLICATION-KEY: $DD_APP_KEY" | jq '.series[0].pointlist[-5:]'
```

## Common Log Queries

| Query | Description |
|-------|-------------|
| `service:jupiter @level:error` | Jupiter errors |
| `@call_sid:OUT-*` | Outbound call logs |
| `@project_id:apple-maps-euwp` | Apple Maps EUW logs |
| `@level:error @exception:*` | Exceptions with stack traces |
| `service:jupiter @function:*` | Function execution logs |

## Time Ranges

| Format | Description |
|--------|-------------|
| `now-15m` | Last 15 minutes |
| `now-1h` | Last hour |
| `now-1d` | Last day |
| `now-7d` | Last 7 days |

## Helper Script

Save as `~/.openclaw/bin/ddlogs`:

```bash
#!/bin/bash
source ~/.openclaw/workspace/skills/datadog/.env

QUERY="${1:-*}"
FROM="${2:-now-15m}"
LIMIT="${3:-10}"

curl -s -X POST "https://api.$DD_SITE/api/v2/logs/events/search" \
  -H "DD-API-KEY: $DD_API_KEY" \
  -H "DD-APPLICATION-KEY: $DD_APP_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"filter\":{\"query\":\"$QUERY\",\"from\":\"$FROM\",\"to\":\"now\"},\"page\":{\"limit\":$LIMIT}}" | \
  jq '.data[] | {time: .attributes.timestamp, level: .attributes.status, msg: .attributes.message[0:200]}'
```

Usage: `ddlogs "@call_sid:OUT-xxx" "now-1d" 50`

## Deep Dives

- [VAD / ASR / Turn-Taking Debugging](references/vad-asr-turn-taking.md) — investigating voice latency, interruptions, barge-in, and turn-taking issues

## API Reference

- Logs: https://docs.datadoghq.com/api/latest/logs/
- APM: https://docs.datadoghq.com/api/latest/tracing/
- Metrics: https://docs.datadoghq.com/api/latest/metrics/
