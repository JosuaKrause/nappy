# busy-koala: the modelled cars' wheels with real spokes, beside today's plain hubs

Evidence for the wheels in the queue entry busy-koala: the one wheel that the crowd's cars and the modelled police car
share, with spokes in place of its plain dark hub. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** A wheel with five thick spokes reads as a wheel with spokes at the game's size, on both cars, from the side and
in the diagonals. Ten spokes, and five double ones, do not. Held still it costs nothing more than today's wheel. Turning,
as the game would draw it, it flickers on the police car, and on the crowd's cars it seems to run backward or to stand.
**Limits.** The scenes are put together from the art as the game's code stands it, and not captured from a run. Daylight
only. Whoever made this looked at the clips picture by picture and did not see them play, so what is said of the flicker
rests on that and on the arithmetic below.

## What is in the folder

Everything is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `today-and-the-pick.png`: today's wheel and the five spokes on both cars, going east and south-west.
- `wheels.png`: the wheels alone, twelve times enlarged: today's, five spokes, five double ones, ten, and a steel wheel.
- `kinds.png`: the same five kinds on the cars.
- `eight-directions-crowd.png`, `eight-directions-police.png`: each car in the eight directions, today's above the pick.
- `street.png`: one junction at the size on screen, with the five spokes and with today's hubs.
- `driving.webp`: both cars going east and south-west, enlarged: today's; **A**, the spokes still; **B**, the wheels turning.
- `traffic-still.webp` (A) and `traffic-turning.webp` (B): a street at the size on screen, the cars in the far lane at 185
  pixels a second, the police car at 74, the cars in the near lane at 130. The two differ in the wheels alone.
  In every clip the cars move 60 times a second, and their wheels and the bob of their bodies step 30 times a second, as
  in the game.
- `steps.png`: the six pictures a turning wheel goes through.
- `wheels.py`: the wheels and their pictures. `compose.py`: the sheets and the clips. `numbers.json`: what was measured.

Footprint: 14 files, 2.8 MB.

## Making it again

Source revision: the art, the cars' scripts and the photos are the ones at `9d8a100c7ec859c7065b8265484771f1a71a73d1`; the
two scripts are the ones beside this file, reachable through `refs/pull/2253/head`. Blender 5.2.5 LTS, with no window. From
the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/busy-koala-wheels-with-spokes-2026-12-14
POLICE=docs/evidence/brisk-toad-blender-police-car-2026-12-14
blender --background --factory-startup --python-exit-code 1 --python $HERE/wheels.py -- --out "$SCRATCH/renders"
blender --background --factory-startup --python-exit-code 1 --python $POLICE/police_car.py -- \
    --still --out "$SCRATCH/police"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --police "$SCRATCH/police" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures and the same `numbers.json`, byte for byte. `compose.py` reads each
clip back and stops when a pixel differs from what was drawn. `wheels.py` runs the scripts of the crowd's car (rosy-dolphin, tiny-badger) and of the police car
(brisk-toad) from their own folders; its `plain` wheel is the crowd car's installed one to within 0.5 of 255, and the
body and the trim it cuts beside every wheel are the installed ones to within 0.7.

## The wheel

The tire is today's: 9.6 pixels across, and its outline does not change by a pixel. What is inside it is new.

- **The inside of the tire is 7.2 pixels across where today's hub is 4.8**, three quarters of the wheel, as on the real
  cars in the photos.
- **Five spokes** 1 pixel wide at the hub and 1.3 at the rim, in a light gray, over a gap darker than the tire, with a
  dimmer rim of half a pixel round them. A lighter rim closed up with the spokes into one gray disc in the diagonals; no
  rim left a white star lying on the tire.
- **From the side the upright spoke stands on one column of pixels.** The crowd car's wheels move a tenth of a pixel
  for it inside their tires, and the police car's, whose axles stand between two columns, half a pixel toward the
  middle of the car. Unmoved, its upright spoke was two faint columns.
- **In the diagonals each wheel is held at the angle at which its spokes stand out most**, of twelve tried on the crowd's car, so the front
  and the rear wheel of a car are turned differently, as on a real one.

**What the photos gave.** `docs/reference/toy-wheel-five-double-spokes-01.jpg` (the toy police car) and
`toy-wheel-ten-spokes-01.jpg` (the toy taxi): the bright rim, the gray spokes and the dark gaps, and the two counts. In the
repository's street photos the silver and the blue car of `street-corner-crosswalk-01.jpg`, the gray SUV of
`street-corner-crosswalk-03.jpg` and the silver car of `storefront-row-souvenirs-01.jpg` have light spokes, and the insides
of their wheels reach far out. The real police car in `street-corner-crosswalk-01.jpg` has none: a black steel wheel with a small bright hubcap, which is the fifth kind here.

