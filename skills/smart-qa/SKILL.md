---
name: smart-qa
description: Run PolyAI's Smart QA automated testing framework against agent projects. Use when asked to "test the agent", "run Smart QA", "write test cases", "run QA", "check if the fix works", or when validating PRs with automated tests. Covers YAML test writing, execution (voice + chat), result interpretation, and common pitfalls.
---

# Smart QA

PolyAI's automated testing framework for GenAI agent projects. Runs test conversations against deployed agents, then uses LLM-as-a-judge to evaluate whether the agent behaved correctly.

**Location:** `~/poly_core/src/agent_v3/smart_qa/`

---

## Quick Start (Chat Channel — Recommended)

Chat channel is fastest. No AWS, no phone numbers, runs in seconds.

```bash
cd ~/poly_core/src && source .venv-us-1/bin/activate

# Ensure polyctx token is fresh (expires every ~15 min)
bazel run //devops/polyctx -- profile us-1

poly smart_qa run_local tests.yaml --output ./results --verbose
```

### Minimal Test YAML

```yaml
config:
  cluster: us-1
  account_id: my-account
  project_id: my-project
  channel: chat
  environment: sandbox
  language: en-US
  concurrent_calls: 5

tests:
  - name: greeting_test
    scenario: |
      You are calling to check your account balance.
      When asked for your account number, say 12345.
    expected: |
      PASS: Agent greets the user and asks how it can help.
```

---

## Environment Setup

### Chat Channel (Simple)

Only needs:
1. **polyctx token** — `bazel run //devops/polyctx -- profile <region>`
2. **Correct venv** — `source .venv-us-1/bin/activate` (or `-uk-1` / `-euw-1`)
3. **OpenAI base URL** — `export OPENAI_BASE_URL=https://gb.api.openai.com/v1`

### Voice Channel (Full Setup)

Voice needs everything chat needs, plus:

4. **AWS MFA credentials** — voice uses Secrets Manager
   ```bash
   # Automated via 1Password:
   ~/.openclaw/bin/refresh-bedrock-mfa.sh
   
   # Or manual:
   aws sts get-session-token --serial-number <mfa-arn> --token-code <code>
   # Write to [mfa] profile in ~/.aws/credentials
   ```

5. **Unset gateway env vars** — OpenClaw gateway sets vars that block normal AWS resolution:
   ```bash
   unset AWS_CONFIG_FILE AWS_SHARED_CREDENTIALS_FILE AWS_BEDROCK_SKIP_AUTH \
     AWS_BEARER_TOKEN_BEDROCK AWS_ENDPOINT_URL_BEDROCK_RUNTIME AWS_BEDROCK_FORCE_HTTP1
   export AWS_PROFILE=mfa AWS_DEFAULT_REGION=us-east-1
   ```

6. **Phone number** — voice tests MUST have `to_number` in config:
   ```yaml
   config:
     to_number: "+13203011849"   # Example sandbox number
   ```

### Complete Voice Run Command

```bash
cd ~/poly_core/src && source .venv/bin/activate && \
  unset AWS_CONFIG_FILE AWS_SHARED_CREDENTIALS_FILE AWS_BEDROCK_SKIP_AUTH \
    AWS_BEARER_TOKEN_BEDROCK AWS_ENDPOINT_URL_BEDROCK_RUNTIME AWS_BEDROCK_FORCE_HTTP1 && \
  export AWS_PROFILE=mfa AWS_DEFAULT_REGION=us-east-1 \
    OPENAI_BASE_URL=https://gb.api.openai.com/v1 && \
  poly smart_qa run_local tests.yaml --output ./results --verbose
```

---

## Writing Tests

### Test Structure

```yaml
tests:
  - name: booking_happy_path          # Unique identifier
    scenario: |                        # Instructions for simulated caller
      You are calling to book a table for 2 tomorrow at 7pm.
      When asked, give your name as John Smith, phone 07455701126.
      Confirm the booking when the agent reads back details.
    expected: |                        # Pass/fail criteria for LLM judge
      PASS: Agent confirms booking with date/time, party size, and name.
    assertions: |                      # Deterministic checks (optional)
      function(create_booking, party_size=2)
      function(create_booking, name~=Smith)
```

### Scenario Tips
- Write as if briefing a person: "You are calling to..."
- One intent per test — keep scenarios simple
- Give explicit answers: "When asked for your name, say John Smith"
- Use `manner: normal` (default) — `succinct` can be too terse for complex flows

### Assertion Syntax

