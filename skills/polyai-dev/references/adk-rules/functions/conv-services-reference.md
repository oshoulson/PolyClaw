---
title: "Platform Services Reference"
category: functions
tags: [functions, conv, logging, metrics, voice, asr, sms, reference]
---

# Platform Services Reference

Properties and methods on the `conv` object for identity, configuration, logging, metrics, voice, ASR, and API integrations.

## Identity & Context

| Property | Type | Description |
|----------|------|-------------|
| `conv.id` | `str` | Unique conversation ID |
| `conv.caller_number` | `Optional[str]` | Caller's phone number (E.164) |
| `conv.callee_number` | `Optional[str]` | Dialled number |
| `conv.channel_type` | `str` | Channel: `"sip.polyai"`, `"sms"`, etc. |
| `conv.env` | `str` | `"draft"`, `"sandbox"`, `"pre-release"`, `"live"` |
| `conv.language` | `Optional[str]` | ISO language code (e.g., `"en-US"`) |
| `conv.current_flow` | `Optional[str]` | Active flow name |
| `conv.current_step` | `Optional[str]` | Current step name |
## Configuration

| Property | Type | Description |
|----------|------|-------------|
| `conv.real_time_config` | `dict` | Runtime config values (from Configuration Builder) |
| `conv.variant` | `Optional[Variant]` | Active variant (dict-like with attribute access) |
| `conv.variant_name` | `Optional[str]` | Active variant name |
| `conv.variants` | `dict[str, Variant]` | All variant definitions |
| `conv.sms_templates` | `dict[str, SMSTemplate]` | Available SMS templates |
| `conv.handoffs` | `dict[str, HandoffConfig]` | Configured handoff destinations |

## Logging (`conv.log`)

```python
conv.log.info("Account found", account_id="123", is_pii=False)
conv.log.warning("Retry attempt", attempt=2)
conv.log.error("API failed", error=str(e), status=500)
```

Always use structured key-value pairs. Set `is_pii=False` explicitly when logging non-sensitive data.

## History & Memory

```python
# Conversation history — list of turns
for turn in conv.history:
    print(turn.role, turn.text)  # "user"/"agent", utterance text

# Memory — persistent across calls (read-only, keyed by caller)
cheese = conv.memory.get("cheese_type")
if cheese:
    conv.say(f"You're a fan of {cheese}, right?")

# ASR alternatives for last user input
alternatives = conv.transcript_alternatives
```

## Metrics

```python
conv.write_metric("BOOKING_CONFIRMED")                          # Boolean metric
conv.write_metric("PAYMENT_AMOUNT", "150.00")                   # String metric
conv.write_metric("RETRY_COUNT", 3)                             # Numeric metric
conv.write_metric("FLOW_ENTERED", value=True, write_once=True)  # Once per call
```

## Voice & Language

```python
conv.set_language("es-US")
conv.set_voice(ElevenLabsVoice("voice_id", model_id="eleven_turbo_v2_5"))
conv.set_voice(CartesiaVoice("voice_id", speed=0))
```

## ASR Biasing (Dynamic)

```python
# Bias ASR toward expected words
conv.set_asr_biasing(
    keywords=["John", "Smith"],
    custom_biases={"John": 8, "Smith": 8}
)
conv.clear_asr_biasing()
```

## Variant Management

```python
conv.set_variant("variant_name")
value = conv.variant.attribute_name  # Access variant attributes
```

## Utilities

```python
result = conv.utils.prompt_llm("Extract the city...", model="gpt-4o-mini")
address = conv.utils.extract_address(country="US")
```

## API Integrations

```python
# Call configured API integrations
response = conv.api.salesforce.get_contact(user_id="123")
if response.status_code == 200:
    contact_data = response.json()
```

## Other

Additional methods include `conv.discard_recording()`, `conv.log_api_response(response)`, `conv.add_attachments(...)` (chat only), and `conv.set_response_suggestions(...)` (chat only).

## See Also

- [State and Entity Access](conv-state-and-entities.md) — state and entity access
- [Output Methods and Flow Control](conv-output-and-control.md) — output methods and flow control
- [Metrics Best Practices](../state/metrics-best-practices.md) — metric naming and usage guidelines
