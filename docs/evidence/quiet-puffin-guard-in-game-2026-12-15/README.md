# quiet-puffin: the modelled guard in the game

Evidence for the queue entry quiet-puffin ("The people who chase her run"), the guard's part.

**Claim.** Wherever the game drew the guard it draws the man modelled in Blender: posted at a roadblock, at a
checkpoint's hut and at an alley's door, his hand raised, running after her, reaching for her, walking a passer-by to
the van, and leaving, at the jog from a roadblock and at the walk from anywhere else, always over his own long shadow.
In four scenes at the same seed the run logs before and after hold the same lines at the same times, so he notices,
warns, charges, catches, gives up and takes hold when he did. Where he is sent at her from out of her sight his long
shadow counts when he is placed, so he can start further out.

**Limits.** The times are one desktop computer that was running other work; no phone and no browser was measured, and
the time of a frame was not compared. `posted.png` and `grip.png` are from a rig on open ground, not a played day.
The masked man of the burning building's stairs has no film of his own: he is the same figure in the same run, and the
tests hold which picture he is drawn with. The frames are drawn under a virtual display by the computer's own graphics
card.

**What it was made from.** Before: commit `41ffacc6032b56b089d8561c49d5e07c907b04d9` of `main`. After: commit `333e0cc9e06f96f48384d53e94097624e4036cda`, of
`refs/pull/2381/head`, for every film but `shaken-off`, which was recorded again on commit
`93baa5f39af0407f2c0c432a1daae8d725e5788e` of it (nothing that is drawn differs between the two).

## What is in the folder

- `caught.webp`, `shaken-off.webp`, `boom.webp`, `van.webp`: before on the left, after on the right, the same moment of
  the same run, at the size on screen and at the game's speed. `shaken-off.webp` shows the near guard running after her,
  giving up and leaving at the jog, and the far post's guard standing and then leaving at the jog too, both until they
  are out of the picture.
- `posted.png`: a guard on each side of a roadblock, across the screen and end-on, with a person behind his feet, to
  the left of him, and one in front, to the right.
- `grip.png`: the man of the van with a passer-by in his grip, in all eight directions, on two frames of his stride.
- `arm.png`: the moment his arm is out, at the size on screen and twice that.
- `hut.png`: the hut's guard standing, and 1.5 s later with his hand raised, at the size on screen.
- `poses.png`: every picture of him over his shadow, at the game's own size. A row a way (east, south-east, south,
  south-west, west, north-west, north, north-east); standing, the raised hand and the lunge, then eight each of the
  walk, the jog, the sprint and the walk with somebody in his grip.
- `badges.png`: the pictures his badges at the edge of the screen are made of, twice the size, the drawn one beside the
  new one: an alley's door, the masked man, the one out of a checkpoint, the one a task sends, the guardsman.
- `caught.json`, `shaken-off.json`, `boom.json`, `van.json`, `arm.json`: the scenes, for `--recipe`.
- `rig.gd`, `rig.tscn`: what stands the figures of `posted.png` and `grip.png`; `compose.py` cuts every still. Their
  headers say how each is run.
- `render.py` renders the pictures and the shadows, and `pictures.json` is what it wrote about them.

## The pictures

175 pictures of him on one 44×50 canvas with the ground at (22, 43), and 280 shadows on one 51×31 canvas with the
ground at (37, 6).

```sh
blender --background --factory-startup --python-exit-code 1 --python render.py -- --out DIR
```

`DIR/guard/` goes to `art/illustrated/guard/` and `DIR/long-shadows/` to `art/illustrated/long-shadows/`. The model is
`guard.py` of `quiet-puffin-blender-guard-2026-12-14`, rendered by Blender 5.2.5.

**West is the east mirrored, in every pose.** The script renders the western ways too, lays each over the mirrored
eastern one and stops where they differ by more than a pixel; none does.

## The runs

```sh
tools/record.sh --out boom.mp4 -- --recipe docs/evidence/quiet-puffin-guard-in-game-2026-12-15/boom.json
```

and the same for the others, each on both commits; `arm` with `--invincible` before `--recipe`, since the day ends on the
tick after his arm comes out. The run logs of `caught`, `shaken-off`, `boom` and `van` differ in the time of day, the
atlas pages' sizes and load times, how long the ground took to compose and the frame rate, and in nothing else.

