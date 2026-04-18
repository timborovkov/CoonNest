#!/bin/bash
#
# generate-banner.sh — Regenerate the RaccoonNest figlet title.
# Previews several fonts, writes the chosen one to ascii/raccoonnest-title.txt.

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
    figlet -f "$font" "RaccoonNest"
done
echo
echo "=== Default choice: slant ==="
figlet -f slant "RaccoonNest"

echo
read -rp "Write which font's output to ascii/raccoonnest-title.txt? [default: slant]: " CHOICE
CHOICE="${CHOICE:-slant}"

# Script lives at examples/scripts/, ascii/ is at the repo root.
ASCII_DIR="$(dirname "$(readlink -f "$0")")/../../ascii"
mkdir -p "$ASCII_DIR"

figlet -f "$CHOICE" "RaccoonNest" > "$ASCII_DIR/raccoonnest-title.txt"
echo "Wrote $ASCII_DIR/raccoonnest-title.txt (font: $CHOICE)"
