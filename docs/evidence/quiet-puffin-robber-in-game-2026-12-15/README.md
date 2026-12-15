# quiet-puffin: the modelled robber in the game

Evidence for the queue entry quiet-puffin ("The people who chase her run"), the robber's part.

**Claim.** Wherever the game drew the robber it draws the man modelled in Blender: waiting, walking at her slowly,
sprinting, reaching for her, walking off, and running away with the bag, with his own long shadow. In two scenes with
the alley's robber at the same seed the run logs before and after hold the same lines at the same times, so he notices,
warns, charges, catches and gives up when he did; in the third the thief starts 7 px further out. Where a task sends him
at her his long shadow counts when he is placed, so he starts up to 28 px further out, and nothing of him is in view on
the frame he is first drawn.

**Limits.** The times are one desktop computer that was running other work; no phone and no browser was measured, and
the time of a frame was not compared. Where the robber and the thief start was measured on open ground and not on real streets. The frames
are drawn under a virtual display by the computer's own graphics card.

**What it was made from.** Before: commit `25914d4d1f15f8f1fe952a0cf72eb382b296a7a7` of `main`. After: commit
`2765f887e4dede6fcb4ad96a288fd9983f7dbc83`. `arm.png` alone is from
`f6971cecd0970e1936b3da9ce74bd841db309835`, with `main` merged in. Both stay reachable as part of
`refs/pull/2380/head`.

## What is in the folder

- `caught.webp`, `chase.webp`, `thief.webp`: before on the left, after on the right, the same moment of the same run,
  at the size on screen and at the game's speed.
- `poses.png`: every picture of him over his shadow, twice the size. A row a way (east, south-east, south, south-west,
  west, north-west, north, north-east); hands in his coat, both hands held out low and the lunge, then eight each of the
  slow walk at her, the fast walk, the sprint and the run with the bag.
- `arm.png`: the moment his arm is out, with nothing in front of it, the drawn robber on the left and the new one on the
  right: at the size on screen, and twice that. In `caught.webp` the stroller hides the arm.
- `badges.png`: the pictures his badges at the edge of the screen are made of, four times the size, today's beside the
  new one: the alley robber, the one a task sends, the thief.
- `caught.json`, `chase.json`, `thief.json`, `arm.json`: the scenes, for `--recipe`.
- `render.py` renders the pictures and the shadows, and `pictures.json` is what it wrote about them.

## The pictures

199 pictures of him on one 46×50 canvas with the ground at (23, 43), and 280 shadows on one 49×32 canvas with the
ground at (35, 6). No leg comes through his coat. Two runs of the script into empty folders give the same files byte
for byte (Blender 5.2.5):

```sh
blender --background --factory-startup --python-exit-code 1 --python render.py -- --out DIR
```

`DIR/robber/` goes to `art/illustrated/robber/` and `DIR/long-shadows/` to `art/illustrated/long-shadows/`. The model is
`changed_robber.py` of `quiet-puffin-robber-changes-2026-12-14`, over `robber.py` of
`quiet-puffin-blender-robber-2026-12-14`.

**West is the east mirrored, but for the run with the bag**, which is under his left arm. The script renders the western
ways too and lays each over the mirrored eastern one, on the paving's color; the farthest any color is from its
counterpart, of 255: stand 9.8, alert 9.9, lunge 5.4, slow walk 11.4, fast walk 10.3, sprint 12.2. It stops over 24.

## The runs

```sh
tools/record.sh --out caught.mp4 -- --recipe docs/evidence/quiet-puffin-robber-in-game-2026-12-15/caught.json
```

and the same for the other two, each on both commits. The run logs of `caught` and `chase` differ in the time of day,
the atlas pages' sizes and load times, how long the ground took to compose and the frame rate, and in nothing else. In
`thief` the two men also start 470 px from her instead of 463, so they pass her 0.05 s later.

| Scene | Seed, day | What happens |
|---|---|---|
| `caught` | 1, 8 | she stands at the alley's mouth; he walks at her slowly, sprints, and has her. He comes from the east, so every picture of him is a mirrored one |
| `chase` | 1, 8 | the same robber from her other side; she runs, he gives up, and walks off |
| `thief` | 1, 3 | the thief with the bag and the policeman behind him run past her |

