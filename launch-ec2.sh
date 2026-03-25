#!/usr/bin/env bash
# PolyClaw EC2 Launcher
# Provisions an EC2 instance with Bedrock IAM role, installs PolyClaw, connects to Slack.
#
# Usage:
#   ./launch-ec2.sh \
#     --slack-bot-token xoxb-... \
#     --slack-app-token xapp-... \
#     --name "Alice"
#
# Requirements: aws CLI, jq, ssh-keygen
# AWS credentials must be set in env or ~/.aws/credentials
set -euo pipefail

# ── Defaults ──────────────────────────────────────────────────────────────────
INSTANCE_TYPE="t3.medium"
REGION="${AWS_REGION:-eu-west-1}"
AMI_ID=""                           # auto-detected if blank
KEY_NAME="polyclaw-key-$$"
ROLE_NAME="PolyClaw-Bedrock-Access"
INSTANCE_PROFILE="PolyClaw-Bedrock-Access"
SECURITY_GROUP="polyclaw-sg"
TAG_NAME="PolyClaw"
SLACK_BOT_TOKEN=""
SLACK_APP_TOKEN=""
BOT_NAME=""
SKIP_IAM=false

# ── Colours ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; BOLD='\033[1m'; NC='\033[0m'
info()    { echo -e "${BLUE}→${NC} $*"; }
success() { echo -e "${GREEN}✓${NC} $*"; }
warn()    { echo -e "${YELLOW}⚠${NC}  $*"; }
die()     { echo -e "${RED}✗ ERROR:${NC} $*" >&2; exit 1; }
header()  { echo -e "\n${BOLD}$*${NC}"; }

# ── Parse args ────────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --slack-bot-token) SLACK_BOT_TOKEN="$2"; shift 2 ;;
    --slack-app-token) SLACK_APP_TOKEN="$2"; shift 2 ;;
    --name)            BOT_NAME="$2"; shift 2 ;;
    --region)          REGION="$2"; shift 2 ;;
    --instance-type)   INSTANCE_TYPE="$2"; shift 2 ;;
    --skip-iam)        SKIP_IAM=true; shift ;;
    *) die "Unknown arg: $1. Usage: ./launch-ec2.sh --slack-bot-token xoxb-... --slack-app-token xapp-... --name Alice" ;;
  esac
done

# ── Validate ──────────────────────────────────────────────────────────────────
[[ -z "$SLACK_BOT_TOKEN" ]] && die "--slack-bot-token required (xoxb-...)"
[[ -z "$SLACK_APP_TOKEN" ]] && die "--slack-app-token required (xapp-...)"
[[ "$SLACK_BOT_TOKEN" != xoxb-* ]] && die "Bot token should start with xoxb-"
[[ "$SLACK_APP_TOKEN" != xapp-* ]] && die "App token should start with xapp-"

command -v aws  &>/dev/null || die "aws CLI not found. Install: brew install awscli"
command -v jq   &>/dev/null || die "jq not found. Install: brew install jq"
command -v ssh  &>/dev/null || die "ssh not found"

aws sts get-caller-identity &>/dev/null || die "AWS credentials not configured. Run: aws configure"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"

# ── Interactive prompts if needed ─────────────────────────────────────────────
if [[ -z "$BOT_NAME" ]]; then
  read -rp "  Bot name (e.g. 'Alice'): " BOT_NAME
fi

echo ""
echo -e "${BOLD}  🦾 PolyClaw EC2 Launcher${NC}"
echo "  =========================="
echo "  Name:    $BOT_NAME"
echo "  Region:  $REGION"
echo "  Type:    $INSTANCE_TYPE"
echo "  Account: $ACCOUNT_ID"
echo ""

# ── 1. IAM role + instance profile ───────────────────────────────────────────
header "IAM setup"

