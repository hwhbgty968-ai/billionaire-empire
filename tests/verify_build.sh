#!/usr/bin/env bash
set -euo pipefail

export PATH="/home/antigravity/.local/bin:$PATH"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "=== 1. Compiling all Luau source files with luau-compile ==="
FILE_COUNT=0
while IFS= read -r -d '' file; do
  luau-compile "$file" > /dev/null
  FILE_COUNT=$((FILE_COUNT + 1))
done < <(find src tests -name '*.luau' -print0)
echo "Compiled $FILE_COUNT Luau files cleanly."

echo ""
echo "=== 2. Running Luau unit tests ==="
luau tests/run_tests.luau

echo ""
echo "=== 3. Building Roblox place file with Rojo ==="
mkdir -p build
rojo build -o build/billionaire-empire.rbxl
ls -lh build/billionaire-empire.rbxl
echo "Rojo build succeeded!"
