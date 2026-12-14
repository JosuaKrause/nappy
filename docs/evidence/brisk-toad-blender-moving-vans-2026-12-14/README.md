# brisk-toad: the pair of moving vans modelled in Blender

Evidence for the vehicles of the events in the queue entry brisk-toad: the two moving vans that stand at the curb from
day 1, one on each sidewalk, with their doors open and their ramps down. They shut the two sidewalks and leave her the road
between them. About one pair in twelve stands as a single van, the other sidewalk open (`SealPlanner.SEAL_THINNING_FRACTION`,
0.08). Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** One model gives every picture of the van, in eight directions, with a room one can look into and a ramp that
reaches the ground. It is no bigger than the 56 by 48 of ground the game blocks for it, but for 2 pixels at its corners, and
that ground stays, so the passage between the two is today's.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. How
the pair reads while walking toward it has not been tried.

## What the game shows

Two pictures, and both vans of a pair show the same one.

| The street runs | Today's file | What it shows |
|---|---|---|
| across the picture | `moving_van.svg` | the van heading west, its left side toward the camera |
| up the picture | `moving_van_vertical.svg` | the van heading north, seen from behind |

`moving_van_front.svg`, `moving_van_back.svg`, `moving_van_front_diagonal.svg` and `moving_van_back_diagonal.svg` are drawn
and the game never asks for them.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `today-and-new.png`: the two pictures the game shows, today's beside the new one, ten times enlarged and at the size on
  screen.
- `street-day.png`, `street-dusk.png`: the pair in both kinds of street, today's and the new one, with the mother walking
  between them and two people passing. "Shuts a street" in their titles means the two sidewalks. Dusk is the game's `LIGHT_DUSK` times act I's tint.
- `passage.png`: the same streets empty, with the ground the game blocks, the ground the model takes, and her width.
- `told-apart.png`: the van beside the reversing lorry, the two delivery vehicles and the army truck, and their bare shapes.
- `wheels.png`: its wheels beside the five muted spokes of the cars.
- `the-other-six.png`: the directions the game never shows, today's drawings beside the new pictures.
- `render.png`: the model's render in eight directions, finer than anything the game draws.
- `moving_van.py`: the model and its pictures. `moving_van.blend`: the scene; rendered from that file a picture lacks the
  line round the whole van, which the script draws afterwards. `compose.py`: the sheets. `numbers.json`: what was measured.

Footprint: 13 files, 2.0 MB.

## Making it again

Source revision: today's drawings, the two delivery vehicles, the people, the tiles and the scripts these run are the ones
at `b3e3e2b5cdadc30facb33504627fc81348741a53`; the two scripts are the ones beside this file, reachable through
`refs/pull/2327/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-moving-vans-2026-12-14
BOXY=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/moving_van*.svg art/events/lorry*.svg \
    art/events/army_truck*.svg
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
run $BOXY/plain_van.py -- --out "$SCRATCH/plain"
run $BOXY/boxy_truck.py -- --out "$SCRATCH/boxy"
run $BOXY/footprint.py -- --out "$SCRATCH" $HERE/moving_van.py
run $HERE/moving_van.py -- --out "$SCRATCH/renders" --blend "$SCRATCH/moving_van.blend"
run $HERE/moving_van.py -- --out "$SCRATCH/spokes" --view west --view north --wheel spokes
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --spokes "$SCRATCH/spokes" --today "$SCRATCH/today" \
    --plain "$SCRATCH/plain" --boxy "$SCRATCH/boxy" --footprint "$SCRATCH/footprints.json" --out "$SCRATCH/pictures"
```

Two runs of the van's own scripts into empty folders wrote the same pictures and numbers byte for byte; the `.blend` and the
passes Blender leaves in `renders/passes/` carry a date and differ. The scene file was unpacked and its bytes searched for
paths of the machine it was made on; it has none.

## The model

`moving_van.py` runs the delivery van's `van.py`, which gives the camera 40 degrees up, the light, the steps of color, the
cut into body and wheels and the long shadow, and puts the van together with the pieces of the unmarked van's script.
Nothing of them is copied, and the body is none of theirs.

It is a small box truck of the kind movers rent or drive in a city, on the measures and the paints of today's drawing. The
player's photos were not followed. Of their toy vans they said that they "are suggestions / references but not something we
need to take in literally" (inbox #2250 in freckled-pelican), which is read as guidance for this pair too, and none of the toys
is a moving truck. The two photos of a real delivery truck with an open rear (`docs/reference/delivery-truck-open-rear-01.jpg`
and `-02.jpg`) are of the boxy delivery truck, which this van has to be told apart from.

- The cab has a short hood, a raked windshield in two halves with wipers, a door with a window and a handle a side,
  mirrors on arms, lamps, a grille and a steel bumper with a blank plate.
- The box is ribbed sheet with rails along its edges, ribs across its roof, and a lip that reaches over the cab.
- Two doors at the rear, with hinges, lock rods and handles, are folded back along the sides.
- The box has a door in its left side too, folded forward, as vans for furniture have one.
- The ramp hangs by two hooks from the floor of the box and reaches the ground. It has two planks, three rails and cleats.
- Under the box are the beams, the axles, a tank, a locker, mudguards and flaps. The rear axle is double.
- Inside is a room: boards on the floor, slatted walls with rails for straps, a sofa under a quilted blanket with a strap
  round it, a mattress, cartons, a dresser under a blanket, a floor lamp and a hand truck. It gets darker in steps from
  either opening, down to the share of light the player picked for the delivery truck.

There is nothing written on it, no number, no emblem and no company's color.

## Every mark of today's drawing

