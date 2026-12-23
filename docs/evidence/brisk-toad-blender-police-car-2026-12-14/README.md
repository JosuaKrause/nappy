# brisk-toad: the police car modelled in Blender, beside today's

**The pictures here, `police_car.blend` among them, show the car with its first light bar**, one block across the roof.
`police_car.py` builds it with the bar of `../lilac-lemur-siren-lights-after-the-photos-2026-12-22/`; the script the pictures were
made with is the one at the revision below.

Evidence for the vehicles of the events in the queue entry brisk-toad: the police car that patrols from day 4, as
one Blender model made from the crowd's modelled car. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** One model gives every picture the game draws of the police car, its body and its wheels apart, in all
eight directions, at today's size on the ground and in today's colors, seen by the camera and drawn with the line of
the crowd's cars, so that the two stand on one street.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run.
Daylight only; no dusk, no blackout and no danger mark over the car. In the clip it drives straight ahead.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `sheet.png`: the eight directions on the game's road, today's above and the new one below, each beside one of the
  crowd's cars.
- `street.png`: one junction at the size on screen, with the new car and with today's, among the same cars.
- `driving.webp`: driving east and south-west at its 74 pixels a second, the body riding its bob: today's; **A**, the new
  one with its wheels held, as the game draws every car; **B**, the new one with its wheels turning.
- `parts.png`: the body and the wheels as the game would hold them, and put together at rest and risen a pixel.
- `render.png`: the model's render, finer than anything the game draws.
- `police_car.py`: the model and its pictures. `police_car.blend`: the scene it builds; rendered from that file a
  picture lacks the line round the whole car, which the script draws afterwards. `compose.py`: the sheets and the
  clip. `numbers.json`: what was measured.

Footprint: 10 files, 1.7 MB.

## Making it again

Source revision: today's drawings, the crowd's cars, the shadows, the tiles and the scripts this one runs are the ones at
`4b213fa46edcfafe26a3691418b489bbde3b44b6`; the two scripts are the ones beside this file, reachable through
`refs/pull/2235/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-police-car-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/police_car*.svg
blender --background --factory-startup --python-exit-code 1 --python $HERE/police_car.py -- \
    --out "$SCRATCH/renders" --blend "$SCRATCH/police_car.blend"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same bytes, the `.blend` left aside. `compose.py` reads the clip back and stops when
a pixel differs from what was drawn.

## What is the crowd's car, and what is its own

`police_car.py` runs three scripts from their own folders and holds no copy of them:

- `car.py` (rosy-dolphin): the body, the cabin, the windows, the lamps, the wheels, the camera 40 degrees up, the light.
- `parts.py` (tiny-badger): the street's line and steps of paint, and the cut into parts. The paint and what is
  fixed on it are then laid into one picture, since this car has one paint.
- `shadows.py` (coral-hedgehog): the long shadow, pressed from this model.

Its own are the measures (42 pixels long, the axles 11 from its middle, as today's, where the crowd's car has 45 and
12.6), the paint, the stripe, the panel on the doors, the black sill and bumpers, and the light bar.

**The reference photo** is `docs/reference/street-corner-crosswalk-01.jpg`, the one found with a police car in it among
five of the folder's street photos: white, a blue stripe from lamp to lamp, black below, and its lights on a frame across the roof over the
front seats.

## What differs from today's

- **The light bar lies across the roof**, as on a real car: blue on the car's right, red on its left. Today's lies along
  the car from the side, on the windshield from the front and the rear window from behind, and on the
  tip of the cabin in the diagonals; and its blue is on the left from the front and from behind alike, which no bar can be. So
  from the side the two lamps now stand one over the other, in a block 7 pixels wide, where today's is a strip of 20.
- **All eight directions are pictures of their own.** A mirrored one would swap blue and red: 71 to 85 of a
  picture's about 1,050 pixels would be wrong (`numbers.json`).
- **The side is seen from above**, as the crowd's cars are: 29 pixels high where today's is 23, with the roof in it. The
  canvas of the side is 46 by 30 for that, where today's is 46 by 26; the other canvases and every ground row are today's.
- **The blue on the doors shows in the diagonals too**, and a brighter stripe in the bar's blue runs on to the lamps,
  as in the photo. Today it is on the side alone. Seen from above the panel on the doors is lower than today's.
- **From the front and behind it is 26 pixels wide**, where today's is 28, since its tires stand under the body.
- **It casts a long shadow of its own shape**, as the crowd's cars do, where today's has two ovals. That a vehicle gets
  one once it is modelled is the reading in the record coral-hedgehog.

Today's car has no writing on it, so this one has none. The game draws its lights in one state, so there is one.

## The wheels

No vehicle of the game turns its wheels: each view has one picture of them, and the body rides over it. **A** is that, with
the plain hub of the crowd's cars. **B** has a light spoke across the hub, at the nearest of eight steps of half a turn to
the ground the car has covered. From the front and behind no turning can be seen, so B needs wheels for six directions
at eight steps, 48 small pictures in place of 6. Beside it the crowd's wheels would stand still.

## In numbers

- **Pictures**: 16 of the car and 8 shadows, where today has 10. Before the atlas trims them that is 111 KiB and 48 KiB in
  memory, where today's is 65 KiB. The game's packer was not run.
- **The road showing through a pixel inside the car**: at most 4 percent at rest and 5 percent with the body risen.
- **The clip** repeats without a jump, which makes it up to 1 percent slower than 74 pixels a second.

## Where it is better than today's, and where it is worse

- Better: it is one car from every side, with a roof, two doors a side and four corners. Today's diagonals have a cabin
  that tapers to the light bar, and from behind today's is the front with red lamps.
- Better: it stands among the crowd's cars as one of them, with their line and their shadow.
- Worse: from the side the light bar is a smaller sign than today's strip. At the size on screen the white and the blue
  still say what it is.
- Worse: today's dark blue on the doors reads from further away than the new panel and its stripe.
- In the finest render a short stray line stands over the front wheel going east and south-east, a fault of Blender's line
  tool. At the game's size it cannot be made out.

## Not tried

- A lower camera for the side, which would bring the doors back and take the roof away: the crowd's cars are seen from 40.
- Lights that flash, writing on the doors or a number on the roof.
- The car in a run of the game, at dusk, or with a caret over it.
- The other vehicles of the events.
