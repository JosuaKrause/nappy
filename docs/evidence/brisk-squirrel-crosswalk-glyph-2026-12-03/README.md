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
