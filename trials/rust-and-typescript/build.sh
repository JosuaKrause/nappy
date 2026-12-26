#!/usr/bin/env bash
# Builds the trial's pages into built/ and proves both ports against Godot's places first.
#   trials/rust-and-typescript/build.sh
# The tools are pinned (Rust 1.101.0 through rustup 1.29.4, esbuild and TypeScript by package-lock.json) and stay in
# NAPPY_TRIAL_TOOLS (default ~/.cache/nappy-trial-rust); no shell profile is touched.
set -euo pipefail
RUST=1.101.0
RUSTUP=1.29.4
RUSTUP_SUM=dd881cd289f588cae10e098b675fe77e2dc66cba7246a2ef2381f33a0f363c13
case "${1:-}" in
    "") ;;
    -h | --help) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
esac
cd "$(dirname "$0")"
tools="${NAPPY_TRIAL_TOOLS:-$HOME/.cache/nappy-trial-rust}"
export RUSTUP_HOME="$tools/rustup" CARGO_HOME="$tools/cargo" CARGO_TARGET_DIR="$tools/target"
if ! "$CARGO_HOME/bin/rustc" "+$RUST" --version >/dev/null 2>&1; then
    [[ "$(uname -sm)" == "Linux x86_64" ]] || { echo "the pinned installer is Linux x86_64's: install Rust $RUST into $tools by hand" >&2; exit 1; }
    mkdir -p "$tools/dl"
    curl -fsS -o "$tools/dl/rustup-init" "https://static.rust-lang.org/rustup/archive/$RUSTUP/x86_64-unknown-linux-gnu/rustup-init"
    echo "$RUSTUP_SUM  $tools/dl/rustup-init" | sha256sum -c --quiet
    chmod +x "$tools/dl/rustup-init"
    "$tools/dl/rustup-init" -y --no-modify-path --profile minimal --default-toolchain "$RUST" --target wasm32-unknown-unknown
fi
cargo() { "$CARGO_HOME/bin/cargo" "+$RUST" "$@"; }
npm ci --cache "$tools/npm" --no-audit --no-fund --silent

npx tsc -p typescript
bundle() { npx esbuild "$1" --bundle --minify --format=esm --target=es2022,safari16 --log-level=error "--define:PAGE_VERSION=\"$version\"" "--outfile=$2"; }
version="$(python3 check_built.py --version-of-the-sources)"
npx esbuild typescript/sim.ts --bundle --format=esm --log-level=error --outfile=typescript/.out/sim.mjs
node typescript/check.mjs
(cd rust && cargo run --quiet --release --locked --bin check -- ../data)
(cd rust && RUSTFLAGS="--remap-path-prefix=$HOME=~" cargo build --quiet --release --locked --lib --target wasm32-unknown-unknown)

mkdir -p built/rust built/typescript
[[ -d built/pictures ]] || (cd ../.. && uv run python trials/rust-and-typescript/make_pictures.py)
cp "$CARGO_TARGET_DIR/wasm32-unknown-unknown/release/walk.wasm" built/rust/walk.wasm
cp data/slice.bin built/slice.bin
cp pages/start.html built/index.html
bundle shared/start.ts built/start.js
for page in rust typescript; do
    cp "pages/$page.html" "built/$page/index.html"
    bundle "$page/main.ts" "built/$page/page.js"
done
python3 check_built.py --write
find built -type f -printf '%9s %P\n' | sort -k2
