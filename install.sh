#!/usr/bin/env bash
set -euo pipefail

# PolyClaw Installer
# Sets up OpenClaw with PolyAI workspace templates and skills

REPO_URL="https://github.com/PolyAI-LDN/PolyClaw"
OPENCLAW_WORKSPACE="$HOME/.openclaw/workspace"
OPENCLAW_SKILLS_DIR="$(npm root -g 2>/dev/null)/openclaw/skills"

# Colours
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
info()    { echo -e "${BLUE}→${NC} $*"; }
success() { echo -e "${GREEN}✓${NC} $*"; }
warn()    { echo -e "${YELLOW}⚠${NC}  $*"; }
die()     { echo -e "${RED}✗${NC} $*" >&2; exit 1; }

echo ""
echo "  🦾 PolyClaw — OpenClaw for PolyAI"
echo "  =================================="
echo ""

# 1. Check OS
OS="$(uname -s)"
if [[ "$OS" != "Darwin" && "$OS" != "Linux" ]]; then
  die "Unsupported OS: $OS. PolyClaw supports macOS and Linux."
fi

# 2. Install Homebrew (macOS) if needed
if [[ "$OS" == "Darwin" ]] && ! command -v brew &>/dev/null; then
  info "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# 3. Install Node.js if needed
if ! command -v node &>/dev/null; then
  info "Installing Node.js..."
  if [[ "$OS" == "Darwin" ]]; then
    brew install node
  else
    curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -
    sudo apt-get install -y nodejs
  fi
fi
success "Node.js $(node --version)"

# 4. Install OpenClaw
if ! command -v openclaw &>/dev/null; then
  info "Installing OpenClaw..."
  npm install -g openclaw
fi
success "OpenClaw $(openclaw --version 2>/dev/null || echo 'installed')"

# 5. Copy workspace templates
info "Installing PolyAI workspace templates..."
mkdir -p "$OPENCLAW_WORKSPACE"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_SRC="$SCRIPT_DIR/workspace"

for file in "$WORKSPACE_SRC"/*.md; do
  filename="$(basename "$file")"
  dest="$OPENCLAW_WORKSPACE/$filename"
  if [[ -f "$dest" ]]; then
    warn "$filename already exists — skipping (backup: ${dest}.polyclaw.bak)"
    cp "$dest" "${dest}.polyclaw.bak"
  else
    cp "$file" "$dest"
    success "Installed $filename"
  fi
done

# 6. Install PolyAI skills
if [[ -n "$OPENCLAW_SKILLS_DIR" && -d "$OPENCLAW_SKILLS_DIR" ]]; then
  info "Installing PolyAI skills..."
  for skill_dir in "$SCRIPT_DIR"/skills/*/; do
    skill_name="$(basename "$skill_dir")"
    dest_skill="$OPENCLAW_SKILLS_DIR/$skill_name"
    if [[ -d "$dest_skill" ]]; then
      warn "Skill '$skill_name' already exists — updating"
    fi
    cp -r "$skill_dir" "$dest_skill"
    success "Skill: $skill_name"
  done
else
  warn "Could not find OpenClaw skills directory — skills not installed"
  warn "Run manually: cp -r skills/* \$(npm root -g)/openclaw/skills/"
fi

# 7. Personalise USER.md
echo ""
echo "  📝 Let's personalise your setup"
echo "  --------------------------------"
read -rp "  Your name: " USER_NAME
read -rp "  Your role at PolyAI (e.g. 'Senior Engineer'): " USER_ROLE
read -rp "  Your team (e.g. 'Voice AI', 'Platform', 'GTM'): " USER_TEAM

USER_MD="$OPENCLAW_WORKSPACE/USER.md"
sed -i.bak \
  -e "s/YOUR_NAME_HERE/$USER_NAME/g" \
  -e "s/YOUR_ROLE_HERE/$USER_ROLE/g" \
  -e "s/YOUR_TEAM_HERE/$USER_TEAM/g" \
  "$USER_MD" && rm -f "${USER_MD}.bak"
success "USER.md personalised for $USER_NAME"

# Done
echo ""
echo -e "${GREEN}  ✅ PolyClaw installed!${NC}"
echo ""
echo "  Next steps:"
echo "  1. Create your Slack app → see docs/slack-setup.md"
echo "  2. Run: openclaw setup (connect Slack + channels)"
echo "  3. Authenticate PolyAI: openclaw skill polyctx-auth setup"
echo "  4. Start: openclaw start"
echo ""
echo "  Questions? → #polyclaw in Slack"
echo ""
