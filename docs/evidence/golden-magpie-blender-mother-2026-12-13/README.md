# golden-magpie: the mother and her stroller modelled in Blender, beside today's

Evidence for the first item of the queue entry golden-magpie, a trial: the mother and her stroller
modelled in Blender beside today's drawings. Nothing here is in the game, in `art/` or on an atlas page.
**The trial is not finished**: the folder holds her standing in the five views and one clip of the walk.
The run is not shown on this model, and `run.json` is not fitted to it.

- `figure.png`: today's pair and the modelled one standing in the five views, large and at the size on
  screen, and her outline laid over today's.
- `figure-walking.gif`: both pairs walking east and south-east at the game's 92 pixels a second, enlarged
  twice, the modelled one at 1.7 cycles (two steps each) a second.
- `proportions.json`: the numbers behind the table below.
- `figure.py`: her shapes and the marks on them. `mother.py`: how she stands, the stroller, the camera and
  the lines. `stand.json`, `walk.json`, `run.json`: the poses. `compose.py`: the reduction to the game's
  size, the sheet and the clip.
- `superseded/`: earlier looks as they were shown, unchanged.

Source revision: today's pictures and the paving are the ones at
`f902ef52c2c7efd85da11acd293d0a7273896fd5`; the scripts are the ones beside this file, reachable through
`refs/pull/2208/head`. "Before" in the table is the model at
`096f5c7396946cb52edfe8221dd185d0e5d274ce`. Blender 5.2.5 LTS, with no window. From the repository root,
with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/golden-magpie-blender-mother-2026-12-13
blender --background --factory-startup --python-exit-code 1 --python $HERE/mother.py -- \
    --gait stand --gait walk --out "$SCRATCH/renders"
uv run python $HERE/compose.py --look --renders "$SCRATCH/renders" --out "$SCRATCH/pictures"
```

`--before DIR` adds an earlier model's renders to `proportions.json`. Two runs write the same bytes.
`mother.py` stops when a hand is half a pixel off the bar, a standing foot leaves its spot on the ground
she covers, her shoulders are behind her hips, the cover stands above the tub's rim, or a picture runs
over its canvas.

## Where the model follows the drawing and where it does not

- **She is seen from lower than the stroller.** The camera looks down 40 degrees on the stroller, which on
  a person shortens the legs and bows the head. Today's picture of her is drawn nearly level, so from the
  hem up a thing further back rises 0.2 pixels a pixel (0.64 under the camera), and her steps 0.45.
- **In the diagonals she is turned 46 degrees from the hem up**, as she is drawn, and her steps run along
  the stroller's way.
- **Her coat, sleeves, jeans, shoes and hair are each one surface** laid over her joints anew for every
  frame. The coat lies outside both thighs, so no leg comes through it.
- **Her head is turned to the baby.** The baby's face is 39 degrees down from her eyes. Her lean, her neck
  and her head take 18 to 19 of them, and the eyes, low under their lids, the rest. It is the same in every
  frame of the walk.
- **The handle goes where her hands are drawn**, a little over half her height above the ground, so it is
  placed for each view. From the side the bar is behind her hand and is not drawn.
- **The jeans' marks are painted on the cloth**: a worn thigh and knee, a side seam, creases behind the
  knee and over the ankle, and a turned-up cuff. They are flat and keep their place on the leg. There is no
  back pocket, since the coat covers it.

## Her proportions, standing

Each as a share of her height, measured on the pictures: today's / the model before / this one.

| | Side | Front diagonal | Front | Back diagonal | Back |
|---|---|---|---|---|---|
| Head | 0.20 / 0.23 / 0.22 | 0.22 / 0.21 / 0.22 | 0.22 / 0.23 / 0.21 | 0.20 / 0.22 / 0.22 | 0.20 / 0.23 / 0.22 |
| Shoulders | 0.22 / 0.36 / 0.21 | 0.29 / 0.31 / 0.23 | 0.31 / 0.36 / 0.27 | 0.22 / 0.29 / 0.22 | 0.29 / 0.34 / 0.27 |
| Waist | 0.16 / 0.09 / 0.18 | 0.22 / 0.22 / 0.21 | 0.24 / 0.33 / 0.23 | 0.20 / 0.18 / 0.18 | 0.20 / 0.21 / 0.18 |
| Hem | 0.22 / 0.18 / 0.24 | 0.27 / 0.40 / 0.28 | 0.29 / 0.36 / 0.29 | 0.27 / 0.23 / 0.27 | 0.29 / 0.26 / 0.29 |
| Coat length | 0.44 / 0.37 / 0.44 | 0.42 / 0.35 / 0.42 | 0.42 / 0.34 / 0.43 | 0.44 / 0.36 / 0.43 | 0.44 / 0.36 / 0.43 |
| Both legs at the knee | 0.11 / 0.12 / 0.11 | 0.16 / 0.19 / 0.16 | 0.16 / 0.21 / 0.17 | 0.16 / 0.19 / 0.16 | 0.16 / 0.20 / 0.16 |
| Both legs at the ankle | 0.11 / 0.19 / 0.10 | 0.13 / 0.23 / 0.15 | 0.16 / 0.20 / 0.16 | 0.16 / 0.22 / 0.15 | 0.16 / 0.20 / 0.16 |
| Hands above the ground | 0.55 / 0.54 / 0.54 | 0.54 / 0.47 / 0.52 | 0.54 / hidden / 0.51 | 0.55 / 0.61 / 0.57 | hidden / hidden / hidden |
| Of the two outlines, shared with today's | 0.71 / 0.82 | 0.80 / 0.85 | 0.80 / 0.92 | 0.79 / 0.85 | 0.85 / 0.89 |

The shoulders are measured across both arms, the waist is the coat's narrowest place between the hands and
the hem, and the legs are measured across the two. Before, her
arms were held so high that from the side the shoulders' row runs through them.

## The walk

A cycle is 45 of the model's pixels, a step just under half her height. At 1.7 cycles a second a standing
foot slides 5 pixels a step walking east, 13 in the diagonals and 17 north and south: more than on the
model before, 2 east and 11 north, since her steps are shorter and are seen from lower.
