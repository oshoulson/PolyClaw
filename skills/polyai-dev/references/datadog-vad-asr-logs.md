---
description: Guide for investigating VAD, ASR, and turn-taking logs in Datadog across goose, audio-service, and related services
---

# Decoding VAD / ASR / Turn-Taking Logs in Datadog

## Key Services and What They Log

| Service | Role | Key Log Messages |
|---------|------|-----------------|
| `goose` | Orchestrates the streaming conversation state machine; decides per-turn listen config including VAD | `"listen config"`, `"collect user input: received speech end event"`, `"state transition"`, `"received media event"` |
| `audio-service` | Receives ASR/VAD config from goose, resolves it against dynamic config, runs transcription | `"applied dynamic config"`, `"init transcriber: streaming model with built-in VAD"`, `"Measured vad latency"`, `"Speech end detected"`, `"Final streaming transcription result"` |
| `asr_evaluator` | Runs the actual Silero VAD model for evaluation | `"starting streaming VAD"` |
| `outbound-caller-app` | Initiates outbound calls; logs the call_sid creation | Response Data with `call_sid` |

## Important: Use Flex Storage

Backend service logs (`goose`, `audio-service`) are typically only in **Flex storage**, not standard indexed logs. Always add `storage_tier: "flex_and_indexes"` or select "Flex Logs" in the Datadog UI. Without this, searches return zero results.

## Finding Logs for a Specific Conversation

The conversation/call ID (e.g. `OUT-xxx` or `KA-xxx`) is stored as `@call_sid` in both `goose` and `audio-service`. Use:

```
service:goose @call_sid:<CALL_ID>
service:audio-service @call_sid:<CALL_ID>
```

Both services also carry `@project_id`, `@account_id`, `@turn_number`, and `@correlation_id`.

## VAD Config: Where It's Set and How It Flows

### 1. Goose "listen config" (the source of truth per turn)

**Query:** `service:goose "listen config" @call_sid:<CALL_ID>`
**Source file:** `streaming/states.go:130`

This log fires at the start of each listen phase (when goose enters idle state and begins listening for user speech). It contains the full listen configuration:

- **VAD end window:** `listen.config.speech.transcribers.ASRLibConfigs[].vad_config.end_window`
  - Encoded as a protobuf Duration: `{seconds: N, nanos: N}`
  - Example: `{seconds: 1, nanos: 2e+08}` = 1200ms
  - This is the silence duration after speech that triggers end-of-turn
- **Smart VAD:** `listen.config.speech.smart_vad`
  - `enabled`: whether the LLM-based VAD extension is active
  - `max_extensions`: how many times smart VAD can extend the listening window
  - `max_extension_duration`: max total extension time
  - `extra_latency`: additional latency budget
- **Barge-in config:** `listen.config.barge_in` (enabled, min_words, min_stability, etc.)
- **Timeouts:** `listen.config.initial_timeout`, `listen.config.hard_timeout`
- **ASR provider config:** `listen.config.speech.transcribers.ASRLibConfigs[].transcription_config` (language, provider, fields, speech_contexts)

### 2. Audio-service "applied dynamic config" (what actually gets applied)

**Query:** `service:audio-service "applied dynamic config" @call_sid:<CALL_ID>`
**Source file:** `configuration/resolver.go:67`

This log fires once per streaming transcription request (one per turn). It shows:

- **`original`**: the raw config sent by goose to audio-service
  - `original.vad_config.stop_history` — VAD end in milliseconds
  - `original.vad_config.start_history` — VAD start in milliseconds
  - `original.vad_config.stop_threshold`, `start_threshold`
- **`resolved`**: the config after dynamic resolution (may differ if overrides are in place)
  - Same structure as `original`
  - Also contains the resolved ASR provider (`resolved.provider`: google, openai, riva)
  - And the resolved model (`resolved.model`: latest_short, gpt-4o-transcribe, phone_call, poly-latency, etc.)

**Mapping between goose and audio-service VAD values:**
- Goose `end_window: {seconds: 1, nanos: 2e+08}` → audio-service `stop_history: 1200` (milliseconds)
- The conversion is: `(seconds * 1000) + (nanos / 1_000_000)` = ms

### 3. Audio-service "starting streaming VAD" (Silero VAD params)

**Query:** `service:audio-service "starting streaming VAD" @call_sid:<CALL_ID>` or same for `service:asr_evaluator`
**Source file:** `silero/silero.go:350`

Only appears when using Silero VAD (not for OpenAI's built-in VAD). Shows low-level VAD parameters:

- `vad.stop_history` — in **nanoseconds** (e.g. `1.6e+09` = 1600ms)
- `vad.start_history` — in **nanoseconds** (e.g. `1.5e+08` = 150ms)
- `vad.start_threshold`, `vad.stop_threshold` — probability thresholds
- `vad.window_size`, `vad.sample_rate`

## Turn-Taking State Machine (Goose)

The goose streaming state machine cycles through these states per turn:

```
idleState → (user speaks) → executingState → speakingState → turnDoneState → idleState
```

Filter with: `service:goose "state transition" @call_sid:<CALL_ID>`

Key attributes: `state` (current), `next_state` (target), `turn_number`

The `"listen config"` log fires during the idle→idle transition (when goose sets up listening). The `"collect user input: received speech end event"` log fires when VAD detects end of speech, showing the final transcript in `listen.result.text`.

## Useful Compound Queries

**All VAD/ASR config for a call (chronological):**
```
@call_sid:<CALL_ID> ("listen config" OR "applied dynamic config" OR "starting streaming VAD")
```

**All transcription results for a call:**
```
service:audio-service @call_sid:<CALL_ID> "Final streaming transcription result"
```
Look at `asr.result.transcript`, `asr.result.confidence`, `asr.config.provider`, `asr.config.model`.

**Speech end reasons:**
```
service:audio-service @call_sid:<CALL_ID> "Speech end detected"
```
Look at `asr.speech_end.reason` (e.g. "final result", "vad_end").

**All services touching a call:**
```
@call_sid:<CALL_ID> -service:jupiter-ui
```
(Exclude jupiter-ui to filter out browser-side Studio UI logs.)

## Common Gotchas

- **Units vary by service:** goose uses protobuf Duration (`{seconds, nanos}`), audio-service `applied dynamic config` uses milliseconds, Silero VAD logs use nanoseconds.
- **`stop_history` vs `end_window`:** Same concept, different names. `stop_history` (audio-service) = `end_window` (goose) = how long silence must persist to trigger end-of-turn.
- **OpenAI transcribe has built-in VAD:** When `resolved.provider: openai` and `resolved.model: gpt-4o-transcribe`, the message `"init transcriber: streaming model with built-in VAD"` appears. In this case Silero VAD is NOT used — the `stop_history` is still sent but the model handles VAD internally.
- **`polyff.use_asr_lib`:** When `"true"`, the new ASR lib path is used. When `"false"`, the legacy path with separate `config` protobuf field is used (you'll see `config: riva_config:{...} vad_config:{vad_end:N}` as a string rather than structured `original`/`resolved`).
- **Turn numbering differs:** Goose and audio-service may count turns slightly differently (goose counts from the conversation start including the greeting turn; audio-service counts from its first streaming request).
