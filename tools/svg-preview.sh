#!/usr/bin/env bash
# Renders SVGs with the painter the bake without Godot bakes them with (tools/bake-without-godot/,
# its program svg-preview) at one or more scales and puts rulers in asset units around each render,
# so a position is read off the picture. The rulers label the SVG's own user coordinates (its viewBox
# origin and size against its width and height), so a position read off the ruled picture is the
# coordinate to write in the file. Per SVG and scale it writes two files into --out:
#
#   <name>@<scale>x.png          the raw render: what tools/art-defect-check.py reads
#   <name>@<scale>x-rulers.webp  the same over a neutral background with rulers; the one to open
#                                (.png with --png)
#
# **It starts no engine.** At scale 1 a render is the picture as that bake lays it on its page. The
# old game's pages are Godot's until the new game takes its place, and Godot's reader and painter are
# not the same: edges are smoothed a little otherwise, and a drawing that reader forgives may be
# refused here, with what is wrong with it named.
set -uo pipefail

usage() {
    cat <<'EOF2'
usage: tools/svg-preview.sh --out DIR [--scale N]... [--grid] [--background HEX] [--png] FILE.svg...

Renders each SVG at each --scale (repeatable; default 1 and 3) with the painter of the bake without
Godot and writes, into DIR, <name>@<scale>x.png (raw, which tools/art-defect-check.py reads) and
<name>@<scale>x-rulers.webp (rulers in the SVG's own user coordinates, viewBox applied, over a neutral
background). Two SVGs with one name are refused. It needs cargo, the pinned one in NAPPY_RUST_TOOLS
(default ~/.cache/nappy-rust), else the one on PATH, and builds the painter the first time.

A drawing the painter cannot paint (a text, a mask, a filter, an image, an unknown element or
attribute, XML that is not well formed) fails with its name, though Godot's reader may draw it in the
old game. Where both paint, their smoothed edges differ a little, and where a stroke crosses itself
Godot's pixel is the more solid one. A paint Godot's reader does not read (rgba(), a hex color with
an alpha, transparent, rgb() without commas, ...), which it paints black or not at all, is named in a
line beginning `note:`.

  --out DIR          where the pictures are written (created if missing)
  --scale N          pixels per asset unit; give it more than once for more scales
  --grid             a faint line across the picture at each labelled ruler step
  --background HEX   six-digit hex colour under transparency in the ruled picture (8a8a8a)
  --png              write the ruled picture as PNG, where its pixels are compared
  --help, -h         this text

  tools/svg-preview.sh --out /tmp/preview --scale 3 --grid art/events/pipe.svg
EOF2
}

die() {
    echo "svg-preview.sh: $*" >&2
    echo >&2
    usage >&2
    exit 2
}

out=""
scales=()
grid=()
background=()
ruled=webp
files=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --out)
            [[ $# -ge 2 ]] || die "--out needs a directory"
            out="$2"; shift 2 ;;
        --scale)
            [[ $# -ge 2 ]] || die "--scale needs a number"
            [[ "$2" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "--scale must be a positive number, got: $2"
            [[ "$2" != *[1-9]* ]] && die "--scale must be positive, got: $2"
            scales+=("$2"); shift 2 ;;
        --grid) grid=(--grid); shift ;;
        --png) ruled=png; shift ;;
        --background)
            [[ $# -ge 2 ]] || die "--background needs a hex colour"
            [[ "$2" =~ ^#?[0-9a-fA-F]{6}$ ]] || die "--background must be a six-digit hex colour, got: $2"
            background=(--background "$2"); shift 2 ;;
        -*) die "unknown flag: $1" ;;
        *) files+=("$1"); shift ;;
    esac
done

[[ -n "$out" ]] || die "--out is required"
[[ ${#files[@]} -gt 0 ]] || die "no SVG files given"
seen_names=" "
for f in "${files[@]}"; do
    [[ "$f" == *.svg ]] || die "not an SVG: $f"
    [[ -f "$f" ]] || die "no such file: $f"
    name="$(basename "$f" .svg)"
    [[ "$seen_names" != *" $name "* ]] || die "two SVGs named $name.svg would write the same pictures: render them in separate calls or --out folders"
    seen_names+="$name "
done
[[ ${#scales[@]} -gt 0 ]] || scales=(1 3)

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/lib_disk_headroom.sh
source "$PROJECT_DIR/tools/lib_disk_headroom.sh"
# shellcheck source=tools/lib_baker_cargo.sh
source "$PROJECT_DIR/tools/lib_baker_cargo.sh"
baker_cargo tools/svg-preview.sh "$PROJECT_DIR" || exit $?
baker_build "$PROJECT_DIR" || exit 1

mkdir -p "$out" || exit 1
out="$(cd "$out" && pwd)"

render_args=(--out "$out")
for s in "${scales[@]}"; do
    render_args+=(--scale "$s")
done
for f in "${files[@]}"; do
    render_args+=("$(cd "$(dirname "$f")" && pwd)/$(basename "$f")")
done
if ! "$(baker_bin "$PROJECT_DIR")/svg-preview" "${render_args[@]}"; then
    echo "svg-preview.sh: the render failed" >&2
    exit 1
fi

for f in "${files[@]}"; do
    name="$(basename "$f" .svg)"
    for s in "${scales[@]}"; do
        raw="$out/$name@${s}x.png"
        if [[ ! -f "$raw" ]]; then
            echo "svg-preview.sh: expected render $raw is missing" >&2
            exit 1
        fi
        uv run python "$PROJECT_DIR/tools/art-rulers.py" --scale "$s" --svg "$f" ${grid[@]+"${grid[@]}"} ${background[@]+"${background[@]}"} \
            "$raw" "${raw%.png}-rulers.$ruled" || exit 1
    done
done
