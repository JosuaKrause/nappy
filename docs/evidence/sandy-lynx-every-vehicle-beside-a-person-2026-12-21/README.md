# Every vehicle beside a person

For the queue entry `docs/todo/2026-12-19-sandy-lynx/`: each vehicle's length, width and height beside a person, before any model
is changed (inbox #2428 in bouncy-llama). Nothing in the game changes.

**Claim.** The model sizes are read off the models' own scripts. **Limits.** The real vehicles' sizes are looked up in secondary
sources or guessed, and one real model stands for a whole kind. Which real vehicle a model is compared with, what counts as too
far off, and the sizes proposed below are the assistant's choices, open to the player's overturn.

![Every vehicle's side view beside her](sheet.png)

The red box is the real vehicle as the vehicles' camera (40 degrees down) shows a box of its size: the near side below the inner
line, the roof above it. It is drawn where the model is more than a tenth off in length or height, dashed on a car, since the
cars stay as long as they are (inbox #2442 in plush-yak). The taxi is the crowd car's body with a sign and has no picture of its
own.

## Sizes

25 px of the game are a meter, and she and a walker are about 1.75 m. "Long" is near the ground (a ramp counts), "wide" over the
wheels, "high" the top (the ice cream truck without its cone, 3.53 m with it). Meters; the model is measured
(`measures.json`), the real one is looked up unless marked **guessed**.

| Vehicle | Model, px (long, wide, high) | Model, m | Real, m | The real one compared with |
|---|---|---|---|---|
| Crowd car | 88 x 46 x 35 | 3.54 x 1.86 x 1.38 | 4.92 x 1.84 x 1.45 | mid-size sedan [1] |
| Taxi | 89 x 46 x 42 | 3.56 x 1.86 x 1.69 (the sign) | 4.92 x 1.84 x 1.45 | the same [1] |
| Police car | 83 x 46 x 40 | 3.31 x 1.86 x 1.60 (the light bar) | 5.39 x 1.99 x 1.48 | police sedan [2] |
| Delivery van, planned | 86 x 50 x 46 | 3.44 x 1.99 x 1.83 | 5.98 x 2.02 x 2.77 | high-roof cargo van [3] [4] |
| Delivery van, real size | 142 x 55 x 63 | 5.69 x 2.19 x 2.51 | 5.98 x 2.02 x 2.77 | the same [3] [4] |
| Boxy delivery truck | 86 x 50 x 68 | 3.44 x 1.99 x 2.74 | 6.00 x 2.41 x 3.00 | walk-in step van [5]; length **guessed** |
| Ice cream truck | 85 x 48 x 63 | 3.40 x 1.91 x 2.52 | 6.00 x 2.30 x 3.00 | step van [5] |
| Repair van (the van alone) | 71 x 42 x 54 | 2.84 x 1.68 x 2.14 | 5.50 x 2.02 x 2.15 | full-size van chassis [6]; a box body on it **guessed** |
| Fire truck | 111 x 53 x 66 | 4.45 x 2.11 x 2.62 | 9.10 x 2.50 x 3.20 | pumper, the short end [7] |
| Unmarked van | 86 x 48 x 39 | 3.44 x 1.94 x 1.56 | 5.50 x 2.02 x 2.15 | full-size cargo van [6] |
| Army truck | 107 x 49 x 52 | 4.28 x 1.98 x 2.10 | 6.71 x 2.44 x 2.84 (cab) | 2.5-ton cargo truck [8] |
| Riot van | 94 x 50 x 50 | 3.78 x 2.01 x 2.02 | 5.93 x 2.02 x 2.62 | high-roof van [4] |
| Moving van | 104 x 49 x 59 | 4.14 x 1.96 x 2.36 (ramp down) | 6.90 x 2.45 x 3.20 | 15-foot rental truck [9]; outer sizes **guessed** from its inside |
| Truck backing in | 108 x 48 x 66 | 4.34 x 1.93 x 2.64 | 10.10 x 2.59 x 3.66 | 26-foot box truck [10] |
| Mail truck | 158 x 53 x 73 | 6.32 x 2.14 x 2.92 | 6.00 x 2.41 x 3.00 | walk-in step van [5]; the small postal truck is 4.46 x 1.91 x 2.16 [11] |

Two rows differ from section 4.1 of golden-pelican's plan, which has long by wide in px. **The repair van there is 89.3 by 50.2
and the van alone is 70.9 by 42.0**: 89.3 reaches over the cones and the barrier of its work site. The unmarked van there is 87.4
by 49.4 and measures 85.9 by 48.5 here. The other rows agree within 2 px. The plan's riot van and moving van, "measured at
its install", are 94 by 50 and 104 by 49.

## Can a person stand in it, and does it hold a door

A person needs about 1.8 m to stand. The model's heights are read off the heights of its floor, roof and door parts; where no
interior is modelled it is said.

| Vehicle | Model: room inside, door | The real one | The model |
|---|---|---|---|
| Cars, taxi, police car | sits; door about 1.1 | one sits | as the real one |
| Delivery van, planned | no interior; 1.83 outside | stands, 2.01 [4] | **no** |
| Delivery van, real size | no interior; cab door about 1.9 (**guessed** from its window) | stands | yes, by its outside (2.51) |
| Boxy delivery truck | 1.42 inside, rear opening 1.42 | stands, 2.06 [5] | **no** |
| Ice cream truck | 1.26 inside, rear door 1.40 | stands, 2.06 [5] | **no** |
| Repair van | 1.26 inside the box | stands in a walk-in box (**guessed**) | **no** |
| Fire truck | crew cab door 1.50 | sits; climbs in by a door (about 1.8, **guessed**) | no room is owed; the door is low |
| Unmarked van | 0.90 inside, side door 0.83 | stoops, about 1.3 inside, door about 1.2 (**guessed**) | **no**, not even stooped |
| Army truck | 1.11 under the canvas | sits or stoops, about 1.5 (**guessed**) | **low** |
| Riot van | 1.26 inside, side door 1.20 | stands, 2.01 [4] | **no** |
| Moving van | 1.52 inside, rear door 1.38, side door 1.30 | stands, 2.18, door 1.96 [9] | **no** |
| Truck backing in | at most 1.68 inside the box, cab door 1.23 | stands, 2.44 [10] | **no** |
| Mail truck | 1.90 inside, doors 2.02 and 1.84 | stands | yes |

## The road and the sidewalk

Pixels free on each side. Driving, a vehicle has half the road: 64 on a street running up, 48 on one running across, where the
camera shows its width at 0.643. Parked in the middle of its sidewalk (80 and 72), it must leave less than the 28 she needs
(inbox #2497 in plush-beaver).

| Vehicle | Over mirrors | Driving up | Driving across | Parked, street up | Parked, street across |
|---|---|---|---|---|---|
| Crowd car (no mirrors) | 47 | 8.6 | 9.0 | 16.8 | 21.1 |
| Taxi | 48 | 8.2 | 8.7 | 16.8 | 21.1 |
| Police car (no mirrors) | 47 | 8.6 | 9.0 | 16.8 | 21.1 |
| Delivery van, planned | 54 | 5.0 | 6.6 | 15.1 | 20.0 |
| Delivery van, real size | 59 | 2.6 | 5.1 | 12.6 | 18.4 |
| Boxy delivery truck | 54 | 5.0 | 6.6 | 15.1 | 20.0 |
| Ice cream truck | 56 | 3.9 | 5.9 | 16.1 | 20.7 |
| Repair van | 44 | 9.9 | 9.8 | 19.0 | 22.5 |
| Fire truck | 58 | 2.9 | 5.3 | 13.6 | 19.0 |
| Unmarked van | 55 | 4.4 | 6.3 | 15.8 | 20.4 |
| Army truck | 52 | 6.1 | 7.4 | 15.3 | 20.1 |
| Riot van | 59 | 2.6 | 5.1 | 14.9 | 19.9 |
| Moving van | 56 | 3.9 | 5.9 | 15.5 | 20.2 |
| Truck backing in | 57 | 3.7 | 5.8 | 15.9 | 20.5 |
| Mail truck | 61 | 1.4 | 4.3 | 13.3 | 18.8 |

Every one fits its half of the road, and every one leaves under 28 on both sides of either sidewalk, so each reads as blocked by
its footprint. Whether it reads so to the eye is judged on a picture.

## What has to change, and which entry owns it

The sizes are proposals. "For a person" is what the second table asks; "to the real one" is the first table's difference, and how
far a length follows it is a choice: the real-size delivery van the player was shown is 5.6 m, a little short of 6.0.

| Vehicle | For a person | To the real one: long, wide, high | Entry |
|---|---|---|---|
| Delivery van | the real-size model exists and is not installed | installs as it is (+2.3 long, +0.7 high over the planned one) | busy-marten (both delivery bodies go in), with golden-pelican's steps I and J |
| Boxy delivery truck | about +0.4 high (3.0) | +2.6, +0.4, +0.3 | busy-marten |
| Ice cream truck | about +0.55 (2.8), a taller sales window and door | +2.6, +0.4, +0.5 | rosy-kestrel (#2318) |
| Repair van, and its cable and power crews | about +0.55 inside a walk-in box (**guessed**) | +2.7, +0.3, none | quiet-bunny (#2316) |
| Riot van | about +0.55 (2.5) | +2.2, none, +0.6 | brisk-toad, the vehicles of the events |
| Moving van | about +0.3 (2.6) | +2.8, +0.5, +0.8 | brisk-toad (#2327) |
| Truck backing in | about +0.15 (2.8), with a taller cab door | +5.8, +0.7, +1.0 | brisk-toad (#2328) |
| Unmarked van | door and inside about +0.4 (2.0) | +2.1, none, +0.6 | brisk-toad |
| Army truck | about +0.4 under the canvas | +2.4, +0.5, +0.7 (the cab +1.2) | brisk-toad |
| Fire truck | a taller crew cab door | +4.6, +0.4, +0.6 | brisk-toad |
| Cars, taxi, police car | nothing | stay, the player's word | none |
| Mail truck | nothing | nothing | plaid-stork installs it |

Two limits bind any growth:

- **Width**: no wider than the road (inbox #2428 in bouncy-llama). With mirrors that is 64 px, 2.56 m. A real fire truck or
  26-foot truck with its mirrors is wider, so theirs stay inside 64.
- **Length**: by 4.2 of golden-pelican's plan, a parked vehicle over 136 px (5.4 m) is offered no tile beside a junction on a
  street running across, and over 187 px on one running up. The plan names the delivery van alone; the mail truck (158) is over
  136 too, and so is any of these grown past 5.4 m.

## Sources

1. <https://www.iseecars.com/car/2026-toyota-camry-dimensions>
2. <https://www.autopadre.com/vehicle-dimensions/ford-crown-victoria/2010-police-interceptor-22621>
3. <https://www.fromtheroad.ford.com/content/dam/fordmediasite/us/en/library/2026/specs/2026_Ford_Transit_Specs.pdf>
4. <https://www.carexpert.com.au/mercedes-benz/sprinter/311/exterior-and-dimensions>
5. <https://morganolson.com/wp-content/uploads/2023/01/Morgan-Olson-Ford-F59-chassisBODYspec-ML004_23A.pdf>
6. <https://www.autoblog.com/buy/2010-Ford-E_250-Commercial__Cargo_Van/specs/>
7. <https://www.jdpower.com/cars/shopping-guides/what-are-the-dimensions-of-firetrucks>
8. <https://en.wikipedia.org/wiki/M35_series_2%C2%BD-ton_6%C3%976_cargo_truck>
9. <https://www.uhaul.com/Truck-Rentals/15ft-Moving-Truck-Rental/>
10. <https://engineerfix.com/how-big-is-a-26-foot-moving-truck/>
11. <https://en.wikipedia.org/wiki/Grumman_LLV>

## Make them again

From the repository root, with Blender 5.2 as `blender`. The scripts and committed pictures are those of
`3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f`; the repair van's model is that of `e335d214ff29deeabb490158e5990558630d72f7`
(`refs/pull/2316/head`), the ice cream truck's of `44c0cfc125c2e5825df3dbec382a6011f42149ab` (`refs/pull/2318/head`), the moving
van's of `a390b1ac7896592647c84bc721f20b345a2616d9` (`refs/pull/2327/head`) and the backing truck's of
`8bb302d3cb61d7ef47bd9bd081af083aee35eb55` (`refs/pull/2328/head`). The mother is
`art/illustrated/mother/run_east_0.png`.

```bash
here=docs/evidence/sandy-lynx-every-vehicle-beside-a-person-2026-12-21 D=$(mktemp -d)
git fetch origin refs/pull/2316/head refs/pull/2318/head refs/pull/2327/head refs/pull/2328/head
take() { git ls-tree -r --name-only "$1" docs/evidence | grep -E "$2" | xargs git archive "$1" -- | tar -x -C "$D"; }
take 3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f '\.py$|how-big.*/models/1\.90/|a-van-fills.*/models-long/|a-mail-truck.*/models/'
take e335d214ff29deeabb490158e5990558630d72f7 'quiet-bunny-sewer.*\.(py|json)$'
take 44c0cfc125c2e5825df3dbec382a6011f42149ab 'rosy-kestrel-ice.*\.(py|json)$'
take a390b1ac7896592647c84bc721f20b345a2616d9 'blender-moving.*\.(py|json)$'
take 8bb302d3cb61d7ef47bd9bd081af083aee35eb55 'blender-backing.*\.(py|json)$'

blender --background --factory-startup --python-exit-code 1 --python $here/measure.py -- "$D/docs/evidence" $here/measures.json
for v in riot_van army_truck moving_van backing_truck repair_van_alone; do
  blender --background --factory-startup --python-exit-code 1 --python $here/side.py -- \
    --evidence "$D/docs/evidence" --vehicle $v --out "$D/side/$v"
  cp "$D/side/$v/${v}"_{east,west}.png $here/side/ 2>/dev/null || true
done
uv run python $here/sheet.py --evidence "$D/docs/evidence"
```

`side/` holds the five side views that had no committed picture at this size.
