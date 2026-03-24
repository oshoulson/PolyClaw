---
name: polyctx-auth
description: Handle PolyAI CLI authentication (polyctx) via managed browser. Use when asked to authenticate to PolyAI, run polyctx commands, switch profiles (us-1, uk-1, euw-1), or handle MFA/device confirmation flows. Triggers on "polyctx", "authenticate to polyai", "switch to us-1", "auth flow", "device confirmation".
---

# PolyAI CLI Authentication (polyctx)

Authenticate to PolyAI clusters via `polyctx` using the managed browser for MFA confirmation.

## Profiles

- `us-1` — US production cluster
- `uk-1` — UK production cluster  
- `euw-1` — EU West production cluster

## Authentication Flow

1. Start the managed browser (if not running):
   ```
   browser action=start profile=openclaw
   ```

2. Run polyctx with the desired profile:
   ```bash
   export POLY_CORE_PATH=$HOME/poly_core
   cd "$POLY_CORE_PATH/src"
   bazel run //devops/polyctx -- profile <cluster>
   ```

3. Capture the auth URL from output (format: `https://login.<cluster>.polyai.app/activate?user_code=XXXX-XXXX`)

4. Open URL in managed browser:
   ```
   browser action=open profile=openclaw url=<captured-url>
   ```

5. Take snapshot, verify the code matches, click Confirm:
   ```
   browser action=snapshot profile=openclaw
   browser action=act profile=openclaw ref=<confirm-button-ref> kind=click
   ```

6. Wait for CLI to complete (`New token created successfully!`)

7. Optionally stop the browser:
   ```
   browser action=stop profile=openclaw
   ```

## Notes

- The managed browser session persists logins in `~/.openclaw/browser/openclaw/user-data`
- A popup may open in the default browser — ignore it; use the managed browser
- If auth fails, check if the managed browser session expired and re-login

## Related Commands

```bash
# Check current context
polyctx status

# List available profiles  
polyctx list

# AWS context (after polyctx auth)
awsctx profile <cluster>
```
