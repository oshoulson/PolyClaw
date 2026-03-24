# PolyClaw 🦾

**OpenClaw for PolyAI** — a one-command setup that gives every PolyAI team member a personalised AI assistant, pre-wired to the PolyAI stack.

## What You Get

- A running [OpenClaw](https://github.com/openclaw/openclaw) instance on your machine
- Pre-loaded workspace with PolyAI company context, APIs, and conventions
- Skills for the tools you use daily: Jupiter, ADK, Datadog, Jira, Agent Studio

## Quick Start

```bash
curl -fsSL https://raw.githubusercontent.com/PolyAI-LDN/PolyClaw/main/install.sh | bash
```

Or clone and run manually:

```bash
git clone https://github.com/PolyAI-LDN/PolyClaw.git
cd PolyClaw
./install.sh
```

## What the Installer Does

1. Installs OpenClaw (and Homebrew/Node if needed)
2. Copies workspace templates to `~/.openclaw/workspace/`
3. Installs PolyAI-specific skills
4. Walks you through Slack app creation (5 min, one-time)
5. Prompts for your name/role to personalise your `USER.md`

## Manual Steps (after install)

1. **polyctx auth** — run `openclaw skill polyctx-auth setup` to authenticate with your PolyAI Google SSO
2. **Slack app** — follow `docs/slack-setup.md` to create your bot token
3. **Telegram/WhatsApp** (optional) — `openclaw channel add telegram`

## Structure

```
workspace/          # Workspace templates (copied to ~/.openclaw/workspace/)
  SOUL.md           # Your AI's personality
  USER.md           # About you — fill this in
  TOOLS.md          # PolyAI API reference (Jupiter, ADK, Datadog)
  AGENTS.md         # Conventions and memory system
  MEMORY.md         # PolyAI company context, pre-loaded

skills/             # PolyAI-specific OpenClaw skills
  polyai-dev/       # PR workflow, branch naming, ADK CLI
  conv-debugger/    # Jupiter call diagnostics
  datadog/          # Log queries and traces
  polyctx-auth/     # Google SSO token management
  jira/             # Ticket ops

docs/
  slack-setup.md    # Step-by-step Slack app creation
  ec2-setup.md      # Running PolyClaw on EC2 (always-on)
```

## Contributing

Skills and workspace templates are the heart of this. If you've built something useful for your workflow, open a PR — your colleagues will thank you.

---

Built by the PolyAI team, with a little help from Turgon 🏛️ and Polyver 🫒
