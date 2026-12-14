# brisk-toad: the two crashed cars and the burnt-out cars, the crowd's modelled car damaged

Evidence for the vehicles of the events in the queue entry brisk-toad: the two cars nose to nose behind the barriers of a
closed street, and the four burnt-out cars that seal one from day 4. The queue item asks for the modelled car damaged and
not the whole one put in its place, and the player for true parts and depth first, toned down only where the picture is
seen to be noisy (inbox #2277 in sandy-heron). Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Every car here is the crowd's modelled car, cut open, furnished and bent by a script, and shuts the same ground
as today's drawing of it. The game measures a crash's shadow and place by its picture's width, and the pictures keep
today's 80 and 40; it measures a wreck by its body, whatever the picture, and the pictures keep today's 48 and 30 so that
none is stretched. **Limits.** The pictures are put together from the art as the game's code stands it, and not captured
from a run. That the four wrecks of a street are four different ones, in this order, is this folder's choice and not
something the game can do today ("What the game would need").

## Today's marks, and where each is now

| Today's drawing | The model |
|---|---|
| A red car near and a blue one behind it, nose to nose, slewed | the same two in the same two paints, each on the right of its road, so that their left halves met |
| Both fronts crushed | the sheet is folded back by 9.5 pixels on the side that was struck and by about 6 on the other, and the wheels with it |
| The red one's hood sprung, a lighter red than its roof | the same lighter red; it stands up, torn off its hinge on one side, its far corner folded over so that the dark underside shows, and the engine is under it |
| The blue one's hood buckled, its bumper hanging | the same |
| The blue one's headlamps, one lit and one dark, both drawn under the red car, so that neither is seen | down the picture the lit one shows; the dark one is in the model and shows in neither picture |
| Both windshields cracked | the blue one's is cracked, the red one's is gone, and so is the blue one's front window beside it |
| A dent like an arrowhead in each door | a crease pressed into the door on both sides of both cars; at the game's size it is a kink in the light stripe |
| White steam | two pictures of a thinner cloud |
| A bumper, a hubcap and three splinters of glass on the road | the same, with ten splinters, and water and oil under the noses |
| The wreck: charcoal, a warped hood, black empty windows, bare pillars | the same, on all four |
| A pale zigzag where its doors buckled | on the one whose doors are shut |
| Rims in black tires | bare rims and no tires, the body down on them |

## What is in the folder

Everything but the two `render-*.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `crash-across-2.png`, `crash-down-2.png`, `burnt-side-2.png`, `burnt-end-2.png`: today's beside the new ones in the two
  directions the game has, ten times enlarged and at the size on screen.
- `burnt-roofs.png`: the two wrecks whose roofs came down, the first pass beside the new one. The first pass is at
  `7552854a1ec73cfc1af0240692f448bf77a8636f`, whose pictures have these names without the `-2`.
- `crash-street-north-south-2.png`, `crash-street-east-west-2.png`: the crash in the middle of a closed street a block long,
  with the line of barrier and the sign at both mouths, among the modelled cars and walkers, by day and at dusk.
- `burnt-street-north-south-2.png`, `burnt-street-east-west-2.png`: the four wrecks across a street, the same way. Dusk is the
  game's `LIGHT_DUSK` times act II's tint.
- `steam-2.webp`: today's steam, which stands still, and the new one, which changes every 1.2 seconds.
- `render-crash-2.png`, `render-burnt-2.png`: the models' renders, finer than anything the game draws.
- `wrecks.py`: what damages a car, and what renders it. `crashed_cars.py`, `burnt_out_cars.py`: the two models and their
  pictures, and a `.blend` of each scene; rendered from that file a picture lacks its lines, which the script draws
  afterwards. `compose.py`: the sheets and the clip. `numbers.json`: what was measured.

Footprint: 20 files, 2.5 MB.

## Making it again

Source revision: today's drawings, the cars, the people, the tiles and the scripts these run are the ones at
`1a42354d1931e942585a3f12267331239387a73b`; the four scripts are the ones beside this file, reachable through
`refs/pull/2319/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-crashed-cars-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/closures/crashed_car*.svg art/events/burnt_out_car*.svg \
    art/closures/barrier_*.svg art/closures/sign_closed.svg
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
mkdir "$SCRATCH/first"
git archive 7552854a1ec73cfc1af0240692f448bf77a8636f ':(glob)docs/evidence/*-2026-12-1*/**' | tar x -C "$SCRATCH/first"
(cd "$SCRATCH/first" && run $HERE/burnt_out_cars.py -- --out "$SCRATCH/burnt-first")
run $HERE/crashed_cars.py -- --out "$SCRATCH/crash" --blend "$SCRATCH/crashed_cars.blend"
run $HERE/burnt_out_cars.py -- --out "$SCRATCH/burnt" --blend "$SCRATCH/burnt_out_cars.blend"
uv run python $HERE/compose.py --crash "$SCRATCH/crash" --burnt "$SCRATCH/burnt" --first "$SCRATCH/burnt-first" \
    --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures byte for byte; the `.blend` and the passes Blender leaves in `passes/`
carry a date and differ. `compose.py` stops when a picture has not today's width, and reads the clip back and compares it
with what was drawn.

## The models

`wrecks.py` runs the scripts of the crowd's car (rosy-dolphin), of its cut (tiny-badger), of the wheels with muted spokes
in their closed arches (busy-koala) and of the long shadow (coral-hedgehog) from their own folders; nothing of them is
copied. No photo was used: `docs/reference/` has none of a wreck. It takes the finished crowd car and

- **cuts it open** over the engine, over the trunk and into the cabin, whose windows can be taken out one at a time;
- **furnishes it**: an engine with its cover, its air filter, a battery, a radiator and hoses; two seats with headrests, a
  bench, a dashboard and a steering wheel;
- **bends it**: the sheet is divided finely and every point moved, so that what hangs on the sheet goes with it.

The crash is one scene; its second picture is that scene turned a quarter, so the two agree on every dent.

The wrecks are four cars with four fires behind them:

- **Roof sagging, all shut.** Today's charcoal, its doors buckled. Its roof is pale with ash and hangs between its rails
  like a hollow dish, 5 pixels deep, which has folded the seats under it.
- **Burned from the engine.** The hood up over a burnt engine, the front burnt to the metal and rusted.
- **Rusted through, roof fallen in.** It has stood longest. Its roof is torn across: the rear half still stands, the front
  half is down on the seats with its pillars, and between the two bare torn edges one looks into the black inside. Soot lies
  over the rust from the rear of the cabin outward, over what stands of the roof, round the rear windows and down the doors.
- **A door gone, the trunk open.** It burned from the back seat, and a little of its paint is left on the nose.

All four have no glass and no tires, stand down on their rims with one corner lower, and are black inside but for the
charred seats and the steering wheel. Soot and ash lie on the ground. Nobody is in any car.

## Where they depart from today's outline

| | Today, pixels wide and high | New |
|---|---|---|
| The crash across the picture | 76 by 36, steam included | 80 by 36, and 44 rows with the steam |
| The crash down the picture | 38 by 71, what lies on the road included | 38 by 55, the same |
| A wreck from the side | 45 by 24 | 46 to 48 by 27 or 28 |
| A wreck from an end | 30 by 38 | 25 to 28 by 35 or 36 |

- **The crashed cars are as large as the crowd's.** Today's are drawn at 0.78 of that size, with a gap between the noses;
  the new ones overlap, which is what keeps them within the 80 pixels.
- **The side shows the roof**, as the crowd's modelled cars do, since the camera looks down on it.
- **Down the picture the red car is on the right and the blue one on the left**, the other way round than today. It follows from
  turning one scene and from cars that drive on the right.
- **Down the picture the bumper, the hubcap and the glass lie beside the cars** and not below them, so the drawing is shorter.
- **They cast long shadows** pressed from the models, where today's have ovals, which the game works out from the crash's
  picture and from the wreck's body.
- The canvas of the crash across is 44 high for today's 38, and a wreck's from the side 32 for 28. Both grow upward.

**The passage is today's.** Nothing here changes what the game measures: a crash shuts its street by the barriers at the
two mouths, and a wreck by its solid circle of 24 pixels' radius, four of them 48 pixels apart across the 192 of a street.

## What moves

The steam of a crashed car stands still in the game today. The new one has two pictures for each direction, meant to take
turns every 1.2 seconds, which is the beat of the smoke over the crash that blocks a street with onlookers. One of them
standing still does as well. It rises behind the red car's hood and keeps off the hood and the cracked windshield.

## In numbers

| | Pictures | KiB in memory, before the atlas trims them |
|---|---|---|
| The crash, today | 2 | 25 |
| The crash, new, without its steam | 2 | 27 |
| Its steam | 4 | 54 |
| Its long shadows | 2 | 41 |
| A wreck, today | 2 | 11 |
| Four wrecks, new | 8 | 46 |
| Their long shadows | 8 | 34 |

The steam's canvases are nearly all empty and an atlas would trim them to the cloud.

**More directions.** A street runs north to south or east to west, and both the crash and the wrecks lie straight across it,
so the game has a use for these two directions and none for the diagonals. What it could use are the same cars from the
other side: the crash with the blue car nearest, and each wreck's other side and other end, for a street that looks less
like the last one. The models give them for nothing but the room: with their shadows, 2 pictures
and about 68 KiB for the crash, and its steam again, and 8 pictures and about 80 KiB for the wrecks.

**What the game would need.** One picture of the crash with steam baked into it takes the place of each of today's two, with no
change to the code, and so does one wreck. Three things shown here need new code:

- **Four different wrecks in a row.** The game can pick one of several pictures by a hash of the tile a thing stands on
  (`LookSpec.in_variants()`), and each wreck would pick alone: all four differ in about 9 streets of 100, two neighbors
  are alike in about 58, and all four are alike in one or two. The change is one sentence: `SealPlanner`, which
  lays the row, hands each wreck its place in the row, and the wreck draws that picture instead of one picked from its tile.
- **Steam that changes.** `ClosureMarker` draws what shut a street as one still picture and has no clock, so the steam
  has to become a piece of its own over the cars, stepped by one.
- **Long shadows.** Only the crowd and the modelled people lay one today. Both the crash and the wrecks would have to lay
  theirs in place of their ovals, and not be mirrored, since a long shadow falls one way. Without them the totals above are 75
  KiB less.

## Where they are better than today's, and where they are worse

- Better: they are the cars that drive in the next street, and what happened to them can be seen: the hood up, the engine,
  the seats, the empty frames of the windows.
- Better: there are four wrecks for one drawing, and a street shows four different ones once the code hands them out.
- Worse: today's gap between the two noses, with both jagged edges in it, tells the crash at a glance. In the new one the
  crushed fronts are behind the hood, the wheels and each other, and the hood and the steam have to tell it.
- Worse: down the picture nothing of the red car's engine is seen, since its hood stands between. The hood's lighter red, its
  slant and its dark folded corner tell it from the roof.
- Worse: at dusk the hollow in the sagging roof is a step of gray that has to be looked for; the torn roof is plain.
- Worse: a rim is 7 pixels across, so that its tire is gone can be told by the gap over it and the low body, not by the rim.
- At dusk the darkest two wrecks nearly sink into the road, as today's does.

## Tried and left

- Blender's own lines, which the crowd's car has: on a body that is cut and bent they ran astray over the sheet. The
  script finds the folds itself, at the same 40 degrees and the same width.
- Rust, ash and paint in patches all over: at once a camouflage pattern. Now no wreck has more than one border between two
  colors: rust over the front of the one burned from the engine, paint on the nose of the one with the trunk open, soot
  round the rear of the rusted one's cabin, and on the shut one a pale roof on a dark body.
- Seat frames that show, which read as two characters side by side from an end. The charred stuffing lies over the bars now,
  close to the black behind it.
- A roof that came down whole and as a smooth sheet, in the first pass: at the game's size it was an ordinary roof, and the
  rusted wreck a parked brown car.
- A torn edge with even points, which from an end read as a row of teeth. It has a few long rips now.
- The red hood in the roof's own red, all of one piece: down the picture the red car read as one long whole car. And its near
  corner folded over instead of its far one, which took away the upright edge that tells the crash across the picture.
- Rings of wire from the burnt tires round the rims, which read as flat tires.
- A hood half open, which hid the engine; and a large cloud of steam, which hid the hood and the windshield.
- A door hanging open, for which the 30 pixels of an end view have no room. The door is gone instead.

## Not tried

- Any of it in a run of the game, and the steam changing among moving people.
- The crash that blocks a street with onlookers (`art/events/car_accident*.svg`), a picture of its own that still has two of the old
  cars in it. These models could stand in it.
- The wrecks smoking.
