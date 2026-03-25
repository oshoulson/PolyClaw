#!/usr/bin/env bash
# PolyClaw Installer v2
# One-command setup: OpenClaw + PolyAI workspace + skills + repos
# Usage: curl -fsSL https://raw.githubusercontent.com/PolyAI-LDN/PolyClaw/main/install.sh | bash
# Or:    ./install.sh [--upgrade] [--no-repos] [--non-interactive]
set -euo pipefail

# ── Config ────────────────────────────────────────────────────────────────────
POLYCLAW_REPO="https://github.com/PolyAI-LDN/PolyClaw.git"
OPENCLAW_WORKSPACE="${OPENCLAW_WORKSPACE:-$HOME/.openclaw/workspace}"
UPGRADE=false
CLONE_REPOS=true
INTERACTIVE=true

# ── Args ──────────────────────────────────────────────────────────────────────
for arg in "$@"; do
  case "$arg" in
    --upgrade)         UPGRADE=true ;;
    --no-repos)        CLONE_REPOS=false ;;
    --non-interactive) INTERACTIVE=false ;;
  esac
done

# ── Colours ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; BOLD='\033[1m'; NC='\033[0m'
info()    { echo -e "${BLUE}→${NC} $*"; }
success() { echo -e "${GREEN}✓${NC} $*"; }
warn()    { echo -e "${YELLOW}⚠${NC}  $*"; }
die()     { echo -e "${RED}✗ ERROR:${NC} $*" >&2; exit 1; }
header()  { echo -e "\n${BOLD}$*${NC}"; }

# ── Banner ────────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}  🦾 PolyClaw — OpenClaw for PolyAI${NC}"
echo "  ======================================"
[[ "$UPGRADE" == true ]] && echo "  Mode: upgrade existing install"
echo ""

# ── OS check ──────────────────────────────────────────────────────────────────
OS="$(uname -s)"
ARCH="$(uname -m)"
[[ "$OS" != "Darwin" && "$OS" != "Linux" ]] && die "Unsupported OS: $OS. macOS and Linux only."
success "OS: $OS ($ARCH)"

