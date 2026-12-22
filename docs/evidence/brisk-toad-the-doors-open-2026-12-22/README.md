# The doors of the vehicles that let somebody out

For the queue entry brisk-toad (the record brisk-toad-leafy-hedgehog). The player (inbox #2614): "In general when people exit from the
cats do we open the doors or no? I remember we did that for the unmarked van but we don't do it for the fire truck. We should
be consistent there", and of the firefighters' first clip: "It was different because all of them were existing at the back but now
one is existing in the front".

**Claim.** The fire truck, the police car, the riot van and the unmarked van each open the door somebody comes out through, in five
pictures, at the size of the people. In the firefighters' arrival the one man who gets out toward the viewer comes through a door that
opens and shuts; the others get out behind the truck and need none. **Limits.** Nothing here is in the game. The vehicles, their doors and the
men are laid over pictures of the running game by a script. Daylight only. Nothing measures how it plays.

| File | What it shows |
|---|---|
| `arrives-close.webp` | The arrival's men getting out, the driver through his door, three times as large |
| `arrives-1.webp`, `arrives-2.webp` | The whole arrival, 11.3 seconds in two files, at the size on screen |
| `police-car.webp` | The police car stops, lets its man out, he runs to her and back, gets in, and it drives on; the size on screen |
| `doors-side.png` | Each vehicle from the side: shut, half open, open, and somebody beside the open door; the size on screen and twice as large |
| `doors-ends.png` | The same heading down and up the screen, with the doors of both sides |
| `patches.zip`, `doors.json` | The doors as the game would take them, and where each is laid |
| `counted.json` | What they cost |

## The doors

| Vehicle | Doors | How | Modelled before |
|---|---|---|---|
| Fire truck | two a side, front and crew's | turn on their front edges | painted on |
| Police car | the front one on either side | turns on its front edge | not there at all |
| Riot van | one a side | slides back | open on the right, heading east |
| Unmarked van | one a side | slides back | open on both sides, in every heading |

- **A door is a patch over the shut vehicle**, wheels and all: `<vehicle>_<heading>_<side>_<door>_<1 to 5>.png`, the last one open.
  `doors.json` has each patch's corner, counted from the corner of the shut vehicle's picture, and its size. In `fire_truck_manned/` two men sit
  in front, for the front door while it opens; once it is open the seat is empty.
- **Four headings**, along the streets; from the side only the near door.
- **The cost**: 150 patches for the four vehicles take 1.2 MiB of a page in memory and 0.18 MB on disk; the ones with the two men, if they are
  wanted, up to 0.27 MiB more. The riot van's and the unmarked van's are the largest, since a leaf that slides changes the most.
- **A patch cannot take away what the shut vehicle covers**: in 59 to 124 pixels over all of a vehicle's pictures, at its outline, the shut
  one shows through.

## What looks weak

- Heading up or down the screen the vans' sliding doors are a strip a few pixels wide: they hardly tell that the van is open.
- The police car's door is 14 pixels wide and its man 18: beside the car, which stays 3.3 m long, he is large for it.
- A man in front of an open door hides most of it.
- The long shadow stays the shut vehicle's: a leaf that stands out casts none of its own.
- In `police-car.webp` the man's run and way back are laid by the script and not the game's.

## Make it again

The game and its art are at `363acaf8e5b49e15d51efa1f9e8b278623f82df6`, the house and its fire of the arrival at `3e1abb60d6dff94dae85d8b4aad5734263ecf163`
(`docs/evidence/crisp-toad-the-fire-in-the-new-fronts-2026-12-22/`, on the branch `art-the-fire-in-the-new-fronts-windows`), the scripts here at the
head of the pull request that adds this folder. Blender 5.2.5. From the root of a checkout with `docs/evidence/`, with `RUN`, `PATCHES`, `CAR` and `OUT` folders
outside the repository, `MEN` the arrival's `men.zip` and `shadows.zip` unpacked and `STREET` the pictures of the street, made as that folder's README says:

```bash
here=docs/evidence/brisk-toad-the-doors-open-2026-12-22
blend() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
for v in fire_truck police_car riot_van unmarked_van; do blend $here/doors.py -- --vehicle $v --out RUN/$v; done
blend $here/doors.py -- --vehicle fire_truck --seated both --out RUN/fire_truck_manned --step 0 --step 1 --step 2 --step 3 --step 4
blend $here/police.py -- --out CAR
uv run --with numpy==2.3.5 python $here/patches.py --renders RUN --out PATCHES
uv run python $here/sheet.py --renders RUN --patches PATCHES --men MEN --out OUT
uv run python $here/arrival.py --doors PATCHES --loops art/illustrated/front-fire --street STREET --men MEN --out OUT
uv run python $here/arrival.py --doors PATCHES --police CAR --street STREET --out OUT
```

The renders take about ten seconds a picture.
