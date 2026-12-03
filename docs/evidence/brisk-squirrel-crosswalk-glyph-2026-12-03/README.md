# The crosswalk bubble's glyph: three options and the one built (brisk-squirrel, inbox #1952)

**Claim.** `options.png` is the by-eye question: the use-the-crosswalk bubble with each of the three
glyphs, A the crosswalk road sign, B the pram on bold stripes, C a bolder zebra, at the bubble's size
as on screen and at 4x. `sheet.png` is the whole sheet: today's picture (the street's own zebra tiles
between their curbs), the family beside it (the park tree, the barrier with its U-turn arrow), then A,
B and C in both bubbles and both layouts (the street running up the screen and across it), and B the
other way (the pram kept under cross the street's arrow, not built).

**Limits.** A sheet, not the game: each bubble is laid by `sheet.py` the way `ThoughtBubble` lays it
(one fit for the whole picture, never above 1, into the paper's middle 34x20; the move arrow at its own
size on the picture's middle; a sign beside it in a seat 14 wide two pixels off), from rasters made by
the game's own SVG parser. The upper copy of each bubble emulates the screen at the game's zoom of 2 by
scaling the 1x raster bilinearly, which is how the bubble's linear filter draws it; it is not a
capture.

**Source.** Branch `feature-crosswalk-glyph` from 4bfc442d9e2880e39a2cf8ac11088a82e000b135. B and C are the installed pictures
`art/ui/hint_crosswalk_pram_upright.svg`, `hint_crosswalk_pram_stacked.svg`, `hint_crosswalk_upright.svg`
and `hint_crosswalk_stacked.svg` (C is B's stripes without the pram, the picture cross the street lays
its arrow on); A is `sources/crosswalk_sign.svg`, evidence only.

**Command.**

```sh
tools/svg-preview.sh --out RENDERS --scale 1 --scale 8 art/ui/thought_bubble.svg art/ui/hint_sign_move.svg \
  art/ui/hint_sign_turn.svg art/props/tree_a.svg art/closures/barrier_across.svg art/closures/sign_closed.svg \
  art/tiles/crossing_v.svg art/tiles/crossing_h.svg art/tiles/road.svg art/tiles/sidewalk_kerb_e.svg \
  art/tiles/sidewalk_kerb_w.svg art/tiles/sidewalk_kerb_n.svg art/tiles/sidewalk_kerb_s.svg \
  art/ui/hint_crosswalk_*.svg docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/sources/crosswalk_sign.svg
uv run python -I docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/sheet.py RENDERS \
  docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/full.json sheet.png
uv run python -I docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/sheet.py RENDERS \
  docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/opt.json options.png
```

`full.json` and `opt.json` say which pictures each bubble lays and where; today's picture is laid from
the tiles' parts exactly as `HintPictures` laid it (a half curb tile, the stripe tiles, a quarter tile of
road past each end).

## In play, before and after

**Claim.** `in-play.png` sets the use-the-crosswalk bubble in play on `main` (before) beside this
branch (after), cropped round the bubble at 2x, three places on seed 4242, day 1: the doorstep's
street (the street runs across the screen, so the glyph is the stacked one, the pram from the front);
the main road (it runs up the screen: the upright one, the pram in profile on the stripes); and a
street beside a signalled junction (stacked). Each crop is cut from a full frame kept under
`in-play/`, in a folder named for the telemetry run it came from.

**Limits.** One frame each, of one seed. The doorstep's street frame is the first use-the-crosswalk
bubble of day 1, as she steps off the sidewalk outside her door; it is not the tutorial route's
crossing lessons, which the day-1 hint watchers are being changed for by another branch. Before and
after are separate runs of the same command, so the crowd differs and the signalled-junction pair
is a moment apart. Cross the street, the stripes with the arrow on them, is not in play here; the
sheet shows it.

**Source.** Before: `main` at 4bfc442d9 (`*-g4bfc442d9` runs). After: this branch at c18f5e809
(`*-gc18f5e809` runs), which draws the glyph as it is merged.

**Command**, run in each checkout (a display is needed; `--invincible` holds the clock):

```sh
# the doorstep's street: the frame is the run's quit-when-still.png still
tools/shot.sh out.png 9 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2
# the main road: the burst's last frame, frame-0036.png
tools/shot.sh out.png 9 --seed 4242 --invincible --spawn arterial --walk 1.2e --press snapshot_burst 0.2 --quit-when-still 2
# beside a signalled junction: the burst's last frame
tools/shot.sh out.png 9 --seed 4242 --invincible --spawn signal --walk 1.2s --press snapshot_burst 0.2 --quit-when-still 2
uv run --with pillow python -I docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/in-play.py \
  docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03 in-play.png
```

The rest of each run (the other burst frames, the run logs) is not kept: each log's cue lines say
only that the bubble went up as `use_zebra`, which the frames show. The other walks tried from the
main-road and signal spawns (north, east or west from the signal; south or north from the main road)
put up no use-the-crosswalk bubble, and headless trials of the doorstep walk stop against the
neighbor leaving for work, so the doorstep's frames come from windowed runs only.
