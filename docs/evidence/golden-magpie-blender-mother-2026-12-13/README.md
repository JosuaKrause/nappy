# golden-magpie: the mother and her stroller modelled in Blender, beside today's

Evidence for the first item of the queue entry golden-magpie, a trial: the mother and her stroller
modelled in Blender beside today's drawings. Nothing here is in the game, in `art/` or on an atlas page.
**The trial is not finished**: the folder holds the pair standing in the five views and one clip of them
turning and walking. The run is not shown on this model, and `run.json` is not fitted to it.

- `figure.png`: today's pair and the modelled one standing in the five views, large and at the size on
  screen, and her outline laid over today's.
- `turning.gif`: both pairs turning once round through the eight directions, then walking east,
  south-east, south, north-east and north at the game's 92 pixels a second, enlarged twice, the modelled one
  at 1.7 cycles (two steps each) a second. The ground is plain with the corners of the paving's slabs on it,
  which keeps the file small.
- `proportions.json`: the numbers behind the table below.
- `figure.py`: her shapes and the marks on them. `mother.py`: how she stands, the stroller, the camera and
  the lines. `stand.json`, `walk.json`, `run.json`: the poses. `compose.py`: the reduction to the game's
  size, the sheet and the clip.
- `superseded/`: earlier looks as they were shown, unchanged.

Source revision: today's pictures and the paving are the ones at
`f902ef52c2c7efd85da11acd293d0a7273896fd5`; the scripts are the ones beside this file, reachable through
`refs/pull/2208/head`. "Before" in the table is the model at
`944856a9be23bf33e0ea8ef482c7794a0ef9b8f6`. Blender 5.2.5 LTS, with no window. From the repository root,
with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/golden-magpie-blender-mother-2026-12-13
blender --background --factory-startup --python-exit-code 1 --python $HERE/mother.py -- \
    --gait stand --gait walk --out "$SCRATCH/renders"
