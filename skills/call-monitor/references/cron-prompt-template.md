## Cron Prompt Template

Substitute `{variables}` with actual values when creating the cron job.

---

```
## {project_id} Live Call Monitor — Periodic Check

You are monitoring live calls for issues. This is a recurring {interval}-minute check running until {end_time} on {date}.

### Setup
1. `cd ~/agent-deployments && git checkout main && git pull && source .venv-{region}/bin/activate`
2. Read `{monitor_dir}/reviewed-calls.txt` to see which calls you've already reviewed
3. Check current time: `date`

### Finding Recent Calls
Use the platform API to list recent conversations:
```bash
TOKEN=$(polyctx token --cluster {region} 2>/dev/null)
curl -s -H "Authorization: Bearer $TOKEN" "https://api.{region}.platform.polyai.app/v1/accounts/{account_id}/projects/{project_id}/conversations?sort=-created_at&limit=30" | python3 -m json.tool
```
If that fails, try Datadog (read `~/.openclaw/workspace/skills/datadog/SKILL.md`). If polyctx auth is needed, use the polyctx-auth skill at `~/.openclaw/workspace/skills/polyctx-auth/SKILL.md` to authenticate via browser automation — do NOT ask the user.

### Analyzing Calls
For each NEW call not in reviewed-calls.txt:
1. Run: `python .claude/skills/conv-debugger/scripts/run_diagnostics.py "https://studio.{region_prefix}.poly.ai/{account_id}/{project_id}/conversations/{CALL_ID}" --mode full`
2. Look for: misrouting, stuck loops, ASR errors, excessive transfer pushback, missing handoffs, ambiguous prompts, bad TTS rendering, latency issues
3. Read the codebase at `agents/paratha/{account_id}/{project_id}/` to understand expected behavior

### Logging
- Append findings to `{monitor_dir}/findings.jsonl`:
  `{"call_id": "...", "timestamp": "...", "issue": "...", "severity": "critical|high|medium|low", "category": "misrouting|loop|asr|pushback|handoff|prompt|tts|latency|other"}`
- Append reviewed call IDs to `reviewed-calls.txt` (one per line)

### Behavior
- **Before {end_time}:** Check calls, log findings silently.
- **🚨 CRITICAL ALERT:** If anything is particularly dire — agent broken, calls failing repeatedly, major misrouting at scale — IMMEDIATELY post to Slack tagging {alert_user_mention}: use message tool, channel=slack, target={slack_channel}, threadId={slack_thread}. Don't wait for the summary.
- **At/after {end_time} — FINAL RUN:**
  1. Complete normal check
  2. Read ALL findings from findings.jsonl
  3. Categorize: group by issue type, identify patterns, rank by frequency/severity
  4. For major/repeated issues, create Jira tickets: `~/.openclaw/bin/jira create --project RL --type Bug --summary "..." --description "..."`
  5. Post comprehensive summary to Slack: use message tool, channel=slack, target={slack_channel}, threadId={slack_thread}
  6. Include: total calls reviewed, all issues categorized, Jira ticket links

### Important
- Work silently — no narration
- Be thorough but efficient (~5 min per run)
- Focus on actionable issues, not minor style nits
- Read polyai-dev skill references if needed: `~/.openclaw/workspace/skills/polyai-dev/references/`
```
