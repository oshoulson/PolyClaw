---
name: polyai-dev
description: PolyAI development workflows and codebase knowledge. ALWAYS consult this skill when working on agent-deployments, platform_ui, poly_core, or builder-knowledge repos. Covers Agent Studio development, PR/Jira workflow, call diagnostics, writing functions, flows, topics, entities, utterances, and handoffs. Triggers on any PR, pull request, fix, bug, feature, branch, code review, merge, commit, agent-deployments, platform_ui, poly_core, builder-knowledge, agent studio, write a function, call diagnostics, jira ticket, polyai, debug call, code change, refactor, apple, wex, pge, pg&e.
---

# PolyAI Development

Reference for PolyAI development patterns across repositories.

---

## 🔄 Comprehensive Bug Fix / Feature Workflow

Follow this workflow when debugging issues or implementing fixes:

### Step 1: Gather Context

**If given a Jira ticket:**
```bash
~/.openclaw/bin/jira get RL-XXXXX
```
Extract: summary, description, any call SIDs mentioned, project/account info.

**If given a call SID directly:** Note the format:
- `OUT-*` or `KA*` or `CA*` — outbound/inbound call IDs
- Extract project from context or ask

### Step 2: Debug the Call (Parallel Analysis)

**IMPORTANT:** First ensure you're on latest main:
```bash
cd ~/agent-deployments
git checkout main && git pull origin main
```

**Determine region from project suffix:**
- `*-us`, `*-usp` → `us-1` (Datadog: US)
- `*-uk`, `*-ukp` → `uk-1` (Datadog: EU)
- `*-euw`, `*-euwp` → `euw-1` (Datadog: EU)

**Activate the correct venv:**
```bash
source .venv-us-1/bin/activate   # or .venv-uk-1 / .venv-euw-1
```

**Primary method — conv-debugger (fetches BOTH diagnostics + Datadog logs in one command):**

```bash
# Pass a Studio conversation URL — auto-detects region, account, project, call SID
python .claude/skills/conv-debugger/scripts/run_diagnostics.py \
  "<studio-conversation-url>" --mode full
```

This runs `polyctx profile` and `awsctx profile` automatically for auth.
If auth fails, re-auth manually — see **[polyctx-auth skill](../polyctx-auth/SKILL.md)**.

**Alternative — run each half separately:**

```bash
# Jupiter diagnostics only (conversation flow, function calls, state)
python scripts/get_call_diagnostics.py <call_sid> \
  --account-id <account> --project-id <project> --region <region>

# Datadog logs only (system logs, errors, traces)
python .claude/skills/conv-debugger/scripts/run_diagnostics.py \
  "<studio-url>" --mode datadog
```

**For VAD/ASR timing analysis** (interruption debugging, barge-in latency):

Use raw Datadog logs — the structured scripts filter these out:
```bash
# EU projects (uk-1, euw-1)
~/.openclaw/bin/ddlogs eu "@call_sid:<call_sid>" "now-7d" 500

# US projects (us-1)
~/.openclaw/bin/ddlogs us "@call_sid:<call_sid>" "now-7d" 500
```
Look for: `received VAD event`, `user started talking`, `user stopped talking`,
`barge-in detected`, `media item was canceled`, `sending clear command`,
`ignoring speech event while not listening`, `SmartTurn inference`.

**Compare findings against codebase:**
- Check `agents/<pod>/<account>/<project>/functions/` for relevant code
- Check `flows/` for step definitions
- Check `utterances.py` for hardcoded speech

### Step 3: Determine the Fix

Based on diagnostic analysis:
- Identify root cause (function logic? flow transition? utterance? config?)
- Consult relevant cursor rules in `~/agent-deployments/.cursor/rules/`
- Plan minimal fix

### Step 4: Create Feature Branch

```bash
cd ~/agent-deployments
git checkout main && git pull origin main
git checkout -b <your-name>/<project_id>/<type>/<short-description>
```

**Branch naming:**
- Use `project_id` from `project.yaml` (the folder name under the account)
- Examples: `YourName/PROJECT-852ddc1d/fix/emergency-fast-path`, `YourName/apple-maps-euwp/fix/late-greeting`

