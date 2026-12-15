# brisk-toad: the crash that people stand round, its two drivers arguing

Evidence for the two drivers of the crash in the queue entry sunny-trout, and for the vehicles of the events in
brisk-toad: the crash that blocks a street from day 2, with an onlooker on each sidewalk (the row `car_accident`). The
player says of the crash that "the people from the car crash should look like they're arguing" and that "people in those
scenes should do things" (inbox #2333 in pebbly-otter). Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The two cars are the crashed ones the player said yes to (brisk-toad-sandy-wombat), only laid as this scene
lays them, on today's two solid bodies. Beside them two drivers argue, and the onlooker on each sidewalk, where today's
is, does something small. All four are the crowd's modelled walker in poses of their own. **Limits.** The pictures are put
together from the art as the game's code stands it, and not captured from a run. Whether it reads as an argument in play is
the player's to say.

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels. "North-south" is
a street that runs up the picture, "east-west" one that runs across it.

- `arguing-north-south.webp`, `arguing-east-west.webp`: one round of the argument, 9.8 seconds, today | new, enlarged.
- `street-north-south.webp`, `street-east-west.webp`: the crash on its street, today | new, at the size on screen and the
  game's speed, with passers-by and her walking through the gaps. `street-dusk.webp`: the first of them at dusk, which is
  the game's `LIGHT_DUSK` times act II's tint.
- `crash-north-south.png`, `crash-east-west.png`: one moment, today | new, enlarged and at the size on screen.
- `gap.png`: her in the gap on both streets, by day and at dusk.
- `poses.png`: every picture of each of the four, enlarged.
- `ground.png`: today's two solid bodies, where the four stand, and her beside the cars.
- `render.png`: the model's render, finer than anything the game draws.
- `scene.py`: where everything stands and who does what when, as plain numbers. `cars.py`, `people.py`: the two models'
  scripts, run by Blender, with `crash_cars.blend` and `crash_people.blend`, the second the red car's driver alone with his
  poses one after another; rendered from these files a picture lacks its lines, which the scripts draw afterwards.
  `compose.py`: the sheets and the clips. `numbers.json`: what was measured.

Footprint: 19 files, 3.8 MB.

## Making it again

