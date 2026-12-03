#!/bin/bash
# Makes one detached, sparse checkout per tree of trees.json under TREES_DIR (default: ./trees), named fr-<id>, and runs
# tools/check.sh once in each (the import pass), one at a time. Run it from a checkout of this repository.
# Usage: setup_trees.sh [TREES_DIR]      Remove them afterwards with: tools/agent-setup.sh --remove fr-<id>
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(git -C "$HERE" rev-parse --show-toplevel)"
for id in $(python3 -I -c "import json,sys; print(' '.join(t['id'] for t in json.load(open(sys.argv[1]))))" "$HERE/trees.json"); do
  sha=$(python3 -I -c "import json,sys; print([t['sha'] for t in json.load(open(sys.argv[1])) if t['id']==sys.argv[2]][0])" "$HERE/trees.json" "$id")
  (cd "$REPO" && tools/agent-setup.sh --detach "$sha" "fr-$id" >/dev/null)
  echo "fr-$id at $sha"
done
echo "worktrees are under $REPO/.claude/worktrees/ (fr-<id>); now: for each, cd there and run ./tools/check.sh once"
