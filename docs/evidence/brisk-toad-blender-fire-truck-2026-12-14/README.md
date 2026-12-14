# brisk-toad: the fire truck modelled in Blender, beside today's

Evidence for the vehicles of the events in the queue entry brisk-toad: the fire truck that drives to the burning building
on day 3 and parks there, as one Blender model in the style of the crowd's modelled cars. Nothing here is in the game, in
`art/` or on an atlas page.

**Claim.** One model gives every picture the game draws of the fire truck, its body and its wheels apart, in all eight
directions, as long and as wide on the ground as today's, seen by the camera and drawn with the line of the crowd's cars,
so that the two stand on one street.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run.
Daylight only; no dusk, and no caret over the truck. In the clip it drives straight ahead. That it reads as a fire truck is the
builder's own judgment, and the player's to make.

**The model is in another folder**, `docs/evidence/brisk-toad-fire-truck-real-2026-12-14/`, where its long ladder has railings and it
is improved after photos of real trucks. The pictures here show the truck before both. What made them is `fire_truck.py` as it stands in this folder at
`f409bfc356131a3821353d6b4da42ecbad74fcf3`.

## The two views in play

**The game shows this truck heading east or west and no other way.** Only the burning building calls it in, the fire stands
only against a building north of its sidewalk, and the truck drives along that street, from the west or from the east, to the curb. So
the first two columns of `sheet.png` are what the player meets. The other six directions are drawn because the game holds
pictures for them.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `sheet.png`: the eight directions on the game's road, five times enlarged, today's above and the new one below, each
  beside one of the crowd's cars.
- `street.png`: one crossing at the size on screen, with the new truck going four ways and with today's, among the same cars and
  people, for its size and style. The game has one truck at a time, and it drives only east or west, in the lane beside
  the fire's sidewalk.
- `parked.png`: at the curb on the fire's side, where it stands for the rest of the day, with the modelled police car.
  That car is there only to compare the two models: the fire is on day 3 and the police car patrols from day 4, so they never meet.
- `driving.webp`: driving east and south-west at its 190 pixels a second, the body riding its bob over still wheels.
- `lamps.png`: the bar on the cab, **A** red and **B** blue.
- `parts.png`: the body and the wheels as the game would hold them, and put together at rest and risen a pixel.
- `render.png`: the model's render, finer than anything the game draws.
- `compose.py`: the sheets and the clip. `numbers.json`: what was measured.

Footprint: 10 files, 1.7 MB.

## Making it again

