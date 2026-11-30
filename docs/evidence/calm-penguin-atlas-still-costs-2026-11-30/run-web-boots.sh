#!/usr/bin/env bash
# Three rounds of two release-template boots and two debug-template boots in desktop Chrome, interleaved so a drifting
# machine load hits both alike. Run from the project root after
#   tools/export-web.sh release && mv build/web build/web-release && tools/export-web.sh debug
# usage: run-web-boots.sh CHROME_BINARY NEW_OUTPUT_DIR
set -euo pipefail
chrome="$1"; out="$2"
mkdir "$out"
collector="docs/evidence/gentle-goose-atlas-cost-2026-11-30/web-boot.mjs"
for r in 1 2 3; do
  for k in release debug; do
    dir=build/web; [ "$k" = release ] && dir=build/web-release
    uv run python tools/machine-quiet.py --json > "$out/machine-$k-$r.json" || true
    node "$collector" --export "$dir" --browser "$chrome" --query '?telemetry=1&seed=1&nosave=1' --count 2 --output "$out/$k-$r"
  done
done
