# breezy-gecko, her house is crafted: the installed front

**What this shows**, three frames of draft C (brick on the ground floor, plaster above, the escape's
window) as the game draws her home block, all at commit `f187a2984cd11300db1455c84b8f5ce85c729e48`
(the build string reads `v0.30.0-rc.11-55-gf187a2984`, no `-dirty`), seed 4242, zoom 0.75, the
dev readout on:

- `installed-seed4242-day1.png`: day 1 in daylight, the three buildings around the stoop, the street
  door under the walking thought bubble.
- `blackout-seed4242-day14.png`: day 14 with `--blackout` (the last night's power cut). Every lit
  window on her front is dark, as `Building._lit()` draws it when the power is off.
- `boarded-window-seed4242-day11.png`: day 11, where the neighbor's window on her top floor is boarded
  (`window_boarded_sealed.svg` over the new window); it reads as a notice in the top row, fourth window
  of eight from the left.

**Limits.** One frame each, from one seed. The walking day has no night shading of its own, so the
blackout is the night's visible change on her front. The sealed street door (day 10's raid) has no
capture path: `--day 11` starts a fresh run with no `sealed_door` scar and no scene recipe sets
scars, so it is not shown. The dawn's mast never stands on her front (the mast sites keep a block off
the home street), so there is nothing to show.

**How they were made**, from the repository root at the commit above with a clean tree, windowed, no
other windowed Godot running (`ps` checked), writing outside the tree so the build string stays
clean, then copied here:

```sh
tools/shot.sh <scratch>/installed-seed4242-day1.png 4 --seed 4242 --invincible --no-save --zoom 0.75 --walk 1n
tools/shot.sh <scratch>/blackout-seed4242-day14.png 4 --seed 4242 --invincible --no-save --zoom 0.75 --walk 1n --day 14 --blackout
tools/shot.sh <scratch>/boarded-window-seed4242-day11.png 4 --seed 4242 --invincible --no-save --zoom 0.75 --walk 1n --day 11
```

The earlier drafts and the picture of the front as it was are in
`../breezy-gecko-crafted-house-2026-11-07/`.
