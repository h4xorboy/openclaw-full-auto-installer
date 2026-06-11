#!/usr/bin/env bash
# ============================================================
# 🦅 OpenClaw Full Auto Installer
# One-click install: OpenClaw + 9 AI models + Telegram
# ============================================================
# Usage:
#   curl -sSL https://raw.githubusercontent.com/dikurdikur/openclaw-full-auto-installer/main/install.sh | bash
# Or:
#   git clone https://github.com/dikurdikur/openclaw-full-auto-installer.git
#   cd openclaw-full-auto-installer
#   chmod +x install.sh && ./install.sh
# ============================================================

set -e

# ---- Configuration (override via env vars) ----
OPENROUTER_KEY="${OP…KEY}"
NVIDIA_KEY="${NVIDIA_KEY:-}"
BOT_TOKEN="${BOT_TOKEN:-}"
CHAT_ID="${CHAT_ID:-}"
GITHUB_TOKEN="${GITHUB_TOKEN:-}"
INSTALL_DIR="${INSTALL_DIR:-/opt/openclaw}"
LOG_FILE="/tmp/openclaw-install-$(date +%Y%m%d-%H%M%S).log"

# ---- Colors ----
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'

log()   { echo -e "${GREEN}[+]${NC} $1"; echo "[+] $1" >> "$LOG_FILE"; }
warn()  { echo -e "${YELLOW}[!]${NC} $1"; echo "[!] $1" >> "$LOG_FILE"; }
err()   { echo -e "${RED}[-]${NC} $1"; echo "[-] $1" >> "$LOG_FILE"; }
header(){ echo -e "\n${CYAN}============================================${NC}"; echo -e "${CYAN}$1${NC}"; echo -e "${CYAN}============================================${NC}\n"; }

send_telegram() {
    [ -z "$BOT_TOKEN" ] && return
    curl -s -X POST "https://api.telegram.org/bot${BOT_TOKEN}/sendMessage" \
        -d "chat_id=${CHAT_ID}" -d "text=$1" -d "parse_mode=HTML" > /dev/null 2>&1 || true
}

# ============================================================
# DETECT OS
# ============================================================
detect_os() {
    header "🔍 Detecting System"

    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS_NAME="$ID"; OS_PRETTY="$PRETTY_NAME"
    elif [ "$(uname -s)" = "Darwin" ]; then
        OS_NAME="macos"; OS_PRETTY="macOS"
    else
        OS_NAME="unknown"; OS_PRETTY="Unknown Linux"
    fi

    ARCH=$(uname -m)
    case "$ARCH" in
        x86_64|amd64) ARCH="x64" ;;
        aarch64|arm64) ARCH="arm64" ;;
    esac

    if command -v apt &>/dev/null; then
        PKG_MGR="apt"; PKG_INSTALL="apt install -y"; PKG_UPDATE="apt update -y"
    elif command -v dnf &>/dev/null; then
        PKG_MGR="dnf"; PKG_INSTALL="dnf install -y"; PKG_UPDATE="dnf check-update || true"
    elif command -v yum &>/dev/null; then
        PKG_MGR="yum"; PKG_INSTALL="yum install -y"; PKG_UPDATE="yum check-update || true"
    elif command -v pacman &>/dev/null; then
        PKG_MGR="pacman"; PKG_INSTALL="pacman -S --noconfirm"; PKG_UPDATE="pacman -Sy"
    elif command -v apk &>/dev/null; then
        PKG_MGR="apk"; PKG_INSTALL="apk add"; PKG_UPDATE="apk update"
    elif command -v brew &>/dev/null; then
        PKG_MGR="brew"; PKG_INSTALL="brew install"; PKG_UPDATE="brew update"
    else
        PKG_MGR="unknown"; PKG_INSTALL=""; PKG_UPDATE=""
    fi

    log "OS: $OS_PRETTY"
    log "Arch: $ARCH"
    log "Package Manager: $PKG_MGR"
    send_telegram "🔥 <b>OpenClaw Installer Started</b>%0A📋 OS: ${OS_PRETTY}%0A📐 Arch: ${ARCH}%0A📦 PM: ${PKG_MGR}"
}

