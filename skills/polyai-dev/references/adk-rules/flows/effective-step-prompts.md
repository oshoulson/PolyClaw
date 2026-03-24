---
title: Effective Step Prompts
category: flows
tags: [prompts, steps, guidance, behavior]
---

# Effective Step Prompts

The `prompt` field guides the agent's behavior. Well-written prompts make flows predictable and maintainable.

## Wrong

```yaml
# ❌ Too vague — agent doesn't know what to do
step_type: default_step
name: Collect Insurance
prompt: Ask about their insurance.
```

```yaml
# ❌ Too prescriptive — forces exact wording
step_type: default_step
name: Collect Insurance
prompt: "Say exactly: 'What is your current insurance provider?'"
```

## Right

```yaml
# ✅ Clear structure with context and edge cases
step_type: default_step
name: Collect Insurance
prompt: |-
  # Current record
  Our current record for the user's insurance has the following fields:
  - insurance_carrier = {{vrbl:VARIABLE-E1876A09}}
  - insured_timeframe = {{vrbl:VARIABLE-DF1F68E8}}

  If either of these details is missing ('unknown'), ask the user.

  ## Collect Insurance Information
  Collect the user's current insurance company and whether they've been
  insured for at least 6 months.

  ### If NO current insurance
  Set insurance_carrier to "N" and insured_timeframe to "less_than_six_months".
extracted_entities:
  - carrier
  - timeframe
```

## ADK-Specific Notes

- **Use YAML multiline strings** (`|-`) for prompts — preserves line breaks and avoids escaping
- **`extracted_entities`** is a simple list of entity names this step collects
- **Prompts are stored in step YAML files** at `flows/{flow_name}/steps/{step_name}.yaml`
- **Indentation matters** — prompt content must be indented under the `prompt: |-` key

## Key Points

- **Guide, don't script** — describe the task, let the LLM generate natural speech
- **Include context** — show what data is already known using `{{vrbl:...}}`
- **Cover edge cases** — what if the user says no? What if data is already present?

## See Also

- [Step Prompt Structure](../prompting/step-prompt-structure.md) — YAML prompt writing patterns and production examples
- [Template Reference Syntax](../deployment/template-reference-syntax.md) — all `{{...}}` template types