if [[ "$SKIP_IAM" == false ]]; then
  # Create role if it doesn't exist
  if ! aws iam get-role --role-name "$ROLE_NAME" &>/dev/null; then
    info "Creating IAM role: $ROLE_NAME..."
    aws iam create-role \
      --role-name "$ROLE_NAME" \
      --assume-role-policy-document '{
        "Version":"2012-10-17",
        "Statement":[{
          "Effect":"Allow",
          "Principal":{"Service":"ec2.amazonaws.com"},
          "Action":"sts:AssumeRole"
        }]
      }' \
      --description "PolyClaw: Bedrock access for EC2 agent instances" \
      --output text > /dev/null
    success "IAM role created"
  else
    success "IAM role already exists: $ROLE_NAME"
  fi

  # Attach Bedrock policy
  if ! aws iam list-attached-role-policies --role-name "$ROLE_NAME" \
      --query 'AttachedPolicies[?PolicyName==`AmazonBedrockFullAccess`]' \
      --output text | grep -q AmazonBedrockFullAccess; then
    info "Attaching AmazonBedrockFullAccess policy..."
    aws iam attach-role-policy \
      --role-name "$ROLE_NAME" \
      --policy-arn "arn:aws:iam::aws:policy/AmazonBedrockFullAccess"
    success "Policy attached"
  fi

  # Create instance profile if needed
  if ! aws iam get-instance-profile --instance-profile-name "$INSTANCE_PROFILE" &>/dev/null; then
    info "Creating instance profile..."
    aws iam create-instance-profile \
      --instance-profile-name "$INSTANCE_PROFILE" --output text > /dev/null
    aws iam add-role-to-instance-profile \
      --instance-profile-name "$INSTANCE_PROFILE" \
      --role-name "$ROLE_NAME"
    success "Instance profile created"
    info "Waiting for IAM propagation (15s)..."
    sleep 15
  else
    success "Instance profile already exists: $INSTANCE_PROFILE"
  fi
fi

# ── 2. SSH key ────────────────────────────────────────────────────────────────
header "SSH key"
KEY_FILE="$HOME/.ssh/polyclaw-${BOT_NAME,,}.pem"
KEY_FILE="${KEY_FILE// /-}"

if [[ ! -f "$KEY_FILE" ]]; then
  info "Creating SSH key pair: $KEY_NAME..."
  aws ec2 create-key-pair \
    --region "$REGION" \
    --key-name "$KEY_NAME" \
    --query 'KeyMaterial' \
    --output text > "$KEY_FILE"
  chmod 600 "$KEY_FILE"
  success "Key saved: $KEY_FILE"
else
  # Use existing key — check if it's in AWS
  KEY_NAME="polyclaw-${BOT_NAME,,}"
  KEY_NAME="${KEY_NAME// /-}"
  if ! aws ec2 describe-key-pairs --region "$REGION" --key-names "$KEY_NAME" &>/dev/null; then
    info "Importing existing key to AWS..."
    aws ec2 import-key-pair \
      --region "$REGION" \
      --key-name "$KEY_NAME" \
      --public-key-material "fileb://<(ssh-keygen -y -f "$KEY_FILE")" &>/dev/null || \
    die "Could not import key. Delete $KEY_FILE and re-run to generate a fresh one."
  fi
  success "Using existing key: $KEY_FILE"
fi

# ── 3. Security group ─────────────────────────────────────────────────────────
header "Security group"
VPC_ID="$(aws ec2 describe-vpcs --region "$REGION" \
  --filters "Name=isDefault,Values=true" \
  --query 'Vpcs[0].VpcId' --output text)"

SG_ID="$(aws ec2 describe-security-groups \
  --region "$REGION" \
  --filters "Name=group-name,Values=$SECURITY_GROUP" "Name=vpc-id,Values=$VPC_ID" \
  --query 'SecurityGroups[0].GroupId' --output text 2>/dev/null || echo "")"

if [[ -z "$SG_ID" || "$SG_ID" == "None" ]]; then
  info "Creating security group..."
  SG_ID="$(aws ec2 create-security-group \
    --region "$REGION" \
    --group-name "$SECURITY_GROUP" \
    --description "PolyClaw agent instances" \
    --vpc-id "$VPC_ID" \
    --query 'GroupId' --output text)"
  # SSH only
  aws ec2 authorize-security-group-ingress \
    --region "$REGION" \
    --group-id "$SG_ID" \
    --protocol tcp --port 22 --cidr 0.0.0.0/0 > /dev/null
  success "Security group created: $SG_ID"
else
  success "Using existing security group: $SG_ID"
fi

# ── 4. AMI (latest Ubuntu 24.04 LTS) ─────────────────────────────────────────
header "AMI"
if [[ -z "$AMI_ID" ]]; then
  info "Finding latest Ubuntu 24.04 LTS AMI in $REGION..."
  AMI_ID="$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
      "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" \
      "Name=state,Values=available" \
    --query 'sort_by(Images, &CreationDate)[-1].ImageId' \
    --output text)"
