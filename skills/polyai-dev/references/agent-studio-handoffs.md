---
description: Handoff YAML configuration for SIP call transfers in Agent Studio
tags: [agent-studio, handoffs, sip, transfers, configuration]
---

# Handoff Configuration

## Overview

The `handoffs/` directory contains YAML configuration files for SIP (Session Initiation Protocol) handoff configurations used to transfer calls to external destinations.

## Directory Location

```
agents/<pod>/<account_id>/<project_id>/handoffs/
```

## File Structure

Each handoff is defined in a separate YAML file named `<handoff_name>.yaml` (e.g., `transfer_to_agent.yaml`).

### Required Fields

```yaml
description: "Transfer to human agent"
active: true
sip_config:
  <config_type>:
    # Configuration fields
sip_headers:
  - key: "X-Custom-Header"
    value: "CustomValue"
references:
  topics: {}
  flow_steps: {}
```

### Field Definitions

**`description`** (string): Human-readable description of what this handoff does

**`active`** (boolean): Whether this handoff is currently enabled

**`sip_config`** (object): SIP configuration - must contain exactly ONE of the following types:

**`sip_headers`** (array): Optional list of custom SIP headers to include in the call
- Each entry has `key` and `value` fields

**`references`** (object): Tracks where this handoff is referenced
- `topics`: Dictionary mapping topic files that reference this handoff
- `flow_steps`: Dictionary mapping flow steps that reference this handoff
- **Important**: When you add references to this handoff in a topic or flow step prompt, add it here

## SIP Config Types

### 1. Invite Configuration

Outbound SIP invite for making a new call:

```yaml
sip_config:
  invite:
    phone_number: "+14155551234"
    outbound_endpoint: "sip.example.com"
    outbound_encryption: "tls"  # or "none"
```

**Fields:**
- `phone_number`: Destination phone number in E.164 format (e.g., +14155551234)
- `outbound_endpoint`: SIP server endpoint
- `outbound_encryption`: Encryption type ("tls" or "none")

### 2. Refer Configuration

SIP refer for transferring an existing call:

```yaml
sip_config:
  refer:
    phone_number: "+14155551234"
```

**Fields:**
- `phone_number`: Transfer destination in E.164 format

### 3. Bye Configuration

SIP bye for ending the call:

```yaml
sip_config:
  bye: {}
```

No additional fields required.

## Complete Example

```yaml
description: "Transfer to customer support team"
active: true
sip_config:
  refer:
    phone_number: "+14155559876"
sip_headers:
  - key: "X-Transfer-Reason"
    value: "customer_support"
  - key: "X-Caller-Type"
    value: "restaurant_booking"
references:
  topics:
    speak_to_staff_member: true
  flow_steps:
    flow_make_booking_step_3: true
```

## Using Handoffs

### In Functions

Call handoffs using:
```python
conv.call_handoff(destination="handoff_name", reason="transfer_reason")
```

### In Topics/Flow Prompts

Reference handoffs by name when instructing to transfer:
```
If the user requests to speak to staff, call {{fn:transfer_call}} with reason="speak_to_human"
```

## Best Practices

- ✅ Use descriptive handoff names that indicate the destination
- ✅ Keep `active: false` for handoffs that are configured but not currently in use
- ✅ Always update `references` when adding handoff calls to topics or flows
- ✅ Include relevant SIP headers for routing or context
- ❌ Don't reuse the same phone number for multiple handoff purposes - create separate configs
- ❌ Don't forget to validate phone numbers are in E.164 format