**Commit types:** `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `chore`

### Step 5: Implement the Fix

**Consult cursor rules for guidance:**
- `agent-studio-writing-functions.mdc` — function patterns
- `agent-studio-anti-patterns.mdc` — what NOT to do
- `agent-studio-flows.mdc` — flow/step definitions
- `agent-studio-utterances.mdc` — hardcoded speech

**Common file locations:**
```
agents/<pod>/<account>/<project>/
├── functions/<name>.py      # Python logic
├── flows/<flow>/steps/*.yaml  # Flow steps
├── functions/utterances.py  # Hardcoded utterances
├── agent_settings/          # Config, rules, greeting
└── topics/*.yaml            # Knowledge base
```

### Step 6: Test with `ad chat`

**IMPORTANT:** Activate correct venv first!

```bash
source .venv-<region>/bin/activate
ad chat --path agents/<pod>/<account>/<project>/
```

**REQUIRED: Document Test Results**

You MUST output test chat transcripts to prove you tested. Include:

1. **Conversation link** from ad chat output (format: `AS_CHAT_<uuid>`)
2. **Full transcript** of user inputs and agent responses
3. **Replication of the original bug** — replicate the offending call flow as closely as possible to prove the fix works
4. **Regression checks** — verify related functionality still works correctly

**Example output format:**
```
## ✅ ad chat Test Results

**Test 1: Replicating Original Bug** — [Expected Fix] ✅
Conversation: [AS_CHAT_abc123](https://studio.us.poly.ai/<account>/<project>/conversations/AS_CHAT_abc123)

Replicating the exact flow from the ticket/call diagnostics:
```
Agent: <original greeting/context>
You: <same input as original caller>
Agent: <same follow-up as original>
You: <the input that triggered the bug>
Agent: <now shows FIXED behavior>
```

**Test 2: Regression Check** — [Related Feature Still Works] ✅
Conversation: [AS_CHAT_def456](https://studio.us.poly.ai/<account>/<project>/conversations/AS_CHAT_def456)
```
Agent: Hi, how can I help?
You: <input for related feature>
Agent: <correct behavior preserved>
```
```

**Conversation link format:**
- ad chat outputs: `conversation: AS_CHAT_<uuid>`
- Studio URL: `https://studio.<region>.poly.ai/<account>/<project>/conversations/AS_CHAT_<uuid>`
- Regions: `us` (us-1), `uk` (uk-1), `eu` (euw-1)

**Test data rules:**
- ✅ Use data from `sandbox` or `pre-release` calls
- ❌ NEVER use data from `live` environment calls
- If you lack test data, ASK for it

**Other useful `ad` commands:**
```bash
ad validate --path agents/...   # Validate project config
ad pull --path agents/...       # Pull from Agent Studio
ad push --path agents/...       # Push to Agent Studio
ad diff --path agents/...       # Show differences
ad status --path agents/...     # Sync status
```

### Step 7: Validate and Create PR

**Run pre-commit hooks:**
```bash
git add <files>
git commit -m "<type>(<project_id>): <description>"
# Pre-commit hooks run automatically: ruff, ty, validation
```

**Push and create PR:**
```bash
git push -u origin <branch-name>
gh pr create \
  --title "<type>(<project_id>): <description>" \
  --body "## Summary
<what and why>

## Changes
- <bullet points>

## Test Strategy
- [ ] <test case 1>
- [ ] <test case 2>

## Ticket
https://poly-ai.atlassian.net/browse/<TICKET>"
```

**PR Title Format:**
- Use the **project_id** (from `project.yaml`), NOT the account_id
- Examples: `fix(PROJECT-852ddc1d): ...`, `feat(wex-usp): ...`, `fix(apple-maps-euwp): ...`
- The project_id is the folder name under the account (e.g., `agents/<pod>/<account>/<project_id>/`)

**PR Body Requirements:**
- `## Summary` — brief description of what and why
- `## Test Strategy` — checkboxes for QA verification
- `## Ticket` — full Jira URL on its own line (e.g., `https://poly-ai.atlassian.net/browse/RL-13930`)

**Finding a Jira ticket:**
- Use ticket from initial prompt/context
- Or search for project's related tickets:
  ```bash
  ~/.openclaw/bin/jira search "project=RL AND text~'<project_name>'" 5
  ```

### Step 8: Request Review

**Find code owner** (check CODEOWNERS or repo docs — NOT yourself).

**Find tech channel:**
- Pattern: `#<project>-tech` (e.g., `#pge-tech`, `#apple-tech`)
- Or ask your team lead for the channel

**Send review request:**
```
@<code-owner> Could you review this PR when you have a moment?
<PR link>
<brief description of the fix>
```

---

## Quick Reference

### Repositories

| Repo | Path | Purpose |
|------|------|---------|
| agent-deployments | `~/agent-deployments` | AI agents (Agent Studio projects) |
| platform_ui | `~/platform_ui` | Platform UI |
| poly_core | `~/poly_core` | Core libraries and devops tools |

### Agent-Deployments Structure

```
agents/<pod>/<account_id>/<project_id>/
├── functions/          # Python functions
├── flows/              # Flow definitions (YAML)
├── topics/             # Knowledge base topics
├── entities/           # Entity definitions
├── agent_settings/     # Config, rules, greeting
└── tests/              # Unit tests
```

### Region → Venv Mapping

| Project Suffix | Region | Venv | Datadog |
|---------------|--------|------|---------|
| `-us`, `-usp` | us-1 | `.venv-us-1` | US |
| `-uk`, `-ukp` | uk-1 | `.venv-uk-1` | EU |
| `-euw`, `-euwp` | euw-1 | `.venv-euw-1` | EU |

### Common Commands

```bash
# Git
git checkout main && git pull origin main
git checkout -b <your-name>/<project_id>/<type>/<slug>
# Use project_id from project.yaml (e.g., PROJECT-852ddc1d, wex-usp, apple-maps-euwp)

# Venv
source .venv-<region>/bin/activate

# Agent Studio CLI
ad validate --path agents/...
ad chat --path agents/...
ad pull / ad push / ad status / ad diff

# Call diagnostics
python scripts/get_call_diagnostics.py <sid> --account-id X --project-id Y --region Z

# Datadog logs
~/.openclaw/bin/ddlogs eu|us "@call_sid:<sid>" "now-7d" 100

# Jira
~/.openclaw/bin/jira get RL-XXXXX
~/.openclaw/bin/jira search "<JQL>" 10

# polyctx auth (if needed) — see polyctx-auth skill for managed browser flow
# Run via bazel, may need browser confirmation
export POLY_CORE_PATH=$HOME/poly_core
cd "$POLY_CORE_PATH/src" && bazel run //devops/polyctx -- profile <region>
```

---

## Detailed References

Read the appropriate reference file based on your task:

### Writing Code
- [Writing Functions](references/agent-studio-writing-functions.md) — Python function patterns
- [Anti-Patterns](references/agent-studio-anti-patterns.md) — Common mistakes to avoid
- [State and Metrics](references/agent-studio-state-and-metrics.md) — State variables, metrics

### Agent Configuration  
- [Flows](references/agent-studio-flows.md) — Flow step definitions
- [Topics](references/agent-studio-topics.md) — Knowledge base topics
- [Entities](references/agent-studio-entities.md) — Entity definitions
- [Low-Code Flows](references/agent-studio-low-code-flows.md) — Visual flow builder
- [Utterances](references/agent-studio-utterances.md) — Hard-coded speech
- [Conversation Style](references/agent-studio-conversation-style.md) — TTS and style
- [Handoffs](references/agent-studio-handoffs.md) — Transfer configuration
- [Lifecycle Functions](references/agent-studio-lifecycle-functions.md) — Start/end functions
- [Experimental Config](references/agent-studio-experimental-config.md) — Feature flags

### Debugging
- [Call Diagnostics](references/call-diagnostics.md) — Debugging calls
- [Call Diagnostics Datadog](references/call-diagnostics-datadog.md) — Datadog integration
- [Call Service Architecture](references/call-service-architecture.md) — System architecture

### Workflow
- [PR and Jira Workflow](references/pr-and-jira-workflow.md) — PR format, Jira requirements
- [Git Workflow](references/git-workflow.md) — Branch strategy

### ADK Rules (builder-knowledge dist/adk)

Native ADK format (YAML steps, flow_config.yaml, Python with `from _gen import *`). Use these when working on ADK-based projects.

**Deployment:**
- [Agent Settings](references/adk-rules/deployment/agent-settings.md)
- [Template Reference Syntax](references/adk-rules/deployment/template-reference-syntax.md)
- [Variant Attributes](references/adk-rules/deployment/variant-attributes.md)

**Entities:**
- [Entity Types Reference](references/adk-rules/entities/entity-types-reference.md)
- [Entity Usage in Steps](references/adk-rules/entities/entity-usage-in-steps.md)

**Flows:**
- [Advanced Step Structure](references/adk-rules/flows/advanced-step-structure.md)
- [ASR and DTMF Config](references/adk-rules/flows/asr-and-dtmf-config.md)
- [Blueprint: Appointment Scheduling](references/adk-rules/flows/blueprint-appointment-scheduling.md)
- [Blueprint: Auth Verification](references/adk-rules/flows/blueprint-auth-verification.md)
- [Blueprint: Linear Collection](references/adk-rules/flows/blueprint-linear-collection.md)
- [Blueprint: Lookup and Manage](references/adk-rules/flows/blueprint-lookup-and-manage.md)
- [Clean Flow Exits](references/adk-rules/flows/clean-flow-exits.md)
- [Default Step Structure](references/adk-rules/flows/default-step-structure.md)
- [Effective Step Prompts](references/adk-rules/flows/effective-step-prompts.md)
- [Flow Entry Topics](references/adk-rules/flows/flow-entry-topics.md)
- [Flow Navigation and Transitions](references/adk-rules/flows/flow-navigation-and-transitions.md)
- [Flow Structure Best Practices](references/adk-rules/flows/flow-structure-best-practices.md)
- [Step Types](references/adk-rules/flows/step-types.md)

**Functions:**
- [Common Anti-Patterns](references/adk-rules/functions/common-anti-patterns.md)
- [Conv Output and Control](references/adk-rules/functions/conv-output-and-control.md)
- [Conv Services Reference](references/adk-rules/functions/conv-services-reference.md)
- [Conv State and Entities](references/adk-rules/functions/conv-state-and-entities.md)
- [Error Handling Pattern](references/adk-rules/functions/error-handling-pattern.md)
- [Flow Object Reference](references/adk-rules/functions/flow-object-reference.md)
- [Function File Structure](references/adk-rules/functions/function-file-structure.md)
- [Function Return Values](references/adk-rules/functions/function-return-values.md)
- [Set Current Datetime](references/adk-rules/functions/set-current-datetime.md)
- [Utility Module Pattern](references/adk-rules/functions/utility-module-pattern.md)

**Prompting:**
- [Avoid Repetitive Patterns](references/adk-rules/prompting/avoid-repetitive-patterns.md)
- [Brevity Principle](references/adk-rules/prompting/brevity-principle.md)
- [Natural Register](references/adk-rules/prompting/natural-register.md)
- [No Deterministic Logic in Prompts](references/adk-rules/prompting/no-deterministic-logic-in-prompts.md)
- [Social Presence](references/adk-rules/prompting/social-presence.md)
- [Step Prompt Structure](references/adk-rules/prompting/step-prompt-structure.md)
- [Topic Structure](references/adk-rules/prompting/topic-structure.md)
- [TTS-Friendly Prompting](references/adk-rules/prompting/tts-friendly-prompting.md)

**State:**
- [Error Handling Overview](references/adk-rules/state/error-handling-overview.md)
- [Managing Variables](references/adk-rules/state/managing-variables.md)
- [Metrics Best Practices](references/adk-rules/state/metrics-best-practices.md)
- [Using Variables in Prompts](references/adk-rules/state/using-variables-in-prompts.md)

## Source Files

Reference files are symlinked from:
- `~/agent-deployments/.cursor/rules/`
- `~/agent-deployments/CLAUDE.md`