fi
success "AMI: $AMI_ID"

# ── 5. Launch instance ────────────────────────────────────────────────────────
header "Launching EC2 instance"

# User data: runs on first boot after instance is up
USER_DATA=$(base64 << USERDATA
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# Install Node.js
curl -fsSL https://deb.nodesource.com/setup_lts.x | bash -
apt-get install -y nodejs git

# Install OpenClaw
npm install -g openclaw

# Configure Bedrock (instance role — no keys needed)
export AWS_PROFILE=default
export AWS_REGION=${REGION}
echo 'export AWS_PROFILE=default' >> /home/ubuntu/.bashrc
echo 'export AWS_REGION=${REGION}' >> /home/ubuntu/.bashrc

# Run PolyClaw installer
sudo -u ubuntu bash -c "
  export HOME=/home/ubuntu
  git clone --depth 1 https://github.com/PolyAI-LDN/PolyClaw.git /tmp/polyclaw-install
  cd /tmp/polyclaw-install
  bash install.sh --non-interactive --no-repos
  rm -rf /tmp/polyclaw-install
"

# Configure OpenClaw: Bedrock + Slack
sudo -u ubuntu bash -c "
  export HOME=/home/ubuntu
  openclaw config set agents.defaults.model.primary 'amazon-bedrock/us.anthropic.claude-sonnet-4-6-v2:0'
  openclaw config set models.bedrockDiscovery.enabled true
  openclaw config set models.bedrockDiscovery.region '${REGION}'
  openclaw config set channels.slack.botToken '${SLACK_BOT_TOKEN}'
  openclaw config set channels.slack.appToken '${SLACK_APP_TOKEN}'
"

# Write bot name to USER.md
sudo -u ubuntu sed -i \
  -e 's/YOUR_NAME_HERE/${BOT_NAME}/g' \
  /home/ubuntu/.openclaw/workspace/USER.md 2>/dev/null || true

# Install as systemd service
openclaw service install
systemctl enable openclaw
systemctl start openclaw

echo "PolyClaw boot complete" >> /var/log/polyclaw-install.log
USERDATA
)

INSTANCE_ID="$(aws ec2 run-instances \
  --region "$REGION" \
  --image-id "$AMI_ID" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name "$KEY_NAME" \
  --security-group-ids "$SG_ID" \
  --iam-instance-profile Name="$INSTANCE_PROFILE" \
  --user-data "$USER_DATA" \
  --tag-specifications \
    "ResourceType=instance,Tags=[{Key=Name,Value=${TAG_NAME}-${BOT_NAME}},{Key=Project,Value=PolyClaw}]" \
  --metadata-options "HttpTokens=required,HttpEndpoint=enabled" \
  --query 'Instances[0].InstanceId' \
  --output text)"

success "Instance launched: $INSTANCE_ID"

# ── 6. Wait for public IP ─────────────────────────────────────────────────────
header "Waiting for instance..."
info "This takes ~2 minutes while the instance starts and installs PolyClaw"

aws ec2 wait instance-running --region "$REGION" --instance-ids "$INSTANCE_ID"

PUBLIC_IP="$(aws ec2 describe-instances \
  --region "$REGION" \
  --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text)"

success "Instance running: $PUBLIC_IP"

# ── 7. Done ───────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}${BOLD}  ✅ PolyClaw launched!${NC}"
echo ""
echo "  Instance: $INSTANCE_ID"
echo "  IP:       $PUBLIC_IP"
echo "  Region:   $REGION"
echo ""
echo "  SSH in:"
echo "    ssh -i $KEY_FILE ubuntu@$PUBLIC_IP"
echo ""
echo "  Check install progress (wait ~2 min for boot script):"
echo "    ssh -i $KEY_FILE ubuntu@$PUBLIC_IP 'tail -f /var/log/polyclaw-install.log'"
echo ""
echo "  The bot will appear in Slack once the service starts (~3-4 min total)."
echo ""
echo "  To complete setup (polyctx auth, ADK key, Datadog):"
echo "    ssh -i $KEY_FILE ubuntu@$PUBLIC_IP"
echo "    openclaw skill polyctx-auth setup   # opens device code flow"
echo ""
