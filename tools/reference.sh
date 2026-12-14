#!/usr/bin/env bash
# Bring real-world reference photos and videos into docs/reference/, or an approved
# illustration-style reference into docs/style-references/ with --style.
#   tools/reference.sh <file-or-directory>...
#   tools/reference.sh --style <file-or-directory>...   # into docs/style-references/ instead
#   tools/reference.sh --force <file>                   # overwrite one that is already there
#   tools/reference.sh --cover X,Y,W,H <file>           # cover a face or a license plate
#   tools/reference.sh --cut A-B --crop X,Y,W,H <video> # a stretch of a video, cropped
#
# Everything is shrunk to fit inside 1280x720 with its aspect ratio kept, and every scrap of
# metadata is dropped. A video also loses its audio track and drops to 15fps. See
# tools/reference.py for what each of those is for, and .claude/skills/reference-photos for
# when a photo belongs in the repo at all and which of the two folders it belongs in.
#
# Videos need ffmpeg and ffprobe on PATH. Stills need nothing but the locked Python environment, which
# `uv run` builds from pyproject.toml on first use.
#
# --help/-h and rejection of anything this does not forward happen here, before uv is needed --
# see .claude/skills/cli-tools.
set -euo pipefail

usage() {
	cat <<'EOF'
usage: tools/reference.sh [--help|-h] [--style] [--force] [--cover RECT]... [--cut START-END] [--crop X,Y,W,H] <file-or-directory>...

Brings real-world reference photos and videos into docs/reference/, shrunk to fit inside
1280x720 with every scrap of metadata dropped. --style places the result in
docs/style-references/ instead, for an approved illustration-style reference rather than a
real-world photo. --force overwrites a file already there.

--cover RECT covers a face or a license plate that could be recognized, and may be given again
for each one. RECT is X,Y,W,H in the pixels of the file as it is committed (after the shrink),
and its pixels are averaged down to 3x3 flat blocks, so nothing under it can be brought back; no
copy of the original is kept. A video's RECT adds the seconds it is on, X,Y,W,H@START-END, and
may move in a straight line, X,Y,W,H@START-END:X2,Y2, from the corner at X,Y at START to the
corner at X2,Y2 at END, so a cover that follows a head is several one after another. One that
reaches outside the picture, or whose seconds hold no frame, is refused and nothing is written.
--cover takes exactly one file; a file already in the folder is covered where it lies, under its
own name and extension.

--cut START-END keeps only that stretch of a video (seconds of the source; a cover's times then
count from the start of the stretch); a stretch that holds no frame is refused, and one that
reaches past the end is said so. --crop X,Y,W,H keeps only that rectangle of the source's
own pixels, before the shrink; a photo takes it too. Both take exactly one file, an import.

  tools/reference.sh <file-or-directory>...
  tools/reference.sh --style <file-or-directory>...
  tools/reference.sh --force <file>
  tools/reference.sh --cover 410,220,36,48 --cover 90,300,60,16 <photo>
  tools/reference.sh --cover 600,300,40,50@2-4.5:660,310 docs/reference/<video>.mp4
  tools/reference.sh --cut 3-9.5 --crop 400,0,600,1080 --cover 200,40,60,70@0-1.5:230,40 <video>
EOF
}

for arg in "$@"; do
	case "$arg" in
		--help|-h) usage; exit 0 ;;
	esac
done

positional=0
with_values=0
expecting_rect=0
for arg in "$@"; do
	if [[ "$expecting_rect" -eq 1 ]]; then
		expecting_rect=0
		with_values=$(( with_values + 1 ))
		continue
	fi
	case "$arg" in
		--force|--style) ;;
		--cover|--cut|--crop) expecting_rect=1 ;;
		-*)
			echo "unknown option: $arg" >&2
			echo >&2
			usage >&2
			exit 1
			;;
		*) positional=$(( positional + 1 )) ;;
	esac
done
if [[ "$expecting_rect" -eq 1 ]]; then
	echo "--cover, --cut and --crop each need a value" >&2
	echo >&2
	usage >&2
	exit 1
fi
if [[ "$positional" -eq 0 ]]; then
	echo "at least one file or directory is required" >&2
	echo >&2
	usage >&2
	exit 1
fi
if [[ "$with_values" -gt 0 && "$positional" -ne 1 ]]; then
	echo "--cover, --cut and --crop take exactly one file, since they are in that file's own pixels and seconds" >&2
	echo >&2
	usage >&2
	exit 1
fi

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v uv >/dev/null 2>&1; then
	echo "uv not found -- see .claude/skills/python-tooling/SKILL.md" >&2
	exit 127
fi

# No edit hook sees a photo or a video being written, so the tool that writes one names its rules.
echo "The rules for a reference file: .claude/skills/reference-photos/SKILL.md" >&2

cd "$PROJECT_DIR"
exec uv run --quiet python tools/reference.py "$@"