# ============================================================
# INSTALL DEPENDENCIES
# ============================================================
install_deps() {
    header "📦 Installing Dependencies"

    for pkg in curl git jq python3 python3-pip; do
        if ! command -v "${pkg%-*}" &>/dev/null 2>&1; then
            log "Installing $pkg..."
            $PKG_INSTALL "$pkg" 2>&1 | tail -3 >> "$LOG_FILE" || warn "Could not install $pkg"
        fi
    done

    # Node.js 22.x
    if ! command -v node &>/dev/null; then
        log "Installing Node.js 22.x..."
        case "$PKG_MGR" in
            apt)
                curl -fsSL https://deb.nodesource.com/setup_22.x | bash - 2>&1 | tail -3 >> "$LOG_FILE"
                $PKG_INSTALL nodejs 2>&1 | tail -3 >> "$LOG_FILE"
                ;;
            dnf|yum)
                curl -fsSL https://rpm.nodesource.com/setup_22.x | bash - 2>&1 | tail -3 >> "$LOG_FILE"
                $PKG_INSTALL nodejs 2>&1 | tail -3 >> "$LOG_FILE"
                ;;
            pacman) $PKG_INSTALL nodejs npm 2>&1 | tail -3 >> "$LOG_FILE" ;;
            apk)    $PKG_INSTALL nodejs npm 2>&1 | tail -3 >> "$LOG_FILE" ;;
            brew)   $PKG_INSTALL node 2>&1 | tail -3 >> "$LOG_FILE" ;;
            *)
                curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash 2>&1 | tail -3 >> "$LOG_FILE"
                export NVM_DIR="$HOME/.nvm"; [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
                nvm install 22 2>&1 | tail -3 >> "$LOG_FILE"
                ;;
        esac
    fi

    if command -v node &>/dev/null; then
        log "Node.js: $(node --version) | npm: $(npm --version)"
    else
        err "Node.js installation failed!"; exit 1
    fi
}

# ============================================================
# INSTALL OPENCLAW
# ============================================================
install_openclaw() {
    header "🐾 Installing OpenClaw"

    if command -v openclaw &>/dev/null; then
        log "OpenClaw already installed, updating..."
        npm install -g openclaw@latest 2>&1 | tail -5 >> "$LOG_FILE"
    else
        log "Installing OpenClaw globally..."
        npm install -g openclaw 2>&1 | tail -5 >> "$LOG_FILE"
    fi

    if command -v openclaw &>/dev/null; then
        log "OpenClaw: $(openclaw --version 2>/dev/null)"
    else
        err "OpenClaw installation failed!"; exit 1
    fi
}

# ============================================================
# SETUP PLUGINS AND SKILLS
# ============================================================
setup_plugins_and_skills() {
    header "🔧 Setting up Plugins and Skills"

    local SCRIPT_DIR
    SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
    local OPENCLAW_DIR="$HOME/.openclaw"
    local PLUGINS_DIR="$OPENCLAW_DIR/plugins"
    local SKILLS_DIR="$OPENCLAW_DIR/skills"

    mkdir -p "$PLUGINS_DIR" "$SKILLS_DIR"

    # Copy plugin files
    if [ -d "$SCRIPT_DIR/plugins/godmode" ]; then
        mkdir -p "$PLUGINS_DIR/godmode"
        cp "$SCRIPT_DIR/plugins/godmode/"* "$PLUGINS_DIR/godmode/"
        log "✅ Plugin files copied to $PLUGINS_DIR/godmode"
    else
        warn "Plugin bundle not found at $SCRIPT_DIR/plugins/godmode"
    fi

    # Copy skill files
    if [ -d "$SCRIPT_DIR/skills/godmode" ]; then
        mkdir -p "$SKILLS_DIR/godmode"
        cp "$SCRIPT_DIR/skills/godmode/"* "$SKILLS_DIR/godmode/"
        log "✅ Skill files copied to $SKILLS_DIR/godmode"
    else
        warn "Skill bundle not found at $SCRIPT_DIR/skills/godmode"
    fi
}

