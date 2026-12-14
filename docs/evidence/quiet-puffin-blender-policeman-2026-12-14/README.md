# quiet-puffin: the policeman on foot modelled in Blender, with a walk and two runs

Evidence for the figures who chase her in the queue entry quiet-puffin: the policeman on foot as one Blender
model, standing, walking, running in two ways and in his three other poses, beside today's drawings. Nothing
here is in the game, in `art/` or on an atlas page.

**Claim.** One model gives every picture the game draws of him, in all eight directions and at the size the
game draws him: the cap, the badge, the belt, the blue uniform and a face that can be read there. His walk and
his two runs are a free library's motion, with his feet on the ground and his knees under the jacket.
**Limits.** The clips are put together from the pictures and not captured from a run of the game. In them he
runs straight ahead, so a turn from one view to the next is not shown. The choice between the two runs is open.

## What is in the folder

Every comparison shows both at the game's own size, enlarged in hard pixels. Only the last row of
`standing.png` is the model's render, finer than anything the game draws, and it says so.

- `jog-or-sprint.webp`: the two runs alone, **A** the jog and **B** the sprint.
- `run-straight.webp`, `run-diagonal.webp`: today's drawings above, the jog and the sprint below, in all eight
  directions at the 130 pixels a second he runs at. The view follows him.
- `chase.webp`: he runs after today's mother on a sidewalk, with the view on her as in the game. She walks and he
  gains on her; then she runs and he falls back.
- `walk-straight.webp`, `walk-diagonal.webp`: the walk at 80 pixels a second, the pace of the officers who close
  the park on day 12. Today they are the standing picture, bobbing.
- `standing.png`, `poses.png`: him standing, and with his palm raised, lunging at her and holding somebody.
- `sheet-walk.png`, `sheet-jog.png`, `sheet-sprint.png`: every picture of a gait, beside today's.
- `frames.png`: all 224 pictures at the game's size, a row a direction: the four still poses, then eight pictures
  each of the walk, the jog and the sprint.
- `policeman.py`: the model, his poses, the camera and the lines. `walk.json`, `jog.json`, `sprint.json`: the
  measured motion. `compose.py`: the sheets and the clips. `renders.json`: each picture's canvas and the pixel
  he stands on. `numbers.json`: the slides and the other numbers quoted below.

The clips are animated WebP without loss and without a palette. `compose.py` reads each one back and stops when
any pixel differs from what was drawn, so no color of his changes. The paving is the game's in two of its own
colors, to keep the files small. To repeat without a jump a clip ends after whole tiles and whole cycles, which
makes each cycle in it up to 6 in 100 longer or shorter than its own (`numbers.json`). Today's policeman has the bob
the game gives him while he runs or walks, up to 2.5 pixels off his shadow (`EventLook.current_bob()`).

## Making it again

Source revision: today's drawings, the paving and the speeds are the ones at
`6a76be505b7d8d196dfe19a7f46113b9c0de38b7`; the scripts are the ones beside this file, reachable through
`refs/pull/2227/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh
folder:

```sh
HERE=docs/evidence/quiet-puffin-blender-policeman-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/policeman_*.svg
blender --background --factory-startup --python-exit-code 1 --python $HERE/policeman.py -- --out "$SCRATCH/renders"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes. `renders.json` is the `report.json` that `policeman.py` writes.

## Everybody who chases her on foot, and everybody in uniform who walks

Read from the event catalogue, `Tuning`, `ResistanceDirector`, `EventDirector` and the classes that draw them. Acts
begin on days 1, 4, 8 and 12. A man who runs after her does so at 130 pixels a second (`Tuning.HEAT_HUNTS_SPEED`);
she walks at 92 and runs at 168. "Two pictures" are a stride, drawn in turns; without it a pose is one picture.

Some come only to a player who does the resistance's tasks, one a day from day 6. What a day sends is fixed at its
dawn by the tasks done before it: three done (`EventDef.HEAT_INVESTIGATES_LEVEL`) can be so at the dawn of day 9 at the
earliest, four (`HEAT_HUNTS_LEVEL`) at the dawn of day 10. Whoever is sent on foot or gets out of a vehicle is the
policeman through day 8 and the guard from day 9 (`EventCatalogue.on_foot_on()`).

| Who chases her, drawn as the **policeman** | First possible day | Pictures today |
|---|---|---|
| Sent by a torn poster (`policeman_giving_chase`) | day 4, the first with posters, through day 8 | lunging, two pictures |

