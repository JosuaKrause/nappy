# The harbor's water worked out live by shaders, its splash all along the sea wall

The water the game has south of the sea wall (`src/city/harbor_water.gd`, `docs/GRAPHICS.md`, the record snowy-chipmunk).

**Claim.** `bridge.clip.webp`, `corner.clip.webp` and `dusk.clip.webp` are the running game, a computer's window of 1280 by 720 cut to 700 by
390, seed 4242, day 1: beside the bridge by day, at the city's south-west corner, and beside the bridge near dusk. Each holds 96 pictures, every
third tick of 60 a second shown for 50 ms, so the water moves at the game's own pace. Of the source revision
45d29c30706536a50d92d5b2493ea1a171154348 (`refs/pull/2838/head`).

**Limits.** She stands still, and the day's people, cars, events and street trees are taken off. The clips are pressed to stay under 1 MB. The shore
of the escape's city was not photographed; it is laid by the same classes.

**What it costs.** Measured in one process by turns, 300 frames a turn, five turns, on a GeForce RTX 3080 Ti through a driver that lies over
another, and with no card at all, three turns of 120 frames. The machine was busy (its load stood between 11 and 20), so the number is the middle one of the turns' middle frames, in ms, less
that of the turns with no water. "Before" is the drifting Voronoi lines the game had, drawn on every frame.

| | 1920 by 1080 | 2532 by 1170, a phone's size | no card, 1920 by 1080 | no card, 2532 by 1170 |
|---|---|---|---|---|
| Before | 3.0 (2.1 in a second run) | 4.3 | 7.9 | 8.6 |
| Now, in view | 1.8 (1.0) | 2.0 | 5.1 | 6.0 |
| Now, out of view | 0.0 | 0.3 | -0.1 | 0.1 |

The turns with no water differ among themselves by more than a millisecond, so 0.3 is within the noise: out of view no picture is drawn, and the
script takes 6 microseconds a frame. In view it takes 24, and about 65 on the one frame in three that begins a moment. The first two columns were
taken before the script was trimmed to that; it took up to 140 on such a frame then. **No phone has been measured.** A page's frame record
says in `water_pictures` which frames drew the water.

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
```
