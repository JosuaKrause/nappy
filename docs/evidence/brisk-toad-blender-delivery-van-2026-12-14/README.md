# brisk-toad: the delivery van modelled in Blender, beside today's

Evidence for the vehicles of the events in the queue entry brisk-toad: the delivery van parked at the curb from day 1,
as one Blender model in the style of the crowd's modelled cars. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** One model gives every picture the game holds of the delivery van, in all eight directions, as long and as wide
as today's and in today's colors, seen by the camera and drawn with the line of the crowd's cars, so that the two stand on
one street. Its body is one function that other vans of its shape can be built on.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run.
Daylight only; no dusk and no blackout. None of the other vans has been built on the body.

## The one view in play

**The game shows this van heading east and no other way**, on a street from north to south too, where it lies across the
sidewalk with its nose or its tail over the curb. So `in-play.png` and the first cell of `sheet.png` are what the player
meets. The other seven are drawn because the game holds pictures for them. It never drives, so there is no clip, and
today's has its wheels in its one picture, so this one has too.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `sheet.png`: the eight directions on the game's road, today's above and the new one below, each beside one of the
  crowd's cars.
- `in-play.png`: today's and the new one heading east on the sidewalk, eight times enlarged, with a passer-by.
- `street.png`: at the size on screen, a street from west to east with a van on either sidewalk, four tiles apart where the
  game puts a pair that shuts both sidewalks straight across from each other, and one from north to south; with the new van and with today's, among the same people and cars.
- `render.png`: the model's render, finer than anything the game draws.
- `van.py`: the body of a van, and how it is rendered. `delivery_van.py`: this van's measures, paint and doors.
  `compose.py`: the sheets. `numbers.json`: what was measured.
- `delivery_van.blend`: the scene; rendered from that file a picture lacks the line round the whole van, which the script
  draws afterwards.

Footprint: 10 files, 0.8 MB.

## Making it again

Source revision: today's drawings, the crowd's cars and people, the police car, the shadows, the tiles and the scripts these
run are the ones at `272b8ea58767db70a09a6f8cb0fcf28eaf87cfce`; the three scripts are the ones beside this file, reachable
through `refs/pull/2236/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-delivery-van-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/delivery_van*.svg
blender --background --factory-startup --python-exit-code 1 --python $HERE/delivery_van.py -- \
    --out "$SCRATCH/renders" --blend "$SCRATCH/delivery_van.blend"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures and numbers byte for byte. The `.blend` and the passes Blender leaves in
`renders/passes/` carry a date and differ.

## The body, and what is the delivery van's own

`van.py` has `build(van)`, which takes a van's length, width, height, axles, hood, glass and paints and makes the hood, the
windshield, the cab doors, the box, the ribbed roof, the two doors at the back, the mirrors, the lamps and the wheels.
`on_side()` and `seam()` put a thing or a door's gap on one side, for what makes a van the one it is: the unmarked, the
riot, the ice cream and the repair van each need such a thing, since no two looks share a silhouette (the rule in the skill
cues). The moving vans cannot be built with it: today's is a truck with a cab apart from a higher box and three wheels a side,
after the player's "it only has one wheel and no cabin?" (PLAYTEST-50 5), and needs a cab, a box and a third axle of its own.
On a light paint the two folds of the hood come near to a checkerboard in the front diagonals, to be looked at first on the
ice cream van. `delivery_van.py`
puts on the sliding door with the light along its top and its handle, the rail behind it, and the plain panels on the left.
The wheels are also written apart from the body, for the vans that drive.

The pieces are made with the crowd car's script (`car.py`, rosy-dolphin); the parts, the scene and the long shadow are the
police car's (`police_car.py`), which runs `parts.py` and `shadows.py`. Nothing of them is copied.

**The reference photo** is `docs/reference/storefront-row-awnings-01.jpg`: a blue-gray panel van parked at the curb, at the
top right, seen from behind and above. From it are the plain box, the roof
lighter than the sides, the tall lamps on the rear corners, and the pale streak on the side. The amber in the lamps is today's
drawing's; the photo's are red and white, and its hood and windshield are hardly seen. The
ribs on the roof are those of the dark van at the left edge of `ice-cream-truck-at-kerb-01.jpg`.

## What differs from today's

- **The side is seen from above**, as the crowd's cars are: 35 pixels high where today's is 28, and the roof is the upper
  half of it. It is 46 long, as today's. It hides seven more rows of what stands behind it.
- **It has a hood and a leaning windshield.** Today's side has them; today's front and diagonals are a box with a flat face.
- **All the glass of the cab is dark**, in today's darkest glass color. Today's has a lighter glint in the door window; this
  one has none.
- **The sliding door is on its right side alone**, the side that shows as it heads east. The left has the cab door and two
  plain panels. Today's has the sliding door on both, and in the diagonals from the front and not from behind.
- **All eight directions are pictures of their own**, for that door: a mirrored picture would be wrong in 50 to 83 of about
  1,500 pixels.
- **The amber lamps show from every side.** Today's are on the side alone. It stands with its hazards on.
- **The two doors at the back have a window each.** Today's have one black field with a line down it, and in the diagonals
  a raised shutter over it.
- **The tires stand under the body.** Today's stick out beyond both flanks in the front and the rear view.
- **It casts a long shadow of its own shape**, where today's has two ovals. That a vehicle gets one once it is modelled
  is the reading in the record coral-hedgehog.

Today's van has no writing and no mark on it, so this one has none. Its color, its sliding door and its amber lamps are what
it is known by.

## In numbers

- **Pictures**: 8 of the van and 8 shadows, where today has 5. Before the atlas trims them that is 73 KiB and 76 KiB in
  memory, where today's are 41 KiB. The one view in play is 7 KiB of it. The game's packer was not run.
- **Canvases**: 48 by 37 for the side (today 48 by 30), 56 by 52 for the diagonals (56 by 50), 34 by 50 for the ends, as
  today's. The empty rows under the diagonals and the ends are 2, where today's are 4.

## Where it is better than today's, and where it is worse

- Better: it is one van from every side, and it is as tall beside a car as a van is, 24 to the car's 18 in the model. Today's
  side is hardly higher than the crowd's car beside it. Beside a passer-by, who is 42, it stays low, as every car in the game is.
- Better: it stands among the crowd's cars as one of them, with their line and their shadow.
- Worse: from the side the doors and the window of the cab have about half the height of the picture, so the
  cab's window is smaller than today's. The dark windshield beside it is what tells the front from the box.
- Worse: the pale hubs of today's wheels are gone, since the crowd's cars have plain dark ones.
- In the finest render a few short stray lines stand at the foot of the windshield and beside the lamps, a fault of
  Blender's line tool. At the game's size they cannot be made out.

## Tried and left

- A line round the roof and a second one under its edge: in the diagonals the two became a checkerboard.
- Lamps that stand out from the nose: going east the far one showed over the hood as a yellow speck.
- A plain roof with no ribs: from the side it read as a second wall.
- The light blue-gray glass of the crowd's cars in the windshield: it is nearly this van's paint, so the cab did not read.
- A lighter glint on the dark glass, in the windshield or in the door window: going east the windshield is a few pixels
  wide, and the glint broke it up.

## Not tried

- A lower camera for the side, which would bring the doors back and take the roof away: the crowd's cars are seen from 40
  degrees.
- Blinkers that blink, an open door, a driver, or parcels beside it.
- The van along a street from north to south, which is how the game places it and not how it is drawn.
- The van in a run of the game, or at dusk.
- The other vans.