| Drawn as the **guard** | First possible day | Pictures today |
|---|---|---|
| Sent for the van's package (`van_guard_giving_chase`) | day 7, that day's task alone | lunging |
| Sent by a torn poster (`guardsman_giving_chase`) | day 9 | lunging |
| Out of a patrol car that stops for her; his catch holds her up for a second | day 9, with three tasks done. The cars drive from day 4 and let nobody out before | alert, his hand raised; lunging; standing while he holds her up |
| From a checkpoint, when she goes under its boom (`door_guard`) | day 9 | lunging; the guard at the hut raises his hand before, alert |
| Out of the unmarked van for her, one van in two | day 10, with four tasks done; every van in the escape | alert, lunging |
| Two out of the night raid's van | day 10 alone, with four tasks done | alert, lunging |
| Leaves his roadblock | day 10, with four tasks done, the roadblocks being there from day 7; every one in the escape | standing at his post, alert, lunging |
| On the stairs of the burning building (`masked_pursuer`) | the escape | lunging |

| Drawn as the **robber** | First possible day | Pictures today |
|---|---|---|
| In the alley of a chalk mark (`mark_guard()`, the row `alley_robbery`) | day 6, at every mark | waiting, one picture; alert, two, as he walks at her at 40; lunging, two |
| In any other alley (`alley_robbery`) | day 8 | the same |
| Sent after a finished task (`robber_giving_chase`) | day 6; also days 8, 11, 12 and 14, and day 9 where her crossing is inspected | lunging, two pictures |
| Keeps the roadblock of the day's task (`task_guard`; `task_guard_sent` when he is out of her view) | day 13 alone | waiting, alert and lunging, as in the alley; sent, lunging |

Two men run past her and do not chase her, both at 150, **on day 3 alone** (`street_chase`): the robber fleeing and the
policeman 64 pixels behind him, lunging with his stride. The fleeing robber has ten pictures of his own
(`robber_fleeing_*`, five views of two): a red handbag under one arm, and his hood turned to look back.

A man out of the unmarked van does not always come for her. Below four tasks every van's man, and from there on one
in two, takes a passer-by: he raises his hand, runs at them at 148 and walks them back. That is the **policeman on day 8
and the guard from day 9**, alert, lunging and holding somebody, the last with two pictures.

| In uniform, walking | Speed | First possible day | Pictures today |
|---|---|---|---|
| Policeman walking off after a chase he lost, or after his time is up | 100 | day 4 | lunging, two pictures |
| Policeman going back to the unmarked van, with somebody or without | 100 | day 8 alone | holding somebody, or lunging, two pictures each |
| Officers who close the park (`CordonOfficer`) | 80 | day 12 alone | policeman standing, with a bob |
| Guard walking off after a chase he lost: the one sent for the package, and the poster's | 100 | day 7, and from day 9 | lunging, one picture |
| Guard going back to his car or van, with somebody or without | 100 | day 9 | holding somebody, two pictures, or lunging, one |
| Guard leaving his roadblock after the chase, and the far one after him | 130 | day 10, and the escape | standing, with a bob |

The robber walks off at 100 too, lunging. Every other guard stands: at the roadblocks from day 7, at the
checkpoints from day 9. The gunmen of a firefight do not walk and have pictures of their own.

So three figures are behind every row, and the pictures they need besides a walk and a run are: the policeman
standing, alert, lunging and holding somebody; the guard the same four; the robber waiting, alert and creeping
at her, lunging, and fleeing with the bag.

## The model

- **Uniform, height and style are today's:** the same colors, the same line color, shoulders as wide. He stands 42 to 43
  pixels from the lowest sole to the top of the cap, as today's does, counted the same way in all eight directions
  (`numbers.json`). The badge is on his left breast, the buckle in the middle, the baton at his left hip,
  and in his hand when he runs, lunges or holds somebody, as today.
- **The face reads at the game's size:** the cap's peak shades his brow as it does today, and his eyes are two dark
  slits at the edge of that shade; from the side there is his nose. From behind there is hair under the cap and no
  ears.
- **His eyes hold still while he moves.** In each picture his head is laid on whole pixels by the eye nearer the
  viewer, and it nods in none, so through a gait his face and his cap are the same pixels and only move by
  whole ones. `policeman.py` compares them over the eight pictures of the walk, the jog and the sprint in every view
  and stops when one changes by more than 6 of 255; the most is 4, the renderer's own scatter. Without this step
  the walk going south changes by 110.
