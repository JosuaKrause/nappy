#!/usr/bin/env bash
# Convert a completed gameplay burst to an animated WebP (<folder>.clip.webp) beside its source folder.
#
#   tools/clip.sh                         # convert every pending burst recursively
#   tools/clip.sh <burst-directory>       # explicit burst, including cancelled partial bursts
#   tools/clip.sh <burst-directory> <output.clip.webp>
#   tools/clip.sh --crop 320,180,640,360 <burst-directory>   # only what is to be seen
#   tools/clip.sh --mp4 <burst-directory>                    # an MP4 to watch, not to keep
#
# --help/-h and rejection of anything else this does not forward happen here, before uv is
# needed, so a runner with no uv still gets a straight answer -- see .claude/skills/cli-tools.
set -euo pipefail

usage() {
    cat <<'EOF'
usage: tools/clip.sh [--help|-h] [--mp4] [--crop X,Y,W,H] [<burst-directory> [<output>]]

Converts a completed gameplay burst to an animated WebP, <folder>.clip.webp beside its source
folder, the format of a clip kept as evidence (at most 1 MB; a bigger one is written with a
warning). With no burst directory, converts every pending burst recursively.

  --crop X,Y,W,H   keep this part of every frame, in source pixels (not with --mp4)
  --mp4            write an MP4 instead, to watch; it needs ffmpeg

  tools/clip.sh
  tools/clip.sh <burst-directory>
  tools/clip.sh --crop 320,180,640,360 <burst-directory> door.clip.webp
EOF
}

for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
    esac
done

reject() {
    echo "$1" >&2
    echo >&2
    usage >&2
    exit 1
}

positional=0
mp4=""
crop=""
want_crop=""
for arg in "$@"; do
    if [[ -n "$want_crop" ]]; then
        [[ "$arg" =~ ^[0-9]+,[0-9]+,[1-9][0-9]*,[1-9][0-9]*$ ]] || reject "--crop takes X,Y,W,H in whole pixels, got: $arg"
        want_crop=""
        crop=yes
        continue
    fi
    case "$arg" in
        --mp4) mp4=yes ;;
        --crop) want_crop=yes ;;
        -*) reject "unknown option: $arg" ;;
        *) positional=$(( positional + 1 )) ;;
    esac
done
[[ -z "$want_crop" ]] || reject "--crop is missing its X,Y,W,H"
[[ -z "$mp4" || -z "$crop" ]] || reject "--crop is for the WebP clip, not --mp4"
[[ "$positional" -le 2 ]] || reject "unexpected extra argument(s): $*"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v uv >/dev/null 2>&1; then
    echo "uv not found -- see .claude/skills/python-tooling/SKILL.md" >&2
    exit 127
fi
exec uv run --quiet --project "$PROJECT_DIR" python "$PROJECT_DIR/tools/clip.py" "$@"
