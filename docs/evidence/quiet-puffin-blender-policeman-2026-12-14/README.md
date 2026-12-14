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
makes each cycle in it up to 6 in 100 longer or shorter than the model's own (`numbers.json`).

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

Read from the event catalogue, `Tuning` and the classes that draw them. Acts begin on days 1, 4, 8 and 12. Every
man who runs after her does so at 130 pixels a second (`Tuning.HEAT_HUNTS_SPEED`); she walks at 92 and runs at 168.

| Who chases her | When | Pictures today |
|---|---|---|
| Policeman a torn poster sends (`policeman_giving_chase`) | through day 8 | lunging, two pictures |
| Policeman out of a patrol car that stops for her | from day 4, at raised resistance | palm raised, lunging, standing while he holds her up |
| Man out of the unmarked van: comes for her, or takes a passer-by at 148 | from day 8 | policeman on day 8, guard from day 9; holding somebody on the way back |
| Two men out of the night raid's van | day 10, when the resistance is hunted | guard |
| Guard a torn poster sends (`guardsman_giving_chase`) | from day 9 | guard alert and lunging, one picture each |
| Guard who leaves his roadblock | from day 7, when the resistance is hunted; at the escape | guard alert, lunging |
| Guard behind a checkpoint hut's door (`door_guard`) | from day 9, where the checkpoints stand | guard lunging |
| Guard sent for the van's package (`van_guard_giving_chase`) | the day 7 task | guard lunging |
| Guard set on her at the roadblock of the day 13 task | day 13 | guard alert, lunging |
| Guard on the escape's stairs (`masked_pursuer`) | the escape | guard lunging |
| Robber in an alley (`alley_robbery`): walks at her at 40, then charges | from day 8 | robber waiting, alert and lunging, the last two with a stride |
| Robber sent after a finished task (`robber_giving_chase`) | task days but the van's, the roadblock's and the neighbor's | robber lunging, two pictures |

A policeman also runs after a fleeing robber past her from day 3 (`street_chase`), both at 150. He does not chase
her and is drawn with the lunging pictures.

| In uniform, walking | Speed | Pictures today |
|---|---|---|
| Officers who close the park on day 12 (`CordonOfficer`) | 80 | policeman standing, with a bob |
| Policeman going back to his car or van, with somebody or without | 100 | policeman lunging or holding somebody, two pictures each |
| Guard going back to his van | 100 | guard lunging, one picture, or holding somebody, two |
| Guard leaving his roadblock after the chase, and the far one after him | 130 | guard standing |

So three figures are behind every row: the policeman, the guard and the robber. The modelled walk is for the
second table: today the policeman lunges on his way back to the car.

## The model

- **Uniform, height and style are today's:** the same colors, the same line color, about 43 pixels from sole to
  cap, shoulders as wide. The badge is on his left breast, the buckle in the middle, the baton at his left hip,
  and in his hand when he runs, lunges or holds somebody, as today.
- **The face reads at the game's size:** the cap's peak shades his brow as it does today, and his eyes are two dark
  slits at the edge of that shade; from the side there is his nose. From behind there is hair under the cap and no
  ears.
- **He raises, reaches and holds with the hand that can be seen.** That is his left in some directions
  and his right in others, as today's drawings change hands, so that the hand stands clear of his cap and his body in
  all eight. The baton goes to the other hand with it. `OTHER_HAND` in `policeman.py` says which.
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
| Slide of a standing foot in one step, east and west | 6.0 | 0 | 0 |
| In the diagonals | 13.5 | 8.8 | 7.4 |
| North and south | 18.1 | 12.4 | 10.4 |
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
| A page of his alone | 254 by 186, 185 KiB in memory | 536 by 540, 1131 KiB with the jog; 408 by 732, 1167 KiB with the sprint |
| Without the walk | | 96 pictures; 725 KiB with the jog, 880 KiB with the sprint |
| The events page he is on | 1286 by 800, 4019 KiB | 1241 by 990, 4799 KiB with the jog; 1241 by 986, 4780 KiB with the sprint |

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
