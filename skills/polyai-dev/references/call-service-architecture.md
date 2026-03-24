---
description: Architecture of services involved in voice calls - use when debugging calls or looking through call logs
alwaysApply: false
---
# Call Services Architecture

This document describes the services involved during a voice call and their interactions.

## Call Flow Overview

```
1. SIP INVITE → kamailio → connector-service (auth) → asterisk-ecs
2. Audio stream → audio-service → ASR providers → transcription
3. Turn → goose → llemur → llm_gateway → LLM response
4. Response → tts_service → audio playback
5. Events → Redis → data-cruncher/data-muncher → analytics DB
6. Post-call → piiranha (redaction), callamari (analytics)
```

---

## Core Call Processing Services

### llemur (LLM Engine for Multi-turn Understanding)
**Proto**: `$POLY_CORE_ROOT/src/poly_platform/llemur/proto/service.proto`

Handles conversation logic and LLM interactions for GenAI projects.

- `streaming_turn()` - processes user input, returns agent responses
- `ExecuteFunction()` - executes custom functions with runtime data
- `CreateConversation()` - initializes conversation context

**Calls**: `llm_gateway`, `genai_function`, `ragdoll-readonly`  
**Called by**: `goose`, `voice-agent`

### goose (Conversation Middleware)
**Proto**: `$POLY_CORE_ROOT/src/poly_platform/goose/proto/service.proto`

Routes conversations and manages state for voice calls.

- `streaming_conversation()` - bidirectional streaming for voice calls
- `start()` / `turn()` / `end()` - conversation lifecycle
- Routes to `llemur` (GenAI) or policy engine based on project type

**Calls**: `llemur`, policy engine  
**Called by**: `asterisk-ecs`, `webchat_handler`

### asterisk-ecs (Telephony Infrastructure)
**Code**: `voice/call/asterisk/ari/main.go`

Handles SIP/RTP telephony and call control via ARI.

- Receives calls from kamailio
- Streams audio to `audio-service`
- Executes instructions (Play, Say, Hangup, Transfer)
- Bridges calls and manages call state

**Calls**: `goose`, `audio-service`, `tts_service`

---

## Audio Services

### audio-service
**Proto**: `voice/audio_service/pb/pb.proto`

Handles audio transcription and recording.

- `StreamingTranscribe()` - real-time transcription
- Supports: Google, Deepgram, Amazon, OpenAI Whisper
- Uploads recordings to S3

**Calls**: External ASR providers, `tenant-service`  
**Called by**: `asterisk-ecs`, `voice-agent`

### tts_service (Text-to-Speech)
**Proto**: `voice/tts_service/proto/service.proto`

Converts agent text to audio.

- `Synthesize()` / `StreamingSynthesize()`
- Providers: Amazon Polly, Google TTS, ElevenLabs, Cartesia
- Caches audio in database

**Called by**: `voice-agent`, `asterisk-ecs`

---

## LLM Services

### llm_gateway
**Server**: `$POLY_CORE_ROOT/src/poly_platform/llm_gateway/server.py`

Routes LLM requests to model providers.

- `POST /chat_completion` - simple chat
- `POST /structured_chat` - with functions and context
- Manages model configuration and fallbacks

**Calls**: OpenAI, Azure, Anthropic, `vllm-api-server`  
**Called by**: `llemur`

### vllm-api-server
OpenAI-compatible API for self-hosted models

Serves LLM models using vLLM on GPU nodes (P4D, P5).

- `/v1/chat/completions` endpoint
- Used for ASR transcription (Voxtral)

**Called by**: `llm_gateway`

### genai_function (Lambda Runtime)
**Code**: `agent_v3/deployment_service/interactors/aws/interactor.go`

Executes custom user-defined functions during calls.

- Runs as AWS Lambda functions
- Returns content, errors, handoffs, state changes
- **All external API calls (e.g., client APIs, third-party services) happen here**

**Called by**: `llemur`

---

## Routing & Infrastructure

### kamailio (SIP Proxy)
**Config**: `voice/call/kamailio/configs_ecs/kamailio.cfg`

Entry point for all calls - SIP routing and load balancing.

- Receives SIP INVITE
- Queries `connector-service` for auth
- Routes to Asterisk instances

**Calls**: `connector-service`

### connector-service
**Docs**: `connector_service/README.md`

Manages SIP integrations and connector lookup.

- Identifies account/project from SIP headers, IP, or token
- Returns connector configuration

**Called by**: `kamailio`, `asterisk`, `asterisk-outbound-caller`

### tenant-service
**Proto**: `$POLY_CORE_ROOT/src/poly_platform/tenant_service/proto/service.proto`

Manages tenant-specific storage configurations.

- `GetRecordingLocation()` - S3 bucket/key for recordings
- `GetStorageOptions()` - storage configuration

**Called by**: `audio-service`, `piiranha`, `voice-agent`

---

## Data Pipeline Services

### data-cruncher
**Code**: `$POLY_CORE_ROOT/src/poly_platform/data_cruncher/pipeline/pipeline.go`

Processes conversation events from Redis streams.

- Consumer group: `data-cruncher`
- Events: StartEvent, TurnEvent, MetricEvent, StateEvent, FunctionEvent
- Batches and inserts into PostgreSQL analytics DB

### data-muncher
Main analytics data consumer

Processes events and inserts batches into analytics DB.

- Consumer group: `data-muncher`
- Processes Conversation Notification and Event streams

### data_uploader
Uploads to OpenSearch

Processes events and uploads structured documents.

- Consumer group: `data-uploader`
- Post-call processing

### granular-events-processor
**Code**: `$POLY_CORE_ROOT/src/poly_platform/granular_events/processor/main.go`

Processes granular events after call ends.

- Triggered by `ConvEnd` notification
- Saves events to S3, computes metrics for Datadog

### llm_data_pipeline
**Proto**: `$POLY_CORE_ROOT/src/poly_platform/llm_data_pipeline/proto/llm_log_event.proto`

Processes LLM log events for analytics.

- LLM requests, responses, function calls
- Used by `conv_storage` for analytics

---

## Post-Call Services

### piiranha (PII Redaction)
**Code**: `voice/piiranha/`

Creates redacted copies of recordings.

- Triggered via SQS after call ends
- Reads PII metadata from Redis (`piiranha:{call_sid}:turns`)
- Uploads redacted recording to S3

### callamari (Call Analytics)
Post-call analytics and Poly Score

Computes analytics and call summaries.

- Consumes notification end stream
- Runs LLM inference for analytics
- Writes to SQS → analytics database

---

## Other Services

### ragdoll-readonly
RAG service for knowledge base queries

- `query_topics()` - semantic search over knowledge base
- Endpoint: `ragdoll-readonly:8865`

**Called by**: `llemur`

### nebula-api
Proxy for Agent Studio/Manager features

Not directly involved in call processing.

### data-store
Project data/file storage

- HTTP API: `http://data-store:6121`
- Stores project resources, variants

### outbound-call-processor
**Code**: `channel_handlers/asterisk_outbound_caller/call_processor/`

Worker for outbound calls.

- Consumes jobs from Redis queue
- Originates calls via Asterisk AMI

### asterisk-outbound-caller
API for starting outbound calls

- `/api/{version}/trigger` - start call
- `/api/{version}/{callsid}/status` - check status
- Pushes to Redis job queue
