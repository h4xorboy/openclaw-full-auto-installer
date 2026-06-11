#!/usr/bin/env bash
# ============================================================
# 🦅 OpenClaw Full Auto Installer — Uninstaller
# Usage: curl -sSL https://raw.githubusercontent.com/dikurdikur/openclaw-full-auto-installer/main/uninstall.sh | bash
# ============================================================
set -e
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'

echo -e "${CYAN}"
echo "  ╔══════════════════════════════════════════════════════╗"
echo "  ║       🦅 OpenClaw Uninstaller                       ║"
echo "  ╚══════════════════════════════════════════════════════╝"
echo -e "${NC}"

read -rp "Remove OpenClaw + all config? [y/N]: " c
[[ ! "$c" =~ ^[Yy]$ ]] && echo "Aborted." && exit 0

command -v openclaw &>/dev/null && openclaw gateway stop 2>/dev/null || true
command -v openclaw &>/dev/null && npm uninstall -g openclaw 2>/dev/null || true
[ -d "$HOME/.openclaw" ] && rm -rf "$HOME/.openclaw"
[ -f "$HOME/.git-credentials" ] && rm -f "$HOME/.git-credentials"

echo -e "${GREEN}[✓]${NC} OpenClaw removed."
