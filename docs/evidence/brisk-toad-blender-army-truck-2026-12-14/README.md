# brisk-toad: the army truck modelled in Blender, with a hood and a canvas top

Evidence for the vehicles of the events in the queue entry brisk-toad: the army truck that drives down its street from
day 13, three behind one another in that day's column and one at a time otherwise. Nothing here is in the game, in `art/`
or on an atlas page.

**Claim.** One model gives every picture of the truck, in eight directions, with its wheels apart in three steps, on
today's 56 by 26 of body and today's axles. Its outline is that of none of the two delivery vehicles, the fire truck and
the truck that backs into a yard.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. How fast
it is told apart while walking has not been tried. No danger mark is shown over it.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `today-and-new-straight.png`, `today-and-new-aslant.png`: today's beside the new one in eight directions, ten times
  enlarged and at the size on screen.
- `column.png`: the three of day 13 on the main road, today's and the new ones, going south and going north, by day and at
  dusk, at the size on screen. Dusk is the game's `LIGHT_DUSK` times act IV's tint.
- `column.webp`: the new column driving by at 120 pixels a second, 128 pixels apart: south by day, north at dusk.
- `told-apart.png`: the truck on a street with the crowd's cars and walkers, both delivery vehicles, the fire truck and the
  truck that backs into a yard, by day and at dusk; the same street with today's; and all of them as black shapes.
- `driving.webp`: today's and the new one, twice the size on screen, the road passing under them: the wheels step and the
  body rides its bob. East at 120 pixels a second; south-west at 113, so that the clip ends where it began.
- `parts.png`: the body and the wheels as the game would hold them, at rest and with the body risen a pixel.
- `render.png`: the model's render, finer than anything the game draws.
- `army_truck.py`: the model and its pictures. `army_truck.blend`: the scene; rendered from that file a picture lacks the
  line round the whole truck, which the script draws afterwards. `compose.py`: the sheets and the clips. `numbers.json`:
  what was measured.

Footprint: 13 files, 2.9 MB.

## Making it again

Source revision: today's drawings, the other vehicles, the cars, the people, the tiles and the scripts these run are the
ones at `ea4ea88045150bc9871170d4de3c9ec846c08ae8`; the two scripts are the ones beside this file, reachable through
`refs/pull/NUMBER/head`. Blender 5.2.5 LTS, with no window. The scripts run others from their own evidence folders, so a
sparse checkout needs all of `docs/evidence/`. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-army-truck-2026-12-14
BOXY=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/army_truck*.svg art/events/lorry*.svg
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
run docs/evidence/brisk-toad-blender-delivery-van-2026-12-14/delivery_van.py -- --out "$SCRATCH/plain"
run $BOXY/boxy_truck.py -- --out "$SCRATCH/boxy"
run docs/evidence/brisk-toad-fire-truck-real-2026-12-14/fire_truck.py -- --out "$SCRATCH/fire"
run $BOXY/footprint.py -- --out "$SCRATCH/ground" $HERE/army_truck.py
run $HERE/army_truck.py -- --out "$SCRATCH/renders" --blend "$SCRATCH/army_truck.blend"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --plain "$SCRATCH/plain" \
    --boxy "$SCRATCH/boxy" --fire "$SCRATCH/fire" --footprints "$SCRATCH/ground/footprints.json" --out "$SCRATCH/pictures"