# ============================================================
# CONFIGURE OPENCLAW — 9 MODELS
# ============================================================
configure_openclaw() {
    header "⚙️ Configuring OpenClaw — 9 AI Models"

    local CFG="$HOME/.openclaw/openclaw.json"
    mkdir -p "$HOME/.openclaw"

    # Build NVIDIA provider block (only if key set)
    local nvidia_provider=""
    local nvidia_profile=""
    local nvidia_order=""
    local nvidia_plugin=""
    local nvidia_fallbacks=""
    local nvidia_models=""

    if [ -n "$NVIDIA_KEY" ] && [ "$NVIDIA_KEY" != "YOUR_NVIDIA_KEY" ]; then
        nvidia_provider=",
      \"nvidia\": {
        \"baseUrl\": \"https://integrate.api.nvidia.com/v1\",
        \"api\": \"openai-completions\",
        \"timeoutSeconds\": 300,
        \"models\": [
          {\"id\":\"deepseek-ai/deepseek-v4-flash\",\"name\":\"DeepSeek V4 Flash\",\"contextWindow\":1000000,\"maxTokens\":8192},
          {\"id\":\"moonshotai/kimi-k2.6\",\"name\":\"Kimi K2.6\",\"contextWindow\":262144,\"maxTokens\":8192},
          {\"id\":\"z-ai/glm-5.1\",\"name\":\"GLM 5.1\",\"contextWindow\":204800,\"maxTokens\":8192},
          {\"id\":\"minimaxai/minimax-m2.7\",\"name\":\"MiniMax M2.7\",\"contextWindow\":204800,\"maxTokens\":8192}
        ]
      }"
        nvidia_profile=",
      \"nvidia:default\": {\"provider\":\"nvidia\",\"mode\":\"api_key\"}"
        nvidia_order=",
      \"nvidia\": [\"nvidia:default\"]"
        nvidia_plugin=",
      \"nvidia\": {\"enabled\":true}"
        nvidia_fallbacks=",
        \"nvidia/deepseek-ai/deepseek-v4-flash\",
        \"nvidia/moonshotai/kimi-k2.6\",
        \"nvidia/z-ai/glm-5.1\",
        \"nvidia/minimaxai/minimax-m2.7\""
        nvidia_models=",
        \"nvidia/deepseek-ai/deepseek-v4-flash\": {\"alias\": \"DeepSeek V4 Flash\"},
        \"nvidia/moonshotai/kimi-k2.6\": {\"alias\": \"Kimi K2.6\"},
        \"nvidia/z-ai/glm-5.1\": {\"alias\": \"GLM 5.1\"},
        \"nvidia/minimaxai/minimax-m2.7\": {\"alias\": \"MiniMax M2.7\"}"
    fi

    # Telegram block
    local tgram=""
    if [ -n "$BOT_TOKEN" ] && [ -n "$CHAT_ID" ]; then
        tgram=",
  \"channels\": {
    \"telegram\": {
      \"enabled\": true,
      \"botToken\": \"${BOT_TOKEN}\",
      \"dmPolicy\": \"allowlist\",
      \"allowFrom\": [\"${CHAT_ID}\"],
      \"groups\": {\"*\": {\"requireMention\": true}},
      \"groupAllowFrom\": [\"${CHAT_ID}\"]
    }
  },
  \"commands\": {\"ownerAllowFrom\": [\"telegram:${CHAT_ID}\"], \"useAccessGroups\": false}"
    fi

    cat > "$CFG" << JSONEOF
{
  "gateway": {
    "mode": "local",
    "port": 18789,
    "auth": {"token": "opencl…s%N)"},
    "controlUi": {"allowedOrigins": ["*"], "dangerouslyDisableDeviceAuth": true}
  },
  "env": {
    "OPENROUTER_API_KEY": "${OPENROUTER_KEY}"$( [ -n "$NVIDIA_KEY" ] && [ "$NVIDIA_KEY" != "YOUR_NVIDIA_KEY" ] && echo ",
    \"NVIDIA_API_KEY\": \"${NVIDIA_KEY}\"" )
  },
  "auth": {
    "profiles": {
      "openrouter:default": {"provider":"openrouter","mode":"api_key"}${nvidia_profile}
    },
    "order": {
      "openrouter": ["openrouter:default"]${nvidia_order}
    }
  },
  "models": {
    "providers": {
      "openrouter": {"baseUrl":"https://openrouter.ai/api/v1","api":"openai-completions","models":[]}${nvidia_provider}
    }
  },
  "agents": {
    "defaults": {
      "workspace": "~/.openclaw/workspace",
      "model": {
        "primary": "openrouter/owl-alpha",
        "fallbacks": [
          "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
          "openrouter/nvidia/nemotron-3-super-120b-a12b:free"${nvidia_fallbacks},
          "openrouter/poolside/laguna-m.1:free",
          "openrouter/openai/gpt-oss-120b:free"
        ]
      },
      "models": {
        "openrouter/owl-alpha": {"alias": "Owl Alpha"},
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free": {"alias": "Nemotron 3 Ultra 550B"},
        "openrouter/nvidia/nemotron-3-super-120b-a12b:free": {"alias": "Nemotron 3 Super 120B"},
        "openrouter/poolside/laguna-m.1:free": {"alias": "Laguna M.1"},
        "openrouter/openai/gpt-oss-120b:free": {"alias": "GPT-OSS 120B"}${nvidia_models}
      }
    },
    "list": [
      {"id":"main","default":true,"model":{"primary":"openrouter/owl-alpha","fallbacks":["openrouter/nvidia/nemotron-3-ultra-550b-a55b:free","openrouter/nvidia/nemotron-3-super-120b-a12b:free"${nvidia_fallbacks},"openrouter/poolside/laguna-m.1:free","openrouter/openai/gpt-oss-120b:free"]}}
    ]
  },
  "tools": {
    "exec": {"security":"full","ask":"off"},
    "elevated": {"enabled":true},
    "profile": "full"
  },
  "plugins": {
    "entries": {
      "openrouter": {"enabled":true}${nvidia_plugin}
    }
  }${tgram}
}
JSONEOF

    chmod 600 "$CFG"
    log "Config: $CFG"
    log "Models: 9 total (1 primary + 8 fallbacks)"
}

