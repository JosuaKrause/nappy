# The water's white splashed up the sea wall, 2026-12-05

**What this shows.** The south water's white outlines carried a little way up the sea wall's face
(`SeaWallSplash`, snowy-quail), on seed 4242, day 1, at the bridge (`--spawn edge:s`) and at the
south-west corner (`--spawn corner:sw`), at 1280x720, zoom 2. The splash is the water's own
outline value at the wall's foot: full white reaches 4 world pixels (an eighth of a tile), dimmer
values less, and it moves with the outlines.

| File | What it is |
|---|---|
| `after-edge-s.png`, `after-corner-sw.png` | Stills at the bridge and at the corner. The bridge's carriageway columns carry no splash (no water lies south of them); at the corner the splash still runs along the wall under the grass band, since the water lies south of the wall there too. |
| `splash-crop.png`, `no-splash-crop.png` | The same frame (burst frame 10) of the wall west of the bridge, with and without the splash, 480x200 screen pixels at 3x. |
| `water-splash.gif`, `water-splash.burst.json` | A 3 s burst of the same crop at 12 fps and the game's own timing record (36 frames). |
| `frame-time.md` | Frame time with the splash and without it. |

**Source revision.** The tree of the pull request's first commit (`fix-snowy-quail-water-splash`),
Godot 4.7.2, default PNG bake. The "without" captures are the same tree with `_stand_splash()`
returning at once, put back straight after.

**Commands.** Stills: `tools/shot.sh <out>.png 3 --seed 4242 --spawn edge:s --invincible`. Burst:
`tools/shot.sh <out>.png 13 --seed 4242 --spawn edge:s --invincible --press snapshot_burst 8`. Crops
and GIF: `ffmpeg` crop `480:200:0:470` of the burst frames.

**Limits.** Stills and a burst of one moment under `--invincible` with the debug readout and the
touch hint on screen; the crops avoid the HUD. A burst's 12 fps is the capture's, not the game's.
