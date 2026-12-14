# brisk-toad: the modelled police car in the game, beside the drawn one

Evidence for the queue entry brisk-toad: the police car modelled in Blender drives in the game in place of the drawn one.

**Claim.** The patrol car is drawn from its model in all eight directions, with no picture mirrored (blue on its right, red on its
left), its wheels on the ground and its long shadow to the west and south as the crowd's cars cast theirs; it drives
where and when the drawn one drove, beside the same people and cars, and its halo follows its new outline.
**Limits.** Day 12 only, and two streets: the car heading north and west. The other directions and the turns are shown on
bare road, by the game's own row, look and drawer but with no city round them. No turn at a real corner, no dusk, no
investigating car that stops to let a man out and no car before her door in the raid: they draw the same pictures through the
same code.

## What is in the folder

Today's car is on the left or above, the modelled one on the right or below, at the same seed and the same moment.

- `all-ways.png`: east, north-east, north, north-west, west, south-west, south and south-east, three times enlarged.
- `all-ways.webp`: the car driving an octagon at its own speed, through all eight directions and the turns between them, twice enlarged.
- `street-north.webp`: the car driving north past her on the main road, at the size on screen.
- `street-west.webp`, `street-west.png`: the car driving west over a crosswalk, at the size on screen and twice enlarged.
- `north.json`, `west.json`: the scene recipes of the two streets (seed 11, city seed 1917501, day 12, the crowd on).
- `drive_round.gd`, `rig.gd`: the octagon. `run_rig.gd`, `load_rig.gd`, `hundred_rig.gd`: the two timings below.

Footprint: 13 files, 1.7 MB.

## Commits and commands

Before: `2126f008dd7efae0432f0696e909159642591d57`. After: `bb2a124dc036a496a91b73b563401302470d55a7` for the octagon, the north street and the timings, and
`31bda59f79b06d0738f603c0cdabe7afbee630d7` for the west street, which draws the same pictures at the same places.

    tools/record.sh --out north.mp4 -- --recipe docs/evidence/brisk-toad-police-car-in-game-2026-12-14/north.json
    godot --path . --fixed-fps 60 -s <folder>/drive_round.gd -- <folder for the frames> <folder>/rig.gd
    godot --path . -s <folder>/run_rig.gd -- <folder>/load_rig.gd
    godot --path . -s <folder>/run_rig.gd -- <folder>/hundred_rig.gd

Godot 4.7.2, desktop, the compatibility renderer. The clips were cut with ffmpeg: north is seconds 1 to 5 of the recording, at
420×400 from (480, 320); west is its first 2.8 seconds, at 520×250 from (0, 340).

## What it costs

| | Before | After |
|---|---|---|
| The events' page | 1290×792, 3.90 MiB uncompressed | 970×1067, 3.95 MiB |
| The shadows' page | 442×496, 0.84 MiB | 451×531, 0.91 MiB |
| Loading the events' page, median of 25, three runs | 15.4, 16.4, 15.4 ms | 15.7, 17.0, 16.1 ms |
| Loading the shadows' page, the same | 1.7, 1.6, 1.6 ms | 1.8, 1.8, 1.7 ms |
| A frame per police car that drives, from a hundred of them, four runs | 182, 171, 207, 183 µs | 168, 161, 201, 160 µs |

The two trees took turns on one disk, on a machine busy with other work (a load of 10 to 12 for the loading, 15 to 21 for the
frames), so the differences in time say no more than that neither got clearly slower.
