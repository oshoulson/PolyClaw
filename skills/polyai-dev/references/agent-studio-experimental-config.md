---
description: Experimental config YAML for feature flags in Agent Studio
tags: [agent-studio, experimental, config, features, flags]
---

# Experimental Config

## Overview

The `experimental_config.yaml` file enables experimental features and configurations for an agent project. This is an optional configuration file.

## File Location

```
agents/<pod>/<account_id>/<project_id>/experimental_config.yaml
```

## File Structure

```yaml
features:
  feature_name: true
  nested_feature:
    setting1: "value"
    setting2: 123
active: true
```

### Required Fields

**`features`** (dict): Dictionary of feature flags and their configurations
- Cannot be empty - must contain at least one feature
- Keys are feature names
- Values can be boolean, string, number, or nested objects

**`active`** (boolean): Whether the experimental config is enabled
- `true`: Features in this config are active
- `false`: Config exists but features are disabled

## Example Configurations

### Simple Feature Flags

```yaml
features:
  enhanced_nlu: true
  debug_mode: false
  use_new_api: true
active: true
```

### Complex Feature Configuration

```yaml
features:
  retry_behavior:
    max_attempts: 3
    backoff_seconds: 5
    enabled: true
  custom_greeting:
    enabled: true
    text: "Welcome to our enhanced service"
  feature_gate:
    rollout_percentage: 50
active: true
```

### Mixed Configuration Types

```yaml
features:
  simple_flag: true
  api_timeout: 30
  endpoint_url: "https://api.example.com/v2"
  retry_config:
    enabled: true
    max_retries: 5
active: true
```

## Available Features Schema

To see what experimental features are available for the platform:

**Location**: `$POLY_CORE_ROOT/src/poly_platform/llemur/additional_features/schema.yaml`

This schema defines:
- Available feature names
- Expected value types
- Feature descriptions
- Default values

## Usage Guidelines

### When to Use Experimental Config

- Testing new platform features before general availability
- A/B testing different behaviors
- Gradually rolling out changes
- Debugging with enhanced logging/metrics
- Customizing agent behavior beyond standard settings

### When NOT to Use

- Standard agent configuration (use `agent_settings/` instead)
- Production-ready features (should be in main config)
- Project-specific business logic (use functions and flows)

## Best Practices

- ✅ Document feature purpose in comments or linked documentation
- ✅ Set `active: false` when features are not in use
- ✅ Remove obsolete feature flags after features graduate to main config
- ✅ Use descriptive feature names
- ✅ Validate feature values match expected types from schema
- ❌ Don't leave empty `features` dict - remove file if no features needed
- ❌ Don't use experimental config for critical production settings
- ❌ Don't forget to test both `active: true` and `active: false` states

## Schema Validation

The platform validates experimental config against the schema at deployment time. Invalid feature names or value types will cause deployment failures.

## Migration Path

When experimental features become stable:
1. Move configuration to appropriate standard config files
2. Update code to reference standard config instead
3. Remove feature from `experimental_config.yaml`
4. Delete file if no other experimental features remain
