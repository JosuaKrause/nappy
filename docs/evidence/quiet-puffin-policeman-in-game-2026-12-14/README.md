# quiet-puffin: the modelled policeman in the game

Evidence for the queue entries quiet-puffin ("The people who chase her run") and teal-osprey ("Soldiers and
police walk the library's walk"), the policeman's part of both.

**Claim.** Wherever the game drew a policeman on foot it draws the man modelled in Blender: standing, with
his palm raised, running, reaching for her, walking, and holding a passer-by, with his own long shadow. In four
scenes at the same seed the run logs before and after hold the same lines at the same times, so he is sent,
notices, runs, gives up, catches and walks off when he did; in the fifth he and the thief start 11 px further
out. Nothing of him, his shadow included, is in view on the frame he is made. With two of him on the street no change in
the time of a frame could be measured.

**Limits.** The times are one desktop computer that was running other work; no phone and no browser was
measured. Two officers are the most the game shows at once, so more than two were not timed. The frames are
drawn under a virtual display by the computer's own graphics card.

**What it was made from.** Before: commit `272b8ea58767db70a09a6f8cb0fcf28eaf87cfce` of `main`. After: commit
`31fb36075d0805a0b2dee70de4056a7486fb04b7` for `chase.webp`, `caught.webp`, `van.webp`, `park.webp`, `poses.png`
and the costs, and `8b70edbbd64fe4ef5087d079a26df18ee4b07bae` for `thief.webp`, `lost.png` and "Where he starts"; the
run logs of the first four scenes are the same on both. Each stays reachable as part of `refs/pull/2263/head`.

## What is in the folder

- `chase.webp`, `caught.webp`, `van.webp`, `park.webp`, `thief.webp`: before on the left, after on the right,
  the same moment of the same run, at the size on screen and at the game's speed.
- `lost.png`: the lost day after `caught`, its policeman in color: on the left at
  `63a2cc40f5897f7f7c76715332df72dc4ba06e7f`, with his old oval between his feet, on the right without it. Four
  times the size on screen.
- `poses.png`: every picture of him, twice the size. A row a way (east, south-east, south, south-west, west,
  north-west, north, north-east); standing, palm raised and lunge, then eight of the walk, of the run, and of
  the walk with a hand on somebody.
- `chase.json`, `caught.json`, `van.json`, `park.json`, `thief.json`: the scenes, for `--recipe`.
- `chase-new-streets.json`: the chase at a wall of the streets as they are now, on day 8, which the review item
  quiet-puffin runs; `chase.json` is refused on them.
- `render.py` renders the pictures and the shadows, and `pictures.json` is what it wrote about them.

## Who is drawn with him

| Who | Days | Speed, px/s | Pose |
|---|---|---|---|
| The policeman a torn poster sends | 4 to 8 | 130 | runs at her; reaches for her in the last 38 px; walks off at 100 once she has shaken him off |
| The policeman behind the thief | 3 | 150 | runs, 64 px behind him |
| The man the unmarked van lets out | 8 | 148, then 100 | palm raised for a second, runs at a passer-by, walks back holding them, or with nobody |
| The officers who close the park | 12 | 80 | walk, and stand where they stop |
| His badge at the edge of the screen | 4 to 8 | | the lunge, going east |

The code also has him stand with her through a patrol car's stop. Patrol cars stop from day 9 on, and the men
who get out then are guards, so it is not met in play.

## The pictures

216 pictures of him on one 44×50 canvas with the ground at (22, 43), and 216 shadows on one 49×32 canvas with
the ground at (35, 6). At most 0.07 px of a leg comes through his jacket. Two runs of the script into empty
folders give the same files byte for byte (Blender 5.2.5):

```sh
blender --background --factory-startup --python-exit-code 1 --python render.py -- --out DIR
```

`DIR/policeman/` goes to `art/illustrated/policeman/` and `DIR/long-shadows/` to
`art/illustrated/long-shadows/`. The model is `policeman.py` of `quiet-puffin-blender-policeman-2026-12-14`; the
hand that holds somebody is laid on them by `taking_hold()` of `guard.py` in
`quiet-puffin-blender-guard-2026-12-14`.

## The runs

```sh
tools/record.sh --out chase.mp4 -- --recipe docs/evidence/quiet-puffin-policeman-in-game-2026-12-14/chase.json
```

and the same for `caught`, `van` and `thief`; `park` with `--invincible` after it, since a robber comes for her
at the swing on that day. Each was recorded on both commits. The run logs of the two differ in their first line
(the time of day) and in how long the ground took to compose, and in nothing else but for `thief`, where the two
men start 463 px from her instead of 452 and everything of theirs comes a tenth of a second later:

| Scene | Seed, day | What happens |
|---|---|---|
| `chase` | 2, 5 | her second torn poster sends him; he comes into view, runs at her, gives up, walks off |
| `caught` | 2, 5 | the same, and she only walks: he has her |
| `van` | 1, 8 | the van's man takes a passer-by 57 px from her and walks them back |
| `park` | 11, 12 | she touches the swing and two officers close the park |
| `thief` | 1, 3 | the thief and the policeman behind him run past her |

The clips are cut from the two films by `ffmpeg`, as here for the chase:

```sh
ffmpeg -ss 1.5 -t 4.2 -i before/chase.mp4 -ss 1.5 -t 4.2 -i after/chase.mp4 -filter_complex \
  "[0:v]crop=460:420:600:270[a];[1:v]crop=460:420:600:270[b];[a]pad=iw+6:ih:0:0:white[c];[c][b]hstack,fps=12" \
  -c:v libwebp_anim -quality 38 -compression_level 6 -loop 0 chase.webp
```

## Where he starts

His long shadow reaches 35 px west and 26 px south of his feet. On open ground, with the camera at rest on her,
for 48 directions he can come from, placed by his picture alone (`63a2cc40f5897f7f7c76715332df72dc4ba06e7f`) and by
his shadow too:

| | By his picture | By his shadow too |
|---|---|---|
| The policeman's shadow in view on his first frame | 23 of 48 | 0 |
| How much further out he starts | | 0 to 17 px, the same from 13 of the 48 |
| How much later he is in view | | 0 to 0.13 s |
| From in view until he has her, standing still, from the east | 2.40 s | 2.38 s, and from every direction within a tick (0.017 s) |

The thief and the policeman behind him start 0 to 17 px further out as well, and are in view 0 to 0.12 s later.

On the real streets of 6 seeds, 150 torn posters send a policeman, on days 4 to 8. None of the 150 is lost; 54 start
elsewhere, each from the same direction and 5 to 12 px further out. The other 180 torn posters, on later days, send a
guard, who starts where he did (`tests/probes/poster_pursuer_starts.gd` with `SEEDS` at 6).

## What it costs

| | Before | After |
|---|---|---|
| The events' page, pixels | 1290×792 | 1190×1254 |
| in graphics memory | 3.9 MiB | 5.7 MiB |
| as a file | 687 KB | 1006 KB |
| its load at startup, median of 10 starts | 20 ms | 27 ms |
| The shadows' page, pixels | 442×496 | 722×841 |
| in graphics memory | 0.8 MiB | 2.3 MiB |
| as a file | 61 KB | 159 KB |
| its load at startup, median of 10 starts | 3 ms | 7 ms |

The bake keeps the whole canvas of every picture, its empty part too. A page of his own would hold the same
pictures and be loaded at the same moment, since every page is held from startup and none is loaded while she
plays; it would add a texture to change to in the middle of the events' drawing. So he has none.

Frame time, `--frame-record` in a window of 1280×720, the two versions in turn. The figure is the median, in
ms, of a frame's time without its idle part. For the park it is taken over the frames from 14 s to 21 s of the
scene, with both officers on the street; for the chase over the whole scene after its first 120 frames:

| Scene | Before | Median | After | Median |
|---|---|---|---|---|
| `park`, nine runs | 13.8, 11.3, 12.3, 7.4, 10.1, 10.3, 16.4, 20.6, 12.8 | 12.3 | 17.5, 12.6, 12.8, 8.6, 8.4, 8.4, 11.4, 15.4, 16.9 | 12.6 |
| `chase`, three runs | 24.7, 17.8, 16.7 | 17.8 | 18.9, 14.2, 17.2 | 17.2 |

The computer was busy and its load moved a run by far more than the versions differ: of the nine pairs in the
park the new version is slower in five and faster in four. A difference of a millisecond or less would not show
here.

## Judged by eye

- The chase reads at the game's size: he leans, his arms and legs work, and his shadow says he runs. His arm
  comes out at the end, where today's was out all the way.
- The badge's picture is a seventh smaller than it was, since his canvas is taller; cap, arm and stride
  are still read.
- The officers' feet step where today's glided.
- The passer-by he holds, the thief in front of him, the mother and the stroller keep the old oval beside
  his long shadow.
