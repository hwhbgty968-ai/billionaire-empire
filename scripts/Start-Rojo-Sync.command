#!/usr/bin/env bash
# BILLIONAIRE EMPIRE — One-Click Mac Auto-Sync & Rojo Live Server
# Double-click this file in Finder (or run it in Terminal).
# - Downloads standalone Rojo 7.7.1 automatically (no Homebrew/Cargo needed)
# - Installs the Rojo Roblox Studio plugin automatically
# - Safely auto-pulls GitHub updates (`git pull --ff-only`) every 5 seconds
# - Runs `rojo serve` for live code syncing into Roblox Studio

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

ROJO_VERSION="7.7.1"
TOOLS_DIR="$REPO_DIR/.tools"
ROJO_BIN="$TOOLS_DIR/rojo"

echo "=================================================="
echo "  AVERON — Mac Automatic Live Sync Launcher"
echo "=================================================="

# 1. Install standalone Rojo binary locally if missing (no Homebrew required)
if [[ ! -x "$ROJO_BIN" ]]; then
  echo "Downloading Rojo v${ROJO_VERSION} for macOS..."
  mkdir -p "$TOOLS_DIR"
  ARCH="$(uname -m)"
  if [[ "$ARCH" == "arm64" ]]; then
    ASSET="rojo-${ROJO_VERSION}-macos-aarch64.zip"
  else
    ASSET="rojo-${ROJO_VERSION}-macos-x86_64.zip"
  fi
  URL="https://github.com/rojo-rbx/rojo/releases/download/v${ROJO_VERSION}/${ASSET}"
  TMP_ZIP="$TOOLS_DIR/rojo.zip"
  curl -fL "$URL" -o "$TMP_ZIP"
  unzip -o "$TMP_ZIP" -d "$TOOLS_DIR" >/dev/null
  rm -f "$TMP_ZIP"
  chmod +x "$ROJO_BIN"
  xattr -dr com.apple.quarantine "$ROJO_BIN" 2>/dev/null || true
  echo "Rojo installed to $ROJO_BIN"
fi

# 2. Ensure the Rojo Studio Plugin is installed into Roblox Studio Plugins folder
echo "Checking Rojo Roblox Studio plugin..."
"$ROJO_BIN" plugin install || true

# 3. Start safe background GitHub auto-pull loop on the CURRENT branch (fast-forward only, never overwrites local edits)
(
  while true; do
    sleep 5
    if git diff --quiet && git diff --cached --quiet; then
      CUR_BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo main)"
      if [[ "$CUR_BRANCH" != "HEAD" ]]; then
        OLD_HEAD="$(git rev-parse HEAD 2>/dev/null || true)"
        git pull --ff-only origin "$CUR_BRANCH" >/dev/null 2>&1 || true
        NEW_HEAD="$(git rev-parse HEAD 2>/dev/null || true)"
        if [[ -n "$NEW_HEAD" && "$OLD_HEAD" != "$NEW_HEAD" ]]; then
          echo "[AVERON Sync] Pulled latest update on $CUR_BRANCH -> $(git log -1 --oneline)"
        fi
      fi
    fi
  done
) &
PULL_PID=$!
trap 'kill $PULL_PID 2>/dev/null || true' EXIT INT TERM

ACTIVE_BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo main)"
echo ""
echo "Auto-sync is ACTIVE on branch: $ACTIVE_BRANCH (checking GitHub every 5 seconds)."
echo "Next in Roblox Studio:"
echo "  1. Go to the Plugins tab -> click Rojo -> click Connect."
echo "Keep this window open — every push from Antigravity will sync automatically!"
echo "Press Ctrl+C to stop."
echo ""

"$ROJO_BIN" serve
