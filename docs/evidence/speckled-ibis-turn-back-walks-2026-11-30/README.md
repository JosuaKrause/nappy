# The turn-back bubble comes down once she walks the way back; the U-turn arrow redrawn (speckled-ibis, inbox #1860)

## What these show

**Claim.** The turn-back bubble goes up when she presses into a barrier that shuts its street and
comes down once she walks away (`TurnBackWatcher.is_over()`: she is no longer pressed into the barrier
and has moved a quarter tile, 8 px, from where she was pressed, in any direction), so it never stands while
she walks toward the route or the park, across a junction box or along its arm included, and it stands
while she is held at the barrier. The U-turn arrow beside the barrier has a large head and a small hook, so the head
is what reads at bubble size in all four turns.

**Limits.** One run each of seed 4242, day 1, `--invincible`, windowed, 1280x720, one at a time, no window
raised; both walks first run headless (`--frame-record --no-focus-pause`, run log read: the `turn_back`
cue, no `blocked` lines). Burst times are in each `burst.json`; the run log's clock reads 0.0 under a rig.
The contact sheets are every second frame of one burst, cropped around her and re-saved as 256-colour
PNGs (PIL fast octree, no dither), which is not the game's output.
**The picture goes a few frames after she turns**: in the vertical burst the bubble is still up about 0.3 s
after she starts back, which is her own start-up and turn (the bubble has no fade); headless, the watcher's
`is_over()` is true on the tick she has moved about 10 px from the press (traced with a temporary print in
`HintWatch`, removed).
**What these do not show:** the across-the-street press carries no arrow (it stops within 28 px of the
skip's middle, so no side of the barrier is the one she came by: the barrier's picture alone); a press with
an arrow along a street running across the screen is held by the suites (`tests/test_hint_watchers.gd`)
and the probe (`tests/probes/woolly_owl_turn_back.gd`, "walking back" and "walking away"), not captured.

**Source.** Branch `fix-turn-back-arrow-reads-back`, commit f399d2543 (version string
`v0.30.0-rc.11-38-gf399d2543`, a clean tree for `src/`). The old capture this answers is
`docs/evidence/speckled-egret-arrows-2026-11-29/turn_back_vertical/` (the city has changed since: the
tutorial ground is one street, the bend, then four, so the walks are new). `box/` was captured later, on
the tree of the commit that makes the bubble end when she is no longer held and has moved from the press
(version string `v0.30.0-rc.11-41-g153badf50-dirty`), `vertical/` and `across/` on f399d2543, where only a step
straight back ended it; both are head-on presses, which the later rule ends the same way.

## Folders

- `vertical/`: a street running up the screen. East 3 s from the doorstep, north up the street at x=88 into a
  burst water main that shuts it (the bubble goes up with the barrier's picture and the U-turn arrow
  pointing down), then turn and walk south: the bubble is gone. `press-then-walk-back.png` is frames 5, 7, ...,
  21 of the burst; `burst.json`, `run-log-excerpt.txt`.
  `tools/shot.sh out.png 10 --seed 4242 --invincible --walk 3@90@2.3@0@3@180@ --press snapshot_burst 4.6 --quit-when-still 2`.
- `across/`: a street running across the screen. West 9.3 s along the doorstep street's south sidewalk
  into the skip that seals it (the bubble goes up with the skip's picture and no arrow), then turn and walk east:
  the bubble is gone in the second frame shown. Same sheet layout.
  `tools/shot.sh out.png 16 --seed 4242 --invincible --walk 9.3@270@1.2@270@3@90@ --press snapshot_burst 10.0 --quit-when-still 2`.
- `look-sheet/turn-arrow-old-then-new.png`: the arrow beside the barrier, the old one on the first row and the
  new one on the second, each at its bubble size enlarged six times by nearest and, beside it, at its own
  size, in the four turns the bubble lays it in (head left at rest, then up, right, down). Rendered by
  Godot's own SVG parser (`Image.load_svg_from_string()`) and `Image.rotate_90()`, not a capture of the game.
- `box/`: a press from a junction box, the case the first rule missed. West 2.4 s along the doorstep street's
  sidewalk, north 3.9 s up the street at x=73 into the box where it crosses the street that the roadworks
  fence shuts (the fence stands against the box on its west arm), west into the fence (the bubble goes up with the
  barrier's picture and an arrow pointing down, the way she came), then east across the box, toward the park and
  at a right angle to the arrow: the bubble is gone on the next frame shown (another hint, the crosswalk, goes up
  after). `press-from-the-box-then-walk-across.png` is frames 1, 4, ..., 25 of the burst; `burst.json`,
  `run-log-excerpt.txt`.
  `tools/shot.sh out.png 13 --seed 4242 --invincible --walk 2.4@270@3.9@0@2.2@270@3@90@ --press snapshot_burst 7.9 --quit-when-still 2`.
