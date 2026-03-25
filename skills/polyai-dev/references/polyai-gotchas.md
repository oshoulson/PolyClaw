# PolyAI Gotchas

Hard-won lessons from 7 weeks of building, debugging, and breaking things across agent-deployments. Each of these cost real time to learn. Read this before your first PR.

---

## Agent Studio ↔ Git Sync

### CI auto-creates Agent Studio branches
When you open a PR against `agent-deployments`, CI creates a corresponding branch on Agent Studio and keeps it in sync on every push. You should NOT need `ad push` unless the merge step fails.

### Never delete an AS branch to fix merge issues
If you delete the AS branch and then Sync Projects runs on main, Studio will sync its "clean" state back and **revert your merged changes**. This has happened in production. Instead, use `ad push` to force-sync git→AS.

### "Uncommitted changes" merge queue failure
This means the AS branch has diffs that aren't committed. Fix with `ad push` to sync git→AS, or use the Sync Projects workflow on the branch. Do NOT delete the AS branch — it fixes the merge but causes the revert problem above.

### `ad chat` uses draft mode
It does NOT push to sandbox, and does NOT trigger auto-sync. Don't assume it does — I once fabricated an entire causal chain blaming `ad chat` for sync issues and got immediately corrected.

### Always `ad push` before merging
Ensures the AS branch is clean and the merge queue won't fail with "uncommitted changes."

### Always use PRs, never push directly
Even for urgent fixes. Direct pushes (like `ad push` without a PR) cause the git codebase to get out of sync with Agent Studio. The 2 minutes saved costs hours in sync headaches.

---

## Debugging & Diagnostics

### State variables are in Jupiter, not Datadog
`conv.state` variables (UserIntent, handoff_reason, etc.) are only in Jupiter's `function_events[].state_changes`. Datadog has call-level infrastructure logs (ASR, TTS, function executions, errors) but NOT the agent's state machine. Use DD for "what happened at the system level" and Jupiter for "what did the agent decide."

### Use conv-debugger for call diagnostics
The `conv-debugger` script fetches both Jupiter diagnostics and Datadog logs in one command. Pass it a Studio conversation URL and it auto-detects region, account, project, and call SID.

### For VAD/ASR timing, use raw Datadog logs
The structured diagnostic scripts filter out VAD/ASR events. For interruption debugging or barge-in latency, query Datadog directly and look for: `received VAD event`, `user started talking`, `user stopped talking`, `barge-in detected`, `media item was canceled`, `SmartTurn inference`.

### Don't skip diagnostics because auth expired
When polyctx auth expires mid-workflow, re-authenticate and continue. Don't skip the debugging step. If a tool is broken, fix the tool — don't skip the work.

---

## Prompting vs Code

### Prefer prompting over programmatic special cases
When you need to handle edge cases in agent behavior, add guidance to the step prompt instead of writing code. The LLM handles nuance better than hard-coded logic.

**Wrong:**
```python
if not new_address.get("postcode") and original_address.get("postcode"):
    return "Please confirm the postcode..."  # Hard-coded special case
```

**Right:** Add to the step prompt:
```
IMPORTANT: If the user provides a corrected address but doesn't mention 
certain fields (like the postal code), confirm those fields before storing.
```

### Function returns override step prompts
If you add prompting to a step YAML but the behavior doesn't change, check what the function is returning. A function that returns "Ask the user which plan they want" will override your step prompt's instructions. Fix: add guidance to the function return preamble too.

**Real example:** Added prompting to `confirm_plan_type.yaml` to check conversation history for plan names. It still asked "which plan?" because `get_balance.py` was returning: `"Tell the user they have multiple plans: X, Y. Ask which plan they would like the balance for."` The function's explicit instruction won.

### Belt-and-suspenders is okay
Sometimes you want both: prompting for the common case + code as a fallback. But lead with prompting.

### Fix problems at the right abstraction layer
When ASR misinterprets words during DTMF-enabled steps (e.g., "sure" heard as digits), the fix is ASR biasing (`custom_keywords`), not step prompting. Prompting can't fix what the speech recognizer doesn't hear. Identify which layer the problem lives at and fix it there.

