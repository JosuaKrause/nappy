# busy-koala: a yellow taxi, modelled on the crowd's car

Evidence for the item `a-taxi-among-the-cars.md` of the queue entry busy-koala. That a taxi drives in the game at all was
not asked for by the player; this is the picture to judge. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The crowd's modelled car, with yellow paint, a sign and rails on the roof, mirrors, and black bumpers and sills,
gives every picture of a street taxi in eight directions on the crowd car's own ground, with the paint, the rest and the
wheels apart as the crowd's cars have them.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. How fast
it is known as a taxi while walking has not been tried. Dusk is act I's only, and the blackout is not shown.

"Today" in every picture is the crowd's car as it is in the game, since the game has no taxi.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `today-and-new-straight.png`, `today-and-new-aslant.png`: the crowd's car beside the taxi in eight directions, ten times
  enlarged and at the size on screen.
- `line.png`: two taxis in a line of the crowd's cars with walkers, by day, at dusk with a sign that dims like the rest, and at
  dusk with a lit one.
- `street.png`: a junction with the taxi in all eight directions, by day, and at dusk with its sign lit.
- `sign-at-dusk.png`: the two signs at dusk, enlarged.
- `tries.png`: no band, checks in two rows, checks in one row, and a sign that is not lit.
- `marks.png`: the two danger marks over the taxi and over a gray car, and the rim the game draws round a car that honks at her,
  by day and at dusk.
- `driving.webp`: the crowd's car and the taxi driving east, south-west and north-east.
- `parts.png`: the pictures as the game would hold them, and put together.
- `render.png`: the model's render, finer than anything the game draws.
- `taxi.py`: the model and its pictures. `taxi.blend`: its scene. `compose.py`: the sheets and the clip. `numbers.json`: what
  was measured.

Footprint: 15 files, 1.8 MB.

## Making it again

