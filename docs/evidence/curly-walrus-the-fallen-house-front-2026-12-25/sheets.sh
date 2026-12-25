#!/usr/bin/env bash
# Puts the pictures of this record together from the probe's captures: sheets.sh SHOTS OUT, from the root of the repository.
set -euo pipefail
if [ $# -ne 2 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then echo "usage: sheets.sh SHOTS OUT"; exit 2; fi
shots=$1 out=$2
one() { uv run python "$(dirname "$0")/sheets.py" --shots "$shots" --out "$out" "$@"; }
one --take front-north-3 front-south-0 --as front-north-and-south.webp --cut 140 40 1000 900 --quality 80 \
    --say "the north wall of the house below has fallen" "the south wall, the front, of the house above has fallen"
one --take front-west-before-5 front-west-5 --as front-west-before-and-now.webp --cut 200 200 860 720 \
    --say "before: the heap beside the gap" "now: the heap on the ground under the gap"
one --take front-east-before-2 front-east-2 --as front-east-before-and-now.webp --cut 220 200 860 720 \
    --say "before: the heap beside the gap" "now: the heap on the ground under the gap"
one --take front-west-8 front-west-torn-8 --as front-west-side-edge-whole-or-torn.webp --cut 300 100 860 800 \
    --say "three floors, A: the side edge below the gap is whole" "three floors, B: it is torn down to the heap"
one --take wall-north-3 wall-south-0 wall-west-5 wall-east-2 --as wall-on-four-sides.webp --cut 240 100 780 860 --quality 68 \
    --say "the north wall" "the south wall" "the west wall" "the east wall"
one --take front-south-0 --as open-front-close.webp --cut 440 120 440 420 --times 3