uv run python $HERE/compose.py --look --renders "$SCRATCH/renders" --out "$SCRATCH/pictures"
```

`--before DIR` adds an earlier model's renders to `proportions.json`. Two runs write the same bytes.

## One scene, one camera

- **The stroller is one solid thing.** It has one handle, one frame and one tub, and a direction is the
  whole of it turned by a multiple of 45 degrees. `mother.py` measures the handle and both side tubes in the
  scene in all eight directions and stops when a length differs from the first: the handle is 18.0 long
  across its two bends and each tube 18.4, in every one.
- **She and the stroller stand in one scene before one camera**, and are written as two pictures, as the
  game draws them. Nothing of either is placed, stretched or hidden by view.
- **The camera looks down 25 degrees.** At 20 the hood hides the bar and her hands when she walks south. At
  30 her face is bowed under her hair, and from the side her far arm stands clear of the near one like a
  rung. At 25 the bar, both hands and her face are seen from the front, and the baby from the back
  diagonals. The modelled car and pedestrian of the two trials before are seen from 40.
- **Her hands lie on the bar by her arms alone**: 4 pixels either side of its middle, the same fist in
  every direction and frame. The elbows are bent 92 degrees standing and 93 to 102 walking. Where a hand
  closes round the bar it is in front of it, so the stroller's picture has a gap there in the views where
  the game draws the stroller over her.
- **Her height in the scene makes up for the camera**: a height is drawn at 0.91 of itself, and she is as
  much taller, so that she stands 46 pixels high on the picture like today's. It is the same in every view.

`mother.py` also stops when a hand is half a pixel off the bar, a standing foot leaves its spot on the
ground she covers, her shoulders are behind her hips, the cover stands above the tub's rim, or a picture
runs over its canvas. Over the walk the hands are 0.0 off and the feet slide 0.0 over that ground.

## Where the stroller stands before her

It goes round her on a circle of 28 pixels on the ground, which the camera sees as an ellipse. The table
has the offset of the drawn stroller from her feet, x to the right and y down, west mirrored. Today's are
what `Stroller.pram_draw_offset()` gives in the middle of each direction. Today's offset places the bottom
middle of the stroller's picture, and this one the ground under the middle between its wheels.

| | East | South-east | South | North-east | North |
|---|---|---|---|---|---|
| Today | 24, 0 | 17, 4.5 | 0, 6.3 | 17, -6.4 | 0, -11.9 |
| This model | 28, 0 | 20, 8 | 0, 12 | 20, -8 | 0, -12 |

What is left over from whole pixels is in the stroller's picture, so that the bar meets her hands. Only the
drawing needs these numbers: the stroller's body stands 14 pixels ahead of her, apart from the drawn offset,
and stays there. Its shadow and the baby's cue go with the drawn offset.

**From one direction to the next.** Today the way she faces turns at 12 radians a second, an eighth of a
turn in 0.07 seconds. The picture changes at once, 27.5 degrees past the middle of the direction shown, and
the stroller's offset follows the facing without a step, so between two directions the handle leaves her
hands for a few frames. It also does when she walks on a heading between two of the eight. The clip shows
the modelled stroller's offset changing with the picture, so that the bar stays in her hands. That is a
change to how the game places it, and not part of this trial.

In the side view the near wheels stand 4 pixels lower on the screen than the middle of the stroller's
ground, since they are nearer to the camera, and the far ones show under the tub. Today all stand on the
row of her feet.

## Where the model follows the drawing and where it does not

- **Her coat, sleeves, jeans, shoes and hair are each one surface** laid over her joints anew for every
  frame. The coat lies outside both thighs, so no leg comes through it.
- **Her head is turned to the baby**, 15 degrees down standing and 16 walking, shared between her lean, her
  neck and her head. The baby's face is 39 to 40 degrees down from her eyes, which are low under their lids.
- **Her hair is a little tousled**: it swells in waves, and a few loose locks stand off the bob. The fringe
  sits higher than on the model before, since the camera is steeper on her than it was.
- **Her hip joint is at 24 pixels of her 46**, under the coat, where a person's is. The longer leg takes the
  longer step without a wider angle.
- **The jeans' marks are painted on the cloth**: a worn thigh and knee, a side seam, creases behind the
  knee and over the ankle, and a turned-up cuff. They are flat and keep their place on the leg. There is no
  back pocket, since the coat covers it.
- **The stroller is built as a real one**, where the drawing has no frame: the tub rests on four posts in a
  frame of tubes, its rim is level, and air shows between the tub and the wheels.

## Her proportions, standing

Each as a share of her height, measured on the pictures: today's / the model before / this one.

| | Side | Front diagonal | Front | Back diagonal | Back |
|---|---|---|---|---|---|
| Head | 0.20 / 0.22 / 0.23 | 0.22 / 0.22 / 0.24 | 0.22 / 0.21 / 0.22 | 0.20 / 0.22 / 0.23 | 0.20 / 0.22 / 0.24 |
| Shoulders | 0.22 / 0.21 / 0.20 | 0.29 / 0.23 / 0.23 | 0.31 / 0.27 / 0.27 | 0.22 / 0.22 / 0.22 | 0.29 / 0.27 / 0.27 |
| Waist | 0.16 / 0.18 / 0.19 | 0.22 / 0.21 / 0.19 | 0.24 / 0.23 / 0.24 | 0.20 / 0.18 / 0.17 | 0.20 / 0.18 / 0.19 |
| Hem | 0.22 / 0.24 / 0.24 | 0.27 / 0.28 / 0.27 | 0.29 / 0.29 / 0.29 | 0.27 / 0.27 / 0.27 | 0.29 / 0.29 / 0.28 |
| Coat length | 0.44 / 0.44 / 0.46 | 0.42 / 0.42 / 0.43 | 0.42 / 0.43 / 0.44 | 0.44 / 0.43 / 0.45 | 0.44 / 0.43 / 0.44 |
| Both legs at the knee | 0.11 / 0.11 / 0.10 | 0.16 / 0.16 / 0.14 | 0.16 / 0.17 / 0.16 | 0.16 / 0.16 / 0.15 | 0.16 / 0.16 / 0.16 |
| Both legs at the ankle | 0.11 / 0.10 / 0.10 | 0.13 / 0.15 / 0.13 | 0.16 / 0.16 / 0.15 | 0.16 / 0.15 / 0.13 | 0.16 / 0.16 / 0.16 |
| Hands above the ground | 0.55 / 0.54 / 0.54 | 0.54 / 0.52 / 0.49 | 0.54 / 0.51 / 0.46 | 0.55 / 0.57 / 0.58 | hidden / hidden / hidden |
| Of the two outlines, shared with today's | 0.82 / 0.81 | 0.85 / 0.84 | 0.92 / 0.90 | 0.85 / 0.83 | 0.89 / 0.86 |

The shoulders are measured across both arms, the waist is the coat's narrowest place between the hands and
the hem, and the legs are measured across the two.

## The walk

A cycle is 50.2 of the model's pixels, a step a little over half her height. At 1.7 cycles a second a
standing foot slides 2 pixels a step walking east, 12 in the diagonals and 16 to 17 north and south. The
camera sees a step away from it at 0.42 of its length, while the game's ground is as long north as it is
east, so no step she can take closes the rest.
