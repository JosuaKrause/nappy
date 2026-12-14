# quiet-puffin: the guard modelled in Blender, with a walk and two runs

Evidence for the second of the three figures who chase her in the queue entry quiet-puffin: the guard of the
checkpoints and the roadblocks as one Blender model, standing, with his hand raised, lunging at her, walking a
passer-by away, walking, and running in two ways, beside today's drawings. Nothing here is in the game, in `art/` or on
an atlas page.

**Claim.** One model gives every picture the game draws of him, at the size the game draws him, and five views are
enough: nothing on him is on one side only, so the west is the east mirrored. He is built from the modelled policeman's
scripts, with the same camera, line, walk and runs.
**Limits.** The clips are put together from the pictures and not captured from a run of the game. In them he goes
straight ahead, so a turn from one view to the next is not shown. The choice between the two runs is open; the sprint is
shown here, the pick the policeman's review item names.

## Who he is at a glance

Today's man, and what is kept of him: a soldier in green. A round, dark green helmet with a darker visor that covers his
eyes, so that only the lower half of his face shows; a straight green coat to the thigh, its skirt and its sleeves a
darker green, with a dark closing down the front and one light stripe across the breast; dark trousers and black boots.
His hands are bare and **he carries nothing**, no weapon and no baton, in any of today's pictures. So nothing changes
hands between his run and his lunge, as the policeman's baton does. His colors are taken
from `art/checkpoints/guard_*.svg`, but for two that today's guard has nothing of: the shade under his visor (`9c6f52`)
and his nose (`c98f62`) are the modelled policeman's.

What differs from today's drawing, where a real body or a real helmet decides: the helmet comes down over his ears and
to his neck; the strip of forehead above today's visor is gone, since the visor hangs from the helmet's band; the
trousers are tucked into the boots; and his hands show below the sleeves when he stands, where today's end in cloth.

## What is in the folder

Every comparison shows both at the game's own size, enlarged in hard pixels. Only the last row of `standing.png` is
the model's render, finer than anything the game draws, and it says so.

- `chase.webp`: he runs after today's mother on a sidewalk, with the view on her as in the game. She walks and he gains
  on her; then she runs and he falls back.
- `run-straight.webp`, `run-diagonal.webp`: today's drawing above, the sprint below, in all eight directions at the 130
  pixels a second he runs at. The view follows him.
- `jog-or-sprint.webp`: the two runs alone, **A** the jog and **B** the sprint.
- `walk-straight.webp`, `walk-diagonal.webp`: walking off at 100 pixels a second after a chase he lost. Today that is the
  lunge's one picture, bobbing.
- `leaving.webp`: leaving his roadblock at 130 pixels a second once the chase is over. Today that is the standing picture,
  bobbing; **A** is the walk at that pace, **B** the jog.
- `holding-straight.webp`, `holding-diagonal.webp`, `holding.png`: walking a passer-by back to the unmarked van. The
  passer-by is today's drawing in both rows, at the place the game gives it.
- `standing.png`, `poses.png`: him at his post, and with his hand raised, lunging and holding somebody.
- `street.png`: him, the policeman, the robber and passers-by on one sidewalk: today's, and the models so far. One
  passer-by wears the crowd's coat that comes nearest to his green.
- `sheet-walk.png`, `sheet-jog.png`, `sheet-sprint.png`, `sheet-leading.png`: every picture of a gait, beside today's.
  `leading` is the walk with one hand on somebody.
- `frames.png`: all 175 pictures at the game's size, a row a view: the three still poses, then eight pictures each of the
  walk, the walk with somebody, the jog and the sprint.
- `guard.py`: his clothes, his helmet, his poses and the light; the rest it takes from `policeman.py`. `compose.py`: the
  sheets and the clips. `renders.json`: each picture's canvas, the pixel he stands on and what the checks measured.
  `numbers.json`: the other numbers quoted below.

The clips are animated WebP without loss. `compose.py` reads each one back and stops when any pixel differs from what was
drawn. The paving is the game's in two of its own colors, to keep the files small. To repeat without a jump a clip ends
after whole tiles and whole cycles, which makes each cycle in it up to 6 in 100 longer or shorter than its own
(`numbers.json`). Today's guard has the bob the game gives him, up to 2.5 pixels off his shadow (`EventLook.current_bob()`).

## Making it again

Source revision: today's drawings, the paving, the speeds and the policeman's folder are the ones at
`774f1d845634da0bcbd65edd4a91727b8f29555d`; the scripts are the ones beside this file, and every
revision of them is on `refs/pull/2232/head`. Blender 5.2.5 LTS, with no window.
From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/quiet-puffin-blender-guard-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/checkpoints/guard_*.svg art/events/policeman_*.svg \
    art/events/robber_*.svg art/events/held_passer_by_*.svg
blender --background --factory-startup --python-exit-code 1 --python $HERE/guard.py -- \
    --out "$SCRATCH/renders" --check-mirror
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Both scripts read `policeman.py`, `compose.py`, `frames.png` and the three tables of motion in
`docs/evidence/quiet-puffin-blender-policeman-2026-12-14/` and change nothing there. The motion is measured from the
Universal Animation Library [Standard] by Quaternius, CC0 1.0; that folder says how.
Two runs into empty folders write the same bytes. `renders.json` is the `report.json` that `guard.py` writes.

## His pictures, and who needs which

The policeman's README lists everybody who is drawn as the guard, with the first day of each. What each needs of this model:

