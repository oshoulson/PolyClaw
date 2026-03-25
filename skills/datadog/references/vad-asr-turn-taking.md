# VAD / ASR / Turn-Taking Debugging in Datadog

Guide for investigating voice latency, interruption issues, barge-in problems, and turn-taking behavior using Datadog logs.

---

## Key Services

| Service | Role | What It Logs |
|---------|------|-------------|
| `goose` | Streaming conversation state machine; decides per-turn listen config including VAD | Listen config, speech end events, state transitions |
| `audio-service` | Receives ASR/VAD config from goose, resolves it, runs transcription | Applied dynamic config, VAD latency, transcription results |
| `asr_evaluator` | Runs Silero VAD model | Streaming VAD params |
| `outbound-caller-app` | Initiates outbound calls | Call SID creation |

## ⚠️ Use Flex Storage

Backend logs (`goose`, `audio-service`) are typically only in **Flex storage**, not standard indexed logs. Always add `storage_tier: "flex_and_indexes"` or select "Flex Logs" in the Datadog UI. Without this, searches return zero results.

---

## Finding Logs for a Call

```
service:goose @call_sid:<CALL_ID>
service:audio-service @call_sid:<CALL_ID>
```

Both services carry `@project_id`, `@account_id`, `@turn_number`, and `@correlation_id`.

---

## VAD Config: Where It's Set and How It Flows

### 1. Goose "listen config" (source of truth per turn)

**Query:** `service:goose "listen config" @call_sid:<CALL_ID>`

Fires at the start of each listen phase. Contains:
- **VAD end window:** `listen.config.speech.transcribers.ASRLibConfigs[].vad_config.end_window`
  - Protobuf Duration: `{seconds: 1, nanos: 2e+08}` = 1200ms
  - This is the silence duration after speech that triggers end-of-turn
- **Smart VAD:** `listen.config.speech.smart_vad` (enabled, max_extensions, max_extension_duration)
- **Barge-in:** `listen.config.barge_in` (enabled, min_words, min_stability)
- **Timeouts:** `listen.config.initial_timeout`, `listen.config.hard_timeout`
- **ASR provider:** language, provider, speech_contexts

### 2. Audio-service "applied dynamic config" (what actually runs)

**Query:** `service:audio-service "applied dynamic config" @call_sid:<CALL_ID>`

Fires once per turn. Shows:
- **`original`**: raw config from goose (`stop_history` in ms, `start_history` in ms)
- **`resolved`**: config after dynamic resolution (may differ with overrides)
- **Resolved ASR provider** and **model** (google, openai, riva / gpt-4o-transcribe, etc.)

### 3. Silero VAD params

**Query:** `service:audio-service "starting streaming VAD" @call_sid:<CALL_ID>`

Only appears when using Silero VAD (not OpenAI's built-in). Shows:
- `vad.stop_history` — in **nanoseconds** (e.g. `1.6e+09` = 1600ms)
- `vad.start_history`, `vad.start_threshold`, `vad.stop_threshold`

---

## Unit Conversion Cheat Sheet

| Service | Field | Unit | Example |
|---------|-------|------|---------|
| goose | `end_window` | protobuf Duration `{seconds, nanos}` | `{1, 2e+08}` = 1200ms |
| audio-service | `stop_history` (applied dynamic config) | milliseconds | `1200` = 1200ms |
| audio-service | `stop_history` (Silero VAD) | nanoseconds | `1.6e+09` = 1600ms |

**Conversion:** goose → ms: `(seconds * 1000) + (nanos / 1_000_000)`

---

## Turn-Taking State Machine

```
idleState → (user speaks) → executingState → speakingState → turnDoneState → idleState
```

**Query:** `service:goose "state transition" @call_sid:<CALL_ID>`

Key attributes: `state` (current), `next_state` (target), `turn_number`

---

## Useful Queries

### All VAD/ASR config for a call
```
@call_sid:<CALL_ID> ("listen config" OR "applied dynamic config" OR "starting streaming VAD")
```

### All transcription results
```
service:audio-service @call_sid:<CALL_ID> "Final streaming transcription result"
```
Look at: `asr.result.transcript`, `asr.result.confidence`, `asr.config.provider`, `asr.config.model`

### Speech end reasons
```
service:audio-service @call_sid:<CALL_ID> "Speech end detected"
```
Look at: `asr.speech_end.reason` ("final result", "vad_end")

### Barge-in events
```
service:goose @call_sid:<CALL_ID> ("barge-in detected" OR "media item was canceled" OR "sending clear command")
```

### Interruption debugging
```
service:goose @call_sid:<CALL_ID> ("ignoring speech event while not listening" OR "SmartTurn inference" OR "user started talking" OR "user stopped talking")
```

### All services touching a call
```
@call_sid:<CALL_ID> -service:jupiter-ui
```

---

## Common Latency Issues

### Agent feels slow to respond
1. Check `"listen config"` → VAD end window. High values (>1200ms) mean longer silence before turn ends.
2. Check `"applied dynamic config"` → `resolved.model`. Some ASR models add more latency.
3. Check `"state transition"` timing: `idleState → executingState` (how long did the agent think?)
4. Check Smart VAD extensions — each extension adds latency waiting for more speech.

### Agent cuts off the user
1. Check VAD end window — too low (<800ms) triggers premature end-of-turn.
2. Check barge-in config — `min_words` too low allows accidental barge-in.
3. Look for `"ignoring speech event while not listening"` — means goose heard speech but wasn't in listening state.

### User's words get misheard
1. Check `"Final streaming transcription result"` → `asr.result.transcript` vs what was said.
2. Check ASR provider/model — some handle accents, DTMF, or background noise better.
3. Check for `custom_keywords` / `speech_contexts` in the listen config — ASR biasing helps with domain-specific terms.

### DTMF interference with speech
When DTMF is enabled alongside speech, ASR can misinterpret spoken words as digits. Fix with ASR biasing (`custom_keywords`), not step prompting.

---

## Gotchas

- **OpenAI transcribe has built-in VAD** — when using `gpt-4o-transcribe`, Silero VAD logs won't appear. The model handles VAD internally.
- **`stop_history` vs `end_window`** — same concept, different names across services.
- **Turn numbering differs** — goose counts from conversation start (including greeting); audio-service counts from first streaming request.
- **`polyff.use_asr_lib`** — when `"false"`, the legacy ASR path is used with a different log format (string config rather than structured `original`/`resolved`).
- **Flex storage only** — if your query returns nothing, you probably forgot to select Flex Logs.
