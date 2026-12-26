# The harbor's water worked out live by shaders, its splash all along the sea wall

The water the game has south of the sea wall (`src/city/harbor_water.gd`, `docs/GRAPHICS.md`, the record snowy-chipmunk).

**Claim.** `bridge.clip.webp`, `corner.clip.webp` and `dusk.clip.webp` are the running game, a computer's window of 1280 by 720 cut to 700 by
390, seed 4242, day 1: beside the bridge by day, at the city's south-west corner, and beside the bridge near dusk. Each holds 96 pictures, every
third tick of 60 a second shown for 50 ms, so the water moves at the game's own pace. Of the source revision
45d29c30706536a50d92d5b2493ea1a171154348 (`refs/pull/2838/head`). The water is worked out in fewer pictures since; held against that revision's
at twelve moments, half a percent of its texels differ by more than a fiftieth and one in five thousand by more than a fifth.

`running-east-at-15-pictures-a-second.webp` is the shore at the right edge of the picture as she runs east and the game draws 15 pictures a
second: above at 974a4036f6204d7fa9deae1ad7ebb4f43e46341f, where the sea ran out before the edge, below at 9be229c47e39fb20bae4a2f85ffa94a8d16ae58d.
**Compare the right edge.** `tests/probes/harbor_water_edge.gd` reads every picture so, running east and west, walking east and running south
to the rail, at 10, 12, 15, 22, 24, 30 and 60 pictures a second: no sea is missing in any.

**Limits.** She stands still, and the day's people, cars, events and street trees are taken off. The clips are pressed to stay under 1 MB. The shore
of the escape's city is not among them.

**How often it moves.** A moment of the water takes two frames, and the next begins 50 ms after the last at the soonest. Counted in the
running game by the same probe, while she runs along the wall:

| pictures a second | 60 | 30 | 24 | 22 | 15 | 12 | 10 |
|---|---|---|---|---|---|---|---|
| moments of the water a second | 20 | 15 | 12 | 11 | 7 to 8 | 6 | 5 |

**What it costs.** Measured in one process by turns, 150 frames a turn, ten turns, on a GeForce RTX 3080 Ti through a driver that lies over
another, with nothing else of this work running beside it; the machine's load stood between 10 and 11. The number is the middle one of the turns' mean frames, in ms, less that of the
turn with no water. "Before" is the drifting Voronoi lines the game had, drawn on every frame. 1008 by 1824 is a phone held upright, the picture turned as the
game turns it.

| | 1920 by 1080, 60 pictures a second | 1008 by 1824, 60 | 1008 by 1824, 28 |
|---|---|---|---|
| Before | 2.7 | 3.0 | 2.8 |
| Now, in view | 1.0 | 1.1 | 1.0 |
| Now, out of view | 0.0 | 0.1 | -0.1 |

The turns with no water differ among themselves by about half a millisecond, so 0.1 is within the noise: out of view no picture is drawn. The script takes
20 microseconds on a middle frame in view, about 65 on one that begins a moment and 6 out of view. With no card at all the processor's own time tells
the work of the shaders alone: at 1008 by 1824 and 28 pictures a second 22 ms in view, for 23 before. The probe drew the classes of both waters in one process and
is not kept. **No phone has been measured.** A page's frame record says in `water_pictures` which frames drew the water.

**In a browser.** The exported debug page in Chrome with WebGL 2 in software shows the water, with the extensions for float textures and with them taken
away: every picture has eight bits a channel. Without WebGL 2 the engine's own message stands in the place of the whole game.

**How the waves and the noise were made.** `noise.py` writes `assets/shaders/harbor_noise.png`. `waves.py` writes the numbers of `src/city/harbor_waves.gd` as
JSON: 27 waves chosen for a prerendered first round, each made up to a sixth longer or shorter out from the wall and swinging as a wave of its
length does on deep water, so that they never come round together. It reads that round's `harbor.py`, which is kept in the revision
d809aa88104bfa280d3d800d68b04f2b48371eaa only (`docs/evidence/curly-walrus-the-harbors-water-prerendered-2026-12-25/`), with the first round's
clips and the probe that measured the cost of the trial.

```sh
uv run --no-project HERE/noise.py --out assets/shaders/harbor_noise.png
uv run --no-project HERE/waves.py --harbor FOLDER_OF_HARBOR_PY --out waves.json
SHOTS=FOLDER ONLY=bridge CLIP=96 godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/harbor_water_shots.gd
godot --path . --resolution 1280x720 --fixed-fps 15 res://tests/tests.tscn -- probes/harbor_water_edge.gd
```