Source revision: the crowd's car, the tiles, the walker and the scripts these run are the ones at
`1a42354d1931e942585a3f12267331239387a73b`; the two scripts are the ones beside this file, reachable through
`refs/pull/2323/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/busy-koala-blender-taxi-2026-12-14
WHEELS=docs/evidence/busy-koala-wheels-with-spokes-2026-12-14
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
run $HERE/taxi.py -- --out "$SCRATCH/renders" --blend "$SCRATCH/taxi.blend"
run $WHEELS/wheels.py -- --out "$SCRATCH/crowd" --car car
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --crowd "$SCRATCH/crowd" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures and numbers byte for byte; the passes Blender leaves in
`renders/passes/` differ. `compose.py` reads the clip back and stops when a pixel differs from what was drawn.

## The model

`taxi.py` runs `wheels.py` (busy-koala), which runs the crowd's car with its camera, light, lines and cut into parts; the long
shadow is pressed by coral-hedgehog's `shadows.py`. Nothing of them is copied. The guide is the real cab in
`docs/reference/street-fire-escape-yellow-cab-01.jpg`, and the toy of `docs/reference/toy-taxi-*` after it, whose color is paler.

Every mark of the crowd's car, and what became of it:

| Today's mark | On the taxi |
|---|---|
| One of six muted paints | Yellow `e3a21c`, tinted by the game onto a white body as the six are |
| Cream strip along the doors | Gone: the real cab has none, and it made the car a family sedan |
| Cream headlamps, red tail lamps, dark grille | Kept |
| Blue-gray windshield and rear window, dark side windows | Kept |
| Gray bumpers | Black, as the cab's plastic |
| Dark wheels with plain hubs, a black gap over them | Five muted spokes, and an arch that comes down to the tire |
| Plain roof | A sign across it, and two black rails |

New on it: two mirrors, black sills, door seams and handles in a darker yellow, and a blank plate at each end.

**The wheel (a pick): the five muted spokes of busy-koala.** They have the player's yes (inbox #2264 in sandy-heron), the cars
round the taxi share them, and the cab in the photo has five-spoked wheels too.

**The marks of the real cab that are left out:** its lettering, numbers and the disc on its door, since nothing here may be
read, and the black plastic over its arches, which would bring back the dark gap over the wheels.

## Where it departs from the crowd's car

- **The ground is the same**: the same body, axles and tires, at the same place under the car.
- From the side the drawing is 48 by 29 pixels for 48 by 28, since the sign stands over the roof's far edge. In the other six
  headings it is as large as the crowd car's: 48 by 35 in the diagonals, 26 by 35 from the ends.
- The mirrors stand out about 1.5 pixels on each side, inside the size above.
- Its long shadow differs from the crowd car's in 10 to 19 pixels, by the mirrors and the sign.

## In numbers

| | Pictures | KiB in memory, before the atlas trims them |
|---|---|---|
| Bodies, white | 5 | 34 |
| Everything else on the body | 5 | 34 |
| Wheels, in three steps | 11 | 81 |
| Long shadows | 8 | 52 |
| The sign alone, only if it is lit at dusk | 5 | 34 |

- **West is the east mirrored**: rendered for real, 9 of 1,147 pixels differ from the side and at most 1 in the diagonals.
- **The first two rows, 10 pictures, may be all it needs** once the crowd's cars have the new wheels: on the crowd's wheels no
  pixel changes by more than a tenth of the full range from the side and in the diagonals, and 17 and 19 do from the two ends;
  over the crowd's shadow it is the 10 to 19 above.

- **Road showing inside the car, 0.843 of a pixel, is no hole.** It is one pixel heading south-east and its mirror heading
  south-west: the true gap between the far mirror and the post of the windshield. The other six directions have none.

## The sign at dusk

The light of the day is one `CanvasModulate` (`City._daylight`), which multiplies everything drawn in the city: windows, lamps
and a taxi's sign alike. By day the sign is the pale cream of a lit one. At dusk it turns a dull gray, and its contrast to the
yellow under it falls from 2.02 to 1.77. Lit, it has 6.02.

A sign that is lit at dusk would ask this of the game:

- five more small pictures, the sign's faces alone, laid over the car and moving with the body's bob;
- a way round the one light, such as a material of its own that the light does not reach. Nothing in the city has one. That an
  unshaded material does it in Godot is expected and was not tried;
- a rule for when it is lit, the blackout included. A taxi has its own battery, so it would stay lit there;
- **an exception to what is bright at night.** The danger mark over a car dims with the city. At dusk the amber mark has a brightness of 0.13
  (of 1), the dimmed sign 0.23 and a lit sign 0.90, so the taxi, which means nothing, would be far brighter than the warning over a car.

It is drawn bright inside its own outline only, with no light round it. The one halo in the game is the rim round a thing that is
costing her right now (`EntityHalo`), and nothing else may have one.

**The pick is the sign that dims like the rest**, for the last of these reasons: it too is brighter than the amber mark at dusk, but
by far less, and is about as bright as the stripes of a crosswalk. The taxi is still known at dusk by its yellow.

## Where it is weaker

- **The yellow is near the amber of the mark that says standing here costs you**: their contrast is 1.19. In `marks.png` the mark's
  dark outline and its place above the car keep them apart.
- **A taxi that honks at her wears the game's rim round its own yellow**, as every honking car does: pale straw while it has cost her
  little, orange at 20 points of the meter. By day both are told from the yellow, though less clearly than from a gray car. At dusk
  the orange and the dimmed yellow are close, and the car's dark outline between them does most of the work.
- It is the brightest car on the street by day, where the crowd's six paints are muted so that the cars stay in the background.
- From the side the sign is seen on its narrow end and is 3 pixels wide. There the yellow says taxi more than the sign does.
- The handles and the door seams can be made out in the large render and hardly in the game.

## Tried and left

- **Checks along the doors.** In two rows they read from the side and break into specks in the diagonals, and one row does the
  same. The cab in the photo has none.
- A sign that is not lit: gray, and it reads as a box on the roof.
- An antenna on the roof, black door handles and rails on high feet at the roof's edge: each was a dark speck or a ladder of dark
  lines at the game's size. The rails stand a pixel further in and lower, and the handles are in a darker yellow.

## Not tried

- The taxi in a run of the game, in the blackout, or at dusk in acts II and III.
- The rim at its reddest, or the mark and the rim on a taxi at once.
- How many taxis a street would have.