```

Two runs of all of it into empty folders wrote the same pictures, clips and numbers byte for byte; the `.blend` and the
passes Blender leaves in `renders/*/passes/` differ. `compose.py` reads the clips back and stops when a pixel differs from what
was drawn.

## The model

`army_truck.py` runs the delivery van's `van.py`, which gives the camera 40 degrees up, the light, the cut into body and
wheels and the long shadow, and the unmarked van's `unmarked_van.py` for the way parts are put together. Nothing of them
is copied, and the body is none of theirs.

**No photo was used**: there is none of an army truck in `docs/reference/`. It is modelled after the six-wheeled cargo
trucks with a hood that many armies have driven for decades, in general, on the measures and the paints of today's
drawing. It carries no letter, number, emblem, flag or insignia, and no plate at all.

- **The cab**: a hood with a ridge and heat slots, a grille of upright bars, flat fenders over the front wheels, round lamps,
  an upright windshield in two halves with wipers, doors with hinges and handles, a step, and mirrors on arms.
- **Behind the cab**: the spare wheel upright on the left, the exhaust with its heat shield on the right.
- **The bed**: a floor of boards, drop sides in two halves with ribs, hinges and latches, and a tailgate, which is shut.
- **The canvas**: one skin that sags between six hoops, with four straps over it, lashed to the sides, closed toward the cab and open
  behind, its curtain thrown back over the top.
- **Inside, in true depth**: the floor, a bench along either side on folding legs, the slats to lean against, and the hoops under the
  cloth, all darker the further in they are. Nobody is in it, as nobody is in today's.
- **Under it**: the frame, springs, axles and their gear, a fuel tank on the right, a battery box and a jerrycan on the left, mud
  flaps, a winch, two shackles at either end to tow by and a hook for a trailer.

**The wheel is a pick: pressed steel with five holes, in the truck's own paint, in place of five muted spokes.** Trucks of this
kind have such wheels, the spokes are a passenger car's, and the holes step as the spokes do: three pictures, each a third of
the way from one hole to the next. The rear wheels are double, and the tires have lugs.

## What today's drawing marks, and what became of it

| Today | New |
|---|---|
| A canvas back with dark ribs: "the ribbed tilt is the silhouette", in the words of `army_truck.svg` | kept: four straps from the side, narrower than today's ribs, and the hoops show in the outline too |
| The canvas a light green on top and a darker one at the side | kept; from the side the light part is the upper half and not a strip |
| A cab darker and lower than the canvas | kept, and it has a hood in front |
| A flat front with the window right behind it | **lost**: the hood takes that place |
| One large window from the side, a wide windshield from the front | **faded**: from the side two small panes, from the front a band about half as high |
| A dark strip along the whole side over the wheels | **shortened**: it runs under the bed, and the tank, the step and the fender break it at the cab |
| Three wheels a side, with a gray hub | kept, on the same axles; the hub is now a whole steel wheel |
| Two pale headlamps and a dark bumper | kept |
| Two gray lines for a grille | **lost**: dark slots between bars in the truck's paint |
| Two red lamps at the back | kept, lower and further out |
| From behind a shut, arched panel with a light line down its middle | **lost**: the back is open, with the benches inside |
| No mirrors, hooks or spare wheel | added |

## Where it departs from today's outline

| Heading | Today, pixels wide and high | New |
|---|---|---|
| east, west | 58 by 33 | 58 by 37 |
| south-east, south-west | 49 by 42 | 57 by 53 |
| north-east, north-west | 49 by 42 | 57 by 44 |
| south | 30 by 42 | 28 by 53 |
| north | 30 by 42 | 28 by 43 |

- **On the ground** the body stays 56 by 26; with its hooks and mirrors the model is 57 by 27. Today's pictures from the front
  and from behind have tires 2 pixels out on either side of the body, 30 in all; the new tires stand under the body's edge.
- **In the diagonals and from the front it is bigger than today's**, since today's are drawn shorter there than a truck 56 long
  would be. From the front it covers 11 rows more of what is behind it, in the two front diagonals 11 as well.
- It stands on its spot as today's does, with as many empty rows under its tires, so no number in the code changes for it.
- It casts a long shadow of its own shape, where today's has two ovals.

## In numbers

| | Pictures | KiB in memory, before the atlas trims them |
|---|---|---|
| Today, bodies and wheels | 10 | 88 |
| New, bodies | 8 | 95 |
| New, wheels, three steps in six directions and one each for south and north | 20 | 252 |
| New, long shadows | 8 | 104 |

- **The west is better not the east mirrored**: the spare wheel and the exhaust would change sides, which is 75 of 1,824 pixels heading
  west, 53 of 1,871 south-west and 17 of 1,691 north-west. Mirrored it would be 5 bodies, 11 wheels and the 8 shadows.
- Heading east it is 37 pixels high, the plain delivery van 35, the boxy one 43, the fire truck 39 and the truck that backs
  into a yard 40.
- With the body risen a pixel, at most 8 percent of road shows through any pixel that is solid at rest.
- Contrast to the road, heading east, 1 being none: the canvas 1.80 by day and 1.24 at dusk, where today's has 1.25 and 1.08;
  the cab and the hood 1.27 and 1.08, where today's cab has 1.15 and 1.04.

## Where it is better than today's, and where it is worse

- Better: the hood, the cab, a gap and the canvas make three steps from the side and in the diagonals. In today's diagonals the
  cab and the canvas are one box under one flat roof.
- Better: the canvas stands out more from the road, by day and at dusk.
- Better: from behind one looks into the bed.
- Worse: the cab has a lot on it for its size. From the side its windows are small, and the door, the step and the tank run together.
- Worse at dusk, with every vehicle: the cab is nearly as dark as the road, and the lamps and the canvas carry the truck. Going
  north at dusk the open back is a dark hole, and the benches in it can hardly be made out.
- **The nearest shape to it is the truck that backs into a yard**: also three axles, a high box and a lower cab with a gap
  between. The hood's step tells the two apart, and the color more than that: that one is gray with a red cab and still drawn by hand.
- The hinges, the lashings, the jerrycan and the winch can be made out in the large render and hardly in the game.

## Tried and left

- The line tool's fold lines on the canvas: where the cloth sags they drew closed rings, like bubbles. Thin bars on its edges and the
  straps draw it instead.
- The rear wheels set as deep as a real pair's: the rim hid the holes from the camera, and no turning was to be seen.
- A bumper as wide as the truck: from the front it hid the tires.
- Guards before the headlamps: dark specks on the lamps.

## Not tried

- The truck in a run of the game, or with a danger mark over it.
- A flat-fronted cab, as today's has; the tailgate let down; the curtain shut.
- Somebody on the benches.