Source revision: today's drawings, the crowd's cars and people, the shadows, the tiles and the scripts these run are the
ones at `9d8a100c7ec859c7065b8265484771f1a71a73d1`; the two scripts, the model's among them, are in this folder at
`f409bfc356131a3821353d6b4da42ecbad74fcf3`. Blender 5.2.5 LTS, with no window. From the root of a checkout of that commit, with
`$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-fire-truck-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/fire_engine*.svg art/events/flame.svg art/events/steam.svg \
    art/buildings/wall.svg art/buildings/wall_base.svg art/buildings/window_dark.svg art/buildings/window_lit.svg
model() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
model $HERE/fire_truck.py -- --out "$SCRATCH/renders" --blend "$SCRATCH/fire_truck.blend"
model $HERE/fire_truck.py -- --out "$SCRATCH/blue" --lamp blue
model docs/evidence/brisk-toad-blender-police-car-2026-12-14/police_car.py -- --out "$SCRATCH/police" --still
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --blue "$SCRATCH/blue" --police "$SCRATCH/police" \
    --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures, clip and numbers byte for byte. The `.blend` and the passes Blender
leaves in `passes/` carry a date and differ. `compose.py` reads the clip back and stops when a pixel differs from what was drawn.

## What is its own, and what is run from elsewhere

`fire_truck.py` has the truck's measures, paint and parts. How it is rendered, cut into body and wheels, lined and shaded is
`van.py` of the delivery van, which runs the police car's, the crowd car's and the long shadow's scripts from their own
folders. Nothing of them is copied.

**The photos** are the eight of a toy, `docs/reference/toy-fire-truck-*.jpg`, taken as guidance and no blueprint (inbox #2242
in dappled-kestrel). From them are the cab, white over red, with its split windshield; the silver panel with dials behind it;
the silver end; the long ladder on a turntable; the red bar across the cab; the hoses along the edges of the box; and the
wooden ladder on the right side alone. Not from them: the toy's proportions, its chrome, its writing and number, the ladder
that reaches out beyond the nose, the tread plate on the roof and the spokes of its wheels.

**From today's drawing** are its length, width and axles, its red and darker red, the amber, now one stripe along the side where today's are
three short marks, and the gray ladder along the top.

## What differs from today's

The white, the silver and the red bar depart from the queue's item, which has each vehicle's colors and lights under "What
stays". They are from the player's photos of the toy, and are picks open to the player's overturn.

- **The cab is white over red**, with a windshield in two halves across the whole front. Today's is red all over.
- **The bar on the cab is red and lies across it.** Today's is one blue lamp at one side of the roof. `lamps.png` has both colors.
- **The ladder is light gray with dark gaps between its rungs**, and reaches from the tail to the cab's bar. From the side
  today's is a thin dark strip on the roof.
- **The end is a silver panel with two brake lamps.** Today's is red with gray lines and brake lamps in the body's own red.
- **The two windows along the box are gone**: there are lockers in their place, and the wooden ladder on the right.
- **The side is seen from above**, as the crowd's cars are: 39 pixels high where today's is 34, and 60 long in both.
- **From the front and behind, not in play, it is 57 and 56 pixels high where today's is 40**, since the one camera shows the whole of its 58
  pixels of length. In the diagonals it is 60 by 54 to 56, where today's is 49 by 42.
- **The tires stand under the body.** Today's stick out beyond both flanks in the front and the rear view, so it is 28 wide there for today's 30.
- **All eight directions are pictures of their own**, for the wooden ladder: a mirrored picture would be wrong in 75 to 107
  of about 2,100 pixels.
- **It casts a long shadow of its own shape**, where today's has two ovals. That a vehicle gets one once it is modelled is
  the reading in the record coral-hedgehog.

What stands on the ground is today's: 58 by 26 pixels, the size of the body she can touch, with the axles 16 from its middle.

## The lights

**Today's truck has no flash.** Its lamp is a blue patch in the one picture of each view, and no code changes it while the truck
drives or stands. So the new one has one state too.

**Three reds**: the body is a brownish red, the bar a bright one on white, with a dark foot, and the brake lamps a lighter orange red in dark
housings beside the silver end. At the size on screen the bar stands out first; the brake lamps show from behind and no
longer sink into the body.

## In numbers

- **Pictures**: 16 of the truck and 8 shadows, where today has 10. Before the atlas trims them that is 203 KiB and 113 KiB
  in memory, where today's are 88 KiB. The game's packer was not run.
- **Canvases**: 64 by 42 for the side (today 62 by 36), 66 by 62 for the diagonals (56 by 50), 34 by 62 for the ends (34 by 50).
- **The two directions in play**: 4 pictures of 42 KiB and 2 shadows of 28 KiB, where today's side takes 17 KiB, mirrored for the other way.
- **The road showing through a pixel inside the truck**: none at rest and at most 11 percent with the body risen, seen from the
  front. Going south-east and south-west one pixel of road shows under the end of the ladder that stands out over the tail, which is the road behind it.
- **The clip** repeats without a jump, which makes it up to 1 percent off the truck's own speed.

## Where it is better than today's, and where it is worse

From the side, which is what the game shows:

- Better: the white cab, the bar and the ladder say at a glance what it is and which end is its front. Today's reads as a red van
  with a dark strip on its roof.
- Better: it stands among the crowd's cars as one of them, with their line and their shadow.
- Worse: less of it is red. The white, the silver and the wood take much of the side.
- Worse: today's blue lamp, a mark the player knows it by, is gone in A.
- Worse: it is 5 pixels higher than today's, and hides that much more of what stands behind it.

In the views that are not in play it is no red block from the front and from behind, and its two ends differ, where today's are much
alike. Seen end on it is 57 pixels to a crowd car's 35, as tall as a car and nearly two thirds.

- In the finest render a few short stray lines stand over the front wheel and at the turntable, a fault of Blender's line
  tool. At the game's size they cannot be made out.

## Tried and left

- A dark gray bed under the ladder: too much of the truck was gray.
- The wooden ladder in plain brown on the red: a smudge. It has a dark rack behind it now.
- A lighter wood close over the stripe: the two ran together.
- A line round the bar on the cab: dotted in the diagonals.

## Not tried

- A lower camera for the side, which would bring the cab back and take the roof away: the crowd's cars are seen from 40 degrees.
- A bar that flashes, since today's does not; wheels with spokes, which are the entry busy-koala's.
- The badge at the edge of the screen that warns of it, which shows the side picture small.
- The ladder raised, the firemen, or hoses run out to the fire.
- The truck in a run of the game, at dusk, or with a caret over it.
