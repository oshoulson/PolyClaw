# EC2 Setup (Always-On)

Run PolyClaw on an EC2 instance for a persistent, always-available AI assistant.

## Recommended Spec

| Setting | Value |
|---------|-------|
| Instance type | `t3.medium` (2 vCPU, 4GB RAM) |
| OS | Ubuntu 24.04 LTS |
| Storage | 20GB gp3 |
| Region | `eu-west-1` (London) or `us-east-1` |

The instance cost is ~$30/month. The LLM API calls (Claude/OpenAI) are the actual cost driver.

## Launch

1. **Launch EC2 instance** with the spec above
2. **SSH in:** `ssh ubuntu@<your-ip>`
3. **Run installer:**
   ```bash
   curl -fsSL https://raw.githubusercontent.com/PolyAI-LDN/PolyClaw/main/install.sh | bash
   ```
4. **Complete setup** (Slack app, polyctx auth)
5. **Start as service:** `openclaw service install && openclaw service start`

## Keep It Running

```bash
# Check status
openclaw service status

# View logs
openclaw service logs

# Restart
openclaw service restart
```

## Security

- Use a security group that only allows SSH from your IP
- OpenClaw doesn't expose any ports by default (socket mode = outbound only)
- Store secrets in `~/.openclaw/workspace/memory/secrets.md` (not in workspace root)

## Cost Estimate

| Component | Monthly |
|-----------|---------|
| t3.medium EC2 | ~$30 |
| Claude API (moderate use) | ~$10–50 |
| Total | ~$40–80/month |

---

For local Mac setup, just run `install.sh` directly — no EC2 needed.