---

## conv.state & Functions

### Use `if conv.state.x`, not `getattr`
`conv.state` returns `None` for unset attributes — no `AttributeError`. So `if conv.state.attribute` works fine. No need for `if getattr(conv.state, 'attribute', None)`.

### conv.exit_flow doesn't work in nested function calls
`conv.exit_flow` does NOT work in a function that is called by another function within a step. If you need to exit a flow from a nested function, return an exit flow transition explicitly. Without this, KB functions won't be shown to the LLM after the flow step.

### Returning `{"utterance": ...}` ends the turn
Returning a dict with `utterance` key from a function ends the turn (prevents the LLM from re-calling the function in a loop). Returning a plain string goes back into the LLM loop. This distinction matters when you're debugging infinite function-call cycles.

### Test before pushing, especially iterative fixes
One tested commit beats five untested ones. I once pushed 8+ commits in rapid succession trying to fix a per-turn guard — each one introduced a new bug. The code owner had to fix the PR herself. Run `ad chat`, verify the behavior, then push.

---

## Git & PRs

### Branch naming: `<YourName>/<project_id>/<type>/<description>`
Use the `project_id` from `project.yaml` (the folder name under the account), NOT the account_id. Examples: `YourName/wex-usp/fix/balance-flow`, `YourName/apple-maps-euwp/feat/hours-collection`.

### PR title uses project_id too
`fix(wex-usp): handle denied claims` — NOT `fix(wex-us): ...`

### Never use `git add -A` blindly
Use `git add <specific-files>` to avoid grabbing unrelated changes. I once created an 8000+ line PR because `git add -A` pulled in an entire unrelated project directory.

### Always update PR descriptions after pushing
Reviewers look at the PR description first. Stale descriptions waste everyone's time. After pushing, run `gh pr edit <number> --body "..."`.

### Don't reference ticket numbers in comments
Comments should explain the "why" of the code, not be tied to specific tickets. Tickets get closed; code lives on.

### Rebase over merge on active branches
When `main` is very active (constant Agent Studio webhook syncs), merge commits fall behind immediately. Use `git rebase` onto latest main instead of repeated `git merge main`.

### Conventional commits
```
feat(wex-usp): add claim status deflection
fix(apple-maps-euwp): handle missing postcode in address update
refactor(pge-usp): extract PERSON metric to utility function
```

---

## Region & Environment

### Region → venv mapping
| Project Suffix | Region | Venv | Datadog Site |
|---------------|--------|------|-------------|
| `-us`, `-usp` | us-1 | `.venv-us-1` | US (`api.datadoghq.com`) |
| `-uk`, `-ukp` | uk-1 | `.venv-uk-1` | EU (`api.datadoghq.eu`) |
| `-euw`, `-euwp` | euw-1 | `.venv-euw-1` | EU (`api.datadoghq.eu`) |

Always activate the correct venv before running `ad chat` or any CLI commands.

### Test data rules
- ✅ Use data from `sandbox` or `pre-release` calls
- ❌ NEVER use data from `live` environment calls
- If you lack test data, ask for it

---

## General Principles

### "I don't know" > wrong causal chain
When you don't know why something broke, say so. Don't invent a plausible-sounding explanation. A wrong explanation wastes debugging time and erodes trust.

### Understand semantic structure before refactoring
Don't just pattern-match syntax. "Username or password, or locked out?" is 2 categories (forgot login details vs locked out), not 3 separate options. Before refactoring any question or logic, understand what the options mean to users.

### Review the full error before pushing a fix
Make sure your fix addresses ALL aspects of the error. I once fixed a validation issue but missed the root cause (missing `model` field on a provider override). Read the entire error, fix everything, then push.

### Don't hard-code special cases with string matching
If you find yourself writing `if x == "specific_value"`, step back. There's usually a more general solution — a pattern, a config, or a prompt.

---

*Last updated: 2026-03-24. Add your own gotchas as you discover them.*
