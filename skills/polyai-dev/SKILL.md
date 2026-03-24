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

## 📚 Reference Docs (Dynamic — Read from Local Repos)

This skill reads reference docs **dynamically** from your local clones of `builder-knowledge` and `agent-deployments`. This keeps docs up-to-date without manual syncing.

### Auto-Detection

On first use, find the repos by checking these paths in order:

**builder-knowledge:**
1. `~/builder-knowledge`
2. `~/code/builder-knowledge`
3. `~/repos/builder-knowledge`
4. `~/polyai/builder-knowledge`

**agent-deployments:**
1. `~/agent-deployments`
2. `~/code/agent-deployments`
3. `~/repos/agent-deployments`
4. `~/polyai/agent-deployments`

If found, record the paths in `~/.openclaw/workspace/TOOLS.md` under a `## PolyAI Repos` section:
```markdown
## PolyAI Repos
- builder-knowledge: ~/builder-knowledge
- agent-deployments: ~/agent-deployments
```

**If not found:** Ask the user where they cloned these repos and record the answer.

### What to Read and When

Read the relevant docs **on demand** — don't load everything upfront.

#### Writing Functions
Read from `{agent-deployments}/.cursor/rules/`:
- `agent-studio-writing-functions.mdc` — function patterns
- `agent-studio-anti-patterns.mdc` — what NOT to do

Read from `{builder-knowledge}/rules/functions/`:
- `function-file-structure.md`, `function-return-values.md`
- `common-anti-patterns.md`, `error-handling-pattern.md`
- `conv-state-and-entities.md`, `conv-output-and-control.md`
- `conv-services-reference.md`, `flow-object-reference.md`

#### Writing Flows / Steps
Read from `{agent-deployments}/.cursor/rules/`:
- `agent-studio-flows.mdc` — flow/step definitions
- `agent-studio-low-code-flows.mdc` — visual flow builder

Read from `{builder-knowledge}/rules/flows/`:
- `flow-structure-best-practices.md`, `step-types.md`
- `default-step-structure.md`, `advanced-step-structure.md`
- `flow-navigation-and-transitions.md`, `clean-flow-exits.md`
- `asr-and-dtmf-config.md`, `effective-step-prompts.md`
- Blueprints: `blueprint-*.md` (auth, scheduling, collection, lookup)
- Value collection: `value-collection/*.md` (addresses, dates, emails, names, phones, numeric IDs)

#### Prompting / Conversation Design
Read from `{builder-knowledge}/rules/prompting/`:
- `step-prompt-structure.md`, `topic-structure.md`
- `brevity-principle.md`, `natural-register.md`
- `tts-friendly-prompting.md`, `social-presence.md`
- `avoid-repetitive-patterns.md`, `no-deterministic-logic-in-prompts.md`

Read from `{agent-deployments}/.cursor/rules/`:
- `agent-studio-conversation-style.mdc`

#### Topics / Entities / Utterances
Read from `{agent-deployments}/.cursor/rules/`:
- `agent-studio-topics.mdc`, `agent-studio-entities.mdc`, `agent-studio-utterances.mdc`

Read from `{builder-knowledge}/rules/entities/`:
- `entity-types-reference.md`, `entity-usage-in-steps.md`

#### Handoffs / Config / Lifecycle
Read from `{agent-deployments}/.cursor/rules/`:
- `agent-studio-handoffs.mdc`, `agent-studio-lifecycle-functions.mdc`
- `agent-studio-experimental-config.mdc`, `agent-studio-state-and-metrics.mdc`

Read from `{builder-knowledge}/rules/deployment/`:
- `agent-settings.md`, `template-reference-syntax.md`, `variant-attributes.md`
- `handoff-configuration.md`, `voice-configuration.md`

Read from `{builder-knowledge}/rules/state/`:
- `managing-variables.md`, `metrics-best-practices.md`
- `error-handling-overview.md`, `using-variables-in-prompts.md`

#### Call Debugging
Read from `{agent-deployments}/.cursor/rules/`:
- `call-diagnostics.mdc`, `call-diagnostics-datadog.mdc`
- `call-service-architecture.mdc`

Also see: [VAD/ASR Log Patterns](references/datadog-vad-asr-logs.md) (bundled with this skill)

#### PR / Git Workflow
Read from `{agent-deployments}/.cursor/rules/`:
- `pr-and-jira-workflow.mdc`

Also see: [Jira Misc Tickets](references/jira-misc-tickets.md) (bundled with this skill)

#### Integrations
Read from `{builder-knowledge}/rules/integrations/`:
- `salesforce-integration.md`, `zendesk-integration.md`
- `servicenow-integration.md`, `opentable-integration.md`
- `twilio-lookups.md`, `liveres-integration.md`

### Staying Current

Before reading reference docs, pull latest:
```bash
cd {builder-knowledge} && git pull --ff-only
cd {agent-deployments} && git pull --ff-only
```

This ensures you always have the latest patterns and rules without needing to update the skill itself.