## The kinds, judged at the game's size

| Kind | What it looks like |
|---|---|
| Today's hub | A dark disc on a dark tire: no inside at all at the size on screen |
| **Five spokes** | Five arms from the side, four or five in the diagonals: a wheel with spokes |
| Five double spokes | From the side a paler five; in the diagonals a gray smudge |
| Ten spokes | A gray disc with a cross in it, a hubcap rather than spokes |
| Steel, a hubcap | Crisp from the side, a ring round a bright dot; in the diagonals broken specks |

**The pick is the five spokes for both cars.** The steel wheel is the one the real police car has, and the player asked for spokes of
the police car first; one wheel on every car also keeps either from standing out.

## Still or turning

A turning wheel looks the same again after a fifth of a turn, which is 6 pixels of road. **The game draws a car's picture
again on its tick, 30 times a second on every screen** (`common/physics_ticks_per_second` in `project.godot`), and in
between it only moves the car (`src/crowd/crowd_agent.gd`, the comment above `_ready()`; an event's car, in `EventInstance`, the same).
So a wheel turned by the ground covered would step 30 times a second, and that is how B shows it. From one tick to the
next it goes this share of the way to looking the same, and at a half it is as near to having gone back as on:

| Speed, pixels a second | Share, on the tick | The six pictures, tick by tick | What one gets to see |
|---|---|---|---|
| 60, a crowd car in a turn | 0.33 | 0 2 4 0 2 4 0 2 4 | Every second picture is skipped; the order is still forward |
| 74, the police car | 0.41 | 0 2 5 1 4 0 3 5 2 | A flicker: each jump is nearly half of the way, so the star keeps tipping over and back |
| 130, the slowest of the crowd's cars on a street | 0.72 | 0 4 3 1 5 4 2 0 4 | It runs backward |
| 185, the fastest | 1.02 | 0 0 0 0 1 1 1 1 1 | It all but stands still while the car races |

- **It seems to run backward from 90 pixels a second** up to 181, where it stands, and past that it creeps forward. That is
  every crowd car on a straight street: they drive at 130 to 185, and the nearer to 181, the slower
  the wheels seem to go.
- **With ten spokes it comes at half the speed**, backward from 45, so the police car's would run backward too.
- So B reads as turning on no car but, at best, one rounding a corner. **The builder's pick is A, still.**
- **A B that turns would need more than the pictures**: every moving car drawn again at every picture on the screen, which
  the comment in `crowd_agent.gd` says the crowd gave up for its cost. At 60 a second the police car's share would be 0.20 and a
  turning car's 0.17, which are small enough to follow. The crowd's cars would be at 0.36 to 0.51 even then, a flicker.
  `numbers.json` has these shares.

## What each costs

Pictures of the wheels alone, the bodies being the same either way; memory is before the atlas packs them, with the empty
edges cut off. The game's packer was not run.

| | Today's hubs | Five spokes, still | Five spokes, turning |
|---|---|---|---|
| The crowd's cars | 5 pictures, 12 KiB | 5 pictures, 12 KiB | 20 pictures, 43 KiB |
| The police car | 8 pictures, 16 KiB | 8 pictures, 16 KiB | 38 pictures, 70 KiB |

From the front and from behind no wheel shows its inside, so those pictures need no steps. The police car's western wheels
could be its eastern ones mirrored, since nothing on a wheel is on one side only: no pixel of a spoke differs, and from the side eight on the tires'
rims do, as with today's hub. Its turning wheels would then be 20 pictures and 38 KiB.

Turning also asks for work. A crowd car is drawn again when its picture changes, which on a straight street is about once
in 8 pixels of road, for its bob (`CarLook.BOB_STEPS_PER_PX`): 16 to 23 times a second at 130 to 185 pixels a second. With
turning wheels it would be on every tick, 30 times a second, but for the cars near 181, whose wheels hardly change.

## What would still have plain wheels

The delivery van modelled in Blender, and everything drawn: the ice cream van, the moving van, the repair vans, the truck
called `lorry` in the code, the riot van, the unmarked van, the army truck, the fire engine, and the crashed and burnt-out
cars. A crowd car beside any of them would have the lighter wheel of the two.

## Not tried

- The wheels in a run of the game, at dusk or in the blackout, where the light gray may stand out more.
- The same wheel on any other vehicle, or different wheels on different cars of the crowd.
- A blurred wheel for a car at speed, in place of the turning one: one more picture a view, and no flicker.
- A larger wheel. The tire is as large as today's.
