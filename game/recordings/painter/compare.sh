#!/usr/bin/env bash
# Draws the ten lists of scenes.json with the old game and with the painter, and the buttons of the touch controls in the
# states of ../controls/buttons.json with both, and lays each pair side by side.
#
#   game/recordings/painter/compare.sh [--card] FOLDER
#
# FOLDER gets old/N.png, new/N.png, told.txt beside the new ones (what the page says of calls and milliseconds) and
# pairs.webp, and the same for the buttons in old/buttons, new/buttons and buttons.webp. Both are drawn by software, since
# two graphics cards draw no two pictures alike; --card draws both by the graphics card, as a player sees them (under WSL
# with GALLIUM_DRIVER=d3d12 for the old game).
#
# It needs a screen for Godot (DISPLAY), the old game's sheets baked, node, and three programs, each named by a variable
# or found. The painter draws from the new game's sheets, which it has baked without Godot first.
#
#   GODOT          the old game's engine, `godot` by default
#   CHROME         a Chrome, `google-chrome` by default; CHROME_PROFILE a folder of its own for it, in its own spelling
#   WASM_BINDGEN   the tool of that name in the version of tools/painter-page/Cargo.toml:
#                  cargo install wasm-bindgen-cli --version 0.2.131 --locked
#
# The page is built with the Rust of tools/game.sh, which has to have run once.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
usage() { sed -n '2,22s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
card=""
if [[ "${1:-}" == --card ]]; then card=--card; shift; fi
case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "compare.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -ne 1 ]]; then usage >&2; exit 2; fi
if [[ ! -f "$root/assets/atlases/baked/regions.json" ]]; then
    echo "compare.sh: the sheets are not baked: tools/bake-atlases.sh" >&2
    exit 1
fi
tools="${NAPPY_RUST_TOOLS:-${XDG_CACHE_HOME:-$HOME/.cache}/nappy-rust}"
rust="$(find "$tools" -maxdepth 3 -path '*/bin/cargo' -name cargo | sort | tail -n 1)"
if [[ -z "$rust" ]]; then echo "compare.sh: no Rust yet: run tools/game.sh check painter once" >&2; exit 1; fi
bindgen="${WASM_BINDGEN:-wasm-bindgen}"
if ! command -v "$bindgen" > /dev/null; then echo "compare.sh: no wasm-bindgen; --help says how it is installed" >&2; exit 1; fi

mkdir -p "$1/old/buttons" "$1/new" "$1/built"
"$root/tools/bake-atlases.sh" --without-godot
folder="$(cd "$1" && pwd)"
(cd "$root/tools/painter-page" && PATH="$(dirname "$rust"):$PATH" \
    cargo build --release --locked --target wasm32-unknown-unknown --target-dir "$folder/target")
"$bindgen" --target web --out-dir "$folder/built" "$folder/target/wasm32-unknown-unknown/release/painter_page.wasm"

software=()
if [[ -z "$card" ]]; then software=(GALLIUM_DRIVER=llvmpipe LIBGL_ALWAYS_SOFTWARE=1); fi
env ${software[@]+"${software[@]}"} "${GODOT:-godot}" --path "$root" \
    --script res://game/recordings/painter/draw.gd -- "$here/scenes.json" "$folder/old" --no-save
env ${software[@]+"${software[@]}"} "${GODOT:-godot}" --path "$root" \
    --script res://game/recordings/controls/draw.gd -- "$here/../controls/buttons.json" "$folder/old/buttons" --no-save
node "$root/tools/painter-page/draw.mjs" $card "$folder/built" "$root" "$folder/new" "${CHROME:-google-chrome}" ${CHROME_PROFILE:+"$CHROME_PROFILE"}
uv run --project "$root" python "$here/compare.py" "$folder/old" "$folder/new" "$folder/pairs.webp"
uv run --project "$root" python "$here/compare.py" "$folder/old/buttons" "$folder/new/buttons" "$folder/buttons.webp" \
    "$here/../controls/buttons.json"
