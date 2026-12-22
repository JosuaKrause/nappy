# leafy-stork: the policeman, the guard and the robber walk in 32 pictures, in the game

Evidence for the queue entry leafy-stork: the three men drawn from a model walk in 32 pictures to a cycle of two steps where
they had 8, walking alone, holding somebody and, the robber, coming at her slowly, and are drawn on the ground where the
picture shown belongs.

**Why.** Of clips of the walk of 8 and of 32 the player said "police -> 32" (inbox #2552), and up and down the screen a little
sliding is fine (inbox #2515). Of the clips here: "the movements look good" (inbox #2592).

**Claim.** In the running game a man going east or west keeps the standing foot within about half a pixel of the game, one pixel of the
screen, where it strayed 12 to 13.5. Going up or down it slides 11 px a step where it slid 23.5 to 25.5, and at a slant 4.5 where it slid 17.
**Limits.** One scene for each number, and few standings before, since a step was longer. The robber going north was not measured: the
script lost him in front of the wall. The times are of one busy desktop; no phone was measured.

## What is in the folder

- `policeman-in-game.webp`, `guard-in-game.webp`, `guard-in-game-down.webp`, `robber-in-game.webp`, `robber-in-game-leaves.webp`: the running
  game, at its size on screen and its speed, 30 pictures a second. The officers who close the park on day 12; the guard of a torn poster,
  who gives up and walks off along the street and down the main road; the robber, who comes slowly, runs, gives up and walks off.
- `policeman-in-game-large.webp`, `guard-in-game-large.webp`, `robber-in-game-large.webp`: three times as large, a quarter of the speed.
- `before-and-after.webp`: the same guard at the same moments, 8 pictures above and 32 below, three times as large, a quarter of the speed.
- `robber-runs-through.webp`, `robber-runs-feet-through-quarter-speed.webp`: the robber's run in 8, as the game has it, and in 32. These two
  are put together from the pictures by `clip.py` and are no recording.
- `guard-leaves.json`, `guard-goes-down.json`, `robber-leaves.json`: the scenes, for `--recipe`. The park and the van are `park.json` and
  `van.json` of quiet-puffin's folders for the policeman and the guard "in game".
- `render.py`: renders the pictures, the shadows and where the feet are. `game_frames.gd`: keeps what a running game draws.
  `foot.py`: finds the standing foot in that. `measured.json`: what it found. `game_clip.py`: cuts the clips.

## The pictures

Every man is rendered from his own model by the script that made his 8, on the canvases he had: 384 more of the policeman, 240 more each of the
guard and the robber, whose western ways are the eastern ones mirrored, and 128 more shadows of each. A walk has 16 shadows, every second
picture's. Every fourth picture and every second shadow has the pixels the game had.

One cycle covers the 38 px the men's own legs cover seen from the side, where it covered 54: 2.1 cycles a second for an officer at 80 px a
second (1.5 before) and 2.6 for a man walking off at 100 (1.9).

## The foot, measured in the running game

The camera is fixed. 60 pictures are kept for every second of the game, those between two ticks among them.

| | Before, px | After, px |
|---|---|---|
| Policeman, west | 12.3, 13.5 | 0.4 in each of 4 standings |
| Guard, east | 12.0 to 12.5 | 0.4 to 0.6 in 6 standings, 1.3 in one |
| Robber coming slowly, east | 5.0, the one standing there was before he stopped | 0.4, 0.4 |
| Policeman, north | 24.5, 25.0 | 11.0 |
| Policeman, south | 25.5 | 11.0 |
| Guard, south | 23.5 to 24.0 | 10.0 to 11.0 |
| Robber, north-west | 16.9, 17.2 | 4.3 to 4.7 |
| Guard holding a passer-by, south-east | 17.6 | 7.2, as he turns south |

The 1.3 is mostly in the one picture the foot lands in. The model says 11 px up and down and about 4.4 on a slant.

## What it costs

| | Before | After |
|---|---|---|
| The events' page | 1933×1482, 1,816,334 bytes | 1011×1386, 977,794 bytes |
| The men's page | | 1796×1978, 1,967,255 bytes |
| The shadows' page | 1482×1500, 561,853 bytes | 1436×2008, 718,686 bytes |
| The three together | 20.4 MB in memory, 2.38 MB to download | 31.3 MB, 3.66 MB |
| Draw calls, two officers on the screen | 49, at most 53 | 49, at most 53 |
| Draw calls, the robber walking off | 41, at most 42 | 40 to 41, at most 42 |
| Drawing in a frame, the robber walking off | 0.33, 0.36, 0.38 ms | 0.56, 0.58, 0.69 ms |

The draw calls are medians of four runs before and five after in the park and of three each with the robber. A frame's drawing is the median of
the frames between two ticks, on a machine that ran other work (load 6 to 20 on 24 cores), more of it after than before. A man who
walks is drawn in every frame where he was drawn when his picture changed: about 0.2 ms, and 0.35 while his halo is drawn with him (0.71 to
0.81 ms in the frames without him, 1.0 to 1.1 in those with him, of the same runs). Of the two officers nothing shows in a frame's median:
the parts that differ took 0.9 to 1.2 ms before and 0.9 to 1.4 after.

Memory is 4 bytes a pixel. All pictures on the events' page stop the bake, since a page is at most 2048 px a side. 32 shadows a walk were not
baked to the end; by their area they do not fit on the shadows' page.

**The robber's run**, worked out from his model: in 8 pictures the foot is dragged 10.8 px for about 0.14 s a step.

## Making it again

Before: `e8903e993ed08a48ddec99c31add7b9a81830384`, reachable through `refs/pull/2548/head`. After: `e2ebba1cb139e2390301bed3f23f37056519f21c`,
reachable through this pull request's `refs/pull/2596/head`. The city's streets have had other sizes since, so the scenes belong to these two revisions. Blender 5.2.5
LTS, Godot 4.7.2. The pictures, from the repository root, `$SCRATCH` a fresh folder for each man:

```sh
HERE=docs/evidence/leafy-stork-men-walk-in-32-2026-12-21
blender --background --factory-startup --python-exit-code 1 --python $HERE/render.py -- --man policeman --out "$SCRATCH"
```

`tools/render-models.sh --check policeman guard robber` renders the three and compares them with the game's.

The captures, in a worktree of each revision: copy `game_frames.gd` into the git-ignored `build/`, add the two lines `[autoload]` and
`GameFrames="*res://build/game_frames.gd"` to the worktree's own git-ignored `override.cfg`, run the game, and take both away again. Here the guard:

```sh
FRAMES_FROM=130 FRAMES_COUNT=310 FRAMES_BOX=380,170,900,270 FRAMES_OUT="$SCRATCH/guard-after" FRAMES_RATE=60 FRAMES_TICKS=5 \
  $GODOT --path . --resolution 1280x720 --disable-vsync -- --player-view --no-focus-pause --no-save --no-telemetry \
  --recipe $HERE/guard-leaves.json --recipe-mode scripted
```

| Scene | `FRAMES_FROM` | `FRAMES_COUNT` | `FRAMES_BOX` |
|---|---|---|---|
| `park.json`, with `--invincible` | 470 | 600 | 300,0,980,720 |
| `guard-leaves.json` | 130 | 310 | 380,170,900,270 |
| `guard-goes-down.json`, with `--invincible` | 100 | 226 | 760,0,400,720 |
| `robber-leaves.json` | 40 | 340 | 380,0,660,660 |
| `van.json` | 80 | 200 | 300,40,400,320 |

The foot, in the pictures `--from` to `--to`, with where he stands in the first of them:

```sh
uv run --with numpy python $HERE/foot.py --frames "$SCRATCH/guard-after" --art art/illustrated --feet "$SCRATCH/feet_guard.json" \
  --man guard --pose walk --way east --pictures 32 --near 290,196 --from 100 --to 190 --out "$SCRATCH/guard-east.json"
```

The others, `--near` before and after where they differ: policeman west 345 to 415 (246,130; 254,130), north 40 to 110 (634,386; 634,412), south 40 to
110 (634,498; 634,474); guard south 60 to 150 (214,218), holding south-east 114 to 140 (84,126; 84,124); robber coming east 0 to 95 (157,549), north-west 275 to
335 (300,244; 302,244). Before, `--pictures 8`.

The clips, `--quality` 36 to 45 at the game's speed and 35 slowed:

```sh
C="uv run python $HERE/game_clip.py"
$C --frames "$SCRATCH/park-after" --from 330 --to 550 --box 20,0,280,550 --quality 38 --out policeman-in-game.webp
$C --frames "$SCRATCH/guard-after" --from 66 --to 126 --box 170,95,380,235 --larger 3 --slower 4 --quality 35 --out guard-in-game-large.webp
$C --frames "$SCRATCH/guard-after" --before "$SCRATCH/guard-before" --from 100 --to 160 --box 240,130,460,240 --larger 3 --slower 4 \
  --quality 35 --out before-and-after.webp
```

The frames: the scene with `--frame-record --invincible` and no `game_frames.gd`.
