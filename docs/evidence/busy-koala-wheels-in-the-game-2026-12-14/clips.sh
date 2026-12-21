#!/usr/bin/env bash
# clips.sh RECORDINGS OUT: the clips and the stills of this folder, cut from the recordings
# RECORDINGS/before/{main,turn}.mp4 and RECORDINGS/after/{main,turn}.mp4 (README.md has their commands).
# Every picture has the game before above and after below, at the size on screen.
set -euo pipefail
[[ $# -eq 2 ]] || { sed -n 's/^# //p' "$0" | head -3 >&2; exit 1; }
from=$1 out=$2
mkdir -p "$out"

# clip NAME SCENE START SECONDS CROP QUALITY
clip() {
    ffmpeg -v error -y -ss "$3" -t "$4" -i "$from/before/$2.mp4" -ss "$3" -t "$4" -i "$from/after/$2.mp4" \
        -filter_complex "[0]fps=30,crop=$5,pad=iw:ih+4:0:0:white[a];[1]fps=30,crop=$5[b];[a][b]vstack" \
        -c:v libwebp_anim -quality "$6" -compression_level 6 -loop 0 -an "$out/$1.webp"
}

# still NAME SCENE MOMENT CROP TIMES
still() {
    ffmpeg -v error -y -ss "$3" -i "$from/before/$2.mp4" -ss "$3" -i "$from/after/$2.mp4" \
        -filter_complex "[0]crop=$4,pad=iw:ih+2:0:0:white[a];[1]crop=$4[b];[a][b]vstack,scale=iw*$5:-1:flags=neighbor" \
        -frames:v 1 "$out/$1.png"
}

# The same car on eight ticks one after another, three times the size: the wheels roll forward.
ticks() {
    ffmpeg -v error -y -ss "$3" -i "$from/after/$2.mp4" \
        -vf "fps=30,crop=$4,scale=iw*3:-1:flags=neighbor,tile=1x8" -frames:v 1 "$out/$1.png"
}

clip braking main 5.6 3.2 600:150:640:390 80
clip pulling-off main 10.4 3.4 560:150:700:390 72
clip following main 14.8 3.4 560:130:700:400 80
clip turning turn 3.6 3.4 360:150:0:70 85
still waiting main 8.6 320:110:740:400 3
still turning turn 4.9 300:150:60:90 3
ticks rolling turn 3.8 220:80:0:130