Source revision: today's drawings, the cars, the walker, the mother, the tiles and the scripts these run are the ones at
`26f9d0cb7e5acc1b55827901db99b793e5d5b656`; the four scripts are the ones beside this file, reachable through
`refs/pull/PULLNUMBER/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-crash-with-people-2026-12-14
A=art/events/car_accident
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" $A.svg ${A}_b.svg ${A}_shadow.svg ${A}_vertical.svg \
    ${A}_vertical_b.svg ${A}_vertical_shadow.svg
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
run $HERE/cars.py -- --out "$SCRATCH/cars" --blend "$SCRATCH/crash_cars.blend"
run $HERE/people.py -- --out "$SCRATCH/people" --blend "$SCRATCH/crash_people.blend"
uv run python $HERE/compose.py --cars "$SCRATCH/cars" --people "$SCRATCH/people" --today "$SCRATCH/today" \
    --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures byte for byte; the `.blend` files and the passes Blender leaves in
`passes/` carry a date and differ. `people.py` stops when a sole is off the ground by more than 0.02 pixels, and
`compose.py` when the cars or the steam run over their canvas; it reads each clip back and compares it with what was drawn.

**The cars' size is one number**: `cars.py --cars 1.25` draws both a quarter larger about the middle of the wreck, people as
they are. It runs through to the sheets; the solid bodies, the place of the drivers and the steam's shape are not adjusted
by it.

## The argument

A round lasts 9.8 seconds and has three parts. The red car's driver points at the other car, pulls his hand back and points
again, points at his own and throws his arms up, while the other listens and shakes his head. Then the blue car's driver
spreads his hands, lays one on his chest, points at the red car and at the man in front of him, who has folded his arms and
shakes his head. Then both at once, and a moment's rest. Each step of a gesture holds between 0.15 and 0.8 seconds; nobody
touches anybody.

- The red car's driver has 7 pictures and the blue one's 8; those that point at a car are drawn for each street, since the
  car lies elsewhere, and the rest serve both. He leans and puts a foot forward as he points; the soles stay on the ground.
- The one with the phone holds it up, follows to the left and the right and looks at the picture; the other has a hand to the
  mouth, shakes the head and moves the hand to the cheek. 4 pictures each, for each street, and long holds, so that the
  eye goes to the two on the road. Their rounds last as long as the argument.
- The coats are the crowd's, the phone's the gray-blue of today's two onlookers; the blue car's driver has a lighter green than
  the crowd's, which sank into the road at dusk.

## Where the two stand, and whether she can walk through them

On the carriageway at the end of the wreck, face to face, 27 pixels apart (`ground.png`). Counted from the event's spot, the
red car's driver stands 26 pixels to the right and 21 up the picture on a north-south street, the blue car's 1 to the left and
23 up; on an east-west street they stand 59 and 32 to the right and 13 and 11 down. The carriageway ends at 32 on either
side, so neither stands in a gap.

**Today's bodies alone would let her walk through both**: the solid ground is two circles of 14 pixels' radius under the
cars, and the drivers stand outside it. She would have to leave the sidewalk for it, along the road beside the wreck, where
the crash's field already charges her in full. **Proposed for the build:** a solid circle of 6 pixels' radius under each. It
ends at the curb on a north-south street and 13 pixels short of it on an east-west one, so nobody who is on a
sidewalk with her whole body meets it, and both gaps stay open. Only cutting the corner half on the road, close past the red
car's nose on a north-south street, would end at his feet. It needs code: a piece of a body (`BodyPiece`) has an offset across the street and none along it.

**The cars reach further along the street than their bodies**, as today's do on an east-west street. The new ones cover
about 52 pixels of the picture on a north-south street and 74 across on an east-west one, where the two circles cover 28, so
she could stand in a trunk. On a north-south street the blue car's rear stands 8 pixels over the curb, today's 4. Today's bodies are kept here; a longer body for each car is the same missing offset.

## The cars and the steam

The red car is near and to the right, the blue one far and to the left, each on the right of its road, as today's colors lie.
Their left front corners are locked, each car turned 20 degrees out of its lane. One scene turned a quarter serves both streets.

**The steam is the crashed cars' and not today's two puffs**: white balls rising behind the red car's hood, in two pictures
that take turns every 1.2 seconds, today's beat. Today's puffs are gray and flat and hang beside the modelled hood.

## In numbers

| | Pictures | KiB in memory | KiB trimmed to what is drawn |
|---|---|---|---|
| Today: four whole pictures and two shadows | 6 | 234 | 167 |
| The two cars with what lies on the road | 2 | 43 | 27 |
| The steam | 4 | 85 | 3 |
| The four people | 34 | 221 | 103 |
| The cars' long shadows | 2 | 34 | 26 |
| The people's long shadows | 34 | 196 | 113 |
| **New, in all** | 76 | 579 | 272 |

Today's are counted whole. The game draws the scene from cut-out spans of them and keeps the whole ones for the glow
and the badge; those cuts are not counted, and neither is what the new scene would need for its own glow and badge.

**What the game would need.**

- **Layers.** The road with its glass, the two cars and the long shadows of the cars stand still. The steam changes every 1.2
  seconds. Each of the four people steps through a row of (picture, for how long), and their shadow with them. Today one layer
  swaps between two pictures on one beat, so the rows are new code.
- **Depth.** Every person is a piece of its own, sorted at its feet, and so are the cars, at the middle of the wreck. Today the scene is cut into
  one slice for each tile of the street's width, which would put a driver and the car behind him in one slice. Whoever's feet
  are lower in the picture is in front, her included: on the near sidewalk of an east-west street she passes behind the one
  with the phone, and on the road she could pass between a driver and the cars.
- **An anchor of its own.** The new scene reaches below the event's line on a north-south street, where today's picture ends on it.
- **Long shadows**, not mirrored, since they fall one way; only the crowd and the modelled people lay them today. Without
  them the new scene is 40 pictures and 349 KiB, 133 trimmed.

## Where it is better than today's, and where it is worse

- Better: the crash has a story. Two people quarrel over it, and the arms read from the other sidewalk.
- Better: the cars are the ones that drive in the next street, and today's two onlookers, the same man twice, are two people.
- Worse: today's two cars side by side are told at once. Here the red hood and the steam stand in front of the blue driver's
  legs on a north-south street, and he covers the blue car's tail on an east-west one.
- Worse: at dusk the steam and the two faces carry the scene; the trousers sink into the road.
- Worse: more to look at beside a danger. The onlookers are quiet for that reason, and the argument has a rest in it.

## Tried and left

- Both raising their arms at the same moment: the two hands met in the picture and read as a high five. One points while the
  other throws his arms up, and their pictures never share more than 3 pixels.
- The drivers 23 pixels apart: the raised arm crossed the other man's face.
- The arms thrown straight up, which crossed his own face from the side; hands on the hips, which could not be read; the phone
  in the right hand, which hid the face. The chests are turned toward the viewer for the same reason.
- The cars further apart, closer, and turned by 12, 25 and 30 degrees: they read as parked, or as one heap.
- The crowd's dark green for the blue car's driver, which sank into the road at dusk.
- A thin line of steam, which read as a string of beads.

## Not tried

- Any of it in a run of the game, and with the danger marks, the glow and the badge over it.
- The drivers without bodies or with them, walked into.
- Larger cars beside these people, but for the one check that the number works.
