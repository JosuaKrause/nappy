# brisk-toad: the riot van modelled in Blender

Evidence for the vehicles of the events in the queue entry brisk-toad: the van of the regime's police that the night raid
parks on the sidewalk on day 10. Two stand across the street from her own door and never let anybody out; one elsewhere in
the city lets two men out when she comes near, if she has done all four tasks before that day. Nothing here is in the game,
in `art/` or on an atlas page.

**Claim.** One model gives every picture of the van in eight directions, its body and its wheels apart, on today's 50 by
30 of ground, with bars over every window. Heading east its outline is none of the unmarked van's, the delivery van's, the
boxy delivery truck's or the police car's.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. How
fast it is told apart while walking has not been tried. No danger mark, no man beside it.

## What today's drawing is, and what became of each mark

The game draws the van alone: what the code calls its scene is the circle it blocks, which reaches 44 pixels from its
middle, and the men it lets out get out just beside that circle. It is always parked heading east, on streets that run north
to south too, and it never moves.

| Today | New |
|---|---|
| dark slate sides, a lighter roof, a black sill | kept, the same colors |
| two barred windows a side in a light frame | kept, three a side: the cab's, the side door's and a long one; each is 5 pixels high where today's is 8, since the roof takes the upper half of the picture |
| light upright bars and one level bar at the front, behind and in the diagonals | kept as upright bars; the level one is gone |
| a darker panel in the side, over the rear wheel | the side door, between the wheels, still darker than the side |
| a strip along the side, named a step in the drawing's comment | a rail along the side, and under the door a running board that stands out |
| two pale headlamps and a gray grille | kept, each lamp behind a guard, the grille behind the ram |
| two doors behind, with a seam, and two red lamps | kept; the lamps show from the side as well |
| two big wheels standing clear under the body | 11 pixels wide and 9 high for 12 by 12, since they are seen from above, and set into arches, so they stand out less |
| no light on the roof, no open door, no plate, no writing | no light, the doors shut, one blank plate behind, no writing, emblem or sign |

Added, each a pick: the short hood with its slots, the ram with its uprights, the guards on the headlamps, an amber marker
lamp low on each side behind the nose (one gold pixel heading east), the cab's doors, the mirrors, the running boards with a
rail to hold on to beside each side door, the skirts and the flares over the wheels, the hatch, the vents, the seams and the
visor on the roof, the step, the hinges and the bolts behind, and the blank plate.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `today-and-new-straight.png`, `today-and-new-aslant.png`: today's beside the new one in eight directions, ten times
  enlarged and at the size on screen.
- `street.png`: the raid on a street at the size on screen, by day and at dusk, and with today's van, among the modelled
  delivery vehicles, the unmarked van, the police car, the crowd's cars and people; and the five by their shapes alone.
  Dusk is the game's `LIGHT_DUSK` times act III's tint.
- `door-open.png`: the side door open on the room behind it, which the game does not have.
- `lamps.png`: the roof as today's, with no lamps, and with a bar of blue ones.
- `bars-and-mesh.png`: the bars, and the fine mesh tried first.
- `parts.png`: the body, the wheels and the long shadow as the game would hold them.
- `render.png`: the model's render, finer than anything the game draws.
- `riot_van.py`: the model and its pictures. `riot_van.blend`: the scene with the right door open; rendered from that file
  a picture lacks the line round the whole van, which the script draws afterwards. `compose.py`: the sheets.
  `numbers.json`: what was measured.

Footprint: 13 files, 1.8 MB.

## Making it again

Source revision: today's drawings, the other vehicles, the cars, the people, the tiles and the scripts these run are the
ones at `32855e2371ff237f2f2d9c06e2fc38dea4a59ed6`; the two scripts are the ones beside this file. Blender 5.2.5 LTS, with
no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-riot-van-2026-12-14
BOXY=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/riot_van*.svg
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
run $BOXY/plain_van.py -- --out "$SCRATCH/plain"
run $BOXY/boxy_truck.py -- --out "$SCRATCH/boxy"
run docs/evidence/brisk-toad-blender-unmarked-van-2026-12-14/unmarked_van.py -- --only shut --out "$SCRATCH/unmarked"
run docs/evidence/brisk-toad-blender-police-car-2026-12-14/police_car.py -- --still --out "$SCRATCH/police"
run $HERE/riot_van.py -- --out "$SCRATCH/renders" --blend "$SCRATCH/riot_van.blend"
run $BOXY/footprint.py -- --out "$SCRATCH/ground" $HERE/riot_van.py
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --plain "$SCRATCH/plain" \
    --boxy "$SCRATCH/boxy" --unmarked "$SCRATCH/unmarked" --police "$SCRATCH/police" \
    --footprints "$SCRATCH/ground/footprints.json" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures and numbers byte for byte; the `.blend` and the passes Blender leaves
in `renders/*/passes/` carry a date and differ.

## The model

