# Real size, the standing scenes

Every modelled vehicle that stands at the curb or in the road as a scene, at the size it has in the game today and at
real size, on today's streets and on those of plan Q, with people walking by, as clips. The player asked to see "all
objects we did so far in their new size with animation" (inbox #2336) before the plan for the game is built. Nothing
in the game, in `art/` or on an atlas page changes.

**Claim.** Each clip shows one object at real size, 1.9 times today, rendered from its own model and not enlarged, on a
street running across and on one running up, beside the same object at today's size on today's streets, with somebody
of the crowd and the parent with the stroller at their own size, at 30 pictures a second and the game's speed.
**Limits.** The scenes are put together from the models' pictures as the game would stand them, and not captured from a
run: the game has no street of plan Q yet. The people walk by a script of this folder. Daylight only. Each clip's
colors are cut to one palette of 256, which moves a few rare pixels by up to 63 of 255 in a channel (the lamps and the
lightest highlights) and the mean pixel by about 2; with all its colors a clip comes to over the 1 MB a file may have.
The barriers that close the crash's street are not drawn.

## The clips

Above in each, a street running across; below, one running up. At the left today's size on today's street (a road of 64
both ways), at the right real size on plan Q (a sidewalk of 64 everywhere, a road of 64 across and of 96 up).

| Clip | What it is, and what moves |
|---|---|
| `delivery-van.webp` | The delivery van on the sidewalk, shutting it. The parent comes along that sidewalk and stops before it; somebody of the crowd walks by on the other |
| `boxy-delivery-truck.webp` | The boxy delivery truck, the same way |
| `ice-cream-truck.webp` | The ice cream truck parked at the curb. She walks by on the other sidewalk, as its jingle makes her (`_ice_cream_van()`: crossed away from, fine from across the street); somebody of the crowd passes it on its own across, where it leaves 28 |
| `repair-van.webp` | The repair van and its open manhole, the worker rising out of the hole to his hips and sinking back to his hat. The parent stops before the site |
| `moving-vans.webp` | The pair, one on each sidewalk; she walks between them in the road, somebody of the crowd comes up to one and stops |
| `backing-truck.webp` | The truck that backs into a building: across the road, it reverses over the sidewalk until the building has its tail, its wheels rolling back, and stands. Five seconds |
| `crashed-cars.webp` | The two crashed cars in the middle of the road, their steam taking turns every 1.2 seconds. She passes on the lane it leaves her and stops beyond it; then somebody of the crowd passes on the other side |
| `burnt-out-cars.webp` | The four burnt-out cars sealing a street. She and somebody of the crowd come up to them and stop |
| `contact-sheet.png` | Every object at real size from the side, each beside somebody of the crowd standing |

## Where each stands

Every number is in pixels of the ground, in `numbers.json` for every street; a street running across is seen at 0.643
of the depth of what lies across it, since the camera looks down at 40 degrees.

- **Today** each stands where the game stands it: a parked event vehicle with its middle 16 in from the kerb (`AT_THE_KERB`),
  the delivery van, the boxy truck and the ice cream truck heading east, so that on a street running up they lie across the
  sidewalk; the repair van side on across and end on up; the moving vans heading west across and north up; the wrecks 48
  apart across the street. The game never moves the backing truck and never stands it on a street running across, so that
  street is left empty at today's size.
- **At real size, what shuts a sidewalk stands by the rule** the brief gives: at the curb when its footprint there leaves less
  than 28 toward the house, otherwise in the middle of the sidewalk. "At the curb" is read as its side 4 in from the curb,
  as on every page of the size study. The delivery van, the boxy truck and the moving vans stand at the curb both ways:
  across they leave 27.7 (the moving van 27.3), up 9.8 (9.1).
- **The repair van and its whole site stand 10 in from the road's edge**, off the curb's stones, which are 6 to 9 of a
  sidewalk's tile: no cone, post foot, cover, coil, ring or line of the site lies on the curb or the road (inbox #2348).
  `site_ground.py` measures how far the van and its site reach on the ground at real size. Across, the hole is on the road's
  side of the van, and the two take 50.9 of the sidewalk and leave 3.1 toward the house; up, the hole is behind the van along
  the street (`hole_behind.py` of the size study), the two take 49.8 and leave 4.2. Its shadow still falls over the curb.
- **The ice cream truck is parked at the curb** as in the size study, 4 in: across it leaves 28.2, so somebody passes it on its
  sidewalk; up it leaves 10.6.
