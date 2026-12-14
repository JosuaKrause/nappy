# brisk-toad: the modelled police car in the game, beside the drawn one

Evidence for the queue entry brisk-toad: the police car modelled in Blender drives in the game in place of the drawn one.

**Claim.** The patrol car is drawn from its model in all eight directions, with no picture mirrored (blue on its right, red on its
left), its wheels on the ground and its long shadow to the west and south as the crowd's cars cast theirs; it drives
where and when the drawn one drove, beside the same people and cars, and its halo follows its new outline.
**Limits.** Day 12 only, and two streets: the car heading north and west. The other directions and the turns are shown on
bare road, by the game's own row, look and drawer but with no city round them. No turn at a real corner, no dusk and no car
before her door in the raid: they draw the same pictures through the same code. **The policeman getting out of the car is
staged and does not happen in play**: a patrol car stops for her from day 9 at the earliest, and from day 9 the man in it is a
guardsman, who is still drawn by hand. The scene sets the car to stop on day 8.

## What is in the folder

Today's car is on the left or above, the modelled one on the right or below, at the same seed and the same moment.

- `all-ways.png`: east, north-east, north, north-west, west, south-west, south and south-east, three times enlarged.
- `all-ways.webp`: the car driving an octagon at its own speed, through all eight directions and the turns between them, twice enlarged.
- `street-north.webp`: the car driving north past her on the main road, at the size on screen.
- `street-west.webp`, `street-west.png`: the car driving west over a crosswalk, at the size on screen and twice enlarged.
- `north.json`, `west.json`: the scene recipes of the two streets (seed 11, city seed 1917501, day 12, the crowd on).
- `policeman-gets-out.webp`: the car stops, the policeman gets out on her side, raises his hand, runs to her, stops her and walks
  back; at the size on screen.
- `policeman-at-the-door.png`: the moment he is out, three times enlarged, with her south of the car on the left and north of
  it on the right.
- `policeman-gets-out.json`, `policeman-gets-out-north.json`: their scene recipes (seed 11, city seed 1917501, day 8).
- `drive_round.gd`, `rig.gd`: the octagon. `run_rig.gd`, `load_rig.gd`, `hundred_rig.gd`: the two timings below.

Footprint: 17 files, 1.9 MB.

## The policeman and the car together

He stands level with the middle of the car's side, on the side she is on. South of the car he is drawn in front of it; north of
it he is behind, and the car covers the end of his shadow. A car heading north lets him out beside its front half. Both long
shadows fall to the south-west, each from its own feet or wheels. Where she stood north of him he
faced east for his first two frames (a thirtieth of a second) and then turned to her; the guardsman, recorded at the same spot
on day 12, did the same.

## Commits and commands

Before: `2126f008dd7efae0432f0696e909159642591d57`. After: `bb2a124dc036a496a91b73b563401302470d55a7` for the octagon, the north street and the timings, and
`31bda59f79b06d0738f603c0cdabe7afbee630d7` for the west street, which draws the same pictures at the same places.
The policeman's scene is from `1d342995a18518d4be8978e6d5eaf4400209059a`, the first commit that has both him and the car.

    tools/record.sh --out north.mp4 -- --recipe docs/evidence/brisk-toad-police-car-in-game-2026-12-14/north.json
    godot --path . --fixed-fps 60 -s <folder>/drive_round.gd -- <folder for the frames> <folder>/rig.gd
    godot --path . -s <folder>/run_rig.gd -- <folder>/load_rig.gd
    godot --path . -s <folder>/run_rig.gd -- <folder>/hundred_rig.gd

Godot 4.7.2, desktop, the compatibility renderer. The clips were cut with ffmpeg: north is seconds 1 to 5 of the recording, at
420×400 from (480, 320); west is its first 2.8 seconds, at 520×250 from (0, 340); the policeman is seconds 0.4 to 6, at 560×330
from (190, 60).

## What it costs

The table was measured before the modelled policeman, the graffiti and the new fire were in the game. With all three there, the
events' page goes from 1357×1449 (7.50 MiB) to 1357×1468 (7.60 MiB) and the shadows' from 722×841 (2.32 MiB) to 767×809
(2.37 MiB); the crowd's page, 508×534, holds nothing of the car and does not change. Before is
`bae0203fbe14a987215ddcc37ad18f7c4ebe2b04`, after is that commit with the car merged, both baked with `tools/bake-atlases.sh`.
The times were not measured again.

| | Before | After |
|---|---|---|
| The events' page | 1290×792, 3.90 MiB uncompressed | 970×1067, 3.95 MiB |
| The shadows' page | 442×496, 0.84 MiB | 451×531, 0.91 MiB |
| Loading the events' page, median of 25, three runs | 15.4, 16.4, 15.4 ms | 15.7, 17.0, 16.1 ms |
| Loading the shadows' page, the same | 1.7, 1.6, 1.6 ms | 1.8, 1.8, 1.7 ms |
| A frame per police car that drives, from a hundred of them, four runs | 182, 171, 207, 183 µs | 168, 161, 201, 160 µs |

The two trees took turns on one disk, on a machine busy with other work (a load of 10 to 12 for the loading, 15 to 21 for the
frames), so the differences in time say no more than that neither got clearly slower.
