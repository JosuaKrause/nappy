# quiet-puffin: the modelled robber with the bag under one arm, a smaller look back, and the fast walk

Evidence for the figures who chase her in the queue entry quiet-puffin: the robber modelled in Blender
(`../quiet-puffin-blender-robber-2026-12-14/`) with the three corrections of inbox note #2241. The bag is to be under
the same arm always, the head that looks back is good going east and west and looks turned right round going north and
south, and he walks off at the fast walk. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The stolen bag is under his left arm in all eight directions and shows in every picture of his run. Running
in any direction but east and west his hood is turned less, so that he glances over his shoulder. Nothing else about
him changed, which is counted below.
**Limits.** The clips are put together from the pictures and not captured from a run of the game, and he goes straight
ahead in them, so a turn from one direction to the next is not shown.

## What is in the folder

Everything is in the game's own pixels, enlarged in hard ones. "Before" is the modelled robber of the older folder with
the bag under the arm that can be seen.

- `bag.png`: one picture of the run in the eight directions, today's drawing, before and now.
- `flee-straight.webp`, `flee-diagonal.webp`: the thief running at 150 pixels a second, before and now.
- `sheet-fleeing.png`: every picture of that run, before and now.
- `thief-and-policeman.webp`: the thief with the policeman 64 pixels behind him, today's pair at the left, the modelled
  pair at the right, the policeman in the sprint.
- `walk-off-straight.webp`, `walk-off-diagonal.webp`: the fast walk at 100 pixels a second, as he leaves after a chase he
  lost. It is the walk that was A in `walk-or-jog-off.webp` of the older folder, pixel for pixel.
- `changed_robber.py`: what is changed of him, on top of the older folder's `robber.py`. `compose_changes.py`: the sheets,
  the clips and the counts, on top of its `compose.py`. `numbers.json`: the counts.

## Making it again

Source revision: today's drawings, the paving and the scripts of the two older folders are the ones at
`272b8ea58767db70a09a6f8cb0fcf28eaf87cfce`. Blender 5.2.5 LTS, with no window. From the repository root, with
`$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/quiet-puffin-robber-changes-2026-12-14
ROBBER=docs/evidence/quiet-puffin-blender-robber-2026-12-14
POLICE=docs/evidence/quiet-puffin-blender-policeman-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/robber_*.svg art/events/policeman_lunging*.svg
for each in "$POLICE/policeman.py police" "$ROBBER/robber.py before" "$HERE/changed_robber.py now"; do
  blender --background --factory-startup --python-exit-code 1 --python ${each% *} -- --out "$SCRATCH/${each#* }"
done
uv run python $HERE/compose_changes.py --before "$SCRATCH/before" --now "$SCRATCH/now" --police "$SCRATCH/police" \
  --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes.

## What changed, counted

344 pictures of him are rendered: 8 each of waiting, warning her and lunging, and 64 each of coming at her, the walk,
the jog, the sprint and the run with the bag. 56 of them changed, all of the run with the bag. `compose_changes.py`
compares every one with the picture from before, color and alpha, and stops when another changed.

| Running | Pictures that changed, of 8 | What changed in them |
|---|---|---|
| West | 0 | nothing |
| East | 8 | the bag and both arms; the hood's top ten rows of pixels are the same, and below them his raised shoulder covers its edge elsewhere |
| South, north | 8 each | the hood, the first 15 rows from the top of him, and nothing under it |
| South-west, north-west | 8 each | the hood, the first 16 and 14 rows, and nothing under it |
| South-east, north-east | 8 each | the hood, the bag and both arms |

## The bag

It is clamped under his left arm. Seen from his right, as he runs east, south-east or north-east, his body hides it at
the place it has in the other views. There it is moved along his ribs, under the same arm: going east and south-east
4 pixels forward and 1.5 in, so that its edge shows ahead of his chest, and going north-east 2 back and 1 out, so that it
shows beside his back with his arm over it.

Pixels of its red and brown that show, the fewest in a picture, the mean over the run and the most:

| Running | Before | The older folder's B, always under his left | Now |
|---|---|---|---|
| East | 31, 37, 42 | 0, 0, 2 | 8, 19, 29 |
| South-east | 40, 42, 47 | 9, 12, 16 | 20, 27, 31 |
| North-east | 12, 19, 27 | 1, 4, 8 | 18, 23, 26 |
| North | 11, 12, 13 | 11, 12, 13 | 11, 12, 13 |

South, south-west, west and north-west are the same in all three. North shows least of it, as before: a strip of red and
brown outside his arm.

**Tried and dropped:** one place for the bag in all eight directions. Before his ribs it is gone going north-east, and
far enough back to be seen there it is gone going east.

## The look back

| Running | His hood is turned from the way he runs by |
|---|---|
| East, west | 125 degrees, as before |
| South | 70 |
| South-east, south-west | 80 |
| North, north-east, north-west | 90, about what a neck and shoulders do together |

He looks over his left shoulder going south, north and west, and in every other direction over the shoulder nearer the
viewer, as before; the bag no longer decides it. His shoulders are not turned with his head, so that his body stays as
it was.

**Tried and dropped:** one turn for every direction. At 85 degrees he looks straight out of the picture going east and
west, at the viewer and not behind him; at 100 and 110, where he looks behind him again, the dark in his hood is all but gone
going south. Turning his shoulders 15 degrees with his head going north: it looks no different at the game's size.
The four diagonals are judged by the same eye: at 125 degrees the hood faced the viewer whole going north-east and
north-west, over a body that runs away.

## What it would cost

The run with the bag can no longer be mirrored, since the bag is on one side: it needs all eight directions, 64 pictures
in place of 40. With the rest of him mirrored he is 199 pictures in place of 175. The atlas page was not packed again.

## What was not tried

A longer strap that flies behind him, which would change the bag itself. Shoulders that turn with the head in the
directions other than north.
