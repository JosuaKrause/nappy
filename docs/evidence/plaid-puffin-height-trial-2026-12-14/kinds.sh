#!/bin/bash
# kinds.sh SHOTS OUT.png "SCENE:X:Y:what it shows" ...: one row for each place, 160x140 of the screen twice as
# large, each way a column with its name over it. SHOTS is the folder street.gd's --shots wrote.
# kinds.sh --name IN.png OUT.png "words": the picture with the words in a band over it.
set -euo pipefail
[ $# -ge 3 ] || { sed -n 2,4p "$0"; exit 2; }
font=${FONT:-/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf}
tmp=$(mktemp -d); trap 'rm -r "$tmp"' EXIT
# The words go through a file, since a colon or an apostrophe ends them in a filter's own text.
band() { local words; words=$(mktemp -p "$tmp"); echo -n "$3" > "$words"
	echo "pad=iw:ih+$1:0:$1:0x202020,drawtext=fontfile=$font:textfile=$words:expansion=none:fontsize=$2:fontcolor=white:x=$4:y=($1-text_h)/2"; }
if [ "$1" = --name ]; then
	ffmpeg -v error -y -i "$2" -vf "$(band 56 36 "$4" 16)" "$3"
	exit
fi
shots=$1 out=$2; shift 2
ways=(sorted feet slices shader depth depth-hard)
names=('today' 'own feet (step 1)' 'and two halves' 'and the shader' '3D' '3D, hard edges')
rows=()
for place in "$@"; do
	IFS=: read -r scene x y words <<<"$place"
	cells=()
	for i in "${!ways[@]}"; do
		ffmpeg -v error -y -i "$shots/$scene.${ways[i]}.png" \
			-vf "crop=160:140:$x:$y,scale=320:280:flags=neighbor,pad=326:286:3:3:white,$(band 46 30 "${names[i]}" '(w-text_w)/2')" \
			"$tmp/$i.png"
		cells+=(-i "$tmp/$i.png")
	done
	ffmpeg -v error -y "${cells[@]}" -filter_complex "hstack=${#ways[@]},$(band 60 40 "$words" 12)" "$tmp/row${#rows[@]}.png"
	rows+=("$tmp/row${#rows[@]}.png")
done
[ ${#rows[@]} -gt 1 ] || { cp "${rows[0]}" "$out"; exit; }
inputs=(); for row in "${rows[@]}"; do inputs+=(-i "$row"); done
ffmpeg -v error -y "${inputs[@]}" -filter_complex "vstack=${#rows[@]}" "$out"
