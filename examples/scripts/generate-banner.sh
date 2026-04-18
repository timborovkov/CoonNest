#!/bin/bash
#
# generate-banner.sh — Regenerate the CoonNest figlet title.
# Previews several fonts, writes the chosen one to ascii/coonnest-title.txt.

set -euo pipefail

if ! command -v figlet > /dev/null 2>&1; then
    echo "figlet not installed. sudo apt install figlet"
    exit 1
fi

FONTS=(slant standard big larry3d)

echo
echo "=== Available title renderings ==="
for font in "${FONTS[@]}"; do
    echo
    echo "--- font: $font ---"
    figlet -f "$font" "CoonNest"
done
echo
echo "=== Default choice: slant ==="
figlet -f slant "CoonNest"

echo
read -rp "Write which font's output to ascii/coonnest-title.txt? [default: slant]: " CHOICE
CHOICE="${CHOICE:-slant}"

# Script lives at examples/scripts/, ascii/ is at the repo root.
ASCII_DIR="$(dirname "$(readlink -f "$0")")/../../ascii"
mkdir -p "$ASCII_DIR"

figlet -f "$CHOICE" "CoonNest" > "$ASCII_DIR/coonnest-title.txt"
echo "Wrote $ASCII_DIR/coonnest-title.txt (font: $CHOICE)"
