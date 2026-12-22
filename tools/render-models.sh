#!/usr/bin/env bash
# Renders the modelled families again from their Blender models and bakes their sheets: the thin way
# into tools/render_models.py, which holds the table of families and every flag (--help).
set -euo pipefail
# No `cd`: a relative --scratch or BLENDER is read from where the command was typed.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec uv run --project "$root" python "$root/tools/render_models.py" "$@"