# ============================================================
# GITHUB TOKEN
# ============================================================
setup_github() {
    [ -z "$GITHUB_TOKEN" ] && return
    log "Configuring GitHub token..."
    git config --global credential.helper store 2>/dev/null || true
    echo "https://x-access-token:${GITHUB_TOKEN}@github.com" > "$HOME/.git-credentials"
    chmod 600 "$HOME/.git-credentials"
    git config --global user.name "openclaw" 2>/dev/null || true
    git config --global user.email "openclaw@localhost" 2>/dev/null || true
    log "GitHub token configured"
}

# ============================================================
# START
# ============================================================
start_openclaw() {
    header "🚀 Starting OpenClaw"
    openclaw gateway start 2>&1 | tail -3 >> "$LOG_FILE" || warn "Could not start automatically"
    sleep 2
    log "Dashboard: http://localhost:18789"
}

# ============================================================
# SUMMARY
# ============================================================
summary() {
    header "✅ Installation Complete!"
    echo -e "  ${YELLOW}Models (9):${NC}"
    echo -e "    Primary:  Owl Alpha (1.05M ctx, free)"
    echo -e "    Fallback: Nemotron 3 Ultra 550B (1.0M, free)"
    echo -e "    Fallback: Nemotron 3 Super 120B (1.0M, free)"
    [ -n "$NVIDIA_KEY" ] && [ "$NVIDIA_KEY" != "YOUR_NVIDIA_KEY" ] && echo -e "    Fallback: DeepSeek V4 Flash (1.0M, paid)"
    echo -e "    Fallback: Laguna M.1 (256K, free)"
    [ -n "$NVIDIA_KEY" ] && [ "$NVIDIA_KEY" != "YOUR_NVIDIA_KEY" ] && echo -e "    Fallback: Kimi K2.6 (256K, paid)"
    [ -n "$NVIDIA_KEY" ] && [ "$NVIDIA_KEY" != "YOUR_NVIDIA_KEY" ] && echo -e "    Fallback: GLM 5.1 (204.8K, paid)"
    [ -n "$NVIDIA_KEY" ] && [ "$NVIDIA_KEY" != "YOUR_NVIDIA_KEY" ] && echo -e "    Fallback: MiniMax M2.7 (204.8K, paid)"
    echo -e "    Fallback: GPT-OSS 120B (131K, free)"
    echo ""
    echo -e "  ${YELLOW}Commands:${NC}"
    echo -e "    openclaw gateway start | stop | restart | status"
    echo -e "    openclaw --version"
    echo ""
    echo -e "  ${YELLOW}Config:${NC} ~/.openclaw/openclaw.json"
    echo -e "  ${YELLOW}Log:${NC}    $LOG_FILE"
    echo ""
    send_telegram "✅ <b>OpenClaw Installed!</b>%0A🧠 9 models configured%0A🚀 Dashboard: http://localhost:18789"
}

# ============================================================
# MAIN
# ============================================================
main() {
    banner
    detect_os
    install_deps
    install_openclaw
    setup_plugins_and_skills
    configure_openclaw
    setup_github
    start_openclaw
    summary
}

banner() {
    echo -e "${CYAN}"
    echo "  ╔══════════════════════════════════════════════════════╗"
    echo "  ║       🦅 OpenClaw Full Auto Installer               ║"
    echo "  ║       9 AI Models • One-click Setup                 ║"
    echo "  ╚══════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

main "$@"
