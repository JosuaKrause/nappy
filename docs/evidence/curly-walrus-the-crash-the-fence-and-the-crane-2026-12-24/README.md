# The crash, the works fence and the crane, modelled

For the queue entry curly-walrus, step 4. The player: "in the end nothing in the game should be flat -- everything should have a blender
model for it" (inbox #2736 in amber-marten). Nothing in the game changes here.

**Claim.** Each thing stands on the streets as wide as the game has them, at 25 pixels a meter, and shuts what the game's own shuts.
**Limits.** The streets, the houses, she and the light are the running game's; the new pictures are laid into it by `shots.gd` and nothing
collides with them. Day 1, daylight, seed 4242. The drawn street trees, the crowd and the day's other events are taken off for the captures.

## The crash

It is the crash of pull request #2342, whose cars the player said look good (inbox #2333 in pebbly-otter) and whose arguing drivers have their
yes (inbox #2343 in amber-lemur): the same two cars, drivers and onlookers, on the streets main has today.

**It is a crash one gets past.** `SealPlanner` lists it as a hard seal, but its row (`car_accident`) is solid at its two cars alone, and what
keeps her away is its noise. The player: "the car crash single pedestrian lane on each side is fine" (amber-lemur). So the cars shut the road
from curb to curb and both sidewalks stay open: 80 pixels on a street running up, 72 on one running across, the lower one's 16 under the roof
included. The two cars behind the barriers of a shut street are a thing of their own; there the barriers shut it, and the pictures without the
people fit it.

| Ground of the cars, in pixels | Across the street | Along the street |
|---|---|---|
| Street running up, a road of 128 | 129 | 46 |
| Street running across, a road of 96 | 83, so 7 to each curb | 71 |

The bumpers and roofs reach over the curb by up to 13 pixels, their tires do not. From #2342: the cars, their damage, all four people and the
argument, 196 pictures of 50 ms. New: the cars lit and shaded like the other things of this step, the marks of the wheels, water and oil on the
road, and the steam as a loop of 24 pictures. What lies on the road is a picture of its own (`*_road.png`), under everybody's feet.

Left again: a first layout that shut both sidewalks too, with a street lamp down on one and newspaper boxes, a mailbox and a trash can thrown
over the other. It read well, and it is against the words above.

| Picture | What it shows |
|---|---|
| `two-cars-crashed-and-their-drivers-argue-street-{across,up}.webp` | Her before it, as large as on the screen |
| `two-cars-crashed-and-their-drivers-argue-close-street-{across,up}.webp` | Three times as large |
| `two-cars-crashed-and-their-drivers-argue-moving-street-{across,up}.webp` | The argument and the steam, 9.8 seconds and round again |

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
8683f126490940af48b01af1f31530ee0de175c6. `PEOPLE` is the folder `docs/evidence/brisk-toad-crash-with-people-2026-12-14` of `refs/pull/2342/head`,
e1f63166199796c7e1ffd30a2b0dc895f1b7af64, checked out beside this one.

```bash
here=docs/evidence/curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card --samples 16
blender --background --factory-startup --threads 4 --python-exit-code 1 --python PEOPLE/people.py -- --out DIR/people --at real
uv run python $here/arguing.py --scene PEOPLE --people DIR/people
cp $here/shots.gd tests/probes/shots.gd   # and away again afterwards
SHOTS=DIR/shots PICTURES=DIR/pictures PEOPLE=DIR/people godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/shots.gd   # with CLIP=1 for the moving ones
uv run python $here/sheets.py --shots DIR/shots --out $here
```

`pieces.py`, `street.py` and `works.py` are the files of those names of `curly-walrus-what-shuts-a-whole-street-2026-12-23` (pull request
#2762), unchanged.
