#!/usr/bin/env bash
# Asks the release Web engine who answers a method's name, and holds it to the right answers.
set -euo pipefail

# shellcheck source=tools/lib_godot_import.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib_godot_import.sh"
GODOT="$(platform_godot)"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
    cat <<'USAGE'
usage: tools/check-web-engine.sh --browser FILE --output DIR [--template ZIP] [--help|-h]

Exports the small project tools/web-template/patches/cases with the release Web engine, runs it in
headless Chrome and fails on a wrong answer: the known ways a method's name can come to mean another
function, which is what the engine patch must not get wrong (tools/web-template/README.md).
Requires Node 22, Chrome/Chromium and the Godot version tools/web-template/pins.env pins.
  --browser FILE  The Chrome or Chromium executable.
  --output DIR    A directory that does not exist yet: the export, and in browser/ the answers (console.log).
  --template ZIP  Another release template, such as Godot's own web_nothreads_release.zip, whose
                  answers are the ones to compare with. Default: the one tools/build-web-template.sh built.
  --help, -h      Show this help without work.
Example: tools/check-web-engine.sh --browser /usr/bin/google-chrome --output /tmp/engine-check
USAGE
}
browser="" output="" template=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --browser|--output|--template)
            [[ $# -ge 2 && -n "$2" ]] || { usage >&2; exit 2; }
            printf -v "${1#--}" '%s' "$2"; shift 2 ;;
        *) usage >&2; exit 2 ;;
    esac
done
[[ -n "$browser" && -n "$output" ]] || { usage >&2; exit 2; }
[[ ! -e "$output" ]] || { echo "Output directory exists already: $output" >&2; exit 2; }
[[ -x "$GODOT" ]] || { echo "godot not found at $GODOT (override with GODOT=...)" >&2; exit 127; }
if [[ -z "$template" ]]; then
    "$root/tools/build-web-template.sh" --verify
    template="$root/build/web-template/template.zip"
fi
[[ -f "$template" ]] || { echo "No such template: $template" >&2; exit 1; }
template="$(cd "$(dirname "$template")" && pwd)/$(basename "$template")"

source "$root/tools/lib_disk_headroom.sh"
headroom_preflight tools/check-web-engine.sh "$output" "" web-export || exit 1
mkdir -p "$output/export"
output="$(cd "$output" && pwd)"
cp -R "$root/tools/web-template/patches/cases" "$output/project"
sed "s|@TEMPLATE@|$template|" "$root/tools/web-template/patches/cases/export_presets.cfg" > "$output/project/export_presets.cfg"
{
    godot_import "$GODOT" "$output/project"
    "$GODOT" --headless --path "$output/project" --export-release Web "$output/export/index.html"
} > "$output/export.log" 2>&1 || { cat "$output/export.log" >&2; exit 1; }
[[ -s "$output/export/index.wasm" ]] || { cat "$output/export.log" >&2; echo "The export made no engine." >&2; exit 1; }
node "$root/tools/web-template/browser-check.mjs" --cases --export "$output/export" --output "$output/browser" --browser "$browser"
