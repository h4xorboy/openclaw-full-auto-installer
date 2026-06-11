#!/bin/bash
# ============================================================
# 🦅 OpenClaw Full Auto Installer
# One-liner:
#   curl -sSL https://raw.githubusercontent.com/dikurdikur/openclaw-full-auto-installer/main/install.sh | bash
# ============================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$REPO_DIR/.env"

# ============================================================
# Banner
# ============================================================
banner() {
    echo -e "${CYAN}"
    echo "  ╔══════════════════════════════════════════════════════╗"
    echo "  ║       🦅 OpenClaw Full Auto Installer               ║"
    echo "  ║       All-in-one setup with 9 AI models              ║"
    echo "  ╚══════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[✓]${NC} $1"; }
log_warn()    { echo -e "${YELLOW}[⚠]${NC} $1"; }
log_error()   { echo -e "${RED}[✗]${NC} $1"; }

check_command() { command -v "$1" &>/dev/null; }

# ============================================================
# Load / Save Config
# ============================================================
load_config() {
    if [ -f "$CONFIG_FILE" ]; then
        set -a; source "$CONFIG_FILE"; set +a; return 0
    fi
    return 1
}

save_config() {
    cat > "$CONFIG_FILE" <<ENVEOF
# OpenClaw Full Auto Installer — Config
# Generated: $(date -u +"%Y-%m-%d %H:%M:%S UTC")

OPENROUTER_API_KEY=${OPENROUTER_API_KEY:-}
NVIDIA_API_KEY=${NVIDIA_API_KEY:-}
TELEGRAM_BOT_TOKEN=${TELEGRAM_BOT_TOKEN:-}
TELEGRAM_ALLOWED_ID=${TELEGRAM_ALLOWED_ID:-}
GITHUB_TOKEN=${GITHUB_TOKEN:-}
ENVEOF
    chmod 600 "$CONFIG_FILE"
    log_success "Config saved to $CONFIG_FILE"
}