- **He raises, reaches and holds with the hand that can be seen.** That is his left in some directions
  and his right in others, so that the hand stands clear of his cap and his body in all eight. The baton goes to the
  other hand with it. `OTHER_HAND` in `policeman.py` says which. Today's raised palm changes hands by direction too.
  Today's lunge does not: it reaches with his right and keeps the baton in his left, and only the mirrored west
  swaps them. That the new lunge and the new grip change hands is this model's own choice.
- **Eight views are rendered, none mirrored.** The badge and the baton are on one side of him. A mirrored picture
  gets 4 to 9 in 100 of his pixels wrong (`numbers.json`). Mirrored, he would need five views, and the badge and
  the baton would change sides as he turns, as they do today.
- **The camera looks down 25 degrees**, as it does on the modelled mother he runs after. The modelled pedestrian is
  seen from 40. From 40 his visor would cover his eyes; his steps to the north and south would slide less.
- **The tunic's hem is at the thigh, as today, and lies over a raised thigh.** `policeman.py` measures in every
  picture how much of a leg comes through it, and stops above one pixel. A thigh that the library lifts past 30 degrees in a run, or 15 in the
  walk, keeps 0.4 of what is above that, so the thigh rises to 49 degrees in the jog where the clip has 78, and to
  45 in the sprint where it has 68.

## The walk, the jog and the sprint in numbers

Measured on the clips `Walk_Loop`, `Jog_Fwd_Loop` and `Sprint_Loop` of the Universal Animation Library [Standard] by
Quaternius, CC0 1.0, at 96 steps a cycle, each number the mean of his two sides. No file of the library is here.

| | Walk | Jog | Sprint |
|---|---|---|---|
| Speed he is shown at, pixels a second | 80 | 130 | 130 |
| Ground one cycle of two steps covers | 54 | 121 | 87 |
| Steps a second | 2.96 | 2.14 | 3.00 |
| Share of the cycle a foot is on the ground | 0.50 | 0.18 | 0.21 |
| He leans forward, degrees | 7 | 19 | 33 |
| Slide of a standing foot in one step, east and west | 8.0 | 0 | 0 |
| In the diagonals | 14.6 | 8.8 | 7.4 |
| North and south | 19.0 | 12.4 | 10.4 |
| Ground he covers while one picture is held | 6.8 | 15.2 | 10.8 |

The two runs keep the library's own rate at his speed. Going east or west the foot keeps its spot. Going north or
south the camera sees 0.42 of every step, and the rest is the slide. The walk covers the 54 pixels a cycle that
the pedestrians' walk settled on, which is more than his legs reach. The last row is a second thing the eye
sees: between two pictures the whole figure glides that far, and with eight pictures a cycle the jog glides
the furthest. Today's two pictures change every 17.5 pixels and no foot in them keeps its spot.

## What it would cost in the game

| | Today | New, one of the two runs |
|---|---|---|
| His pictures | 32 drawings | 160: 4 still poses, 8 of the walk and 8 of the run, in 8 views |
| A page of his alone | 254 by 186, 185 KiB in memory | 498 by 569, 1107 KiB with the jog; 458 by 656, 1174 KiB with the sprint |
| Without the walk | | 96 pictures; 716 KiB with the jog, 666 KiB with the sprint |
| The events page he is on | 1286 by 800, 4019 KiB | 1214 by 1012, 4799 KiB with the jog; 1126 by 1088, 4786 KiB with the sprint |

The pages are what the game's own packer (`AtlasLibrary.plan()`) makes of these sizes, at four bytes a pixel. A page
may be 2048 on a side. The game would need eight views of him in place of five and a mirror, and his picture
chosen by the ground he has covered.

## Where he is better than today's, and where he is worse

- Better: he runs. Today he holds one lunge with his arm out and swaps the legs under it. He is the same man from
  every side, he has a face from the front, and the raised arm joins his shoulder in every view.
- Worse: today's outstretched arm says "after you" from further away than either run does, and the runs keep that
  for the lunge at the end.
- Worse: in a run the baton stays in his left hand, so going south-east, west and north-west it changes hands
  when he lunges.
- Worse: lunging south, his reaching arm is short, since it comes at the viewer. Today's hangs down there.
- Worse: in the two pictures of a run in which his legs pass, he is narrow and low, and for that moment his
  outline is small.
