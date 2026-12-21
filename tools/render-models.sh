#!/usr/bin/env bash
# Renders the modelled families again from their Blender models and bakes their sheets: the thin way
# into tools/render_models.py, which holds the table of families and every flag (--help).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
exec uv run python tools/render_models.py "$@"
