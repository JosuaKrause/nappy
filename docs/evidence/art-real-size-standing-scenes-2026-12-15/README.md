# Real size, the standing scenes

Every modelled vehicle that stands at the curb or in the road as a scene, at the size it has in the game today and at
real size, on today's streets and on those of plan Q, with people walking by, as clips. The player asked to see "all
objects we did so far in their new size with animation" (inbox #2336) before the plan for the game is built. Nothing
in the game, in `art/` or on an atlas page changes.

**Claim.** Each clip shows one object at real size, 1.9 times today, rendered from its own model and not enlarged, on a
street running across and on one running up, beside the same object at today's size on today's streets, with somebody
of the crowd and the parent with the stroller at their own size, at 30 pictures a second and the game's speed. What
shuts a sidewalk stands where the signed plan of the real-size streets puts it
(`docs/todo/2026-12-14-golden-pelican/plan.md`, its sections 5 and 6), but for the repair van ("Where each stands").
**Limits.** The scenes are put together from the models' pictures as the game would stand them, and not captured from a
run: the game has no street of plan Q yet. The people walk by a script of this folder. Daylight only. The barriers that
close the crash's street are not drawn. With all its colors a clip can come to over
the 1 MB a file may have, so nearly equal colors are drawn as the commonest of them, and no color anywhere in a clip is
moved by more than this, of 255 in its red, green or blue: 6 in the ice cream truck's and the crash's, 2 in the repair
van's, 1 in the delivery van's, the boxy truck's, the moving vans' and the backing truck's, none in the burnt-out cars'
(`numbers.json`, "colors"). Her coat stays brick red and the yellow line yellow, in a vehicle's shadow too.

## The clips

Above in each, a street running across; below, one running up. At the left today's size on today's street (a road of 64
both ways), at the right real size on plan Q (a sidewalk of 64 everywhere, a road of 64 across and of 96 up).

| Clip | What it is, and what moves |
|---|---|
| `delivery-van-2.webp` | The delivery van on the sidewalk, shutting it. The parent comes along that sidewalk and stops before it; somebody of the crowd walks by on the other |
| `boxy-delivery-truck-2.webp` | The boxy delivery truck, the same way |
| `ice-cream-truck-2.webp` | The ice cream truck, shutting its sidewalk as the van does. She walks by on the other sidewalk, as its jingle makes her (`_ice_cream_van()`: crossed away from, fine from across the street), and so does somebody of the crowd, the other way |
| `repair-van-2.webp` | The repair van and its open manhole, the worker rising out of the hole to his hips and sinking back to his hat. The parent stops before the site |
| `moving-vans-2.webp` | The pair, one on each sidewalk, each heading the way its own lane goes; she walks between them in the road, somebody of the crowd comes up to one and stops |
| `backing-truck-2.webp` | The truck that backs into a building, on a street running up alone: across the road, it reverses over the sidewalk with its wheels rolling back, and stands. **Where it stands at real size is an open question to the player**; the clip shows the first of its four options. Five seconds |
| `crashed-cars-2.webp` | The two crashed cars in the middle of the road, their steam taking turns every 1.2 seconds. She passes on the lane it leaves her and stops beyond it; then somebody of the crowd passes on the other side |
| `burnt-out-cars-2.webp` | The burnt-out cars sealing a street, four today and three at real size. She and somebody of the crowd come up to them and stop |
| `contact-sheet-2.png` | Every object at real size from the side, each beside somebody of the crowd standing |

## Where each stands

Every number is in pixels of the ground, in `numbers.json` for every street; a street running across is seen at 0.643
of the depth of what lies across it, since the camera looks down at 40 degrees.