`riot_van.py` runs the unmarked van's `unmarked_van.py` for its tools (cutting, pressing, turning a piece, the colors that
darken inward) and through it the delivery van's `van.py`, which gives the camera 40 degrees up, the light, the steps of
color, the cut into body and wheels and the long shadow. Nothing of them is copied, and the body is none of theirs.

No photo was used: `docs/reference/` has no van of this kind. It is an armored police carrier as such vans are built on a
truck's frame, on the measures and the paints of today's drawing.

- A cage stands off every window on four stubs, with a frame and upright bars in front of dark glass.
- The front: a short blunt hood with slots, a grille of bars, lamps behind guards, and the ram, a swept steel beam with two
  uprights braced to the nose and a tube across them.
- The roof: plates with seams and rivets, a hatch with its hinges and handle, two vents, a visor over the windshield.
- Each side: a sliding door with a rail to hold on to beside it, the cab's door, a running board with teeth, a truck's
  mirror, a skirt, a flare over each wheel. The two sides are alike.
- Behind: two doors with hinges, bolts and a handle, a blank plate, a step across.
- **The wheels are a truck's steel ones with five round holes**, nuts and a heavy hub in a tire with tread blocks, and not the
  five muted spokes of the cars (busy-koala): the pick, since heavy vans stand on such wheels and the unmarked van has its kind.
  They are muted as the spokes are. The van never moves, so there is one picture of them in each direction, no steps and no clip.
- Behind the side door is a room: a ridged floor, ribbed walls, the boxes over the wheels, rails under the ceiling, and down
  the middle a double bench whose two rows face the two doors, since its men can get out on either side. It is dark toward the
  far side, and nobody is in it.

## Where it departs from today's outline

| Heading | Today, pixels wide and high | New |
|---|---|---|
| **east, the one in play**, and west | 52 by 35 | 51 by 36 |
| south-east, south-west | 49 by 42 | 52 by 48 |
| north-east, north-west | 49 by 42 | 52 by 46 |
| south | 30 by 40 | 32 by 48 |
| north | 30 by 40 | 32 by 42 |

- On the ground it covers 50 by 31, its running boards and mirrors included; today's drawing is 50 long and 30 wide over its
  tires. What it blocks is the row's circle and is not touched.
- **The side shows the roof**, as the crowd's modelled cars do, and steps down to the hood and the ram in front, where
  today's is one box from end to end.
- It casts a long shadow of its own shape, where today's has two ovals.
- Heading east the unmarked van is 46 by 31, the police car 44 by 29, the delivery van 46 by 35 and the boxy truck 46 by 43.

## In numbers

| | Pictures | KiB in memory, before the atlas trims them |
|---|---|---|
| Today, bodies and wheels | 10 | 86 |
| Today, the view in play | 2 | 16 |
| New, bodies | 8 | 74 |
| New, wheels | 8 | 74 |
| New, long shadows | 8 | 85 |
| **New, the view in play, body and wheels in one, and its shadow** | 2 | 19 |
| If the door is to open: the bodies with it open | 8 | 74 |
| and the wheels with it open, all but south and north | 6 | 60 |

- **A mirrored picture would do for the west**: at most 14 of about 1,600 pixels differ by more than a tenth of the full range,
  where the plate behind changes sides. The shadow falls one way.
- The open door slides back over the rear wheel, so the shut van's wheels would lie on top of it. Either the six wheels'
  pictures above come with the open bodies, or body and wheels go into one picture each, which is 8 pictures and 74 KiB.
- Of the wheels, south and north show a few pixels at the edge, so those two pictures can go into the body's.

## Where it is better than today's, and where it is worse

- Better: the bars read as bars on the side windows heading east and west, on the windshield from the front and in the front
  diagonals, and on the doors behind from straight behind. The ram and the shape say what it is; from today's side alone one
  cannot tell which end is the front.
- Worse: heading east, the view in play, and west, the windshield is a strip two pixels wide of flat light gray, with no bar
  and no glass to be seen, a pale plate between the roof and the hood.
- Better: longer and higher than the unmarked van and the police car, and the darkest of the parked vehicles.
- Worse: in the diagonals the bars of the small windows run together into a gray pane with a lighter stripe.
- Worse: the side windows are 5 pixels high where today's are 8, and the wheels stand out less.
- Worse: the side is busier, since it holds in 18 rows what today's holds in 35.
- Its paint is today's, close to the asphalt. On the sidewalk, where it stands, it is the darkest thing by day and at dusk;
  its upper half stands before the road and is harder to see there at dusk.

## Tried and left

- A fine mesh of wires: a pale gray pane at the game's size (`bars-and-mesh.png`).
- Bars and frame in one light gray with two level gaps: white lattices, the first thing seen on the van.
- One upright and one level bar in each window: a house window with four panes.
- Two thin guards on each headlamp, which dimmed them to gray.
- A bar of blue lamps (`lamps.png`): it says police from far off, and today's drawing has none, so it is off.

## Not tried

- The van in a run of the game, its men beside it, a danger mark over it.
- The door on its way from shut to open.
