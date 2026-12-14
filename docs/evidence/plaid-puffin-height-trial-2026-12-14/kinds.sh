#!/bin/bash
# kinds.sh SHOTS OUT.png SCENE:X:Y ...: one row for each place, 160x140 of the screen twice as large:
# today | slices | shader | 3D | 3D with hard edges. SHOTS is the folder street.gd's --shots wrote.
set -euo pipefail
[ $# -ge 3 ] || { sed -n 2,3p "$0"; exit 2; }
shots=$1 out=$2; shift 2
tmp=$(mktemp -d); trap 'rm -r "$tmp"' EXIT
rows=()
for place in "$@"; do
	IFS=: read -r scene x y <<<"$place"
	ways=()
	for way in sorted slices shader depth depth-hard; do
		ffmpeg -v error -y -i "$shots/$scene.$way.png" \
			-vf "crop=160:140:$x:$y,scale=320:280:flags=neighbor,pad=326:286:3:3:white" "$tmp/$way.png"
		ways+=(-i "$tmp/$way.png")
	done
	ffmpeg -v error -y "${ways[@]}" -filter_complex hstack=5 "$tmp/row${#rows[@]}.png"
	rows+=("$tmp/row${#rows[@]}.png")
done
[ ${#rows[@]} -gt 1 ] || { cp "${rows[0]}" "$out"; exit; }
inputs=(); for row in "${rows[@]}"; do inputs+=(-i "$row"); done
ffmpeg -v error -y "${inputs[@]}" -filter_complex "vstack=${#rows[@]}" "$out"
