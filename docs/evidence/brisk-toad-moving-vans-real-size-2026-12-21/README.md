# The moving van at the mail truck's scale

For the queue entry brisk-toad: the moving van that stands from day 1 on the sidewalk, its ramp down, one on either side of a street, so
that a pair shuts both sidewalks. About one pair in twelve stands as a single van with the other sidewalk open
(`SealPlanner.SEAL_THINNING_FRACTION`, 0.08).

The player, of the smaller model: "moving truck I will need another look later once we settle the size" (inbox #2336 in amber-lemur). This
is that look. Of the mail truck's size beside her: "I'm okay with sizes like the mail truck"; "a lot of the other ones look
too small"; "we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk). So the van is modelled again at the
size of the people, 25 pixels a metre. Nothing in the game changes.

**What a yes covers** (the assistant's reading): the model at its size. How a pair looks in the game is judged by the player there, once
the van is in it on the new streets, as golden-pelican's README has it for the moving vans.

**Claim.** It is 6.72 m long with its ramp in and 8.80 m with it down, and its box is a little higher than the mail truck. A sofa two
metres long, cartons and somebody upright go in through the rear. It fills its sidewalk, and leaves her the road between two of them.
**Limits.** The pictures are put together from the art and not captured from a run. Daylight only. How a pair reads while she walks
toward it has not been tried.

| Picture | What it shows |
|---|---|
| `beside.png` | Her, the mail truck, the van before (at the 1.9 it was planned at) and now, heading east and north, four pixels for one of the game |
| `side.png` | Heading west beside her and the mail truck, three times as large as on the screen, and as large as on it |
| `street.png` | A pair on each kind of street, in the four headings the game shows, as large as on the screen |
| `load.png` | The three openings with their load, her beside them; four pixels for one |
| `eight-directions.png` | All eight directions with their long shadows, three pixels for one |

`models/1.00/moving_van/` has the game's pictures in all eight directions, the long shadow of each in `shadow/`, and in `report.json`
where a shadow is laid, in the form the mail truck's folder has. The wheels are in the one picture, since the van never drives.
`models/1.90/moving_van/` is the van before, for `beside.png`. `moving_van.blend` is the scene; rendered from that file it lacks the
line round the whole van.

Footprint: 34 files, 1.6 MB.

## Its measures

Read off the model into `measures.json`.

| | Now, pixels | Now, metres | Before, metres | Mail truck, metres |
|---|---|---|---|---|
| Long, bumper to the rear of its box | 168 | 6.72 | | 6.32 |
| Long, with its ramp down | 220 | 8.80 | 4.14 | |
| Wide, its box | 54.4 | 2.18 | 2.04 | 2.18 |
| Wide, over its open doors | 62.4 | 2.50 | 2.58 | |
| Wide, over its mirrors | 61.6 | 2.46 | | 2.45 |
| High, its roof (the bows on it) | 76.5 (77.3) | 3.06 (3.09) | 2.36 | 2.80 (2.92, its vent) |
| High, its cab | 60.4 | 2.42 | | |
| The box's floor, over the ground | 22 | 0.88 | | |
| The rear opening, wide and high | 50.4 and 49.6 | 2.02 and 1.98 | 1.38 high | |
| The room inside, high | 51 | 2.04 | 1.38 | 1.90 |
| A side door, wide and high | 24 and 48 | 0.96 and 1.92 | 1.30 high | |
| The cab's door, wide and high | 23.4 and 42 | 0.94 and 1.68 | | 0.84 and 2.02 |
| The ramp, wide and long | 25 and 56.5 | 1.00 and 2.26 | | |
| The sofa, long, deep and high | 50, 21 and 21 | 2.00, 0.84 and 0.84 | | |

**Its footprint is 220 by 54.4 on the ground, ramp and all**: 220 by 35 as seen heading across, 54.4 by 141 heading up. Heading west
its picture is 222 by 94 pixels with its line. The length is the assistant's pick within the 6.5 to 7 m proposed, and so is the height,
both open to the player's overturn. A real 15-foot rental truck is 6.90 m long, 2.45 wide and 3.20 high
(`docs/evidence/sandy-lynx-every-vehicle-beside-a-person-2026-12-21/`).

## How it got longer

By its parts, each at a person's size, and nowhere by stretching:

- **The box** has eight bows over its roof for five and ribs a third of a metre apart; a person stands upright in it.
- **Two axles for three**, the rear one with two tires a side, as a real truck of this length has. The three were today's drawing's.
- **The ramp** is hooked to the sill, with a slot under the floor it slides into. It rises by 23 degrees; a flatter one
  would take more of the sidewalk.
- **The cab** has a door somebody climbs through with a step under it, hinges and a handle, and mirrors on arms.
- **Under the box**: a tank on the right, a locker on the left, a step under each side door and on either side of the ramp.
- **The load**: a sofa under a quilted blanket with a strap round it, cartons of 0.4 to 0.6 m, a dresser under a blanket, a mattress on
  its edge, a floor lamp and a hand truck.
- Kept from today's drawing: the yellow cab and the lip of the box over it, the sage box with its lighter roof, the gray ramp with
  cream rails, the rear doors folded back along the sides, the dark inside with the carton and its tan label. No writing, no number and
  no emblem, and nobody in it.

## What it does on its sidewalk

**The game shows it in four headings, not two**: each van of a pair heads the way the lane beside it goes (`PlanBuilder.parked_heading()`),
so its sidewalk says which picture it is. West's is mirrored for east today.

| Street | Sidewalk | Heading | Of the openings one sees |
|---|---|---|---|
| Running across | upper | west | the door in its left side, with the dresser; the ramp from the side; the rear opening is edge on |
| Running across | lower | east | the door in its right side, with cartons; the ramp from the side; the rear opening is edge on |
| Running up | right | north | the whole rear opening, 50 by 38 pixels, with sofa, cartons, lamp and hand truck, and the ramp |
| Running up | left | south | none: the cab and the roof hide the rear and the ramp |

- **A door stands open in either side: the assistant's pick.** The rear opening shows the load only heading north. The side door is what
  shows it on a street running across. The van before had one in the left side alone, which the van heading east does not show.
- **The ramp lies on the sidewalk**, along it and in its middle, 52 pixels of it. It is part of what is blocked.
- **She cannot pass.** Beside the box 12.8 pixels are free on a street running up, whose sidewalk is 80, and 18.5 on one running across,
  whose sidewalk is 72; she needs 28. Beside the ramp alone there would be 27.5 and 28.0, so the ground it blocks has to be as wide as the
  box all along.
- **Where on a block it may stand.** By the rule of golden-pelican's plan (4.2) at least 28 pixels of the sidewalk that crosses at a
  corner stay free. The middle of van and ramp may then stand on these tiles:

  | Street | Block with #2511 | On a block 12 tiles deep |
  |---|---|---|
  | Running across | third to eighth of ten | the same: a block stays 10 tiles wide |
  | Running up | second to ninth of ten | second to eleventh of twelve |

  These numbers are for the city with streets and blocks at their real size, pull request #2511, which is not on main yet: blocks ten tiles wide and deep, sidewalks 80 px on a street running up and 72 above and below one running across, that road 96 px. On main a block is 8 tiles, and sidewalks and roads are 64 px.

  The player took the block 12 tiles deep: "we would apply the 12 tiles uniformly for vertical block size across the city, right?" (inbox
  #2523 in golden-lemur; the entry downy-bunny builds it).
- **A corner has two crosswalks**, and on the tile nearest to it the van keeps off one and stands abreast of the other, on the sidewalk
  one steps off from:

  | On the nearest tile it may take | Running across | Running up |
  |---|---|---|
  | It reaches past the end of its block by | 30 | 23 |
  | To the crosswalk over the street that crosses, which begins at that street's curb | 50 | 49 |
  | Abreast of the crosswalk over its own street, which begins where the block ends | the first 27 of 73 | the first 20 of 66 |

  In `street.png` the vans stand further in, clear of both.
- **The van on the lower sidewalk hides the lowest 41 pixels of the road**, of 96, as long as it is: 6 more than the 35 of the mail truck
  parked there. Whoever walks close along it is seen from the head up or not at all. In the upper half of the road she is seen whole, as
  in `street.png`.

**For the install**: the row blocks a band of 56 pixels today, a quarter of its length; the four headings each take their own picture,
since the mirrored one is not the true one; the two ovals of its wheels and the rows they lie on
(`MOVING_VAN_END_TYRE_FOOT_ROWS`) go when the long shadow comes.

## The wheels

Steel wheels with six round holes, bulging in front and sunk deep at the rear. **They depart from wheels the player said yes to**: of the
five muted spokes on the crowd's cars, "the new wheels look good" (inbox #2264 in sandy-heron), and the queue has every modelled vehicle
that goes in rendered with the same wheel. The spokes are there to show a wheel rolling, and this van never rolls. A pick of the
assistant's, open to the player's overturn.

## Tried and left

On the smaller model (#2327), whose load this one carries over: a red hand truck, a rolled-up rug in the side opening, a hatch in the
roof and lighter steel for the wheels were spots that drew the eye and meant nothing at the game's size; with the rear doors further off
the sides the far one was a bump over the roof.

## What looks weak

- Heading south it is a yellow truck and nothing says that somebody is moving: neither load nor ramp is seen.
- The roof takes over a third of the picture from the side, as on every tall vehicle under this camera.
- From behind the sofa is seen from its end, so at the size on the screen it is a red block with a blue blanket.
- From behind no tire is seen: the lamps and the steps hide them, and only the shadow sets it on the ground.
- **The west is not the east mirrored**: of its 15,079 pixels 2,867 differ heading west, 844 of them by more than 12 of
  255 in a channel; 3,122 and 703 of 14,060 south-west; 3,865 and 1,367 of 13,787 north-west. That is the load, the locker and the tank.
  So it has pictures of its own.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
1db409f4cc3edf56da40a0dffda35c1aef188d69. The van before is that of a390b1ac7896592647c84bc721f20b345a2616d9 (`refs/pull/2327/head`), the
streets are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf (`refs/pull/2422/head`), the ground of
b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of f736e398283ff062cd9269e3dacbe797432fa666
(`refs/pull/2424/head`), as in the mail truck's README. The scripts here are at `refs/pull/2545/head`.

```bash
here=docs/evidence/brisk-toad-moving-vans-real-size-2026-12-21 before=docs/evidence/brisk-toad-blender-moving-vans-2026-12-14
mkdir -p DIR/all DIR/parts
git fetch origin refs/pull/2327/head refs/pull/2422/head refs/pull/2410/head refs/pull/2424/head
git archive f791aec5326abc44aa3e4f9abe6b5d76da8044bf docs/evidence | tar -x -C DIR/all
git archive a390b1ac7896592647c84bc721f20b345a2616d9 $before | tar -x -C DIR/all
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x -C DIR/parts
git archive f736e398283ff062cd9269e3dacbe797432fa666 docs/evidence/azure-lynx-all-the-fronts-2026-12-19 | tar -x -C DIR/parts
$here/render.sh DIR/runs DIR/all/$before/moving_van.py     # writes models/, measures.json and the .blend beside itself
uv run python $here/sheets.py --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```

Two runs into empty folders wrote the same pictures, shadows and measures byte for byte. The `.blend` carries a date and differs;
unpacked, it holds no folder of the machine it was made on.