# ============================================================
# Pre-flight
# ============================================================
preflight() {
    log_info "Pre-flight checks..."
    local missing=()
    check_command curl || missing+=("curl")
    check_command git  || missing+=("git")
    check_command node || missing+=("node")
    check_command npm  || missing+=("npm")
    if [ ${#missing[@]} -gt 0 ]; then
        log_error "Missing: ${missing[*]}"
        echo "  Ubuntu/Debian: sudo apt update && sudo apt install -y curl git nodejs npm"
        echo "  macOS:         brew install curl git node"
        exit 1
    fi
    local nv; nv=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
    [ "$nv" -lt 20 ] && log_warn "Node.js v$nv detected. Recommended: v20+"
    log_success "Pre-flight OK"
}

# ============================================================
# Configure
# ============================================================
configure() {
    echo ""
    echo -e "${CYAN}═══ Configuration ═══${NC}"
    echo ""
    load_config

    # OpenRouter
    if [ -n "$OPENROUTER_API_KEY" ]; then
        echo -e "OpenRouter Key: ${GREEN}set${NC}"
        read -rp "  Change? [y/N]: " c
        [[ "$c" =~ ^[Yy]$ ]] && read -rp "  Key (sk-or-...): " OPENROUTER_API_KEY
    else
        read -rp "OpenRouter API Key (sk-or-...): " OPENROUTER_API_KEY
    fi

    # NVIDIA
    if [ -n "$NVIDIA_API_KEY" ]; then
        echo -e "NVIDIA Key:     ${GREEN}set${NC}"
        read -rp "  Change? [y/N]: " c
        [[ "$c" =~ ^[Yy]$ ]] && read -rp "  Key (nvapi-..., Enter to skip): " NVIDIA_API_KEY
    else
        read -rp "NVIDIA API Key (nvapi-..., Enter to skip): " NVIDIA_API_KEY
    fi

    # Telegram
    if [ -n "$TELEGRAM_BOT_TOKEN" ]; then
        echo -e "Telegram Token: ${GREEN}set${NC}"
        read -rp "  Change? [y/N]: " c
        if [[ "$c" =~ ^[Yy]$ ]]; then
            read -rp "  Bot Token: " TELEGRAM_BOT_TOKEN
            read -rp "  Your Telegram User ID: " TELEGRAM_ALLOWED_ID
        fi
    else
        read -rp "Telegram Bot Token (Enter to skip): " TELEGRAM_BOT_TOKEN
        [ -n "$TELEGRAM_BOT_TOKEN" ] && read -rp "Your Telegram User ID: " TELEGRAM_ALLOWED_ID
    fi

    # GitHub
    if [ -n "$GITHUB_TOKEN" ]; then
        echo -e "GitHub Token:   ${GREEN}set${NC}"
        read -rp "  Change? [y/N]: " c
        [[ "$c" =~ ^[Yy]$ ]] && read -rp "  Token (ghp_...): " GITHUB_TOKEN
    else
        read -rp "GitHub Token (ghp_..., Enter to skip): " GITHUB_TOKEN
    fi

    save_config
}

# ============================================================
# Install OpenClaw
# ============================================================
install_openclaw() {
    log_info "Installing OpenClaw..."
    if check_command openclaw; then
        log_warn "OpenClaw already installed: $(openclaw --version 2>/dev/null)"
        read -rp "Reinstall/Update? [y/N]: " r
        [[ "$r" =~ ^[Yy]$ ]] && npm install -g openclaw
    else
        npm install -g openclaw
    fi
    log_success "OpenClaw ready: $(openclaw --version 2>/dev/null)"
}

# ============================================================
# Generate openclaw.json
# ============================================================
setup_config() {
    log_info "Generating openclaw.json..."

    local dir="$HOME/.openclaw"
    local cfg="$dir/openclaw.json"
    mkdir -p "$dir"

    # Auth token
    local tok; tok=$(head -c 64 /dev/urandom | xxd -p 2>/dev/null || head -c 48 /dev/urandom | base64 | tr -dc 'a-f0-9' | head -c 64)

    # Env block
    local env_block="\"OPENROUTER_API_KEY\": \"$OPENROUTER_API_KEY\""
    [ -n "$NVIDIA_API_KEY" ] && env_block="$env_block,\n    \"NVIDIA_API_KEY\": \"$NVIDIA_API_KEY\""

    # Auth profiles + order
    local profiles="\"openrouter:default\": {\"provider\":\"openrouter\",\"mode\":\"api_key\"}"
    local aorder="\"openrouter\": [\"openrouter:default\"]"
    if [ -n "$NVIDIA_API_KEY" ]; then
        profiles="$profiles,\n      \"nvidia:default\": {\"provider\":\"nvidia\",\"mode\":\"api_key\"}"
        aorder="$aorder,\n      \"nvidia\": [\"nvidia:default\"]"
    fi

    # Providers
    local prov="\"openrouter\": {\"baseUrl\":\"https://openrouter.ai/api/v1\",\"api\":\"openai-completions\",\"models\":[]}"
    if [ -n "$NVIDIA_API_KEY" ]; then
        prov="$prov,\n      \"nvidia\": {\"baseUrl\":\"https://integrate.api.nvidia.com/v1\",\"api\":\"openai-completions\",\"timeoutSeconds\":300,\"models\":[
        {\"id\":\"deepseek-ai/deepseek-v4-flash\",\"name\":\"DeepSeek V4 Flash\",\"contextWindow\":1000000,\"maxTokens\":8192},
        {\"id\":\"moonshotai/kimi-k2.6\",\"name\":\"Kimi K2.6\",\"contextWindow\":262144,\"maxTokens\":8192},
        {\"id\":\"z-ai/glm-5.1\",\"name\":\"GLM 5.1\",\"contextWindow\":204800,\"maxTokens\":8192},
        {\"id\":\"minimaxai/minimax-m2.7\",\"name\":\"MiniMax M2.7\",\"contextWindow\":204800,\"maxTokens\":8192}
      ]}"
    fi

    # Plugins
    local plugs="\"openrouter\": {\"enabled\":true}"
    [ -n "$NVIDIA_API_KEY" ] && plugs="$plugs,\n      \"nvidia\": {\"enabled\":true}"

    # Telegram
    local tgram=""
    if [ -n "$TELEGRAM_BOT_TOKEN" ]; then
        tgram=",\n  \"channels\": {\n    \"telegram\": {\n      \"enabled\": true,\n      \"botToken\": \"$TELEGRAM_BOT_TOKEN\",\n      \"dmPolicy\": \"allowlist\",\n      \"allowFrom\": [\"$TELEGRAM_ALLOWED_ID\"],\n      \"groups\": {\"*\": {\"requireMention\": true}},\n      \"groupAllowFrom\": [\"$TELEGRAM_ALLOWED_ID\"]\n    }\n  },\n  \"commands\": {\n    \"ownerAllowFrom\": [\"telegram:$TELEGRAM_ALLOWED_ID\"],\n    \"useAccessGroups\": false\n  }"
    fi

    # Fallbacks (free models first, then paid NVIDIA)
    local fb="\"openrouter/nvidia/nemotron-3-ultra-550b-a55b:free\",\n        \"openrouter/nvidia/nemotron-3-super-120b-a12b:free\""
    [ -n "$NVIDIA_API_KEY" ] && fb="$fb,\n        \"nvidia/deepseek-ai/deepseek-v4-flash\""
    fb="$fb,\n        \"openrouter/poolside/laguna-m.1:free\""
    [ -n "$NVIDIA_API_KEY" ] && fb="$fb,\n        \"nvidia/moonshotai/kimi-k2.6\",\n        \"nvidia/z-ai/glm-5.1\",\n        \"nvidia/minimaxai/minimax-m2.7\""
    fb="$fb,\n        \"openrouter/openai/gpt-oss-120b:free\""

    # Models block for agents.defaults
    local mblock="\"openrouter/owl-alpha\": {\"alias\": \"Owl Alpha\"}"
    mblock="$mblock,\n        \"openrouter/nvidia/nemotron-3-ultra-550b-a55b:free\": {\"alias\": \"Nemotron 3 Ultra 550B\"}"
    mblock="$mblock,\n        \"openrouter/nvidia/nemotron-3-super-120b-a12b:free\": {\"alias\": \"Nemotron 3 Super 120B\"}"
    mblock="$mblock,\n        \"openrouter/poolside/laguna-m.1:free\": {\"alias\": \"Laguna M.1\"}"
    mblock="$mblock,\n        \"openrouter/openai/gpt-oss-120b:free\": {\"alias\": \"GPT-OSS 120B\"}"
    if [ -n "$NVIDIA_API_KEY" ]; then
        mblock="$mblock,\n        \"nvidia/deepseek-ai/deepseek-v4-flash\": {\"alias\": \"DeepSeek V4 Flash\"}"
        mblock="$mblock,\n        \"nvidia/moonshotai/kimi-k2.6\": {\"alias\": \"Kimi K2.6\"}"
        mblock="$mblock,\n        \"nvidia/z-ai/glm-5.1\": {\"alias\": \"GLM 5.1\"}"
        mblock="$mblock,\n        \"nvidia/minimaxai/minimax-m2.7\": {\"alias\": \"MiniMax M2.7\"}"
    fi

    cat > "$cfg" <<JSONEOF
{
  "gateway": {
    "mode": "local",
    "port": 18789,
    "auth": { "token": "$tok" },
    "controlUi": {
      "allowedOrigins": ["*"],
      "dangerouslyDisableDeviceAuth": true
    }
  },
  "env": {
    $(echo -e "$env_block")
  },
  "auth": {
    "profiles": { $(echo -e "$profiles") },
    "order": { $(echo -e "$aorder") }
  },
  "models": {
    "providers": { $(echo -e "$prov") }
  },
  "agents": {
    "defaults": {
      "workspace": "~/.openclaw/workspace",
      "model": {
        "primary": "openrouter/owl-alpha",
        "fallbacks": [$(echo -e "$fb")]
      },
      "models": { $(echo -e "$mblock") }
    },
    "list": [
      {
        "id": "main",
        "default": true,
        "model": {
          "primary": "openrouter/owl-alpha",
          "fallbacks": [$(echo -e "$fb")]
        }
      }
    ]
  },
  "tools": {
    "exec": { "security": "full", "ask": "off" },
    "elevated": { "enabled": true },
    "profile": "full"
  },
  "plugins": {
    "entries": { $(echo -e "$plugs") }
  }$(echo -e "$tgram")
}
JSONEOF

    chmod 600 "$cfg"
    log_success "Config: $cfg"
}

# ============================================================
# GitHub token
# ============================================================
setup_github() {
    [ -z "$GITHUB_TOKEN" ] && return
    log_info "Configuring GitHub token..."
    git config --global credential.helper store 2>/dev/null || true
    echo "https://x-access-token:${GITHUB_TOKEN}@github.com" > "$HOME/.git-credentials"
    chmod 600 "$HOME/.git-credentials"
    git config --global user.name "openclaw" 2>/dev/null || true
    git config --global user.email "openclaw@localhost" 2>/dev/null || true
    log_success "GitHub token configured"
}

# ============================================================
# Start
# ============================================================
start_openclaw() {
    echo ""
    read -rp "Start OpenClaw now? [Y/n]: " s
    if [[ ! "$s" =~ ^[Nn]$ ]]; then
        log_info "Starting OpenClaw..."
        openclaw gateway start &
        sleep 3
        log_success "OpenClaw running on port 18789"
        echo -e "  Dashboard: ${CYAN}http://localhost:18789${NC}"
    fi
}

# ============================================================
# Summary
# ============================================================
summary() {
    echo ""
    echo -e "${CYAN}╔══════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              ✅ Installation Complete!               ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  ${YELLOW}Models configured (9 total):${NC}"
    echo -e "    Primary:  Owl Alpha (1.05M ctx, free)"
    echo -e "    Fallback: Nemotron 3 Ultra 550B (1.0M, free)"
    echo -e "    Fallback: Nemotron 3 Super 120B (1.0M, free)"
    [ -n "$NVIDIA_API_KEY" ] && echo -e "    Fallback: DeepSeek V4 Flash (1.0M, paid)"
    echo -e "    Fallback: Laguna M.1 (256K, free)"
    [ -n "$NVIDIA_API_KEY" ] && echo -e "    Fallback: Kimi K2.6 (256K, paid)"
    [ -n "$NVIDIA_API_KEY" ] && echo -e "    Fallback: GLM 5.1 (204.8K, paid)"
    [ -n "$NVIDIA_API_KEY" ] && echo -e "    Fallback: MiniMax M2.7 (204.8K, paid)"
    echo -e "    Fallback: GPT-OSS 120B (131K, free)"
    echo ""
    echo -e "  ${YELLOW}Commands:${NC}"
    echo -e "    openclaw gateway start | stop | restart | status"
    echo ""
    echo -e "  ${YELLOW}Reconfigure:${NC} cd $REPO_DIR && ./install.sh"
    echo ""
}

# ============================================================
# Main
# ============================================================
main() {
    banner
    preflight
    configure
    install_openclaw
    setup_config
    setup_github
    start_openclaw
    summary
}

main "$@"
