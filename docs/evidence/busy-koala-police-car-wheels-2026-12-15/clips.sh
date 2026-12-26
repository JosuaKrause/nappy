#!/usr/bin/env bash
# clips.sh RECORDINGS OUT: the clips and the stills of this folder, cut from the recordings
# RECORDINGS/{before,after}/{across,north,light}.mp4 and the frames RECORDINGS/{before,after}/round/%04d.png
# (README.md has their commands). Every picture has the game before on the left and after on the right.
set -euo pipefail
[[ $# -eq 2 ]] || { sed -n 's/^# //p' "$0" | head -3 >&2; exit 1; }
from=$1 out=$2
mkdir -p "$out"

# clip NAME SCENE START SECONDS CROP QUALITY
clip() {
    ffmpeg -v error -y -ss "$3" -t "$4" -i "$from/before/$2.mp4" -ss "$3" -t "$4" -i "$from/after/$2.mp4" \
        -filter_complex "[0]fps=30,crop=$5,pad=iw+4:ih:0:0:white[a];[1]fps=30,crop=$5[b];[a][b]hstack" \
        -c:v libwebp_anim -quality "$6" -compression_level 6 -loop 0 -an "$out/$1.webp"
}

# still NAME SCENE MOMENT CROP TIMES
still() {
    ffmpeg -v error -y -ss "$3" -i "$from/before/$2.mp4" -ss "$3" -i "$from/after/$2.mp4" \
        -filter_complex "[0]crop=$4,pad=iw+2:ih:0:0:white[a];[1]crop=$4[b];[a][b]hstack,scale=iw*$5:-1:flags=neighbor" \
        -frames:v 1 "$out/$1.png"
}

# The same car ten times a second, about one step of its wheels apart, one picture under another.
rolling() {
    ffmpeg -v error -y -ss 1.5 -i "$from/before/across.mp4" -ss 1.5 -i "$from/after/across.mp4" \
        -filter_complex "[0]fps=10,crop=$1,pad=iw+2:ih+2:0:0:white[a];[1]fps=10,crop=$1,pad=iw:ih+2:0:0:white[b];[a][b]hstack,scale=iw*2:-1:flags=neighbor,tile=1x6" \
        -frames:v 1 "$out/rolling.png"
}

clip across across 0.8 3.4 440:300:390:290 70
clip north north 1 4 420:400:480:320 60
clip standing light 0 4 440:220:0:40 70
still standing light 3.5 150:80:40:125 3
rolling 190:72:555:510

ffmpeg -v error -y -framerate 30 -i "$from/before/round/%04d.png" -framerate 30 -i "$from/after/round/%04d.png" \
    -filter_complex "[0]pad=iw+2:ih:0:0:white[a];[a][1]hstack,scale=iw*2:-1:flags=neighbor" \
    -c:v libwebp_anim -quality 60 -compression_level 6 -loop 0 "$out/all-ways.webp"
