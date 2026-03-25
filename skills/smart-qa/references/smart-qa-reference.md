# Smart QA Reference

*Compiled 2026-03-12 from PR #40187, poly_core source, and Slack thread discussion.*

## What Is Smart QA?

Smart QA is PolyAI's automated testing framework for GenAI agent projects. It runs test conversations against deployed agents (via voice calls or chat), then uses LLM-as-a-judge to evaluate whether the agent behaved correctly.

**Location:** `~/poly_core/src/agent_v3/smart_qa/`

## Architecture Overview

### Pipeline Stages
1. **Test Definition** — Tests defined in Google Sheets (current) or YAML files (new `run_local`)
2. **Execution** — Conversations launched via voice (outbound calls) or chat (Jupiter Chat API)
3. **Retrieval** — Conversation data retrieved after completion (function events, metrics, turns)
4. **Evaluation** — Two evaluation layers:
   - **Deterministic assertions** — Function call/metric checks (exact match, substring, presence)
   - **LLM evaluation** — GPT-5.1 judges pass/fail with structured fail reasons
5. **Reporting** — Results written to Google Sheets, CSV, or JSON (local runner)

### Key Files
| File | Purpose |
|------|---------|
| `smart_qa_cli.py` | CLI entry point: `poly smart_qa run` (web UI), `poly smart_qa run --cli`, `poly smart_qa run_local` |
| `execution_manager.py` | Orchestrates test launch → retrieval → evaluation → upload (interleaved/concurrent) |
| `local_runner.py` | **(PR #40187, not yet merged)** YAML-based local runner for AI agents |
| `llm_evaluator.py` | LLM-as-a-judge evaluation (OpenAI GPT-5.1 primary, Azure OpenAI fallback) |
| `assertions.py` | Deterministic assertion engine for function calls and metrics |
| `results_handler.py` | Conversation retrieval from Jupiter API + results formatting |
| `api_client.py` | HTTP clients for PolyAI Outbound API and Jupiter Chat API |
| `sheet_handler.py` | Google Sheets read/write, test case parsing, variant expansion |
| `auth.py` | polyctx token loading/validation |
| `call_diagnostics.py` | Per-test diagnostic markdown generation |
| `JUPITER_CHAT_API.md` | Full API reference for the Chat channel |

## How to Run Smart QA

### Current: Web UI (recommended for humans)
```bash
# Activate correct venv for the region
source ~/poly_core/.venv-us-1/bin/activate  # or .venv-uk-1 / .venv-euw-1

# Start web UI
poly smart_qa run --cluster us-1

# With pre-filled params
poly smart_qa run --cluster us-1 --account_id my-account --project_id my-project --channel chat
```

### Current: CLI Mode
```bash
poly smart_qa run --cli \
  --cluster us-1 \
  --account_id my-account \
  --project_id my-project \
  --sheet_id <google_sheet_id> \
  --channel chat \
  --chat_client_env sandbox
```

### New: Local Runner (PR #40187 — for AI agents)
```bash
# Quiet mode (agent-friendly) — only prints results file path
poly smart_qa run_local tests.yaml

# With options
poly smart_qa run_local tests.yaml --output ./my_results --filter "booking_*"

# Verbose (human-readable)
poly smart_qa run_local tests.yaml --verbose
```

**Exit codes:** `0` = all pass, `1` = failures, `2` = execution error

## Writing Tests

### YAML Format (Local Runner)
```yaml
config:
  cluster: us-1                # euw-1 | uk-1 | us-1
  account_id: my-account
  project_id: my-project
  channel: chat                # voice | chat | webchat (chat recommended for agents)
  environment: sandbox         # sandbox | pre-release | live | <branch-id>
  language: en-US
  concurrent_calls: 10
  manner: normal               # succinct | normal | verbose
  variant_file: variants.yaml  # Optional: path to variant config file

tests:
  - name: booking_happy_path
    scenario: |
      You are calling to book a table for 2 tomorrow at 7pm.
      When asked, give your name as John Smith, phone 07455701126.
      Confirm the booking when the agent reads back details.
    expected: |
      PASS: Agent confirms booking with date/time, party size, and name.
    assertions: |
      function(create_booking, party_size=2)
      function(create_booking, name~=Smith)
```

### Google Sheets Format
Required columns:
- `topic` — Test case name/identifier
- `scenario` — User instructions/utterances for the test
- `expected` — Expected outcome or behavior

Optional columns:
- `to_number` — Phone number in E.164 format (voice channel)
- `language` — Language code (e.g., en-US)
- `assertions` — Deterministic assertions (function/metric checks)

### Test Fields Explained

**scenario:** Instructions for the simulated user. Written as if briefing a person:
- "You are calling to check your account balance"
- "When asked for your account number, say 12345"
- "If the agent asks to confirm, say yes"

**expected:** What the agent should do. Written as pass/fail criteria:
- "PASS: Agent provides the account balance"
- "Agent should transfer to billing department"
- "Agent confirms booking with all details"

**assertions:** Deterministic checks (complement LLM evaluation):
```
function(name)                     # Function was called
function(name, arg=value)          # Function called with exact arg
function(name, arg=ANY)            # Function called with arg present
function(name, arg~=substring)     # Function called with arg containing substring
~function(name)                    # Function was NOT called
metric(KEY=value)                  # Metric has specific value
metric(KEY)                        # Metric exists (any value)
~metric(KEY)                       # Metric was NOT set
```

## Evaluation System

### LLM Evaluation (llm_evaluator.py)
Uses GPT-5.1 with structured JSON output. Evaluates:
- **passed:** true/false
- **reasoning:** 2-3 sentence explanation
- **fail_reason:** One of (in priority order):
  1. `SCENARIO_NOT_COMPLETED` — Conversation ended before flow could complete
  2. `ASR` — Speech recognition error prevented success
  3. `USER_BEHAVIOUR` — Simulated user deviated from scenario
  4. `AGENT_BEHAVIOUR` — Agent took wrong action
  5. `FUNCTION_CALL_MISSING` — Expected function not called
  6. `FUNCTION_CALL_ARGUMENT` — Function called with wrong args
  7. `FUNCTION_CALL_ERROR` — Function failed/errored
- **turns_with_issues:** Array of turn indices with friction (even for passing tests)

### Deterministic Assertions (assertions.py)
Pure functional — no I/O. Checks function events and metrics from conversation data. Used alongside LLM eval for precise checks (e.g., "did `create_booking` get called with `party_size=2`?").

### Failure Analysis
After all tests run, `analyze_failures()` groups similar failures and identifies patterns (uses LLM).

## Variants

### Separate variant file (YAML)
```yaml
# variants.yaml
variant_config:
  - name: en-US
    to_number: "+13307783005"    # Optional (voice only)
  - name: fr-FR
    to_number: "+33123456789"

variant_map:                     # Variable values per variant
  - name: en-US
    language: English
    greeting: Hello
  - name: fr-FR
    language: French
    greeting: Bonjour
```

Tests use `{{variable}}` placeholders:
```yaml
tests:
  - name: greeting_test
    scenario: Say {{greeting}} in {{language}}
    expected: Agent responds in {{language}}
```

## Authentication

| Auth | What | When Needed |
|------|------|-------------|
| polyctx token | API calls to Jupiter, Sourcerer | Always |
| AWS credentials | Outbound token (voice), OpenAI key | Voice channel, LLM eval |
| Google Sheets | Sheet read/write | Web UI / CLI mode only (not local runner) |

**Auth check:** Local runner validates polyctx token before running and fails fast with actionable error.

## Channel Options

| Channel | How | Best For |
|---------|-----|----------|
| `voice` | Outbound phone calls via PolyAI Outbound API | Full end-to-end voice testing (ASR, TTS) |
| `chat` | Jupiter Chat API (text) | Fast iteration, no AWS needed, agent-friendly |

**Recommendation for AI agents:** Use `channel: chat` + `environment: sandbox`

## Jupiter Chat API

Base URL: `https://jupiter-api.{cluster}.polyai.app/api/v1/accounts/{account_id}/projects/{project_id}`

Key endpoints:
- `POST /chat` — Start conversation (returns greeting)
- `POST /chat/{conversation_id}` — Send message (returns agent response)
- `POST /draft/chat` — Start draft conversation (for branch testing)

Response includes: `conversation_id`, `response`, `metadata` (state, metrics, function_events, flow/step info, node_trace)

## JSON Output (Local Runner)

```json
{
  "summary": {
    "total": 2, "passed": 1, "failed": 1, "skipped": 0,
    "duration_seconds": 45.2
  },
  "tests": [
    {
      "name": "booking_happy_path",
      "passed": true,
      "fail_reason": null,
      "reasoning": "Agent confirmed booking with all required details.",
      "conversation_id": "conv-abc-123",
      "conversation_history": "Agent: Welcome!\nUser: I'd like to book...",
      "duration_seconds": 22,
      "turns_count": 8,
      "metrics": {"CALL_DURATION": "22", "INTENT": "booking"},
      "function_calls": "create_booking(party_size=2, name=John Smith)",
      "assertions": {
        "passed": true,
        "details": [
          {"assertion": "function(create_booking, party_size=2)", "passed": true}
        ]
      },
      "diagnostics_file": "diagnostics/booking_happy_path.md",
      "error": null
    }
  ],
  "failure_analysis": "1/2 tests failed. ...",
  "diagnostics_dir": "smart_qa_results_2026-03-12_14-30/diagnostics"
}
```

## Practical Lessons (from actual runs, 2026-03-23)

### Environment Setup Checklist (Voice Channel)

Before running `poly smart_qa run_local` with `channel: voice`, you need ALL of these:

1. **polyctx token** — `polyctx profile us-1` (expires every ~15 min!)
   - If Smart QA says expired but polyctx says "still valid", delete the token file and re-auth:
     ```bash
     rm ~/.polyctx/token-platform-us-1
     cd ~/poly_core/src && bazel run //devops/polyctx -- profile us-1
     ```
   - This triggers a device code flow — need browser approval

2. **AWS MFA credentials** — Voice channel needs Secrets Manager access, which requires MFA
   - Use 1Password CLI for automated TOTP: `op item get 'AWS CURRENT' --totp`
   - Run the MFA refresh script: `~/.openclaw/bin/refresh-bedrock-mfa.sh`
   - Or manually get session token and write to `[mfa]` profile in `~/.aws/credentials`
   - **MFA sessions last 12 hours** — only need to do this once per day

3. **Unset gateway env vars** — OpenClaw gateway sets `AWS_CONFIG_FILE=/dev/null` etc. which blocks normal AWS credential resolution:
   ```bash
   unset AWS_CONFIG_FILE AWS_SHARED_CREDENTIALS_FILE AWS_BEDROCK_SKIP_AUTH \
     AWS_BEARER_TOKEN_BEDROCK AWS_ENDPOINT_URL_BEDROCK_RUNTIME AWS_BEDROCK_FORCE_HTTP1
   export AWS_PROFILE=mfa AWS_DEFAULT_REGION=us-east-1
   ```

4. **OpenAI base URL** — PolyAI's OpenAI key is UK-region, needs `gb.api.openai.com`:
   ```bash
   export OPENAI_BASE_URL=https://gb.api.openai.com/v1
   ```
   Without this, primary OpenAI eval fails with 401 "incorrect regional hostname" — falls back to Azure OpenAI (works but slower)

5. **`to_number`** — Voice tests MUST have a phone number in the YAML config:
   ```yaml
   config:
     to_number: "+13203011849"   # WEX sandbox number
   ```
   Without this, every test fails immediately with `NO_TO_NUMBER`

6. **`awsctx profile default`** — If AWS creds get reset, run:
   ```bash
   cd ~/poly_core/src && bazel run //devops/awsctx -- profile default
   ```

### Complete Run Command
```bash
cd ~/poly_core/src && source .venv/bin/activate && \
  unset AWS_CONFIG_FILE AWS_SHARED_CREDENTIALS_FILE AWS_BEDROCK_SKIP_AUTH \
    AWS_BEARER_TOKEN_BEDROCK AWS_ENDPOINT_URL_BEDROCK_RUNTIME AWS_BEDROCK_FORCE_HTTP1 && \
  export AWS_PROFILE=mfa AWS_DEFAULT_REGION=us-east-1 \
    OPENAI_BASE_URL=https://gb.api.openai.com/v1 && \
  poly smart_qa run_local <yaml_file> \
    --output <output_dir> --verbose
```

### 1Password TOTP Automation
```bash
# Requires tmux session for op CLI (biometric/app approval on first signin)
SOCKET_DIR="${TMPDIR:-/tmp}/openclaw-tmux-sockets"
SOCKET="$SOCKET_DIR/openclaw-op.sock"
SESSION=$(tmux -S "$SOCKET" list-sessions -F "#{session_name}" 2>/dev/null | tail -1)
tmux -S "$SOCKET" send-keys -t "$SESSION":0.0 -- \
  "op item get 'AWS CURRENT' --totp" Enter
```

### Voice Channel Limitations
- **Smart QA can't simulate DTMF keypresses** — the simulated caller is voice-only, can't physically press buttons. Tests that require DTMF input (`asr_sure_after_dtmf_ssn`, etc.) will get `SCENARIO_NOT_COMPLETED`
- **Sandbox may lack real backend data** — `metric(AUTHENTICATED)` assertions fail because sandbox doesn't have real WEX account data. The LLM eval correctly identifies the agent behavior was right, but deterministic assertions fail
- **Calls take 30-200s each** — with 5 concurrent, 16 tests take ~10 minutes total
- **polyctx can expire mid-run** — if a run takes >15 min, token may expire for later test retrievals. Refresh right before starting

### Interpreting Results
- **`ASSERTION_FAILED` with "expected outcome was achieved"** = false negative. The LLM eval passed but a deterministic assertion (usually `metric(AUTHENTICATED)`) failed. Count these as effective passes.
- **`SCENARIO_NOT_COMPLETED`** = the simulated caller couldn't complete the test flow. Often means the scenario is too complex for the caller persona, or requires DTMF.
- **`USER_BEHAVIOUR`** = the simulated caller went off-script. Review the scenario wording.
- **`AGENT_BEHAVIOUR`** = real issue with agent logic. Investigate.
- **`FUNCTION_CALL_ERROR`** = a function errored during the call. Check if it's a sandbox/config issue vs real bug.

### Test Design Tips
- **Keep scenarios simple** — one intent per test, clear step-by-step instructions
- **Use `manner: normal`** — `succinct` can be too terse for complex IDNV flows
- **Don't test DTMF via Smart QA** — use real phone calls for keypad interaction tests
- **Chat channel is faster** — `channel: chat` skips voice/TTS/ASR entirely, runs in seconds vs minutes. Use for logic testing.
- **Sandbox assertions** — avoid asserting on metrics that depend on real backend data (like `AUTHENTICATED`) in sandbox env. Use LLM eval expectations instead.

### Known Numbers
| Project | Number | Notes |
|---------|--------|-------|
| WEX | +13203011849 | Sandbox number |

## Workflow: Writing + Running Tests as an AI Agent

1. **Create YAML test file** with config (cluster, account, project, channel, environment) and test cases
2. **Run:** `poly smart_qa run_local tests.yaml`
3. **Read results:** Parse `results.json` from the output directory
4. **On failure:** Read `diagnostics/{test_name}.md` for detailed conversation data
5. **Iterate:** Fix agent code or test expectations, re-run
6. **Assertions:** Add deterministic assertions for function calls/metrics where precision matters

## Branch Testing

Set `environment: <branch-id>` in YAML config. The runner auto-fetches artifact versions from Sourcerer API and uses draft mode. Requires the branch to be deployed first (`ad push`).

## Key Design Decisions

- **YAML for input** — multi-line scenarios, comments, LLM-friendly editing
- **Quiet by default** — only results path to stdout (keeps agent context clean)
- **Separate diagnostics** — per-test `.md` files avoid bloating JSON output
- **No Google Sheets dependency** — local-only runs don't need Google credentials
- **Fail fast auth** — checks polyctx token before running, clear error with fix command
- **Two-layer evaluation** — deterministic assertions + LLM judge for comprehensive coverage
