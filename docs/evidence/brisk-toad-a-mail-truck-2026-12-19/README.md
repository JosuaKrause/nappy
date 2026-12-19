# A mail truck of real size

The player: "can you create a usps-like truck, too?" (inbox #2430), right after asking of the delivery van of real size that it
be no wider than its road (inbox #2428). This is a walk-in step van after the two photographs
`docs/reference/mail-truck-side-back-01.jpg` and `mail-truck-back-01.jpg`, modelled in Blender and shown parked and driving on the
streets the player chose. Nothing in the game changes.

**Claim.** It is as large as a real one at the size of the people and the houses, 25 pixels a metre; with its mirrors it stays inside
its half of the road on both kinds of street; and parked it leaves no way past. **Limits.** The pictures are put together from the art
and not captured from a run. Daylight only. Where it would stand in the game is not decided.

| Picture | What it shows |
|---|---|
| `crossing-parked-across.png` | One parked on the street running across and one driving down the other; the delivery van parked and driving, her and the crowd. As large as on the screen |
| `crossing-parked-up.png` | One parked on the street running up, and one driving in each street; the delivery van parked beside them |
| `close.png` | The parked one, her and the delivery van, twice as large as on the screen |
| `eight-directions.png` | All eight directions with their shadows, three pixels for one of the game |
| `beside.png` | Beside the police car and the unmarked van, both as large as they are planned, and the delivery van of real size, with passers-by |
| `emblems.png` | The three signs that were tried, six pixels for one of the game |

`models/` has the game's pictures in all eight directions: body and wheels apart, the two put together, and the long shadow.
`models-driven/` is the same with somebody at the wheel, whom the two driving trucks of the crossings have. `emblems/` has the pictures
`emblems.png` is cut from, and `models/1.90/unmarked_van/` the unmarked van, 1.9 times today's size, for `beside.png`. `mail_truck.blend` is the
scene; rendered from that file it lacks the line round the whole truck.

## Its measures

Read off the model into `measures.json`; in pixels of the game, 25 to a metre.

| | Pixels | Metres |
|---|---|---|
| Long, over both bumpers | 158 | 6.32 |
| Wide, its box | 54.4 | 2.18 |
| Wide, over its mirrors | 61.2 | 2.45 |
| High, to the roof (the vent on it stands 3 higher) | 70 | 2.80 |
| The cab's door, wide and high | 21 and 50.5 | 0.84 and 2.02 |
| The cab inside, high | 47.5 | 1.90 |
| The rear door, wide and high | 40.8 and 46 | 1.63 and 1.84 |

Somebody 1.75 m tall is 44 pixels high and fits through the cab's door and stands in the cab.

How it stands, in pixels on the screen, printed by `crossing.py`; she needs 28 to pass. A street running across shows 0.643 of what lies
on the ground:

| | Room | Free |
|---|---|---|
| Driving up or down | 64, half the road | 1.4 on each side of its mirrors, 4.8 on each side of its box |
| Driving across | 48, half the road | 4.3 on each side of its mirrors, 6.5 on each side of its box |
| Parked on a street running up | 80, the sidewalk | 9.4 on each side of its mirrors, 12.8 on each side of its box |
| Parked on one running across | 72, the sidewalk | 27 behind it, which it hides, and 10 in front |

## What it is made of

- **Real depth**: the cab is hollow behind its glass, with a seat, a steering wheel, a tray with letters and the door to the hold. The
  door at the back is set into its frame, the rail stands out of the side, the rims are set into the tires.
- **White, with a red and a blue stripe all round it** and an envelope in a blue field on both sides and on the rear door. No eagle, no
  name, no slogan, no address and no letter of the alphabet.
- **Its red is the dull one of a stripe two pixels high** and lies on the truck's own side: no caret, no ring and no mark.
- **The emblem**: an envelope, a horn and a bird were tried. The envelope is the only one that reads at the game's size. The horn looks
  like an eye, and a horn is the sign of real postal services; the bird comes near the real service's eagle, and near the resistance's
  two birds.

## What looks weak

- **White is the brightest thing on the street**, and the roof, bare but for its ribs and a vent, is a third of the picture from the side.
- Driving up or down, its mirrors are 1.4 pixels from the curb and from the middle of the road.
- **Beside it the police car and the unmarked van look small**: they are 1.9 times today's size, and by the measure of the people a
  real one is longer still.
- The small window in front of the door is mostly hidden by the mirror.
- The driver is a few pixels of blue and skin behind the glass, and from the sides one of the streaks of light crosses them.
- The truck is taller than the van, so it hides 7 more rows of the house behind it.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made from main at
340571419da498a881af522b6e7bed20a48c045b. The streets and the delivery van are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf
(`refs/pull/2422/head`), the ground of b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of
f736e398283ff062cd9269e3dacbe797432fa666 (`refs/pull/2424/head`). The scripts here are at `refs/pull/PRNUMBER/head`.

```bash
here=docs/evidence/brisk-toad-a-mail-truck-2026-12-19
truck() { blender --background --factory-startup --python-exit-code 1 --python $here/mail_truck.py -- "$@"; }
git fetch origin refs/pull/2422/head refs/pull/2410/head refs/pull/2424/head
mkdir -p DIR/all DIR/parts
git archive f791aec5326abc44aa3e4f9abe6b5d76da8044bf docs/evidence | tar -x -C DIR/all
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x -C DIR/parts
git archive f736e398283ff062cd9269e3dacbe797432fa666 docs/evidence/azure-lynx-all-the-fronts-2026-12-19 | tar -x -C DIR/parts

truck --out DIR/parked --blend DIR/mail_truck.blend && $here/keep.sh DIR/parked
truck --out DIR/driven --driven && $here/keep.sh DIR/driven models-driven
for sign in horn bird; do truck --out DIR/$sign --emblem $sign --view east --view north; done
DIR/all/docs/evidence/art-real-size-moving-vehicles-2026-12-15/render.sh DIR/vans unmarked_van
uv run python $here/crossing.py --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```

`emblems/` holds `mail_truck_east.png` and `mail_truck_north.png` of each sign under the sign's name, and `models/1.90/unmarked_van/` the
picture heading east, its shadow and the report of `DIR/vans`. Two runs of the truck into empty folders wrote the same pictures and
measures byte for byte; the `.blend` carries a date and differs. Blender prints "strokes set empty" where a part has no line to
draw, which is no fault.
