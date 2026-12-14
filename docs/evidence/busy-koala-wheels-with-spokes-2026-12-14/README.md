# busy-koala: muted spokes that turn, and no gap over the wheels

Evidence for the wheels in the queue entry busy-koala: the one wheel that the crowd's cars and the modelled police car
share, with five muted spokes that roll forward as the car drives, in a wheel arch that comes down to the tire. Nothing
here is in the game, in `art/` or on an atlas page.

**What the player asked for**, of the bright spokes shown before, direct quotes: "if you draw the spokes they need to be
turning. also make them a bit muted so they don't pop out as much", and "what is that extra gap above the wheels?"
(the inbox note #2264). Shown these clips, they ticked "Yes" to "Do they roll forward to your eye?" on the page of the new
models (pull request #2231, 2026-12-14).

**Claim.** A wheel that rolls on by a third of the way from one spoke to the next, once in 8 pixels of road, reads
as rolling forward at every speed the game's cars drive at, and asks for next to no more drawing than the game does
today, and for half of it on the police car. The quieter spokes read as a wheel and not as a star. With the arch closed the rim sits in the middle of the black.
**Limits.** The scenes are put together from the art as the game's code stands it, and not captured from a run. Daylight
only. Whoever made this went through the clips picture by picture and did not see them play: that the wheels read as
rolling forward rests on the step, which is always a third forward and never near half of the way, and on the pictures.

## What is in the folder

Everything is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `spokes.png`: the spokes as bright as the player saw them, muted (the pick), and more muted, on both cars, large and at
  the size on screen. `spokes-near.png`: the wheels far enlarged.
- `gap.png`: the gap over the wheels before and now, far enlarged, at rest and with the body risen a pixel.
- `eight-directions-crowd.png`, `eight-directions-police.png`: each car before and now in the eight directions, large and at
  the size on screen.
- `street.png`: one junction at the size on screen, with the new wheels and with today's.
- `street-new.webp`, `street-today.webp`: the same piece of street twice, at the size on screen and at the game's speeds,
  with the new wheels and with today's plain hubs: the far lane at 185 pixels a second, the police car at 74, the near
  lane at 130. The clips of today's cars compare the wheels and the arches: the bob of the bodies is drawn in them in the
  new, even rhythm too, and not in today's.
- `corner.webp`: a car of the crowd and the police car turning left at 60 pixels a second, enlarged.
- `driving.webp`: four speeds side by side, enlarged, today's above and the new below. Its speeds are up to 3 in a
  hundred off the game's, so that it starts over without a jump.
- `steps.png`: the three pictures a turning wheel goes through.
- `van-and-fire-truck.png`: the modelled delivery van and fire truck with the wheels they have and with these.
- `wheels.py`: the wheels, the arches and their pictures. `compose.py`: the sheets and the clips. `numbers.json`: what was
  measured.

Footprint: 16 files, 3.7 MB.

The first round, with the bright spokes still and turning at the car's true speed, and with ten spokes, double spokes and
a steel wheel, is this folder at `5999b25a72f86415e5cf726b1fdb4094c72ee0fd`.

## Making it again

Source revision: the art and the cars' scripts are the ones at `290acb2c31476386b4b80780707b513ce51444b7`; the two scripts are the ones beside this
file. Both are reachable through `refs/pull/2253/head`. Blender 5.2.5 LTS, with no window. From the repository root, with
`$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/busy-koala-wheels-with-spokes-2026-12-14
POLICE=docs/evidence/brisk-toad-blender-police-car-2026-12-14
blender --background --factory-startup --python-exit-code 1 --python $HERE/wheels.py -- --out "$SCRATCH/renders"
blender --background --factory-startup --python-exit-code 1 --python $POLICE/police_car.py -- \
    --still --out "$SCRATCH/police"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --police "$SCRATCH/police" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures, byte for byte. `compose.py` reads each clip back and stops when a
pixel differs from what was drawn. `wheels.py` runs the scripts of the crowd's car (rosy-dolphin, tiny-badger), the police
car, the van and the fire truck (brisk-toad) from their own folders. With the arches left alone its car is the installed
one to within 0.7 of 255, but for one pixel at the end of a drawn line in each of two views.

## How the wheel turns

**A wheel has three pictures, each rolled on by 24 degrees, a third of the 72 from one spoke to the next.** The eye joins a
spoke to the nearest one in the next picture, which is a third ahead, and never the one two thirds behind. Turned by the
road the car truly covers, the same wheel would flicker on the police car and seem to run backward on the crowd's cars,
since the game draws a car's picture again at most 30 times a second, on every screen.

**It takes a step once in 8 pixels of road, and that is when the car is drawn again.** A faster car's wheels turn
faster, a standing car's stand, and no speed in the game comes to more than one step a tick (that would be 240 pixels a
second). The drawn wheel turns at a quarter of the speed of a real one.

| Speed, pixels a second | Drawn again today, a second | Drawn again with these wheels, and steps of the wheel | Turns a second | Longest wait between two steps |
|---|---|---|---|---|
| 60 | 7.5 | 7.5 | 0.5 | 133 ms |
| 74, the police car | 18.5 | 9.2 | 0.6 | 133 ms |
| 130, the slowest of the crowd | 16.2 | 16.2 | 1.1 | 67 ms |
| 185, the fastest | 21.9 | 23.1 | 1.5 | 67 ms |

The game drives its cars at 60 in a turn. There it draws a car again on every tick already, 30 times a second, for its
heading; that stays as it is, and the wheels step 7.5 times.

**The drawing it costs.** Today a car of the crowd is drawn again when the bob of its body has moved by a quarter of a pixel
(`CarLook.BOB_STEPS_PER_PX`), which is 8 times in the 64 pixels of road of one bob, but unevenly: three close together and
then a wait of 15 pixels. Wheels that stepped on just those drawings would cost nothing, and limp: at 60 pixels a second
they would wait 233 ms after every fourth step. So the 8 drawings are spread evenly here, and the bob is drawn on them
too. It is as many, and at 185 one more a second, because there today's close ones now and then fall on one tick. The police car
is an event, and an event is drawn again when its bob has moved by an eighth of a pixel (`EventLook.BOB_STEPS_PER_PX`), so
it would be drawn half as often as today. The price is a coarser bob: between two drawings a body moves by up to 0.35 of
a pixel, where today it is about a quarter on the crowd's cars and an eighth on the police car. A car
that brakes below 60 settles its bob, and needs today's rule for that as well; how many drawings that adds was not counted.

**A blur for the fast cars was tried and is not shown.** Spokes smeared over a third to half of the way between two
came out as a speckled gray disc that looked no more like rolling than the sharp muted ones, for three more pictures a view.

## The spokes' strength

The spokes and the hub were `9da1a9`, a light gray. Muted, the pick, they are `73767e`, the rim round them darker in
proportion; more muted, `53555d`. The tire is `26232a` and the gaps between the spokes `131117`. At the size on screen the muted
wheel is still seen to have spokes, and to roll; with the more muted one that is hard to see from any distance.

The tire is today's, 9.6 pixels across, and its inside 7.2. Its five spokes are a pixel wide at the hub. From the side
the rear wheel starts with a spoke upright on one column of pixels, and the front wheel half a step behind, so that the
crispest of the three pictures comes to the two in turn.

## The gap over the wheels

Seen from above at a slant, what showed over the rim was the tire's face, the tire's own top, which stood 1.2 pixels out of
the body's side, and the clearance of the arch: three rows of black over the rim and one under it. Now the tire is all but
flush with the side (0.15 out), the arch comes down to 0.1 over it, and the body stands 0.88 of a pixel higher on its wheels.
From the side the wheels stay where they were in the picture, and the edge of the arch comes down to them. A small dark
bump on the far edge of the hood and the trunk goes with it, from the side and in the diagonals: it was the far side's arch,
which stuck out over the edge.

**The body still lifts over black and not over the road.** Risen by its whole pixel, in all eight directions of both cars, no
pixel that was solid lets more than 8 percent of the road through, and before the change it was 7.

**The van and the fire truck have the same gap**, from the same arch and a tire 0.9 out of the side. The same step closes it on
both, and both take these wheels as they are, the fire truck's a sixth larger with its tire. Two directions were tried.

## What each costs

Pictures of the wheels alone; memory is before the atlas packs them, with the empty edges cut off. The bodies are as many
and as large as today's.

| | Today's hubs | Turning |
|---|---|---|
| The crowd's cars | 5 pictures, 12 KiB | 11 pictures, 22 KiB |
| The police car | 8 pictures, 16 KiB | 20 pictures, 35 KiB |
| The police car, its western wheels the eastern ones mirrored | 5 pictures, 11 KiB | 11 pictures, 20 KiB |

From the front and from behind no wheel shows its inside, so those pictures need no steps.

## What the game would need

- **The crowd's car**: its five bodies and five trims rendered again, since the arch is cut out of them, and its wheels in
  11 pictures for 5.
- **The police car**: its eight bodies and its wheels, rendered from the closed model when it goes into the game.
- **Both long shadows** pressed again from the closed model. The clips lay the ones there are, which are under a pixel off.
- **The code**: the wheels' picture by the step, and a car drawn again once in 8 pixels of road, in `CarLook` and, for
  the police car alone, in `EventLook`, whose one constant serves every event that bobs, the people on foot among them.

## Not tried

- The wheels in a run of the game, at dusk or in the blackout.
- Four pictures of 18 degrees for three of 24: a finer step, a slower wheel, and a picture more a view.
- The closed arch on anything that is drawn and not modelled.