| Scene | Seed, day | What happens |
|---|---|---|
| `caught` | 4242, 7 | she walks near a roadblock and stands; the guard on her side raises his hand, runs and has her |
| `arm` | 4242, 7 | the same with `--invincible`, so that his reach can be seen; `caught.webp` and `arm.png` are cut from it |
| `shaken-off` | 4242, 7 | she runs, he gives up and leaves at the jog, and the guard of the far post leaves too; the camera is 120 px further south than in the other scenes, so that the far post's guard stays on the screen until he is gone |
| `boom` | 11, 13 | she walks under a raised boom; the hut's guard raises his hand, and one steps out beside him and comes |
| `van` | 1, 9 | the unmarked van's guard gets out, his hand raised, takes a passer-by and walks them to its door |

The clips are cut from the two films by `ffmpeg`, as here for the guard who is shaken off; `caught` is `-ss 1.6 -t 2.9`, 440:490:340:230 at
quality 30, `boom` is `-ss 11.6 -t 3.36`, 760:420:180:80 at quality 22, and `van` is `-ss 2.5 -t 4.2`, 420:320:280:60 at
quality 30:

```sh
ffmpeg -ss 3.6 -t 3.6 -i before/shaken-off.mp4 -ss 3.6 -t 3.6 -i after/shaken-off.mp4 -filter_complex \
  "[0:v]crop=400:720:300:0[a];[1:v]crop=400:720:300:0[b];[a]pad=iw+6:ih:0:0:white[c];[c][b]hstack,fps=12" \
  -c:v libwebp_anim -quality 22 -compression_level 6 -loop 0 shaken-off.webp
```

## Where he starts

Posted, he stands where he stood, and the one who steps off a roadblock, out of a hut or out of a van sets off from there.
The one who is sent at her from out of her sight is put down where nothing he draws is in view, his long shadow
included (`EventFootprints.footprint_of()`), the policeman's and the robber's rule.

| | |
|---|---|
| On open ground, for 48 directions he can come from | 0 to 29 px further out, half of them 16 or less; the same from 15 of the 48 |
| The same in time, at his 130 px/s | 0 to 0.22 s |
| On the streets of 6 seeds, the 180 torn posters of days 9 to 14 | 173 send a guardsman now, 175 did: 96 start where they did, 73 start 4 to 19 px further out, 4 come another way and start 49 to 138 px further out, 5 sent nobody before and send nobody now, and 2 sent one before and send nobody now (seed 5, tear 4, days 9 and 11) |

None starts nearer, and the furthest anybody starts from her is 345 px before and 365 px now. A tear that finds no start out
of her sight sends nobody and the pursuit marble is drawn all the same, the rule in `docs/EVENTS.md`; the two new ones
are such tears. (`tests/probes/poster_pursuer_starts.gd` with `SEEDS` at 6,
laid over the commit before the pull request and over its head; the probe skips a man who is already gone.)

A roadblock's box takes in both its guards and their shadows, 11 px more above it and 7 px more below it than the drawn
ones' box, so the roadblock that day 13's task puts up out of her sight is kept that much further from her view.

## What it costs

| | Before | After | After, without the walk with somebody in his grip |
|---|---|---|---|
| The events' page, pixels | 1472×1658 | 1472×1921 | 1612×1682 |
| in graphics memory | 9.3 MiB | 10.8 MiB | 10.3 MiB |
| as a file | 1591 KB | 1830 KB | 1761 KB |
| its load at startup, median of 14 starts | 32 ms | 36 ms | |
| The shadows' page, pixels | 1074×1049 | 1074×1512 | 1317×1145 |
| in graphics memory | 4.3 MiB | 6.2 MiB | 5.8 MiB |
| as a file | 276 KB | 398 KB | 370 KB |
| its load at startup, median of 14 starts | 7 ms | 10 ms | |

So the guard costs 3.4 MiB of graphics memory in all, and the one more gait 0.9 MiB of it: 40 pictures and 64 shadows.
Both pages are loaded at startup and held, and none is loaded while she plays.

## Judged by eye

- He reads as the same man: the helmet over his eyes, the green coat, the stripe on his breast. His legs work where the
  drawn one slid after her in one picture.
- The man of the van has his hand on the passer-by's collar or shoulder in all eight directions and on both frames.
- His arm is out only at the very end, from 38 px of her until he has her at 28, under a tenth of a second, where the
  drawn one's was out all the way.
- Leaving the roadblock he jogs, two long steps a second, and no longer glides standing.
- His raised hand stands clear of his helmet, beside the hut too.
- The passer-by he holds keeps the oval shadow under them beside his long one, since they are still drawn by hand.