| Today | New |
|---|---|
| yellow cab with a dark window, at the left | kept; the lip over it is yellow too, and the window is smaller, since one looks down on it |
| ochre band along the foot of the cab | kept, a thin line over the bumper and the wheel |
| sage box, a lighter roof, darker panels | kept, in today's paints; the panels are ribs |
| dark opening in the side with a brown carton in it and its tan label | kept as a real door in that side; behind it the dresser and a carton with a tan label; 9 pixels wide and 13 high, today's 12 and 17 |
| a door on either side of that opening | kept: the side door in front of it and the rear door folded back behind it |
| gray ramp with cream rails | kept, with three rails; heading west one sees its whole width |
| three wheels a side, dark, with a small gray hub | kept, 9 pixels across for today's 11 |
| from behind: the dark room with a carton and its label, a door on either side | kept, with the rest of the load beside the carton |
| from behind: the yellow cab with its dark window over the roof | **lost**: the box hides the cab; the yellow front edge of the lip is what is left of it |
| from behind: the ramp widens from 21 pixels to 30 at its foot | **lost**: the ramp is 21 wide all along |
| from behind: two black tires standing out at the sides | **lost**: the box and its doors stand over them |
| from the front: cream headlamps; from behind in the diagonals: red lamps | kept; the red lamps now show from straight behind too, and small ones along the top |

Not in today's: the mirrors, the amber lamps, the side window's streak of light, the load but for the carton. There is no mover
in today's drawing and none here.

## Outline and ground

| Heading | Today, pixels wide and high | New |
|---|---|---|
| west, in play | 54 by 36 | 56 by 41 |
| north, in play | 36 by 53 | 34 by 53 |
| east | 54 by 36 | 56 by 41 |
| south | 30 by 40 | 34 by 49 |
| south-east, south-west | 49 by 42 | 55 by 53 |
| north-east, north-west | 51 by 44 | 55 by 56 |

- **On the ground the model is 54.5 long, from the bumper to the foot of the ramp, and 33.9 broad**, from one open door to
  the other. The box alone is 27 broad. The game blocks 56 by 48 with round ends. Laid middle on middle, as the white boxes
  in `passage.png` are, the model is inside it everywhere but at the corners of the bumper and of the ramp's foot, which
  stand out by up to 2 pixels.
- **The game does not draw it middle on middle.** It stands a picture with its lowest row on the middle of the blocked ground,
  today's and the new one alike. On a street running up the picture the foot of the ramp is on that middle, so the nose stands
  about 7 pixels past the blocked ground, 10 at the corners of the bumper, and the 28 pixels below the ramp are
  blocked with nothing drawn on them. On a street running across, the drawn ground is inside, and 24 pixels below the picture are
  blocked.
- **The ramp covers the last 11.5 pixels behind the van**, as today's does, 21 broad. She cannot step onto it: it is blocked
  with the rest.
- **The passage is today's**, since nothing the game blocks changes: 48 pixels between the two, where she needs 28; and 24
  on the sidewalk between a van and the wall, where she does not fit.
- **The near van covers a little more of her in it.** On a street running across, the picture is 41 high where today's is 36. When
  she keeps as far down the road as she can, the near van's roof hides the lowest 3 rows of her feet and of the stroller's
  wheels. Today's hides none.
- The long shadow falls to the lower left, where today's has two ovals. On a street running up the picture that of the
  right van reaches 15 pixels into the road she walks on.

## In numbers

| | Pictures | KiB in memory, before the atlas trims them |
|---|---|---|
| Today, the two in play | 2 | 19 |
| New, the two in play | 2 | 18 |
| New, their long shadows | 2 | 26 |
| New, all eight directions | 8 | 103 |
| New, all eight long shadows | 8 | 104 |

- The game needs the two pictures and their two shadows. The wheels need no picture of their own: the van never drives.
- **A mirrored picture would not do for the other way round**: the side door is on the left side only, and about a tenth of
  the pixels differ between west and east.

## The wheel

A truck's steel wheel with six round holes, bulging in front and sunk deep at the rear, where two tires stand side by side.
The five muted spokes of the crowd's cars are beside it in `wheels.png`. They are there to show a wheel rolling, and this van never
rolls; on a truck they look like a car's and are lighter than anything else down there. This departs from wheels the player said yes
to for the cars: "the new wheels look good" (inbox #2264 in sandy-heron).

## Where it is better than today's, and where it is worse

- Better: from behind it is one van seen from above, with a load one can make out, and the ramp comes out of its floor.
- Better: nothing else in the game has a yellow lip over the cab or a ramp. Heading west its outline differs from the
  other four by the ramp, heading north by the doors and the ramp.
- Worse: heading west the opening is little more than half the size of today's, and the roof takes the upper two fifths of the
  picture.
- Worse: on a street running across, the near van hides 3 rows of her feet when she walks close above it.
- Worse: the cab is smaller from the side and cannot be seen from behind.
- Its sage side is close to the sidewalk in lightness, as today's is, since the paint is the same: a contrast of 1.17 by day
  and 1.11 at dusk. The dark line round it, the yellow and the roof carry it.
- At the size on screen the load from behind is a few dark spots of color. What each thing is can be seen enlarged.

## Tried and left

- A red hand truck, a rolled-up rug in the side opening, a hatch in the roof and a second fold along the lip: they were
  spots and lines at the game's size that meant nothing.
- Lighter steel for the wheels, which made them the first thing one saw.
- The rear doors standing further off the sides: the far one then showed over the roof as a bump.

## Not tried

- The pair in a run of the game.
- A mover. Today's drawing has none, and one on the ramp would be a second picture.
- The steeper ramp it would take to get more of the box into the same length of ground.
