# brisk-toad: the unmarked van modelled in Blender, with a body of its own

Evidence for the vehicles of the events in the queue entry brisk-toad: the unmarked van that drives up from day 8 and
lets out the man who takes a passer-by, or comes for her. The player wants it and the delivery vehicles to "use different
models" (inbox #2292 in teal-magpie). Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** One model gives every picture of the van, in eight directions, with its door shut and open and its wheels
apart, on today's 46 by 26 of ground. Its outline is neither the delivery van's nor the boxy delivery truck's.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. How
fast it is told apart while walking has not been tried. No danger mark, no man at the door, no blackout.

## The door, as the game has it

Today's drawing has its side door open all the time, driving and standing: a black field on whichever side a heading
shows, east, west and the four diagonals. From the front none is seen; from behind two black rear windows are. The man
gets out on her side, so either side can be the one. The model therefore has a sliding door on both, and each can be opened.

| Heading | Whose door is seen | If she is on the far side |
|---|---|---|
| east, south-east, north-east | the right one | it is hidden behind the van, and the shut picture serves |
| west, south-west, north-west | the left one | the same |
| south, north | neither face on; the open one stands out 1.7 pixels at the edge | a picture for each side |

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `today-and-new-straight.png`, `today-and-new-aslant.png`: today's beside the new one in eight directions, its door shut,
  ten times enlarged and at the size on screen.
- `door-open.png`: east and west, today's, the new one shut, and the new one open.
- `told-apart.png`: the van coming and going on the road and the two delivery vehicles on the sidewalk, at the size on
  screen, by day and at dusk, and the three as black shapes. Dusk is the game's `LIGHT_DUSK` times act III's tint.
- `driving-up.webp`: today's and the new one drive up at 130 pixels a second and stop; the new one's door slides open and
  shut; both drive off.
- `parts.png`: the body and the wheels as the game would hold them, at rest, risen a pixel, and with a door open.
- `render.png`: the model's render, finer than anything the game draws.
- `unmarked_van.py`: the model and its pictures. `unmarked_van.blend`: the scene with the right door open; rendered from
  that file a picture lacks the line round the whole van, which the script draws afterwards. `compose.py`: the sheets and
  the clip. `numbers.json`: what was measured.

Footprint: 12 files, 1.9 MB.

## Making it again

Source revision: today's drawings, the two delivery vehicles, the cars, the people, the tiles and the scripts these run are
the ones at `8cf3e7a7cefc1dd53d514a9a1533a260ff35ce5b`; the two scripts are the ones beside this file, reachable through
`refs/pull/2309/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-blender-unmarked-van-2026-12-14
BOXY=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/unmarked_van*.svg
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
run $BOXY/plain_van.py -- --out "$SCRATCH/plain"
run $BOXY/boxy_truck.py -- --out "$SCRATCH/boxy"
run $HERE/unmarked_van.py -- --out "$SCRATCH/renders" --blend "$SCRATCH/unmarked_van.blend"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --plain "$SCRATCH/plain" \
    --boxy "$SCRATCH/boxy" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures and numbers byte for byte; the `.blend` and the passes Blender leaves in
`renders/passes/` carry a date and differ. `compose.py` reads the clip back and stops when a pixel differs from
what was drawn.

## The model

`unmarked_van.py` runs the delivery van's `van.py`, which gives the camera 40 degrees up, the light, the steps of color,
the cut into body and wheels and the long shadow, and through it the scripts of the police car and the crowd's car.
Nothing of them is copied, and the body is none of theirs.

No photo was used: `docs/reference/` has no van of this kind. It is an old American cargo van as such vans are built,
on the measures and the paints of today's drawing.

- The hood stands out in front of a raked windshield, with round lamps, a plain grille set into the front and steel bumpers.
- The cab has one window a side; behind it the sheet is closed, with shallow pressed panels.
- The two doors at the back have hinges, one handle and no window, where today's shows two black ones. The plate is a
  plain dirty one, with nothing on it.
- Plain steel wheels with five holes, standing close in their arches (as busy-koala's).
- Dents cut out of the sheet, rust at the sills and the arches, and a filler flap, not the same on both sides.
- Behind the sliding door is a room: a ridged floor, ribs, the boxes over the wheels, the wall behind the seats, and one
  bench. The daylight lies on the floor by the sill and fades inward. Nobody is in it and nothing else.

## Where it departs from today's outline

The ground stays 46 by 26. What stands over it is not the same:

| Heading | Today, pixels wide and high | New |
|---|---|---|
| east, west | 48 by 29 | 46 by 31 |
| south-east, south-west | 49 by 42 | 50 by 43 |
| north-east, north-west | 49 by 42 | 50 by 38 |
| south | 30 by 40 | 30 by 41 |
| north | 30 by 40 | 30 by 34 |

- **The side shows the roof**, as the crowd's modelled cars do, since the camera looks down on it.
- **From behind it is lower than today's**, since the far end of it is the hood and not a roof.
- The mirrors stand 2 pixels out on either side of the 26, as today's do, and an open door 1.7.
- It casts a long shadow of its own shape, where today's has two ovals.

## In numbers

| | Pictures | KiB in memory, before the atlas trims them |
|---|---|---|
| Today, bodies and wheels | 10 | 83 |
| New, shut bodies | 8 | 70 |
| New, wheels, three steps in six directions and one each for south and north | 20 | 184 |
| New, standing with a door open, body and wheels in one | 10 | 84 |
| New, long shadows | 8 | 70 |
| If the door is to slide in the game: four steps for each picture with an open door | 40 | about 340 |

- **A mirrored picture would do for the west**: at the game's size the dents and the rust are too faint to count, and at most
  11 of about 1,280 pixels differ by more than a tenth of the full range, where the plate at the back changes sides. That
  would leave 5 bodies, 11 wheels and 6 open doors. The shadow falls one way and needs its eight.
- **One set of shadows serves both states**: an open door changes at most 22 of about 1,100 pixels.
- Heading east the van is 31 pixels high, the delivery van 35 and the boxy truck 43.

## Where it is better than today's, and where it is worse

- Better: its shape says what it is, from the side and in the four diagonals, where the step from the hood up to the roof or
  the low end shows in the outline. Neither delivery vehicle has it.
- Better: the open door shows a room, and the door itself standing back along the side.
- Worse: today's door is a bigger and blacker hole, and reads from further away. The new one is 11 pixels wide and 10 high
  from the side, since the roof takes the upper half of the picture.
- Worse: while it drives, the dark hole of the open door is gone, which is what tells today's from a delivery van. Its
  shape and its dark paint have to do that until it stands.
- Its paint is close to the asphalt, as today's is. By day the line round it and the lamps carry it. At dusk they darken
  too: in `told-apart.png`, going west, the contrast of the side to the road falls from 1.11 to 1.04 and that of the roof
  from 1.4 to 1.15, so it is harder to see there than by day.
- Heading south and heading north its outline is a plain box, nearly the delivery van's and 4 and 5 pixels lower. There the
  dark paint and the height have to do it. The game draws a delivery vehicle heading east only.
- The dents can be made out in the large render and hardly in the game.

## Tried and left

- A taller body with a shorter hood, 32 pixels high from the side: nearer to the delivery van's shape, and no longer low.
- A room lit further in: from the side it came out pale, lighter than the paint round it.
- The line tool's fold lines on the body, as the delivery van has: with the dents and the pressed panels they ran into a brown
  mesh at the game's size. The folds that count are thin bars on the sheet.
- Deeper pressed panels behind the cab, which read as windows.

## Not tried

- The van in a run of the game, the man getting out at the new door, or a danger mark over it.
- A lower camera for the side.
