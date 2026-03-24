---
name: call-monitor
description: Monitor live PolyAI calls for issues by setting up recurring cron checks. Use when asked to "monitor calls", "watch for call issues", "set up call monitoring", "review incoming calls", or "audit live calls" for any PolyAI project. Supports periodic automated review of new conversations, issue tracking, critical alerting, and end-of-period summarization with Jira ticket creation.
---

# Call Monitor

Set up recurring automated monitoring of live PolyAI calls for a given project. Each cycle reviews new conversations, logs issues, and optionally alerts on critical findings. A final summary run categorizes all findings and creates Jira tickets.

## Parameters to Gather

Before setting up monitoring, determine:

| Parameter | Example | How to find |
|-----------|---------|-------------|
| `project_id` | `wex-usp` | Folder name in `~/agent-deployments/agents/paratha/{account_id}/{project_id}/` |
| `account_id` | `wex-us` | Parent folder of project_id |
| `region` | `us-1` | Suffix: `-us`/`-usp` → us-1, `-uk`/`-ukp` → uk-1, `-euw`/`-euwp` → euw-1 |
| `interval` | 20 min | How often to check (default: 20 min / 1200000ms) |
| `end_time` | 8pm ET | When to stop and produce final summary |
| `slack_channel` | `C09UWM1AGBX` | Channel to post results in |
| `slack_thread` | `1774018691.750629` | Thread to reply in (optional) |
| `alert_user` | `YOUR_SLACK_ID` | Slack user ID to tag on critical issues (optional) |

## Setup

### 1. Create Tracking Directory

```bash
MONITOR_DIR=~/.openclaw/workspace/temp/{project_id}-call-monitor
mkdir -p "$MONITOR_DIR"
touch "$MONITOR_DIR/findings.jsonl"
echo "" > "$MONITOR_DIR/reviewed-calls.txt"
date -u +%Y-%m-%dT%H:%M:%SZ > "$MONITOR_DIR/last-check.txt"
```

### 2. Create Recurring Cron Job

Use the `cron` tool with `action: "add"`. Build the agentTurn message from the template in `references/cron-prompt-template.md`, substituting the parameters above.

Key cron settings:
- `schedule: { kind: "every", everyMs: <interval_ms> }`
- `sessionTarget: "isolated"`
- `payload.kind: "agentTurn"`
- `payload.timeoutSeconds: 600`
- `delivery: { mode: "announce" }`

### 3. Trigger First Run Immediately

```
cron(action: "run", jobId: "<job_id>")
```

### 4. Set Up Auto-Disable

Create a one-shot cron at `end_time + 20min` to remind main session to disable the monitor:

```
cron(action: "add", job: {
  name: "{project_id}-monitor-disable",
  schedule: { kind: "at", at: "<end_time_plus_20_utc>" },
  sessionTarget: "main",
  payload: { kind: "systemEvent", text: "Reminder: disable {project_id} call monitor cron <job_id>" }
})
```

## How Each Run Works

Each isolated cron run:

1. **Setup**: `cd ~/agent-deployments && git pull && source .venv-{region}/bin/activate`
2. **Find new calls**: Platform API → `polyctx token --cluster {region}` then list conversations
3. **Analyze**: Run `conv-debugger` on each new call, compare against codebase
4. **Log**: Append findings to `findings.jsonl`, mark calls in `reviewed-calls.txt`
5. **Alert**: If critical issue found, immediately post to Slack tagging `alert_user`
6. **Final run** (at/after end_time): Compile all findings, create Jira tickets, post summary

## Issue Categories

When analyzing calls, look for:

| Category | What to look for |
|----------|-----------------|
| `misrouting` | Call enters wrong flow/topic |
| `loop` | Agent repeats same question 3+ times |
| `asr` | Speech recognition errors (wrong words, DTMF confusion) |
| `pushback` | Too many turns before honoring transfer request |
| `handoff` | Missing handoff for OOS topic |
| `prompt` | Ambiguous or confusing agent prompts |
| `tts` | Poor TTS rendering (numbers, abbreviations) |
| `latency` | Noticeably slow response times |
| `other` | Anything else noteworthy |

## Severity Guide

- **Critical**: Agent broken, calls failing, immediate user harm → alert immediately
- **High**: Consistent misrouting, stuck loops, missing handoffs affecting multiple calls
- **Medium**: Occasional ASR issues, verbose responses, minor friction
- **Low**: Cosmetic issues, edge cases, single-occurrence oddities

## Findings Format

Each finding in `findings.jsonl`:
```json
{"call_id": "KA...", "timestamp": "ISO-8601", "issue": "description", "severity": "critical|high|medium|low", "category": "misrouting|loop|asr|pushback|handoff|prompt|tts|latency|other"}
```

## Final Summary Format

The 8pm (or end_time) summary posted to Slack should include:
1. Total calls reviewed and time period
2. Call outcome breakdown (clean vs issues)
3. Issues grouped by category and severity
4. Jira tickets created (with links) for major/repeated issues
5. Overall health assessment

## Querying Calls

### Platform API (preferred)
```bash
TOKEN=$(polyctx token --cluster {region} 2>/dev/null)
curl -s -H "Authorization: Bearer $TOKEN" \
  "https://api.{region}.platform.polyai.app/v1/accounts/{account_id}/projects/{project_id}/conversations?sort=-created_at&limit=30"
```

### Datadog (fallback)
Read `~/.openclaw/workspace/skills/datadog/SKILL.md` for setup. Query for recent calls by project.

### Conv-Debugger (per-call analysis)
```bash
python .claude/skills/conv-debugger/scripts/run_diagnostics.py \
  "https://studio.{region_prefix}.poly.ai/{account_id}/{project_id}/conversations/{CALL_ID}" \
  --mode full
```

Region prefixes: us-1 → `us`, uk-1 → `uk`, euw-1 → `euw`

## Auth

If polyctx auth expires, use `~/.openclaw/workspace/skills/polyctx-auth/SKILL.md` to re-authenticate via browser automation. Never ask the user to do it manually.
