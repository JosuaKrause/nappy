# brisk-toad: the truck that backs into a yard, modelled in Blender

Evidence for the vehicles of the events in the queue entry brisk-toad: the heavy truck that stands across a sidewalk with
its tail in a building and beeps, from day 3 (`reversing_lorry`, the row `_reversing_lorry()` in
`src/events/data/event_catalogue.gd`). Who walks up close is run over. Nothing here is in the game, in `art/` or on an
atlas page.

**Claim.** One model gives every picture of the truck in eight directions, its body and its wheels apart, on today's
length and width of ground and in today's paints. Heading east its outline is none of the moving van's, the two delivery
vehicles', the fire truck's or the army truck's.
**Limits.** `in-the-game.png` is six frames of the game, three of them with the new pictures put in the place of today's
in a checkout that was thrown away; the shadow under the new truck there is today's two ovals, and the two frames where
it heads west show the east picture mirrored by the game, with the fuel tank and the silencer where the model's own west
picture has the batteries and the air tanks. Every other scene is put together from the art and is not a run. How fast
it is told apart while walking has not been tried, nor has anybody heard the beeper with it.

## What today's drawing is, and what became of each mark

The truck never moves. The game stands it on sidewalks of streets that run up the picture, against a building to the east
or to the west, and turns it to face out of the wall, so it is only ever seen from the side, heading east or west. It
stands in the middle of the tile beside the wall, and the wall hides the last 15 of its 62 pixels.

| Today | New |
|---|---|
| a gray-blue box, higher than the cab, with a paler roof | kept, the same colors, with ribs, rails, posts and castings |
| a red cab in front, flat-nosed, lower than the box | kept, a cab over its engine with a gap behind it |
| two big cream squares, one above the other, at the tail of the side: its reversing lights | kept, half as big, and round the corner, so that the side and the rear both show them |
| red lamps under cream ones behind | kept, and they show from the side too |
| two rear doors with a seam | kept, with two lock bars each, handles, keepers and hinges |
| a black bar under the rear | kept, with two small red reflectors |
| a dark strip under the body from end to end | the frame, seen between what hangs from it |
| one pale window in a wide black frame in the cab's side | kept, smaller, in a thin frame |
| a dark windshield and two cream headlamps | kept, with wipers and a glint; the headlamps are in the bumper |
| three big wheels a side, spread evenly, 14 pixels high, with a plain hub | one under the cab and two close together under the tail, 11 pixels high, on steel discs |
| no red and white stripes, no mirrors, no plate, no writing | no stripes and no writing; mirrors, and two blank plates |

Added, each a pick: the visor, the hatch and the three amber lamps on the cab's brow, the amber turn lamps at its corners,
the mirrors, the grab rails, the grille, the steps, the air intake and the exhaust stack behind the cab, the fuel tank and the silencer
on the right, the batteries and two air tanks on the left, the mudguards and their flaps, and **a lit white lamp low on each side, ahead
of the rear wheels**. Trucks carry one there to light the ground beside them in reverse. It is here because
the wall hides both lamps at the tail, today's as well as the new ones, and this one stays in sight.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `in-the-game.png`: today's and the new one where the game itself placed them, by day on either side of the street and at
  the end of the day's light.
- `today-and-new-straight.png`, `today-and-new-aslant.png`: today's beside the new one in eight directions, ten times
  enlarged and at the size on screen.
- `at-a-gate.png`: the truck on a street running up the picture, where the game stands it, and on one running across, where the
  game never does, with a gate in the wall it backs into. The game has no such gate. By day and at dusk, with
  walkers and the mother near, and with today's truck. Dusk is the game's `LIGHT_DUSK` times act III's tint.
- `told-apart.png`: beside the moving van and the army truck as they are drawn today, and the delivery van, the boxy
  delivery truck and the fire truck as they are modelled; and all six by their shapes alone.
- `bars-on-the-rear.png`: the bar under the rear as it is, and with red and white bars.
- `parts.png`: the body, the wheels and the long shadow as the game would hold them.
- `render.png`: the model's render, finer than anything the game draws.
- `backing_truck.py`: the model and its pictures. `backing_truck.blend`: the scene without the bars; rendered from that file
  a picture lacks the line round the whole truck, which the script draws afterwards. `compose.py`: the sheets.
  `numbers.json`: what was measured.

Footprint: 13 files, 1.9 MB.

## Making it again

Source revision: the game, today's drawings, the other vehicles, the people, the tiles and the scripts these run are the
ones at `32855e2371ff237f2f2d9c06e2fc38dea4a59ed6`; the two scripts are the ones beside this file. Blender 5.2.5 LTS, with
no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-backing-truck-2026-12-14
BOXY=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/lorry*.svg art/events/moving_van*.svg \
    art/events/army_truck*.svg
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
run $BOXY/plain_van.py -- --out "$SCRATCH/plain"
run $BOXY/boxy_truck.py -- --out "$SCRATCH/boxy"
run docs/evidence/brisk-toad-fire-truck-real-2026-12-14/fire_truck.py -- --only east --out "$SCRATCH/fire"
run $HERE/backing_truck.py -- --out "$SCRATCH/renders" --blend "$SCRATCH/backing_truck.blend"
run $BOXY/footprint.py -- --out "$SCRATCH/ground" $HERE/backing_truck.py
```

The six frames, each from a run of its own; the three named `new` are taken after `backing_truck_east_body.png` and
`backing_truck_east_wheels.png` are copied, in a checkout to be thrown away, to `art/illustrated/svg-transfer/events/` as
`lorry.png` and `lorry_wheels.png`, which the game takes in place of the drawings:

```sh
frame() { tools/shot.sh "$SCRATCH/captures/$1.png" "$2" --seed "$3" --day "$4" --spawn event:reversing_lorry \
    --player-view --steady-camera "${@:5}"; }