- **The crash keeps a lane on each side**: 48 on each sidewalk across, 37.3 up, from the far ends of the two cars.
- **The burnt-out cars stand along the street**, since four of them across do not fit lying across it at real size (4 times 88.5
  is over 224): up, side by side from an end, 7.4 between any two and between the outer ones and the houses; across, one above
  the other from the side, 14.4 apart. No gap is 28.
- **The backing truck** starts with its nose at the far curb and backs until 15 of today's 62 pixels of it, grown with it, are
  inside the building, as the wall hides today: 80 at real size up, in 2 seconds.

## What is the models' and what is added

The models are rendered by the scripts that made them, each grown by `sized.py` of the size study's vehicles
(how-big-the-vehicles-are) or by `standing.py` here, every point moved 1.9 times as far from the spot it stands on;
the line round them, the light and the people keep their size. Added for the clips, each a pick:

- **The worker going up and down**: seven renders of the site with him 38 to 14 pixels of 41.5 down in his hole, 0.7 seconds
  up, 1.9 out, 0.7 down and 1.3 at the bottom. The worker is the one the van has room for: as big as the crowd at real
  size, 1/1.9 of that at today's (the size study's `repair_van_fits`).
- **The backing truck's wheels** roll back in the game's three pictures (`RollingWheels`: a third of the way from one hole of
  its disc to the next every 8 pixels), and its body rides the game's bob over them. It backs at 40 pixels a second; the
  game's truck never moves, and 30 came to over 1 MB.
- **The steam** of the crash takes turns every 1.2 seconds, as its own clip has it.
- **The people**: somebody of the crowd at 60 pixels a second, the middle of the crowd's speeds (`PEDESTRIAN_SPEED`), in the
  walk by hand; the modelled mother with the stroller at her walking speed of 92, stepping and rolling as `PushingFigure` has
  them on pull request #2311, with the size study's ovals for their shadows. Where she stops, and the walks themselves, are
  this folder's.
- The delivery van's hazards stay lit, the moving vans' doors open and the ice cream truck's window empty, as in their
  models; none of them has a clip of its own that moves.

## Seen in the clips

- **On a street running across, the near moving van's body covers the road between the two vans**, so she is partly hidden
  behind it as she walks between them at real size.
- On a street running up, the delivery van, the boxy truck and the moving van at real size leave about 9 or 10 toward the
  house; across they leave 27 to 28, under her 28 by less than a pixel.

## Making it again

Source revision: the game, the models on `main` and the scripts these run are the ones at
`26f9d0cb7e5acc1b55827901db99b793e5d5b656`; the scripts of this folder are the ones beside this file. The models on pull
requests are fetched by `make.sh` at these heads: the size study's vehicles `d9c883c7bc3cf34c782a50af68561f2fd5e5299b`
(`refs/pull/2339/head`), its places `fc6dd6063c8b0d938143e09889913948149921f4` (`refs/pull/2338/head`), the ice cream
truck `44c0cfc125c2e5825df3dbec382a6011f42149ab` (`refs/pull/2318/head`), the repair van
`e335d214ff29deeabb490158e5990558630d72f7` (`refs/pull/2316/head`), the moving vans
`a390b1ac7896592647c84bc721f20b345a2616d9` (`refs/pull/2327/head`), the backing truck
`8bb302d3cb61d7ef47bd9bd081af083aee35eb55` (`refs/pull/2328/head`), the modelled parent and stroller
`f621193215d8033b88fb98d00eb4f334bc0c5b66` (`refs/pull/2311/head`). Blender 5.2.5 LTS, with no window.

From the repository root, with `$SCRATCH` a fresh folder outside it, one clip, or all of them without a name:

```sh
docs/evidence/art-real-size-standing-scenes-2026-12-15/make.sh "$SCRATCH" repair-van
```

It fetches the folders of the other pull requests into the checkout, untracked, renders what that clip needs at both
sizes into `$SCRATCH/renders` (`render.sh`, about half a minute a render, 49 for all), and writes the clip here
(`clips.py`). `BLENDER=` names another Blender.

- `standing.py`: grows the moving van, the backing truck (and rolls its wheels) and the two wreck scenes.
- `site_ground.py`: measures the repair van's and its site's ground at real size.
- `render.sh`: every render. `clips.py`: the clips, the contact sheet and `numbers.json`. `make.sh`: all of it.

Two runs of `clips.py` on the same renders write the same files.

Footprint: 16 files, 5.6 MB.
