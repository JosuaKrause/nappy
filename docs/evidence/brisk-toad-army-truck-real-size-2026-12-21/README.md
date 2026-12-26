# The army truck at the mail truck's scale

For the queue entry brisk-toad: the army truck that drives down her street from day 13, and three in a row on the main road that day.
The player, of the mail truck's size beside her: "I'm okay with sizes like the mail truck"; "a lot of the other ones look too small";
"we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk). They had said yes to the smaller truck's
look: "the riot van and army truck look good" (inbox #2336 in amber-lemur). So it is modelled again at the size of the people, 25
pixels a metre. Nothing in the game changes.

**Claim.** It is 6.88 m long, longer than the mail truck and shorter than the fire truck, and its canvas is as high as the mail truck;
a soldier climbs in over its tailgate and sits on a bench beside others; with its mirrors it stays inside its half of the road. What the
yes was given to is kept: six steel wheels, a hood, canvas over hoops, the open back with benches, nobody in it. **Limits.** The
pictures are put together from the art and not captured from a run. Daylight only. The turns below are worked out and not driven.

| Picture | What it shows |
|---|---|
| `beside.png` | Her, the mail truck, the truck before (at the 1.9 it was planned at) and now, heading east and north, four pixels for one of the game |
| `side.png` | The side view beside her and the mail truck, three times as large as on the screen, and as large as on it |
| `street.png` | One driving on each kind of street, the mail truck parked; as large as on the screen |
| `behind.png` | The open back, straight from behind and aslant, with a guard of the game at the tailgate; four pixels for one |
| `eight-directions.png` | All eight directions with their long shadows, three pixels for one |

`models/1.00/army_truck/` has the game's pictures in the form the fire truck's have: for each direction the whole truck, its body and its
wheels, the wheels in two further steps of their turn where they are seen turning (`RollingWheels` has three), the long shadow in
`shadow/`, and in `report.json` where a shadow is laid. `models/1.90/army_truck/` is the truck before, for `beside.png`.
`army_truck.blend` is the scene; rendered from that file it lacks the line round the whole truck.

Footprint: 62 files, 1.8 MB.

## Its measures

Read off the model into `measures.json`.

| | Now, pixels | Now, metres | Before, metres | Mail truck, metres |
|---|---|---|---|---|
| Long, over the shackles before and behind | 172 | 6.88 | 4.28 | 6.32 |
| Wide, its bed (the tires stand under it) | 55 | 2.20 | 1.98 | 2.18 |
| Wide, over its mirrors | 60.8 | 2.43 | 2.07 | 2.45 |
| High, its canvas | 71.9 | 2.88 | 2.10 | 2.92 (its vent) |
| High, the cab | 62.9 | 2.52 | | 2.80 (its roof) |
| A wheel, high | 26 | 1.04 | | 0.80 |
| The cab's door, wide and high | 23.6 and 35.6 | 0.94 and 1.42 | | 0.84 and 2.02 |
| The bed's floor, over the ground | 30 | 1.20 | 0.94 | |
| The top of the tailgate, over the ground | 41 | 1.64 | | |
| The way in, from the tailgate to the first hoop | 27.9 | 1.12 | | |
| The room in the bed, floor to cloth | 40.6 | 1.62 | 1.07 | |
| A bench, long, deep and over the floor | 85, 9.8 and 11.5 | 3.40, 0.39 and 0.46 | | |

**Its footprint is 172 by 55 on the ground**: 172 by 35.4 as seen heading across, 55 by 110.6 heading up. Heading east its picture is
174 by 86 pixels with its line.

The length is the assistant's pick within the "just under 7 m" proposed for it, and so is the height, both open to the player's overturn.
One such truck, a 2.5-ton cargo truck, is 6.98 m long, 2.36 wide and 2.82 high at its cab
(`docs/evidence/sandy-lynx-every-vehicle-beside-a-person-2026-12-21/`); this one's cab is lower.

Room in its half of the road, in pixels on the screen, printed by `sheets.py`:

| | Its half | Beside its mirrors | Beside its bed |
|---|---|---|---|
| Driving up or down | 64 | 1.6 | 4.5 |
| Driving across | 48 | 4.5 | 6.3 |

## How it got longer

By its parts, each at a person's size, and nowhere by stretching:

- **The bed** has three drop sides on hinges for two, seven hoops for six and five straps for four, 0.58 m apart.
- **The benches** are 3.40 m long: at half a metre a man, six sit on each, with 1.17 m between the two benches for their legs. From the seat to the
  hoop over a head there is 0.97 m. Nobody stands upright in it, as in a real one.
- **The way in**: the floor is 1.20 m up, so under the tailgate hangs a ladder of two rungs, and the gate has two holes for the boot and two
  grips. All three are new.
- **The cab** has a door somebody climbs through, with a step under it, a rail beside it, hinges and a handle. Its windows are cut into
  the steel and the panes stand back in them. They are dark, as before, so nobody sees whether somebody is at the wheel.
- **The hood** has six slots for the heat for four, two catches, and lids with a seam and handles.
- **Between the wheels**: a round tank on the right; the box of the batteries and two cans of fuel on the left.
- Kept from the truck before: the colors, the spare wheel on the left and the exhaust on the right in the gap behind the cab, the grille with
  its upright bars, the winch, the shackles, the lamps, the curtain thrown back over the top, no letter, number, emblem or plate.

**The wheels** are pressed steel in the truck's paint, with five round holes that step by a third of the way from one to the next.

## Where it drives, and what its length does there

**It only ever drives, and never parks** (the row `military_convoy`, at 120 pixels a second; `docs/EVENTS.md`, "The dog walker, the patrol and the
convoy are sent ahead of her"). From day 13 one is sent down the lane beside her, toward her; on day 13 a column of three comes
down the main road; and on the escape up to 11 are in the bag its encounters are drawn from. So the rule that keeps a long parked
vehicle off the tile beside a junction does not reach it.

**The column's trucks have to stand further apart.** They follow each other at 128 pixels up the screen (`Tuning.COLUMN_SPACING`). A truck
covers 110.6 of them, so 17 are left, 1.1 m from shackle to shackle. Going south the picture is 153 pixels high, so each truck hides the lowest
25 rows of the one behind it, its lamps and its grille. At 160 there are 49 left, 3.1 m, and nothing is hidden (a proposal).

**It turns corners**: past her it takes the first way out of the next junction that goes on, which may be a turn, and where her own lane has no
room it comes down the crossing street and turns into hers.

- **What it needs.** From its front axle to the middle of the rear ones are 103 pixels (4.12 m). With its front wheels turned by 45 degrees,
  about the most a truck's turn (**a guess**), the middle of its rear axles goes round a circle of 103 and its outer front corner round one
  of 179 (7.1 m).
- **What it gets.** It turns as the crowd's cars do (`CarTurn`), whose tightest circle on the wider streets is 32 (golden-pelican's plan, 3.4), a third of
  what it needs. On it the picture spins on the spot more than it drives round.
- **On its own circle it sweeps a band 103 pixels wide** on the ground. The whole road holds that, 128 or 149; its half, 64 or 75, is 28 to 39
  short. So a true turn takes the oncoming half too, as the fire truck's does.

**For the install**: the row's circle of 26 pixels (`GroundShape.point(26)`) covers 52 of its 172, so 60 stick out at either end until it blocks its
footprint. Created out of sight it starts further away by itself, since the place is asked for its size; it takes 1.43 seconds to drive past a
spot heading east, where today's takes 0.47. Today's caret, thought and warning are untouched here.

## What looks weak

- Its mirrors are 1.6 pixels from the curb and from the middle of the road when it drives up or down, so an outline covers the
  edge of the painted line.
- From behind at the size on the screen the tires are a few dark rows under the lamps. With the body risen a pixel in its bob, at most 10 percent of
  road shows through any pixel that is solid at rest, but along its lower edge, where the road shows whole.
- The canvas from the side is large and plain, as on the truck before; the straps and the lashings are all it has.
- The guards are drawn from a lower camera than the vehicles, so the one in `behind.png` looks a little too large for the tailgate.
- **The west is not the east mirrored**: 1,770 of 12,038 pixels differ heading west, 2,072 south-west and 1,800 north-west, by the spare wheel,
  the exhaust, the tank and the cans. So it has pictures of its own.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
58e3dbb4541ff80ee8ad380ba9f0aaa2d716577d. The streets are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf (`refs/pull/2422/head`), the
ground of b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of
f736e398283ff062cd9269e3dacbe797432fa666 (`refs/pull/2424/head`), as in the mail truck's README. The scripts here are at
`refs/pull/2542/head`.

```bash
here=docs/evidence/brisk-toad-army-truck-real-size-2026-12-21
$here/render.sh DIR/runs     # writes models/, measures.json and the .blend beside itself
mkdir -p DIR/all DIR/parts
git fetch origin refs/pull/2422/head refs/pull/2410/head refs/pull/2424/head
git archive f791aec5326abc44aa3e4f9abe6b5d76da8044bf docs/evidence | tar -x -C DIR/all
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x -C DIR/parts
git archive f736e398283ff062cd9269e3dacbe797432fa666 docs/evidence/azure-lynx-all-the-fronts-2026-12-19 | tar -x -C DIR/parts
uv run python $here/sheets.py --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```

Two runs into empty folders wrote the same pictures, shadows and measures byte for byte, and `sheets.py` the same five sheets.
The `.blend` carries a date and differs.
