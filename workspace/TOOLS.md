# TOOLS.md - PolyAI Tool Reference

## polyctx Auth

- **What:** Google SSO token used across Jupiter, Agent Studio, and other PolyAI services
- **Setup:** Run `openclaw skill polyctx-auth setup` — opens browser for Google login, stores token
- **Refresh:** Token auto-refreshes; re-run setup if you get 401s
- **Cluster:** `us-1` (default) — change if on EU cluster

---

## Jupiter API (Call Diagnostics)

- **Base URL:** `https://jupiter-api.us-1.platform.polyai.app/jupiter/v1/conversations`
- **Auth:** `polyctx` Bearer token
- **List calls:** `GET /conversations?account_id=<a>&project_id=<p>`
- **Single call:** `GET /conversations/{sid}` → full transcript + function events + state changes
- **Audio:** `GET /conversations/{sid}/audio?redacted=true&direction=combined` → WAV

### Quick use

```bash
openclaw skill conv-debugger <call_sid>
# or
openclaw skill conv-debugger --account wex-us --project wex-usp --last 10
```

---

## Agent Studio ADK

- **CLI:** `poly` (install: `npm install -g @polyai/adk`)
- **Auth:** `X-API-KEY` header — get your key from the Agent Studio UI
- **Base URL:** `https://api.us.poly.ai/adk/v1/`

### Key commands

```bash
poly init          # scaffold a new agent
poly pull          # pull latest config from Studio
poly push          # push local changes → always push to sandbox branch first
poly status        # show diff vs remote
poly branch list   # list branches
poly branch switch sandbox
```

### ⚠️ Push Workflow
Always push to `sandbox` branch first. Never push directly to `live` without QA.

---

## Datadog

- **Base URL:** `https://api.datadoghq.com/api/v2/`
- **Useful services:** `callamari` (call summaries, scores), `kamailio` (SIP records)
- **Auth:** Add your API/App keys to this file after setup

```bash
# Keys (fill in after setup)
DD_API_KEY=
DD_APP_KEY=
```

---

## Conversations API v3

- **Base URL:** `https://api.us-1.platform.polyai.app/v3/{account}/{project}/conversations`
- **Auth:** `X-API-KEY` header (per-project key — get from your team lead)
- **Script:** `~/workspace/scripts/pull_conversations.py --account <a> --project <p> --days 7`

---

## PolyAI GitHub

- **Org:** `PolyAI-LDN`
- **Key repos:**
  - `agent-deployments` — source of truth for all live agent configs (functions, flows, topics, entities)
  - `agent-studio-builder` — Agent Studio platform UI
  - `PolyClaw` — this project
- **PR conventions:** see skill `polyai-dev`

---

## Agent Studio UI

- **URL:** `https://studio.us.poly.ai/{workspace}/{project}/`
- **Conversations:** `.../conversations/` (requires polyctx login)

---

## Slack

- **Workspace:** PolyAI
- **Key channels:** _(add your go-to channels)_

---

_Add your own tool notes below — SSH hosts, device names, local scripts, etc._
