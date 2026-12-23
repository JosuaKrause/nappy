# A fire truck larger than the mail truck

The player, of the picture of every vehicle beside her (inbox #2512 in olive-hawk, `docs/evidence/sandy-lynx-every-vehicle-beside-a-person-2026-12-21/sheet.png`
of the pull request #2509): "the mail truck looks correct -- the firetruck is smaller than the mail truck". This is the fire
truck they said yes to (the record teal-yak), modelled anew at the size of the people, 25 pixels a metre. Nothing in the game
changes.

**Claim.** It is longer and higher than the mail truck beside her; a person fits through its doors and before its pump panel; with
its mirrors it stays inside its half of the road on both kinds of street. **Limits.** The pictures are put together from the art
and not captured from a run. Daylight only. The turns below are worked out on paper and not driven.

| Picture | What it shows |
|---|---|
| `beside.png` | Her, the mail truck, the fire truck before and now, heading east and north, one scale, two pixels for one of the game |
| `side.png` | The side view beside her and the mail truck, as large as the game's pixels and three times as large |
| `directions.png` | The eight directions with their shadows, two pixels for one |
| `close.png` | Her before the crew's door, and the truck with two firefighters in front, four pixels for one |

`models/` has the game's pictures in the form the police car's have: for each direction the whole truck, its body and its wheels,
the wheels in two further steps of their turn where they are seen turning, and the long shadow in `shadow/`. `models-driven/` is the
same with two firefighters in the front seats, whose wheels are those of `models/`. Heading north and south the picture of the wheels
is empty: the bumper and the step at the tail hide them. `fire_truck.blend` is the scene; rendered from
that file it lacks the line round the whole truck.

Footprint: 88 files, 1.8 MB.

## Its measures

Read off the model into `measures.json`, in pixels of the game, 25 to a metre. "Before" is the truck the player was shown on the
sheet, 1.9 times the first drawing's size.

| | Now, pixels | Now, metres | Before, metres | Mail truck, metres |
|---|---|---|---|---|
| Long, over bumper and tail step | 185 | 7.40 | 4.45 | 6.32 |
| Wide, its box (the tires stand under it) | 56 | 2.24 | 2.11 | 2.18 |
| Wide, over its mirrors | 62 | 2.48 | 2.32 | 2.45 |
| High, the cab's roof | 73 | 2.92 | 1.98 | 2.80 |
| High, the lamps on the cab | 78.6 | 3.14 | 2.20 | |
| High, the ladder's rails, the highest | 83.8 | 3.35 | 2.62 | 2.92 (its vent) |
| The crew's door, wide and high | 20 and 52.6 | 0.80 and 2.10 | | 0.84 and 2.02 |
| The front door, wide and high | 18.4 and 52.6 | 0.74 and 2.10 | | |
| The step under the doors, over the ground | 9.8 | 0.39 | | |
| The cab inside, high | 41 | 1.64, to sit in | | 1.90, to stand in |
| A wheel, high | 25 | 1.00 | 0.85 | 0.80 |

**Its footprint is 185 by 56 on the ground**: 185 by 36 as seen heading across, 56 by 119 heading up.

The lengths are the assistant's pick, open to the player's overturn: a real pumper is 9.1 m, which would fill over a third of the
screen; this one fills 29 of 100 parts of its width (185 of 640).

What is free on each side while it drives in the middle of its half of the road; a street running across shows 0.643 of what lies on
the ground:

| | Its half | Beside its mirrors | Beside its box |
|---|---|---|---|
| Driving up or down | 64 | 1.0 | 4.0 |
| Driving across | 48 | 4.1 | 6.0 |

## How it got longer

By its parts, each at a person's size, and nowhere by stretching:

- **The cab** has two doors on each side, one ahead of the front wheel and one behind it, each with a frame, a handle, a grab rail and
  a step, and a third window over the wheel. It is hollow behind its glass: two seats in front, four behind, the engine's cover
  between them, the dash and the steering wheel.
- **The pump panel** is as high as somebody who stands before it: two large gauges just over the eyes, four small ones, five levers, two
  outlets and the large intake low down, all in a hollow.
- **The box** has three lockers on the left where there were two, a low one on both sides before the rear wheels, and the wooden ladder in
  its rack on the right.
- **The hose bed** has its pale hose in four rows, two layers deep, on the left; on the right two floodlights and two yellow rolls.
- **The long ladder** is the same three sections, its back end upright and its tip a slope just behind the cab's front lamps, on the gray box.
  It has ten slanted bars a side, 15 pixels apart, and a rung every 7.3 (0.29 m), as on a real one. Sixteen bars were tried first: the
  gaps between them closed.
- **The flashing lamps** are a row at an angle on each front corner of the cab's roof, red and white by turns from the outside in, two red ones
  between them, two red ones over the headlamps, and on each rear corner of the box a red one with a blue one inside it. They came after the
  rest, from the player's words on footage: `../lilac-lemur-the-larger-trucks-lamps-2026-12-23/`, which has their pictures while they shine and
  the truck with two in a row in place of four (`SIDE_LAMPS`).
- **Two axles at the rear**, as the real ladder trucks have and as the truck before had, on larger wheels.
- **The wheels have the muted spokes** of the police car, which turn (the record busy-koala-breezy-panda).
- **The tail lamps are changed**: three a side in a dark housing, red, amber and red, where the truck before had one red lamp a side.
- The stripes, the silver shutter under its amber band, the legs that fold out, the bumper with its hose and red lamps, the mats and fans
  on the roof and the lamps on its corners are the parts of the truck before.

## What its length does

**It turns no corner today**: the game makes the truck on the fire's own street and drives it straight to the curb by the fire
(`EventSpawner._summon_the_sighted_row()`). For the day it does:

- **What it needs.** From its front axle to the middle of the rear ones are 104.75 pixels (4.19 m). With its front wheels turned by 45
  degrees, about the most a truck's turn (**a guess**), the middle of its rear axles goes round a circle of 105 and the outer corner of its
  bumper round one of 198 (7.9 m).
- **What the streets give** (golden-pelican's plan, 3.4): on the ground a road of 128 running up and one of 149 running across, with the
  lanes' middles 32 and 37 from the curb. The cars there turn on a circle of 32, which is a third of what this truck needs. On that
  circle its picture would spin on the spot and not drive round.
- **On its own circle it needs both halves of the road.** Between the inner side of its rear wheels (77 pixels from the middle of the
  turn) and the outer corner of its bumper (198) it sweeps a band 121 pixels wide. The whole road holds that, 128 or 149; its half, 64
  or 75, is 46 to 57 short. A real fire truck takes both halves in the same way. So a turn needs a radius of the truck's own, 105 where
  `CAR_TURN_RADIUS_MIN` gives 32, and the oncoming half empty while it turns.

**The corner rule of the plan's 4.2** (a vehicle over 136 pixels gets no tile beside a junction on a street running across, over 187 on one
running up) is for what parks on a sidewalk. The truck parks in the road, so the rule does not reach it; it is 185.

**The arrival at the fire and the hose** (the entry crisp-toad), for later. The lengths compared are today's body of 58 pixels, the 111 of
the plan, and 185:

- **Out of sight it starts further away by itself**, since the place is asked for the whole footprint. It takes 0.97 seconds to drive
  past a spot at its 190 pixels a second; today's takes 0.31 and the planned one 0.59.
- **Parked it takes 5.8 tiles of the curb** where today's takes 1.8. Its middle stops across from the fire, so where the fire is less than 93
  pixels from a junction its nose or its tail stands in the junction.
- **The hose gets longer.** It starts at the pump panel, by the truck's middle, and goes round the nose. The nose is 37 pixels further from
  the middle than on the truck at 1.9 times, so the hose is that much longer and the men ahead of the nose stand that much further on.
  The window the water reaches, five tiles from the truck's middle in that scene, becomes the sixth. The man who lays the hose walks
  0.4 seconds longer than there. The layout (`layout.json` of `art-real-size-moving-vehicles-2026-12-15`) has to be made again.
- **They come out from behind it.** The firefighters' clips hide them behind the truck; this one hides more, with the crew's door at
  its real place, 26 pixels ahead of its middle, for them to climb out of.

## What looks weak

- Driving up or down, its mirrors are 1 pixel from the curb and from the middle line.
- Beside it the crowd's cars, which stay 3.5 m long by the player's word (inbox #2442 in plush-yak), look small.
- Heading east or west the near rail of the ladder hides much of its rungs, as before.
- The firefighters are a few pixels of coat, face and hands behind the glass, and the streaks of light cross them.
- The back of the hose bed heading east is bare red behind the gray box.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. The pictures here were
rendered with the scripts and folders as they are at 14ad47f30925dfb5af863735bd60dd93a4061ac2, reachable through `refs/pull/2710/head`; the recipe takes them
from that commit. The truck before it had its lamps was made from main at 3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f, with the scripts at
`refs/pull/2524/head`.

```bash
here=docs/evidence/brisk-toad-a-larger-fire-truck-2026-12-21 E=docs/evidence
git fetch origin refs/pull/2710/head
mkdir -p DIR/all
git archive 14ad47f30925dfb5af863735bd60dd93a4061ac2 $here $E/brisk-toad-a-mail-truck-2026-12-19 $E/brisk-toad-fire-truck-real-2026-12-14 \
  $E/brisk-toad-blender-delivery-van-2026-12-14 $E/brisk-toad-blender-police-car-2026-12-14 $E/how-big-the-vehicles-are-2026-12-14 \
  $E/tiny-badger-blender-car-parts-2026-12-13 $E/rosy-dolphin-blender-car-2026-12-13 $E/coral-hedgehog-long-shadows-2026-12-14 \
  $E/speckled-magpie-blender-walker-2026-12-13 | tar -x -C DIR/all
DIR/all/$here/render.sh DIR/runs     # about 50 minutes; writes models/, models-driven/, measures.json and the .blend beside itself
uv run python $here/beside.py --evidence DIR/all/$E
```

A second run of three directions, from these folders alone, wrote the same pictures, shadows and measures byte for byte, and
`beside.py` the same four pages; the `.blend` carries a date and differs.