# ── 1. Homebrew (macOS) ───────────────────────────────────────────────────────
if [[ "$OS" == "Darwin" ]] && ! command -v brew &>/dev/null; then
  header "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  # Add brew to PATH for Apple Silicon
  if [[ "$ARCH" == "arm64" ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
fi

# ── 2. Node.js ────────────────────────────────────────────────────────────────
if ! command -v node &>/dev/null; then
  header "Installing Node.js..."
  if [[ "$OS" == "Darwin" ]]; then
    brew install node
  elif command -v apt-get &>/dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -
    sudo apt-get install -y nodejs
  elif command -v yum &>/dev/null; then
    curl -fsSL https://rpm.nodesource.com/setup_lts.x | sudo bash -
    sudo yum install -y nodejs
  else
    die "Cannot install Node.js automatically. Install manually: https://nodejs.org"
  fi
fi
NODE_VER="$(node --version)"
NODE_MAJOR="$(node --version | grep -oE '[0-9]+' | head -1)"
[[ "$NODE_MAJOR" -lt 18 ]] && die "Node.js 18+ required (got $NODE_VER). Run: brew upgrade node"
success "Node.js $NODE_VER"

# ── 3. OpenClaw ───────────────────────────────────────────────────────────────
header "OpenClaw"
if ! command -v openclaw &>/dev/null; then
  info "Installing OpenClaw..."
  npm install -g openclaw
  success "OpenClaw installed"
elif [[ "$UPGRADE" == true ]]; then
  info "Upgrading OpenClaw..."
  npm install -g openclaw@latest
  success "OpenClaw upgraded"
else
  success "OpenClaw already installed ($(openclaw --version 2>/dev/null || echo 'version unknown'))"
fi

# ── 4. Resolve PolyClaw source dir ────────────────────────────────────────────
# When piped via curl, BASH_SOURCE[0] is empty or "/dev/stdin" — neither is a
# real directory. Detect this and clone the repo to a tmpdir instead.
_src="${BASH_SOURCE[0]:-}"
if [[ -n "$_src" && "$_src" != "/dev/stdin" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "$_src")" && pwd)"
else
  SCRIPT_DIR=""
fi

if [[ -z "$SCRIPT_DIR" || ! -f "$SCRIPT_DIR/install.sh" ]]; then
  # Running via curl pipe — clone to temp dir
  POLYCLAW_TMP="$(mktemp -d)"
  info "Cloning PolyClaw to $POLYCLAW_TMP..."
  git clone --quiet --depth 1 "$POLYCLAW_REPO" "$POLYCLAW_TMP"
  SCRIPT_DIR="$POLYCLAW_TMP"
  # shellcheck disable=SC2064
  trap "rm -rf '$POLYCLAW_TMP'" EXIT
fi

# ── 5. Workspace templates ────────────────────────────────────────────────────
header "Workspace templates"
mkdir -p "$OPENCLAW_WORKSPACE/memory"

install_file() {
  local src="$1" dest="$2" filename
  filename="$(basename "$src")"
  if [[ -f "$dest" && "$UPGRADE" == false ]]; then
    warn "$filename already exists — skipping (use --upgrade to overwrite)"
  else
    [[ -f "$dest" ]] && cp "$dest" "${dest}.bak.$(date +%Y%m%d%H%M%S)"
    cp "$src" "$dest"
    success "$filename"
  fi
}

for file in "$SCRIPT_DIR/workspace"/*.md; do
  install_file "$file" "$OPENCLAW_WORKSPACE/$(basename "$file")"
done

# ── 6. PolyAI skills ──────────────────────────────────────────────────────────
header "PolyAI skills"
OPENCLAW_SKILLS_DIR="$(npm root -g 2>/dev/null)/openclaw/skills"

if [[ -d "$OPENCLAW_SKILLS_DIR" ]]; then
  for skill_dir in "$SCRIPT_DIR/skills"/*/; do
    skill_name="$(basename "$skill_dir")"
    dest="$OPENCLAW_SKILLS_DIR/$skill_name"
    if [[ -d "$dest" && "$UPGRADE" == false ]]; then
      warn "Skill '$skill_name' exists — skipping (use --upgrade to overwrite)"
    else
      rm -rf "$dest"
      # cp -r with trailing slash copies contents; use explicit dest path
      cp -r "${skill_dir%/}" "$dest"
      success "Skill: $skill_name"
    fi
  done
else
  warn "OpenClaw skills directory not found at $OPENCLAW_SKILLS_DIR"
  warn "Install skills manually: cp -r \"$SCRIPT_DIR/skills/\"* \"\$(npm root -g)/openclaw/skills/\""
fi

# ── 7. Clone PolyAI repos ─────────────────────────────────────────────────────
if [[ "$CLONE_REPOS" == true ]]; then
  header "PolyAI repos"

  clone_or_update() {
    local repo_ssh="$1" repo_https="$2" dest="$3" name="$4"
    if [[ -d "$dest/.git" ]]; then
      info "$name: pulling latest..."
      git -C "$dest" pull --quiet --ff-only 2>/dev/null && success "$name updated" || warn "$name: could not pull (local changes?)"
    elif git clone --quiet --depth 1 "$repo_ssh" "$dest" 2>/dev/null \
      || git clone --quiet --depth 1 "$repo_https" "$dest" 2>/dev/null; then
      success "$name cloned → $dest"
    else
      warn "$name: could not clone — skipping (no access or not yet provisioned)"
      warn "  Manual: git clone $repo_ssh $dest"
    fi
  }

  clone_or_update \
    "git@github.com:PolyAI-LDN/builder-knowledge.git" \
    "https://github.com/PolyAI-LDN/builder-knowledge.git" \
    "${BUILDER_KNOWLEDGE_PATH:-$HOME/builder-knowledge}" \
    "builder-knowledge"

  clone_or_update \
    "git@github.com:PolyAI-LDN/agent-deployments.git" \
    "https://github.com/PolyAI-LDN/agent-deployments.git" \
    "$HOME/agent-deployments" \
    "agent-deployments"
fi

# ── 8. Personalise USER.md ────────────────────────────────────────────────────
USER_MD="$OPENCLAW_WORKSPACE/USER.md"
if [[ "$INTERACTIVE" == true ]] && grep -q "YOUR_NAME_HERE" "$USER_MD" 2>/dev/null; then
  header "Personalise your setup"
  echo ""
  read -rp "  Your name: " USER_NAME
  read -rp "  Your role (e.g. 'Senior Engineer'): " USER_ROLE
  read -rp "  Your team (e.g. 'Voice AI', 'Platform', 'GTM'): " USER_TEAM
  read -rp "  Your timezone (e.g. 'Europe/London'): " USER_TZ

  sed -i.bak \
    -e "s/YOUR_NAME_HERE/$USER_NAME/g" \
    -e "s/YOUR_ROLE_HERE/$USER_ROLE/g" \
    -e "s/YOUR_TEAM_HERE/$USER_TEAM/g" \
    -e "s|_(add yours.*)|$USER_TZ|" \
    "$USER_MD" && rm -f "${USER_MD}.bak"
  success "USER.md personalised for $USER_NAME"
fi

# ── 9. API key prompts ────────────────────────────────────────────────────────
if [[ "$INTERACTIVE" == true ]]; then
  header "API keys (optional — skip any with Enter)"
  echo "  These are stored in your workspace and never leave your machine."
  echo ""

  SECRETS_FILE="$OPENCLAW_WORKSPACE/memory/secrets.md"

  # Ensure secrets.md is gitignored — even if workspace is accidentally in a git repo
  GITIGNORE="$OPENCLAW_WORKSPACE/.gitignore"
  if ! grep -qF "memory/secrets.md" "$GITIGNORE" 2>/dev/null; then
    echo "memory/secrets.md" >> "$GITIGNORE"
    success ".gitignore: memory/secrets.md protected"
  fi

  if [[ ! -f "$SECRETS_FILE" ]]; then
    cat > "$SECRETS_FILE" << 'SECRETS_EOF'
# secrets.md — API Keys
# ⚠️  Never commit this file. It is gitignored by OpenClaw.

## PolyAI ADK
POLY_ADK_KEY=

## Datadog
DD_API_KEY=
DD_APP_KEY=

## Jira
JIRA_API_TOKEN=
JIRA_EMAIL=
JIRA_BASE_URL=https://poly-ai.atlassian.net
SECRETS_EOF
  fi

  prompt_secret() {
    local label="$1" key="$2"
    read -rsp "  $label: " val; echo ""
    if [[ -n "$val" ]]; then
      sed -i.bak "s|^$key=.*|$key=$val|" "$SECRETS_FILE" && rm -f "${SECRETS_FILE}.bak"
      success "$label saved"
    else
      info "$label — skipped"
    fi
  }

  prompt_secret "PolyAI ADK key (get from studio.us.poly.ai → Settings)" "POLY_ADK_KEY"
  prompt_secret "Datadog API key" "DD_API_KEY"
  prompt_secret "Datadog App key" "DD_APP_KEY"
  prompt_secret "Jira API token (id.atlassian.net → Security → API tokens)" "JIRA_API_TOKEN"
  prompt_secret "Jira email" "JIRA_EMAIL"
fi

# ── 10. Configure Bedrock (if AWS creds available) ────────────────────────────
header "Model provider"
BEDROCK_REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-us-east-1}}"

if [[ -n "${AWS_ACCESS_KEY_ID:-}" ]] || [[ -n "${AWS_PROFILE:-}" ]] \
   || aws sts get-caller-identity &>/dev/null 2>&1; then
  info "AWS credentials detected — configuring Amazon Bedrock..."
  openclaw config set agents.defaults.model.primary \
    "amazon-bedrock/us.anthropic.claude-sonnet-4-6-v2:0" 2>/dev/null \
    && success "Default model: Amazon Bedrock (Claude Sonnet 4.6)" \
    || warn "Could not set Bedrock model — run: openclaw config set agents.defaults.model.primary amazon-bedrock/us.anthropic.claude-sonnet-4-6-v2:0"

  openclaw config set models.bedrockDiscovery.enabled true 2>/dev/null || true
  openclaw config set models.bedrockDiscovery.region "$BEDROCK_REGION" 2>/dev/null || true
  success "Bedrock discovery enabled (region: $BEDROCK_REGION)"
  echo ""
  info "  ℹ️  No Anthropic API key needed — using PolyAI AWS org via Bedrock"
else
  warn "No AWS credentials found — skipping Bedrock setup"
  warn "You'll need an Anthropic API key: platform.anthropic.com/api-keys"
  warn "Or add AWS credentials and re-run: ./install.sh --upgrade"
fi

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}${BOLD}  ✅ PolyClaw installed!${NC}"
echo ""
echo "  Next steps:"
echo ""
echo "  1. ${BOLD}Connect Slack${NC} — create your bot app:"
echo "     open docs/slack-setup.md  (or https://github.com/PolyAI-LDN/PolyClaw/blob/main/docs/slack-setup.md)"
echo ""
echo "  2. ${BOLD}Run OpenClaw setup${NC}:"
echo "     openclaw setup"
echo ""
echo "  3. ${BOLD}Authenticate PolyAI${NC}:"
echo "     openclaw skill polyctx-auth setup"
echo ""
echo "  4. ${BOLD}Start${NC}:"
echo "     openclaw start"
echo ""
echo "  Questions? → #polyclaw in Slack"
echo ""
