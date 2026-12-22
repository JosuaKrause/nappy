# A line that touches the wall splashes, and the stone stays wet, 2026-12-21

**What this shows.** The south water at the sea wall: a splash starts in the moment a level white line touches the water's edge,
and the stone is wet wherever water or splash was drawn, and dries (`SeaWallWater`, grassy-marten; inbox #2560, #2569 and #2571).

| File | What it is |
|---|---|
| `bulkhead-wet-20s-game-size.webp`, `bulkhead-wet-20s-3x.webp` | As built: 30 s of the game, ten frames a second, drying in 20 s and at most 0.35 dark. |
| `bulkhead-touch-and-wet-whole-frames-game-size.webp`, `bulkhead-touch-and-wet-whole-frames-3x.webp` | Before on the left and after on the right, the same 8 s, fifteen frames a second. The splash is as built; the stone is a trial that dried in 2.5 s and was 0.55 dark. |
| `wet-stone-four-darknesses-3x.png` | One moment of that trial at four darknesses. 0.55, 0.35 and 0.2 are the game's frames; 0.28 is worked out between those of 0.2 and 0.35, since the shade is laid on in proportion. |
| `wall_rig.gd` | Draws the wall's picture through the game's classes and writes out what it held. |
| `measure.py` | Reads that: lines and splashes, and the wet stone against a plain record. |

**Source revision.** The 20 s clips: 534f83af98af0ce06121b544a5be118b057ac40f. The measurements: that revision with `GONE` in
`assets/shaders/sea_wall_touch.gdshader` at 0.5, as built. The clips have it at 0.3 ("The threshold" below); the start, the frame's time, the
standing clock, the stop and the count in the game's frames were measured at 0.3 too. The left half of the comparison: 610f8c10f6a505e4b957140788528cd54af5a018
(`refs/pull/2558/head`), the right half: c322b6e31aa779ff35b5f952c9e94109028119be. The darknesses: 5d91c9f4182aa36fa9b6649aeb025db6b4ad7c0a with `WET_DARKNESS` changed. All but the left half are
on the branch `fix-calm-osprey-wet-wherever-water-was`, under `refs/pull/2576/head`. Godot 4.7.2.

**Command.** The game, through Godot's movie writer, so that every version shows the same moments:
`godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 60 -- --player-view --no-save --seed 4242
--spawn edge:s --invincible --after 54` (28 for the comparison), then the frames from 1390 on (700 for the comparison), cropped
to the wall. Every frame of a clip is written whole: an encoder that writes only what changed by enough leaves a slow fade
standing in blocks, which a first pair of clips did.

The rig ran as the main script (`--script wall_rig.gd`, `ZZ_OUT` an empty folder, `ZZ_N` the frames, `ZZ_FOOT` the
wall's foot) of a small project holding `assets/shaders/` and the classes `SouthWaterTile`, `SeaWallWater` and `RectCut`, with
`Tuning.TILE_SIZE` written as 32, since a main script has no autoloads. Then
`uv run --with numpy --with scipy python measure.py <folder> <frames>`.

**Lines and splashes**, 60 frames a second, 384 px of wall, the water's clock from 40 s on. A line touches when three neighboring
pixels a line's width under the edge are all white by 0.6, and lies there until they are under 0.3, so that both versions are asked
about the same lines:

| | Before, 25 s, foot at 5152 | As built, the same | As built, foot at 7008 |
|---|---|---|---|
| lines that touch | 235 | 235 | 219 |
| the splash over one rises within 2 frames | 3 | 224 | 210 |
| within 6 frames | 19 | 230 | 218 |
| within 18 frames | 56 | 231 | 219 |
| within 60 frames | 164 | 233 | 219 |
| splashes that stand apart, and those with no line near in the quarter second before | 73, 42 | 31, 0 | 35, 2 |

In the frames of the game itself, over 25 s and 280 px of wall, 49 level lines closed the blue gap to the edge. The white over 35 of
them was a pixel of the screen higher within 2 frames, over 45 within 6 and over 48 within 18; before, 18, 23 and 28, most of it the
swell, which lifts the edge in both.

**The wet stone**, the second 25 s of 50, 10.9 million pixels against a plain record of what was drawn: most off by 0.0033 of
black; none missing, none where nothing was drawn, and no dry pixel under a wet one. Of the bare stone in the lowest 8 px over
the waterline 95% is visibly wet (over 0.02 of black) and 76% over half the most; from 8 to 17 px up 29% and 11%.

- A clock that stands for 120 frames leaves the picture the same to the last bit.
- After the water has stood undrawn for minutes, the first frame has no wet stone.
- OpenGL and OpenGL ES 3 gave the same picture to the last bit, over 25 s of the trial that dried in 2.5 s.

**The threshold.** A splash starts at the last moment its three pixels were less white than `GONE`, and shows once they pass 0.6. Over 50 s,
in the first frame it shows, a splash that stands apart is this share of its full height up:

| `GONE` | Foot at 5152: middle, 90%, over half | Foot at 7008: the same | Stand apart with no line near, 5152 and 7008 |
|---|---|---|---|
| 0.3 | 0.25, 0.40, 3 of 61 | 0.27, 0.41, 2 of 56 | 0 of 77, 4 of 80 |
| 0.5, as built | 0.18, 0.25, 1 of 59 | 0.19, 0.24, 0 of 51 | 0 of 71, 3 of 74 |

Between the two 0.1% of the wall's pixels differ, and the white's height by over a pixel at 0.5% of places and moments, so the clips were not made again.

**The start and a frame**, before and as built in turns, the first drawing of the water's shaders with every cache deleted, ms, five
runs: 362 (342 to 381) and 354 (350 to 367). A frame, each part drawn thousands of times over, in thousandths of a millisecond: about 3.9
(the record of the edge on one frame in twelve) and 3.7.

**Limits.** One seed and one place in the game, under `--invincible`. The machine was busy (0.37 to 0.38 of a core's load for each core),
so the times are good for comparing the two and not on their own. A desktop's graphics card; a phone and a browser are untried.
