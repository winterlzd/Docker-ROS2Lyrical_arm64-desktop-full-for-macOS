#!/usr/bin/env bash
# =====================================================================
#  xquartz-setup.sh — One-shot XQuartz config on macOS
#  - Writes preferences via `defaults` (no GUI clicking)
#  - Restarts XQuartz so the prefs take effect
# =====================================================================

export LANG="${LANG:-en_US.UTF-8}"
export LC_ALL="${LC_ALL:-en_US.UTF-8}"
# Compatible with macOS bundled bash 3.2
set -eo pipefail

GREEN=$'\033[0;32m'; YELLOW=$'\033[0;33m'; NC=$'\033[0m'
say()  { printf "%s[xquartz]%s %s\n" "$GREEN" "$NC" "$*"; }
warn() { printf "%s[xquartz]%s %s\n" "$YELLOW" "$NC" "$*" >&2; }

# ---- Check Homebrew ----
if ! command -v brew >/dev/null 2>&1; then
    cat >&2 <<'EOF'
[xquartz] Homebrew not found. Install it first:
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
EOF
    exit 1
fi

# ---- Install / upgrade XQuartz ----
if ! brew list --cask xquartz >/dev/null 2>&1; then
    say "Installing XQuartz via Homebrew..."
    brew install --cask xquartz
else
    say "XQuartz already installed, upgrading to latest..."
    brew upgrade --cask xquartz || true
fi

# ---- Write preferences ----
say "Configuring XQuartz preferences..."
defaults write org.x.X11 "AllowConnectionsFromNetworkClients" -bool true
defaults write org.x.X11 "AuthenticateConnections" -bool false
defaults write org.x.X11 "EnableKeyEquivalents" -bool true
defaults write org.x.X11 "SyncPasteboard" -bool true
defaults write org.x.X11 "CopyPrimarySelectionOnPaste" -bool true

# ---- Restart XQuartz ----
say "Restarting XQuartz to apply prefs..."
osascript -e 'quit app "XQuartz"' 2>/dev/null || true
sleep 1
open -a XQuartz

# ---- Wait for XQuartz to come up ----
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    if pgrep -x Xquartz >/dev/null 2>&1; then
        say "XQuartz is running"
        break
    fi
    sleep 1
done

# ---- Allow local X11 connections ----
say "Running: xhost + 127.0.0.1"
xhost + 127.0.0.1 || warn "xhost failed (XQuartz may not be ready; retry or run manually)"

cat <<'EOF'

[xquartz] Setup complete.

Next steps:
  1) Log out of macOS (or at least fully quit XQuartz via Cmd-Q) once
     so the prefs definitely take effect.
  2) cd {Your Project Directory}/ros2-lyrical-desktop
  3) ./scripts/run.sh                 # interactive shell
  4) ./scripts/run.sh rviz2            # quick GUI smoke test
EOF
