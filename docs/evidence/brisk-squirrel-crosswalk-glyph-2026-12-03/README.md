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
the game's own SVG parser, and for B's pram from the illustrated pram the default bake draws. The
upper copy of each bubble emulates the screen at the game's zoom of 2 by scaling the 1x raster
bilinearly, which is how the bubble's linear filter draws it; it is not a capture. The 4x copy of the
pram is its PNG enlarged 8x by nearest neighbour, so it shows the PNG's own pixels.

**Source.** Branch `feature-crosswalk-glyph` at f42e5cee2. B and C are the installed pictures: B is
`art/ui/hint_crosswalk_band_upright.svg` or `hint_crosswalk_band_stacked.svg` with the stroller's own
`art/illustrated/svg-transfer/rig/pram_side.png` or `pram_front.png` standing on it where
`HintPictures` stands it (centred, its foot on `PRAM_FOOT_UPRIGHT` or `PRAM_FOOT_STACKED`); C, and
cross the street in B, is `hint_crosswalk_upright.svg` or `hint_crosswalk_stacked.svg`. A is
`sources/crosswalk_sign.svg`, evidence only.

**Command.**

```sh
tools/svg-preview.sh --out RENDERS --scale 1 --scale 8 art/ui/thought_bubble.svg art/ui/hint_sign_move.svg \
  art/ui/hint_sign_turn.svg art/props/tree_a.svg art/closures/barrier_across.svg art/closures/sign_closed.svg \
  art/tiles/crossing_v.svg art/tiles/crossing_h.svg art/tiles/road.svg art/tiles/sidewalk_kerb_e.svg \
  art/tiles/sidewalk_kerb_w.svg art/tiles/sidewalk_kerb_n.svg art/tiles/sidewalk_kerb_s.svg \
  art/ui/hint_crosswalk_*.svg docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/sources/crosswalk_sign.svg
uv run --with pillow python -I -c 'from PIL import Image; import sys
for n in ("pram_side", "pram_front"):
    im = Image.open(f"art/illustrated/svg-transfer/rig/{n}.png").convert("RGBA")
    im.save(f"{sys.argv[1]}/{n}@1x.png"); im.resize((im.width * 8, im.height * 8), Image.NEAREST).save(f"{sys.argv[1]}/{n}@8x.png")' RENDERS
uv run --with pillow python -I docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/sheet.py RENDERS \
  docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/full.json sheet.png
uv run --with pillow python -I docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/sheet.py RENDERS \
  docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/opt.json options.png
```

`full.json` and `opt.json` say which pictures each bubble lays and where; today's picture is laid from
the tiles' parts exactly as `HintPictures` laid it (a half curb tile, the stripe tiles, a quarter tile of
road past each end).

## In play, before and after

**Claim.** `in-play.png` sets the use-the-crosswalk bubble in play on `main` (before) beside this
branch (after), cropped round the bubble at 2x, three places on seed 4242: the doorstep's street on
day 1 (the street runs across the screen, so the band is the stacked one, the pram from the front);
a street beside a signalled junction on day 2 (stacked); and the main road on day 3 (it runs up the
screen: the upright band, the pram in profile on it). In each after frame the pram in the bubble is
the illustrated pram she pushes below it. Each crop is cut from a full frame kept under `in-play/`,
in a folder named for the telemetry run it came from.

**Limits.** One frame each, of one seed. The doorstep's street frame is the first use-the-crosswalk
bubble of day 1, as she steps off the sidewalk outside her door; it is not the tutorial route's
crossing lessons. The other two are taken on days 2 and 3 because on day 1 the crosswalk's bubble
stays down while she is off the tutorial route (the wrong-way bubble answers there), and on day 2 the
main road's step meets a car, whose mark over her head goes up instead. Before and after are separate
runs of the same command, so the crowd can differ. Cross the street, the stripes with the arrow on
them, is not in play here; the sheet shows it.

**Source.** Before: `main` at ccd9f376e (`*-gccd9f376e` runs). After: this branch at f42e5cee2
(`*-gf42e5cee2` runs), which lays the pram's own region on the band.

**Command**, run in each checkout (a display is needed; `--invincible` holds the clock):

```sh
# the doorstep's street, day 1: the frame is the run's quit-when-still.png still
tools/shot.sh out.png 9 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2
# beside a signalled junction, day 2: the burst's last frame, frame-0036.png
tools/shot.sh out.png 9 --seed 4242 --invincible --day 2 --spawn signal --walk 1.2s --press snapshot_burst 0.2 --quit-when-still 2
# the main road, day 3: the burst's last frame
tools/shot.sh out.png 9 --seed 4242 --invincible --day 3 --spawn arterial --walk 1.2e --press snapshot_burst 0.2 --quit-when-still 2
uv run --with pillow python -I docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/in-play.py \
  docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03 in-play.png
```

The rest of each run (the other burst frames, the run logs) is not kept: each log's cue lines say
only that the bubble went up as `use_zebra`, which the frames show. Other walks tried put up no
use-the-crosswalk bubble: from the signal spawn north, east or west on day 1; from the main-road
spawn south or north on day 1; on day 1 from either spawn once the wrong-way bubble arrived; and on
day 2 from the main-road spawn (the car's mark). Headless trials of the doorstep walk stop against
the neighbor leaving for work, so the doorstep's frames come from windowed runs only.
