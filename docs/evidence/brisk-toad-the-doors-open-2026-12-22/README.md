# The doors of the vehicles that let somebody out

For the queue entry brisk-toad (the record brisk-toad-leafy-hedgehog, which has the player's words in full). The player: "In general when
people exit from the cats do we open the doors or no? I remember we did that for the unmarked van but we don't do it for the fire truck. We
should be consistent there"; of the firefighters' first clip, "It was different because all of them were exciting at the back but now one is
exciting in the front", corrected by them to "*car *exiting"; and "Yeah the person can simply appear (no growing or fading) if the door is
open" (inbox #2614 in merry-alpaca). Of two ways a door on hinges may open, "Police door a looks better", the one with nothing between shut
and open; of the vans' sliding doors, "They need to be faster too though"; of one that took 0.3 seconds, "the sliding door needs to move faster"
(inbox #2635); "In both fire truck clips the driver disappears (from the seat)
with a gap before they reappear standing" (inbox #2623 in merry-alpaca); and, of the riot van's clip, "can they both appear at the
same time?" and "also the door should close before they start running" (inbox #2659 in silky-bison); and "in general doors
should close immediately after the person appeared" (inbox #2673; the record minty-squirrel has both).

**Claim.** The fire truck, the police car, the riot van and the unmarked van each open the door somebody comes out through, at the size of
the people. In the firefighters' arrival the one man who gets out toward the viewer sits behind his open door until the picture in which he
stands outside; the others get out behind the truck and need no door. The riot van's two men are there in the same picture, side by
side. A policeman has his hand up from the picture he is first seen in until he runs, a second later. Each door begins to shut
in the picture in which somebody is first seen outside, or first gone into the vehicle, and is shut before anybody runs or
walks off. Which picture of a door shows in each picture of a clip is what `src/events/data/vehicle_door.gd` answers, asked in
Godot.
**Limits.** Nothing here is in the game. The vehicles, their doors and the men are laid over pictures of the running game by a script.
Daylight only. Nothing measures how it plays.

| File | What it shows |
|---|---|
| `arrives-close.webp` | The arrival's men getting out, the driver through his door, three times as large |
| `arrives-1.webp`, `arrives-2.webp` | The whole arrival, 11.3 seconds in two files, at the size on screen |
| `police-car.webp` | The police car stops, lets its man out, he runs to her and back, gets in, and it drives on; the size on screen |
| `unmarked-van.webp` | The same with the unmarked van and its sliding door, the police car's man standing in for its own |
| `riot-van.webp` | The riot van slides its door open, its two men are there together with a hand up, the door shuts, and they run; the size on screen |
| `doors-side.png` | Each vehicle from the side, shut and open, the sliding doors on their way too, and whoever gets out beside the open door, the riot van's two men both, the policemen with their hand up, as in the first picture they are seen in; the size on screen and twice as large |
| `doors-ends.png` | The same heading down and then up the screen: the fire truck and the police car with the doors of both sides, the vans with the doors at their back |
| `arrival.py`, `ask_doors.gd`, `ask_doors.tscn` | What makes the clips, and the scene in which it asks the rule of the doors |
| `patches.zip`, `doors.json` | The doors as the game would take them, and where each is laid |
| `counted.json` | What they cost, by folder of `patches.zip` |

## The doors

| Vehicle | Doors | How | Pictures of one | Modelled before |
|---|---|---|---|---|
| Fire truck | the front one on either side | turns on its front edge | open | painted on |
| Police car | the front one on either side | turns on its front edge | open | not there at all |
| Riot van, heading across | one a side | slides back in 0.15 seconds | three, the last open | open on the right, heading east |
| Unmarked van, heading across | one a side | slides back in 0.15 seconds | three, the last open | open on both sides, in every heading |
| Both vans, heading up | the two at the back | turn on their outer edges | open, both together | shut |
| Both vans, heading down | the same, hidden by the van | | none | |

- **A door is a patch over the shut vehicle**, wheels and all: `<vehicle>_<heading>_<side>_<door>_<n>.png`. `doors.json` has each patch's
  corner, counted from the corner of the shut vehicle's picture, and its size. The two doors at a van's back are one patch, `both_back`.
- **Who sits in the fire truck is a patch too**: `fire_truck_manned/fire_truck_<heading>_seated.png`, laid over the empty truck, in all
  eight headings but north, where nobody is seen. The front doors there are laid over that; a door that is not in that folder is the same
  with two men in front as with nobody and is in `fire_truck/`. The two men wear the helmet and the coat of
  those who stand outside and sit 5.5 pixels lower than in the truck's approved pictures (`models-driven/` of
  `brisk-toad-a-larger-fire-truck-2026-12-21`), whose red caps and brown coats made the driver look like somebody else. Nothing but what one
  sees through the glass and the open door differs. In the other three vehicles one sees nobody.
- **Four headings** for a door, along the streets; from the side only the near one.
- **Why the vans open at the back on a street running up**: their sides are seen edge on there. The sliding door open was a strip a few
  pixels wide, nearly the same as shut; drawn 9 px out from the side it read as a rod beside the van. The room behind the back doors is
  the one their models have, lit from the open doors in the unmarked van and evenly in the riot van.
- **The cost**: 35 patches take 0.24 MiB of a page in memory and 0.04 MB on disk, the two vans' fourteen 0.13 MiB of it: a door that
  slides has three pictures, and each is as large as the opening and the door beside it together. A few pixels that changed apart from a door,
  the noise of two renders, are left out of its patch, or they would stretch it to twice its size (`counted.json` has how many).
- **A patch cannot take away what the shut vehicle covers**: in up to 36 pixels over all of a vehicle's pictures, at its outline, the shut
  one shows through (`counted.json`).

## What looks weak

- Heading down the screen nothing tells that a van is open: its men come out from behind it, which no picture here shows.
- Heading up the screen a man in front of the open back doors hides about half of the opening.
- The police car's door is 14 pixels wide and its man 18: beside the car, which stays 3.3 m long, he is large for it.
- A man in front of an open door hides most of it.
- A door is seen open with somebody outside it in one picture only: a door on hinges is shut in the next.
- The riot van's two stand 28 px apart, more than its sliding door's opening is wide (24 px), so each has 7 of his 18 px
  before it.
- Of the seated men one sees little: a helmet, a chin and a coat, cut by the window's edge and by the glare on the glass.
- The long shadow stays the shut vehicle's: a leaf that stands out casts none of its own.
- The police car's lamps are dark in its clip; in the game they flash from the moment it stops until its man is back in.
- In `police-car.webp`, `unmarked-van.webp` and `riot-van.webp` the men's run and way back are laid by the script and not the game's.

## Make it again

The game and its art are at `363acaf8e5b49e15d51efa1f9e8b278623f82df6`, the house and its fire of the arrival at `3e1abb60d6dff94dae85d8b4aad5734263ecf163`
(`docs/evidence/crisp-toad-the-fire-in-the-new-fronts-2026-12-22/`, `refs/pull/2620/head`), the scripts here at the head of the pull request
that adds this folder (`refs/pull/2622/head`). The clips and the two sheets are of `arrival.py`, `sheet.py` and
`vehicle_door.gd` at `33a27426bc260679f4c7ef2bb7413de8fffbddf4` (`refs/pull/2671/head`), from the same renders, street and men; only the police car
is rendered again, with the lamps of `../lilac-lemur-flashing-lights-2026-12-22/` (the scripts at
34ce93ad6627080aa7b4c8197357b593aab58970, `refs/pull/2678/head`), and with it its clip, the two sheets and its patches.
Blender 5.2.5. `arrival.py` runs Godot to ask the rule (`GODOT` names the binary where `godot` is not on the path), in a
checkout that has been imported once. From the root of a checkout with `docs/evidence/`, with `RUN`, `PATCHES`, `CAR`
and `OUT` folders outside the repository, `MEN` the arrival's `men.zip` and `shadows.zip` unpacked and `STREET` the pictures of the street,
made as that folder's README says:

```bash
here=docs/evidence/brisk-toad-the-doors-open-2026-12-22
van=docs/evidence/brisk-toad-unmarked-van-real-size-2026-12-21/models/1.00/unmarked_van
riot=docs/evidence/brisk-toad-riot-van-real-size-2026-12-21/models/1.00/riot_van
aslant="--view south-east --view south-west --view north-west --view north-east"
blend() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
for v in fire_truck police_car riot_van unmarked_van; do blend $here/doors.py -- --vehicle $v --out RUN/$v; done
blend $here/doors.py -- --vehicle fire_truck --out RUN/fire_truck --step 0 $aslant
blend $here/doors.py -- --vehicle fire_truck --seated --out RUN/fire_truck_manned
blend $here/doors.py -- --vehicle fire_truck --seated --out RUN/fire_truck_manned --step 0 $aslant
blend $here/police.py -- --out CAR
uv run --with numpy==2.3.5 python $here/patches.py --renders RUN --out PATCHES
uv run python $here/sheet.py --renders RUN --patches PATCHES --men MEN --out OUT
uv run python $here/arrival.py --doors PATCHES --loops art/illustrated/front-fire --street STREET --men MEN --out OUT
uv run python $here/arrival.py --doors PATCHES --police CAR --street STREET --out OUT
uv run python $here/arrival.py --doors PATCHES --police $van --van --street STREET --out OUT
uv run python $here/arrival.py --doors PATCHES --police $riot --riot --street STREET --out OUT
```

The renders take about ten seconds a picture.