| Who | Pictures |
|---|---|
| Guard at a hut, a post or a roadblock | standing; hand raised as his warning |
| Guard after her: sent for the van's package, sent by a torn poster, out of a patrol car or a van, off his roadblock, from under a checkpoint's boom | the run, and the lunge |
| The one out of a patrol car, while he holds her up | standing |
| Walking off after a chase he lost, or back to his car or van (100 pixels a second) | the walk |
| Walking a passer-by back to the unmarked van (100) | the walk with one hand on somebody |
| Leaving his roadblock after the chase, and the far one after him (130) | the walk, or the jog |
| The masked man on the stairs of the burning building | the run |

**The masked man needs nothing of his own.** He comes up his line from the moment he is in the world, always running
(`PursuerLook._masked_pursuer_pictures()` gives him the lunge and nothing else, since he never stands), and the flights take him
north, east and west. The guard's run is his run. Nobody has drawn a mask on him: the visor over his eyes is all there is, today
and here. The badge that warns of him at the edge of the screen is a picture of the guard, the lunge from the front, and stays one.

## The model

- **He stands 43 pixels high** from the lowest sole to the top of the helmet, as today's does, counted the same way in every
  direction; 41 going north, where the camera sees the heels and not the toes (`numbers.json`).
- **The hand that says what he is about to do stands clear of him** in all eight directions. The raised hand is up beside the
  helmet, its fingers within 2 pixels of the helmet's top, as high as today's in every direction to a pixel. The helmet's visor
  stands further out than today's, so from the side his shoulders turn with the arm to bring the palm past it, and the shoulder
  rises with the arm. The lunge reaches out to the side as well as ahead, because an arm that comes straight at the viewer is
  seen short. He does each with the hand that can be seen,
  his left in some directions and his right in others, which shows nowhere, since both his sides are the same.
- **The hand that holds somebody is on them.** It is put on the collar or the shoulder of the passer-by where the game draws
  them, 12 pixels off, and stays there while he walks. The modelled policeman's arm for it, tried on him, reaches past the passer-by into the air in the
  diagonals and going north, so the policeman's grip wants the same.
- **The west is the east mirrored, and the mirrored picture is the true one.** The light comes from neither side, the stripe and
  the closing are in the middle, and the walk and the runs are the same on both sides. `guard.py --check-mirror` renders the three
  western views as well: of all 105 pictures none differs from its eastern one mirrored in more than 1 pixel (`renders.json`).
- **His head holds still while he moves.** It is laid on whole pixels and nods in no picture of a gait, as the policeman's is, so
  his face, his visor and his helmet are the same pixels in all eight pictures of a gait and only move by whole ones. The script
  stops when one changes by more than 6 of 255; the most is 1. He has no eyes to see: the visor covers them, as today.
- **No leg comes through the coat**, in any of the eight directions of any picture. `guard.py` looks, at twelve times the game's
  size, for a place where a leg shows with the coat both above and below it, and counts that place together with the dark line
  that is drawn round it, which is most of what is seen of a small one. It stops at anything above none at all. A coat 0.3
  shallower behind does not pass: in the jog going north a thigh pokes through it, and the line round it makes a dark dot
  (0.58 of a pixel by this count, of which the leg itself is 0.03).

## In numbers

The walk and the two runs are the policeman's, so the slides are his.

| | Walk | Jog | Sprint |
|---|---|---|---|
| Ground one cycle of two steps covers, pixels | 54 | 121 | 87 |
| Steps a second | 3.7 at 100 pixels a second, 4.8 at 130 | 2.1 at 130 | 3.0 at 130 |
| Slide of a standing foot in one step, east and west | 8.0 | 0 | 0 |
| In the diagonals | 14.6 | 8.8 | 7.4 |
| North and south | 19.0 | 12.4 | 10.4 |
| Ground he covers while one picture is held | 6.8 | 15.2 | 10.8 |

What it would cost in the game, as the game's own packer (`AtlasLibrary.plan()`) lays the pages out, at four bytes a pixel:

| | Today | New, with the sprint | With the jog |
|---|---|---|---|
| His pictures | 27 drawings | 135: 3 still poses, 8 of the walk, 8 walking somebody away and 8 of the run, in 5 views | 135 |
| A page of his alone | 230 by 186, 167 KiB in memory | 444 by 516, 894 KiB | 416 by 523, 849 KiB |
| The events page he is on | 1286 by 800, 4018 KiB | 1047 by 1124, 4596 KiB | 896 by 1313, 4595 KiB |
| The same, were all eight views kept | | 216 pictures, 5107 KiB | 216 pictures, 5056 KiB |
| The same, with two pictures of him walking somebody away, as today, and five views | | 105 pictures, 4424 KiB | 105 pictures, 4434 KiB |

Mirroring the west saves 81 pictures and 511 KiB of the events page with the sprint, 461 KiB with the jog. The packer
tries shapes of page and keeps the best it finds, so a canvas one row higher or lower can move a page by 1 in 100.

A page may be 2048 on a side. The game would need his picture chosen by the ground he has covered.

## Where he is better than today's, and where he is worse

- Better: he runs. Today one picture glides after her with its arm out, and the guard has no second one as the policeman has.
- Better: he walks off, and walks somebody away, on moving legs, where today he slides off in the lunge or standing.
- Better: he is one man from every side. Today's lunge has one arm across his back going north-east, and an arm that hangs going south.
- Worse: today's outstretched arm says "after you" from further away than the run does. It comes with the lunge alone.
- Worse: less of his face shows as he runs: 2 rows of skin under the visor going south and east, where today has 3. Standing
  it is 4 from the front, 3 in the diagonals and 2 from the side, where today has 3, 4 and 3.
- Worse: from the side he is narrower, standing with one leg before the other, where today's has both side by side.
- Worse: the light stripe on his breast is a thin line as he leans into the run, and it flickers a little from picture to picture.
- Worse: at 130 pixels a second the walk is hurried, nearly five steps a second.
- Worse: going north and south a standing foot slides, 19 pixels a step in the walk and 10 in the sprint.