- **Today** each stands where the game stands it: a parked vehicle with its middle 16 in from the curb (`AT_THE_KERB`) and
  its nose the way the lane beside it goes (`PlanBuilder.parked_heading()`, #2344): west on the sidewalk above a street
  running across and east on the one below, down the screen on the sidewalk at the left of a street running up and up the
  screen on the one at the right. The burnt-out cars lie across the street, 48 apart. The game never moves the backing
  truck, and stands it on streets running up alone (`RowGround._wants_this_side()` asks for a wall to its east or west),
  so a street running across is left empty at both sizes.
- **At real size a parked vehicle heads the same way, and what shuts a sidewalk stands by the plan's rule** (5.1): the ground
  it stands on at the curb line if that leaves less than the 28 she needs toward the house, otherwise in the middle of the
  sidewalk, as the player asked of the van (inbox #2336). Mirrors and roofs may hang over the curb.

  | | Across: left toward the curb / the house | Up: left toward the curb / the house |
  |---|---|---|
  | Delivery van, boxy truck | in the middle, 15.9 / 15.9 | at the curb, 0 / 13.8 |
  | Ice cream truck | in the middle, 16.1 / 16.1 | at the curb, 0 / 14.6 |
  | Moving vans | in the middle, 15.6 / 15.6 | at the curb, 0 / 13.1 |

- **The repair van and its whole site stand 10 in from the road's edge**, off the curb's stones, which are 6 to 9 of a
  sidewalk's tile: no cone, post foot, cover, coil, ring or line of the site lies on the curb or the road (inbox #2348).
  `site_ground.py` measures how far the van and its site reach on the ground at real size. Across, the two take 50.9 of the
  sidewalk and leave 3.1 toward the house; up, the hole is behind the van along the street (`hole_behind.py` of the size
  study), the two take 49.8 and leave 4.2. Its shadow still falls over the curb.
  - **On a street running across this is not the plan's way.** The plan (5.2) has the van at the curb and the hole between it
    and the house; here the hole is on the road's side and the van at the house. The camera looks up the screen, so a van at
    the curb would stand before the hole and hide the worker, who is what moves here. Both keep the site off the curb and
    the road and shut the sidewalk. Which it is in the game is the player's to say.
  - On a street running up the plan has the van itself on the curb line, 0 from the curb and 13.8 from the house; here it
    stands with its site, 10 in.
- **The crash keeps a lane on each side**: 48 on each sidewalk across, 37.3 up, from the far ends of the two cars.
- **The burnt-out cars stand one to a band, as the plan places them** (5.2 and 6): one in the middle of each sidewalk and one
  in the middle of the road. Across, they lie across the street as today, with 3.5 between a sidewalk's car and the house
  and 7.1 between two cars. Up, a car lying across a sidewalk of 64 would be 88.5 long, so the two on the sidewalks lie along
  the street, with 8.6 to the house. The plan's words on that are about a sidewalk's car; **the road's car lying across its
  road of 96, as today, is this folder's reading**: it leaves 12.4 on each side of it, where lying along the street it would
  leave 33, which she could walk through.
- **The backing truck stands as the first option of the plan's open question** (`backing-truck-across`, section 11), the one the
  plan is built on until the player answers: its nose at the curb and the rest inside the building's front. Here 44.5 of its
  length are inside; the plan counts 47, from a length of 110.6 where the model's tires and ends measure 108.5. It starts
  with its nose at the far curb and backs 96 in 2.4 seconds. Today's keeps the 15 of its 62 pixels that the wall hides in the
  game. The other three options, not shown: across the sidewalk on streets running across alone; its tail at the wall and its
  nose in the road; along the street like every other parked vehicle.

## What is the models' and what is added

The models are rendered by the scripts that made them, each grown by `sized.py` of the size study's vehicles
(how-big-the-vehicles-are) or by `standing.py` here, every point moved 1.9 times as far from the spot it stands on;
the line round them, the light and the people keep their size. Added for the clips, each a pick:

- **The worker going up and down**: seven renders of the site with him 38 to 14 pixels of 41.5 down in his hole, 0.7 seconds
  up, 1.9 out, 0.7 down and 1.3 at the bottom. The worker is the one the van has room for: as big as the crowd at real
  size, 1/1.9 of that at today's (the size study's `repair_van_fits`).
- **The backing truck's wheels** roll back in the game's three pictures (`RollingWheels`: a third of the way from one hole of
  its disc to the next every 8 pixels), and its body rides the game's bob over them. It backs at 40 pixels a second; the
  game's truck never moves.
- **The steam** of the crash takes turns every 1.2 seconds, as its own clip has it.
- **The people**: somebody of the crowd at 60 pixels a second, the middle of the crowd's speeds (`PEDESTRIAN_SPEED`), in the
  walk by hand; the modelled mother with the stroller at her walking speed of 92, stepping and rolling as `PushingFigure` has
  them, with the size study's ovals for their shadows. Where she stops, and the walks themselves, are
  this folder's.
- The delivery van's hazards stay lit, the moving vans' doors open and the ice cream truck's window empty, as in their
  models; none of them has a clip of its own that moves.

## Seen in the clips

- On a street running across, the roof of the near moving van at real size reaches to the yellow line, and that of the ice
  cream truck just over it. She walks by above both and is not hidden.

## Making it again

Source revision: the game, the models on `main`, the two size studies and the scripts these run are the ones at
`3b96351b81c236fab0c2d450ecb2764477aaff13`; the scripts of this folder are the ones beside this file. The models on pull
requests are fetched by `make.sh` at these heads: the ice cream truck `44c0cfc125c2e5825df3dbec382a6011f42149ab`
(`refs/pull/2318/head`), the repair van `e335d214ff29deeabb490158e5990558630d72f7` (`refs/pull/2316/head`), the moving vans
`a390b1ac7896592647c84bc721f20b345a2616d9` (`refs/pull/2327/head`), the backing truck
`8bb302d3cb61d7ef47bd9bd081af083aee35eb55` (`refs/pull/2328/head`). Blender 5.2.5 LTS, with no window.

From the repository root, with `$SCRATCH` a fresh folder outside it, one clip, or all of them without a name:

```sh
docs/evidence/art-real-size-standing-scenes-2026-12-15/make.sh "$SCRATCH" repair-van
```

It fetches the folders of the other pull requests into the checkout, untracked, renders what that clip needs at both
sizes into `$SCRATCH/renders` (`render.sh`, about half a minute a render; it starts Blender 42 times for all), and writes the clip here
(`clips.py`). `BLENDER=` names another Blender.

- `standing.py`: grows the moving van, the backing truck (and rolls its wheels) and the two wreck scenes.
- `site_ground.py`: measures the repair van's and its site's ground at real size.
- `render.sh`: every render. `clips.py`: the clips, the contact sheet and `numbers.json`. `make.sh`: all of it.

Two runs of `clips.py` on the same renders write the same files.

Footprint: 16 files, 7.4 MB.