`arm.png` is the last picture of `arm.json` on the same two sides: seed 1, day 8, the robber of `caught` with her looking
away from him, so that the stroller is on her far side. The drawn robber and the new one are about 31 px from her on it, and
the two run logs hold the same lines.

The clips are cut from the two films by `ffmpeg`, as here for the chase; `caught` is `-ss 1.9 -t 2.87`, 460:260:560:170 at
quality 40, and `thief` is `-ss 2.1 -t 1.9`, 620:260:500:230 at quality 36:

```sh
ffmpeg -ss 1.2 -t 6.0 -i before/chase.mp4 -ss 1.2 -t 6.0 -i after/chase.mp4 -filter_complex \
  "[0:v]crop=420:440:370:10[a];[1:v]crop=420:440:370:10[b];[a]pad=iw+6:ih:0:0:white[c];[c][b]hstack,fps=12" \
  -c:v libwebp_anim -quality 22 -compression_level 6 -loop 0 chase.webp
```

## Where he starts

He takes his first step on the tick he is made, before he is drawn: 4.3 px at 130 px/s and 30 ticks a second. So his
long shadow is kept out of her view with the same 6.5 px to spare that his picture has for its rim and its bob
(`EventFootprints.footprint_of()`). That is the policeman's rule too, and it had no room for the step, so he and the
thief's pair start further out than they did.

On open ground, with the camera at rest on her, for 48 directions each can come from:

| | Before | After |
|---|---|---|
| A task's robber: his long shadow would be in view on his first frame | 23 of 48 | 0 |
| How much further out he starts | | 0 to 28 px, half of them 17 or less; the same from 15 of the 48 |
| The same in time, at his 130 px/s | | 0 to 0.21 s |
| The thief and the policeman behind him | | from 2 px nearer to 11 px further, half of them 6.5 or less |
| The policeman a torn poster sends | | 0 to 11 px further, the same from 24 of the 48 |

On the real streets of 6 seeds, 150 torn posters send a policeman before and after, and none sends nobody: 104 start
where they did, 44 start 6.5 or 7.5 px further out, and 2 come another way, one 39 px and one 142 px further out from her
(they start 123 and 406 px from where they did). None starts nearer
(`tests/probes/poster_pursuer_starts.gd` with `SEEDS` at 6, laid over the commit before the pull request and over its
head; the probe skips a man who is already gone).

The robber who waits in an alley stands where he stood; the one the resistance moves to a chalk mark is put there only
where his long shadow is out of her view too.

## What it costs

| | Before | West mirrored, as built | All eight ways rendered |
|---|---|---|---|
| The events' page, pixels | 1587×1267 | 1472×1658 | 1416×1864 |
| in graphics memory | 7.7 MiB | 9.3 MiB | 10.1 MiB |
| as a file | 1349 KB | 1591 KB | 1712 KB |
| its load at startup, median of 14 starts | 24 ms | 27 ms | |
| The shadows' page, pixels | 767×809 | 1074×1049 | 1074×1049 |
| in graphics memory | 2.4 MiB | 4.3 MiB | 4.3 MiB |
| as a file | 162 KB | 276 KB | 276 KB |
| its load at startup, median of 14 starts | 4 ms | 5 ms | |

Mirroring saves 81 pictures and 0.8 MiB. A shadow cannot be mirrored, so it costs the same either way. Both pages are
loaded at startup and held, and none is loaded while she plays.

## Judged by eye

- He reads as the same man: the hood, the coat, the bare hands. His legs work where the drawn one stood on two
  pictures.
- Through his warning he walks with both hands before him and not at his sides, and he leans forward as he sprints.
  His arm comes out at the end, from 38 px of her until he has her at 26, about a tenth of a second, where the drawn
  one's was out all the way.
- Walking off he no longer holds an arm out, as the drawn one did.
- The thief's bag shows less than it did: it is clamped under his arm, red against the dark coat, where the drawn one
  was flat on his side.
- In the alley his long shadow lies on ground that is already in a building's shadow, and shows little there.