```
function(name)                     # Function was called
function(name, arg=value)          # Called with exact arg value
function(name, arg=ANY)            # Called with arg present (any value)
function(name, arg~=substring)     # Called with arg containing substring
~function(name)                    # Function was NOT called
metric(KEY=value)                  # Metric has specific value
metric(KEY)                        # Metric exists (any value)
~metric(KEY)                       # Metric was NOT set
```

### Variants (Multi-language / Multi-config)

```yaml
# variants.yaml
variant_config:
  - name: en-US
    to_number: "+13307783005"
  - name: fr-FR
    to_number: "+33123456789"

variant_map:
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

---

## Interpreting Results

### Result File

Results written to `<output_dir>/results.json`:
```json
{
  "summary": { "total": 10, "passed": 8, "failed": 2 },
  "tests": [
    {
      "name": "booking_happy_path",
      "passed": true,
      "fail_reason": null,
      "reasoning": "Agent confirmed booking with all required details.",
      "conversation_id": "conv-abc-123",
      "assertions": { "passed": true, "details": [...] }
    }
  ]
}
```

### Fail Reasons (Priority Order)

| Fail Reason | What It Means | Action |
|-------------|--------------|--------|
| `SCENARIO_NOT_COMPLETED` | Conversation ended before flow completed | Simplify scenario, check for DTMF requirement |
| `ASR` | Speech recognition error | Not applicable for chat channel |
| `USER_BEHAVIOUR` | Simulated caller went off-script | Rewrite scenario to be clearer |
| `AGENT_BEHAVIOUR` | Agent took wrong action | **Real bug** — investigate |
| `FUNCTION_CALL_MISSING` | Expected function not called | Check flow logic |
| `FUNCTION_CALL_ARGUMENT` | Function called with wrong args | Check function implementation |
| `FUNCTION_CALL_ERROR` | Function errored during call | Check sandbox config vs real bug |

### Common False Negatives

- **`ASSERTION_FAILED` with "expected outcome was achieved"** — LLM eval passed but a deterministic assertion failed. Usually sandbox data issue (e.g., `metric(AUTHENTICATED)` fails because sandbox doesn't have real account data). Count as effective pass.
- **`SCENARIO_NOT_COMPLETED` on DTMF tests** — Smart QA's simulated caller can't press keypad buttons. Use real phone calls for DTMF testing.

---

## Gotchas

### polyctx tokens expire every ~15 minutes
Refresh right before starting a run. If a voice run takes >15 min, the token may expire for later test retrievals.

If Smart QA says expired but `polyctx` says "still valid":
```bash
rm ~/.polyctx/token-platform-us-1
cd ~/poly_core/src && bazel run //devops/polyctx -- profile us-1
```

### Can't test DTMF via Smart QA
The simulated caller is voice-only — can't physically press keypad buttons. Tests requiring DTMF input will get `SCENARIO_NOT_COMPLETED`. Use real phone calls for DTMF testing.

### Sandbox may lack real backend data
Assertions on metrics that depend on real data (like `AUTHENTICATED`) will fail in sandbox. Use LLM eval expectations instead, or skip those assertions for sandbox runs.

### Voice calls take 30-200s each
With 5 concurrent, 16 tests take ~10 minutes. Chat channel runs in seconds — use it for iteration.

### Branch testing
Set `environment: <branch-id>` in YAML config. Requires the branch to be deployed first (`ad push`). Runner auto-fetches artifact versions from Sourcerer API and uses draft mode.

---

## Channel Comparison

| | Chat | Voice |
|---|---|---|
| **Speed** | Seconds | 30-200s per call |
| **Setup** | polyctx only | polyctx + AWS MFA + phone number |
| **Tests** | Agent logic, function calls, flows | Full E2E (ASR, TTS, DTMF) |
| **Best for** | Fast iteration, PR validation | Final validation, ASR issues |

**Recommendation:** Use `channel: chat` + `environment: sandbox` for development. Switch to voice only for final validation or ASR-specific debugging.

---

## Evaluation System

Two layers:
1. **LLM evaluation** (GPT-5.1) — judges pass/fail with structured reasoning and fail reasons
2. **Deterministic assertions** — exact checks on function calls and metrics

Both run on every test. A test passes only if BOTH pass. Use assertions for precision ("did `create_booking` get called with `party_size=2`?") and LLM eval for intent ("did the agent handle the booking correctly?").

---

## Workflow: Testing a PR

1. Write YAML test file targeting the scenarios your PR affects
2. Set `environment: sandbox` (or your branch ID for branch testing)
3. Run with `channel: chat` first for fast feedback
4. Fix any failures, re-run
5. Optional: run with `channel: voice` for final E2E validation
6. Include test results in PR description

---

## Reference

For full API details, test format spec, and architecture: see [Smart QA Reference](references/smart-qa-reference.md)
