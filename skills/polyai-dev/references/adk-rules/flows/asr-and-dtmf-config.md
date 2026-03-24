---
title: ASR Biasing and DTMF Configuration
category: flows
tags: [asr, dtmf, advanced-step, voice, configuration]
---

# ASR Biasing and DTMF Configuration

Advanced steps support custom ASR (Automatic Speech Recognition) biasing and DTMF (touch-tone) collection. Configure these at the step level when creating or updating steps.

## ASR Biasing

ASR biasing improves speech recognition accuracy by hinting at expected words:

```yaml
asr_biasing:
  is_enabled: true
  yes_no: true            # Bias toward "yes"/"no" responses
  alphanumeric: false     # Bias toward letters/numbers (e.g., account numbers)
  digits_only: false      # Bias toward digits only
  phone_number: false     # Bias toward phone number format
  custom_keywords:        # Domain-specific words the ASR should expect
    - NatWest
    - Barclays
    - Santander
```

### ASR Biasing Fields

| Field | Effect |
|-------|--------|
| `yes_no` | Bias toward yes/no responses |
| `alphanumeric` | Expect letters and numbers |
| `digits_only` | Expect only digits |
| `phone_number` | Expect phone number format |
| `custom_keywords` | List of domain-specific words |

### Dynamic ASR Biasing in Functions

For runtime biasing (not step-level), use `conv.set_asr_biasing()`:

```python
conv.set_asr_biasing(
    keywords=["John", "Smith"],
    custom_biases={"John": 8, "Smith": 8}
)
conv.clear_asr_biasing()
```

## DTMF Configuration

Collect touch-tone input (useful for account numbers, PINs):

```yaml
dtmf_config:
  is_enabled: true
  inter_digit_timeout: 5     # Seconds to wait between digits
  max_digits: 16             # Maximum digits to collect
  termination_character: "#"  # Character that signals input complete
```

## Key Points

- **ASR biasing is step-level** — set it per step based on what you expect the user to say
- **Dynamic biasing is function-level** — use `conv.set_asr_biasing()` for runtime changes
- **DTMF is for structured input** — account numbers, PINs, menu selections
- **Combine ASR and DTMF** — let users speak OR press keys for the same input

## See Also

- [Advanced Step Structure](advanced-step-structure.md) — full advanced step configuration reference
- [Step Types](step-types.md) — when to use advanced vs default steps
