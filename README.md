# 🦅 OpenClaw Full Auto Installer

One-click installer for OpenClaw with **9 AI models** pre-configured, plus plugin and skill structure similar to the osint-suite example.

## Quick Install (One-Liner)

```bash
curl -sSL https://raw.githubusercontent.com/dikurdikur/openclaw-full-auto-installer/main/install.sh | bash
```

## Manual Install

```bash
git clone https://github.com/dikurdikur/openclaw-full-auto-installer.git
cd openclaw-full-auto-installer
chmod +x install.sh
./install.sh
```

## With Custom Keys

```bash
export OPENROUTER_KEY="***"
export NVIDIA_KEY="***"
export BOT_TOKEN="your_t…oken"
export CHAT_ID="your_telegram_user_id"
export GITHUB_TOKEN="***"
curl -sSL https://raw.githubusercontent.com/dikurdikur/openclaw-full-auto-installer/main/install.sh | bash
```

## Repository Structure (like openclaw-osint-suite)

```
openclaw-full-auto-installer/
├── install.sh           # Main installer
├── uninstall.sh         # Cleanup script
├── README.md            # This file
├── plugins/
│   └── godmode/         # OpenClaw plugin files
│       ├── HOOK.md
│       ├── godmode.mjs
│       ├── index.js
│       └── openclaw.plugin.json
└── skills/
    └── godmode/         # OpenClaw skill files
        └── openclaw.skill.json
```

## Models Configured (9 Total)

| # | Model | Context | Cost |
|---|-------|---------|------|
| 🦅 | **Owl Alpha** (primary) | 1.05M | Free |
| 1 | Nemotron 3 Ultra 550B | 1.0M | Free |
| 2 | Nemotron 3 Super 120B | 1.0M | Free |
| 3 | DeepSeek V4 Flash | 1.0M | $0.10/$0.20 |
| 4 | Laguna M.1 | 256K | Free |
| 5 | Kimi K2.6 | 256K | $0.95/$4.00 |
| 6 | GLM 5.1 | 204.8K | $1.40/$4.40 |
| 7 | MiniMax M2.7 | 204.8K | $0.30/$1.20 |
| 8 | GPT-OSS 120B | 131K | Free |

## Requirements

- Linux (Ubuntu/Debian/CentOS/Arch/Alpine) or macOS
- `curl`, `git`
- Node.js 22.x (auto-installed)
- 4GB+ RAM, 10GB+ disk
- OpenRouter API key

## Uninstall

```bash
curl -sSL https://raw.githubusercontent.com/dikurdikur/openclaw-full-auto-installer/main/uninstall.sh | bash
```

## After Install

```bash
openclaw gateway start    # Start
openclaw gateway stop     # Stop
openclaw gateway restart  # Restart
openclaw gateway status   # Status
```

Dashboard: `http://localhost:18789`

## License

MIT
