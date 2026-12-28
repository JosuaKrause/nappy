#!/usr/bin/env bash
# Regenerates docs/COSTS.md -- the checked-in survey of what every catalogue row costs, at fixed
# distances and in a real pass, computed from the same rows, constants and live events the game
# charges with. See that file's own header for what it records and PLAYTEST-115 for why it
# exists: "the 'survey' should happen automatically every time and should show up in the commit
# diff if it changes."
#
#   tools/cost-table.sh            # rewrite docs/COSTS.md
#   tools/cost-table.sh --check    # compare against the checked-in file; name every row and
#                                  # column that moved, old -> new; exit non-zero if it differs;
#                                  # write nothing
#
# **The one place that says which game the table is of: the game in Rust** (game/crates/rigs,
# `cost_table`). It is run with the pinned Rust of tools/game.sh, which installs it on first use.
#
# Wired into the `cost-table` job in .github/workflows/ci.yml as --check, so a balance change that
# moved the table without regenerating it cannot merge.
set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
    cat <<'EOF'
usage: tools/cost-table.sh [--help|-h] [--check]

Writes docs/COSTS.md from the rows of the events and the constants of the game in Rust (game/),
with the program `tools/game.sh costs` builds and runs. With no flags it rewrites the file.
--check reckons the table anew, compares it against the checked-in file, and exits non-zero if
they differ, naming every row and column that moved, old -> new; writes nothing.

  tools/cost-table.sh
  tools/cost-table.sh --check
EOF
}

for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
    esac
done

for arg in "$@"; do
    case "$arg" in
        --check) ;;
        *)
            echo "tools/cost-table.sh: unknown argument '$arg'" >&2
            echo >&2
            usage >&2
            exit 2
            ;;
    esac
done

exec "$PROJECT_DIR/tools/game.sh" costs "$PROJECT_DIR/docs/COSTS.md" "$@"