for which in today new; do   # the pictures are copied in between the two
    frame $which-west-day 1 4242 3 --invincible
    frame $which-east-day 1 11 4 --invincible
    frame $which-west-dusk 2.6 4242 3 --day-length 3
done
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --captures "$SCRATCH/captures" \
    --plain "$SCRATCH/plain" --boxy "$SCRATCH/boxy" --fire "$SCRATCH/fire" \
    --footprints "$SCRATCH/ground/footprints.json" --out "$SCRATCH/pictures"
```

Two runs of `backing_truck.py` and `compose.py` into empty folders wrote the same pictures and numbers byte for byte; the
`.blend` and the passes Blender leaves in `renders/*/passes/` carry a date and differ. The frames and the other vehicles
were made once; walkers and cars stand a little differently in each run of the game.

## The model

`backing_truck.py` runs the fire truck's `fire_truck.py` for its tools (turning a bar or a wheel, cutting a hollow) and
through it the delivery van's `van.py`, which gives the camera 40 degrees up, the light, the steps of color, the cut into
body and wheels and the long shadow. Nothing of them is copied, and the body is none of theirs.

No photo was used: `docs/reference/` has no truck of this kind. It is a heavy three-axle box truck with a flat-nosed cab, as such
trucks are built in general, on the measures and in the paints of today's drawing.

- The cab stands over its engine: a leaning windshield under a visor, a grille with bars, a bumper with the headlamps set
  into it, steps, doors with windows, grab rails, a mirror on an arm on each side.
- Behind it a gap, with the air intake on the left and the exhaust stack on the right.
- The box: ribbed sides, front and roof, rails along its edges, posts and cast corners, and two rear doors with lock bars.
- Under it a frame with cross members, and what hangs from it on each side.
- **The wheels are a truck's steel ones with five round holes and nuts round the hub**, double at the rear with the disc deep
  inside, and not the five muted spokes of the cars (busy-koala): the pick, since heavy trucks stand on such
  wheels and the unmarked van has its kind. They are muted as the spokes are. The truck never moves, so there is one
  picture of them in each direction, no steps and no clip.

## Where it departs from today's outline

| Heading | Today, pixels wide and high | New |
|---|---|---|
| **east and west, the two in play** | 60 by 40 | 59 by 44 |
| south-east, south-west | 49 by 42 | 61 by 62 |
| north-east, north-west | 50 by 42 | 61 by 56 |
| south | 30 by 40 | 30 by 62 |
| north | 30 by 40 | 30 by 54 |

- On the ground it is 58 long and 30 wide over its mirrors, 26 over its box, and 35 high. Today's drawing is 60 long with its line
  and 30 wide over its tires. What the truck blocks and how near it kills are the row's and are not touched.
- **The side shows the roofs**, as the crowd's modelled cars do: the box's is the upper half of it. Today's shows a thin strip.
- Today's drawings from the front, from behind and aslant are shorter than the truck they show from the side; the new ones
  have its whole length. The game shows none of them.
- It casts a long shadow of its own shape, where today's has two ovals.
- Heading east the moving van is 60 by 40, the fire truck 60 by 39, the army truck 58 by 33, the boxy truck 46 by 43 and
  the delivery van 46 by 35.

## In numbers

| | Pictures | KiB in memory, before the atlas trims them |
|---|---|---|
| Today, bodies and wheels | 10 | 93 |
| Today, the view in play | 2 | 22 |
| New, bodies | 8 | 110 |
| New, wheels | 8 | 110 |
| New, long shadows | 8 | 129 |
| **New, the two views in play, body and wheels in one** | 2 | 22 |
| and their two shadows | 2 | 32 |

- **A mirrored picture would nearly do for the west**: 151 of 2,442 pixels differ by more than a tenth of the full range,
  where the batteries hang on one side and the fuel tank on the other. The shadow falls one way.
- Of the wheels, south and north show a few pixels at the edge, so those two pictures can go into the body's.

## Where it is better than today's, and where it is worse

- Better: it is a heavy truck at a glance, with a cab, a gap and a box, where today's is two blocks on three wheels.
- Better: beside the crowd's modelled cars its side is seen from the same height as theirs.
- Better: one lit lamp of it shows in play, where today none does.
- Better: straight and aslant from behind the doors, the lamps and the black bar say which end it is. The game shows neither.
- **Worse, or no better: in play its rear says nothing, as today's does not.** The wall hides it. What she sees is a cab that
  looks out at the street. Where the rear is in sight, as at the gates in `at-a-gate.png`, the lamps read.
- Worse: the cream squares at the tail of the side are half as big, since the side is half as high.
- **Worse: in play it shows two wheels, not three.** The rearmost one fills columns 5 to 16 of the picture's 62 and the wall
  hides 15, so one or two columns of it are left, and it reads as a truck with two axles. Today's rearmost wheel shows by
  nearly half.
- Worse: the cab's window is smaller, and the wheels stand out less.
- Worse: at dusk the box is the same blue-gray as the delivery vehicles'; the red cab tells it from them then.
- Straight from the front and from behind the box and the boxy delivery truck's are alike in shape; neither is seen so in play.

## Tried and left

- Red and white bars along the bar under the rear (`bars-on-the-rear.png`): they read well, but today's drawing has none,
  they are what the game's barriers wear, and the wall would hide them.
- Three thicker bars in the grille, which ran together into a gray plate.
- A paler disc in the wheels, which stood out more than the muted spokes of the cars do.

## Not tried

- A tail lift in place of the doors, and a lamp that turns on the cab's roof.
- The truck standing farther out of the wall, or a gate in the wall, in the game.
- A lamp that blinks with the beeper.
