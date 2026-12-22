# The truck that backs into a yard, at the mail truck's scale

For the queue entry brisk-toad: the heavy truck that stands across a sidewalk from day 3 with its tail in a building and beeps
(`reversing_lorry`); whoever walks up close is run over. The player, of the mail truck's size beside her: "I'm okay with sizes like
the mail truck"; "a lot of the other ones look too small"; "we don't have to match real world size exactly every time" (inbox #2512
in olive-hawk). Of how this truck stands: "the backing out lorry does not connect to the building making it hard to visually read"
(PLAYTEST-07, row 15). So it is modelled again at the size of the people, 25 pixels a metre, and shown standing in the wall. Nothing
in the game changes.

**Claim.** It is 7.04 m long and 3.29 m high, longer and higher than the mail truck and shorter than the fire truck; a person stands
in its box; with its tail in the wall it covers the sidewalk and its own half of the road, and no more. **Limits.** The pictures are
put together from the art and not captured from a run. Daylight only. The yard and its gate are drawn for one picture; they are in no
model and not in the game.

| Picture | What it shows |
|---|---|
| `street.png` | The truck in the wall of a building with no gate, as today's stands; her coming up to it, the mail truck across the street; as large as on the screen |
| `street-with-a-gate.png` | The same with an open yard gate in the wall, **a proposal** |
| `beside.png` | Her, the mail truck, the truck before (at the 1.9 it was planned at) and now, heading east and north, four pixels for one of the game |
| `side.png` | The side view beside her and the mail truck, three times as large as on the screen, and as large as on it |
| `behind.png` | Its tail straight from behind and aslant, a walker of the game beside it; four pixels for one |
| `eight-directions.png` | All eight directions with their long shadows, three pixels for one |

`models/1.00/backing_truck/` has the game's pictures in the form the other modelled vehicles have: for each direction the whole truck,
its body and its wheels, the long shadow in `shadow/`, and in `report.json` where a shadow is laid. It never drives, so the wheels
have one step. `models/1.90/backing_truck/` is the truck before, for `beside.png`. `backing_truck.blend` is the scene; rendered from
that file it lacks the line round the whole truck.

Footprint: 51 files, 1.4 MB.

## Its measures

Read off the model into `measures.json`.

| | Now, pixels | Now, metres | Before, metres | Mail truck, metres |
|---|---|---|---|---|
| Long, from the bumper to the buffers at the tail | 176 | 7.04 | 4.34 | 6.32 |
| Wide, its box (the tires stand under it) | 56 | 2.24 | 1.93 | 2.18 |
| Wide, over its mirrors | 61.6 | 2.46 | 2.28 | 2.45 |
| High, its box | 82.2 | 3.29 | 2.64 | 2.92 (its vent) |
| High, the cab's roof | 70 | 2.80 | | 2.80 (its roof) |
| The room in the box, floor to ceiling | 49.4 | 1.98 | 1.61 at most | 1.90 (the cab) |
| The way in at the rear, wide and high | 48.8 and 45.6 | 1.95 and 1.82 | | 1.63 and 1.84 |
| The box's floor over the ground | 31 | 1.24 | | |
| The cab's door, wide and high | 23.4 and 37.4 | 0.94 and 1.50 | 1.23 high | 0.84 and 2.02 |
| The two steps and the door's foot over the ground | 14.2, 23.2 and 28.6 | 0.57, 0.93 and 1.14 | | |
| The cab inside, high | 37 | 1.48, to sit in | | |
| A wheel, high | 25 | 1.00 | | 0.80 |

**Its footprint is 176 by 56 on the ground**, 176 by 36 as seen in play, where it heads east or west only. Heading east its picture is
178 by 99 pixels with its line, where the mail truck's is 160 by 88. With its mirrors it is narrower than the 64 pixels of half a road.

## How much of it stands where

A street running up the screen has 80 pixels of sidewalk, 128 of road and 80 of sidewalk.

| | In the wall | On the sidewalk | On the road |
|---|---|---|---|
| **As shown**, its nose on the middle of the road | 32 (1.28 m) | 80, all of it | 64, all of its half |
| By the rule in the code (`SidewalkStance`: its middle 16 pixels from the wall) | 72 | 80 | 24 |
| With its tail at the wall | 0 | 80 | 96, half of the oncoming half too |

- **Its half of the road is enough, if at least 32 pixels are in the wall.** The other half stays free: a car, 47 wide, passes with
  8.6 pixels on either side. So the street is not shut; one sidewalk and one half of the road are.
- **The rule in the code does not fit it.** 72 pixels in the wall hide the rearmost wheel and part of the one before it, and the 40
  that are left of its half of the road are too few for a car all the same.
- **All three axles are seen outside the wall.** The rear ones are set so that the back of the rearmost wheel is 33.5 pixels from the
  tail. The smaller truck showed two of its three in play.

**The smallest that still reads as heavy** is about 160 pixels, 6.4 m; this is worked out and not rendered. With the nose on the middle
of the road 144 pixels are outside the wall whatever the truck's length, and the cab and three axles need 142.5 of them. The rest is in
the wall, where nobody sees it. So on the street with no gate one of 160 and one of 176 look the same. Under 158 it is shorter than the
mail truck, and at a gate, where its whole length shows, it would no longer be the longer one.

The length is the assistant's pick, open to the player's overturn: a little under the fire truck's 7.40, with enough of it behind the
gate's posts that the tail is plainly inside the yard. So is the height.

## Does it read as backing into the building

- **With no gate, by its cut-off end alone.** The truck meets the wall with no gap, which is what the player had missed. But the
  building is seen from above, so nothing says that there is an opening: the box ends at the roof's edge. Of its lit lights only the
  low one ahead of the rear wheels is seen, 6 by 4 pixels.
- **With a gate, plainly.** Its tail is seen inside the yard between two posts, and at its rear corner two lit reversing lights over
  the red one, with the low one as a third.

So the gate is what makes it read, and it is recommended for the install. It costs an opening in a building, which the city does not
have.

## Part by part

It is longer by its parts, each at a person's size, and nowhere by stretching.

- **Kept from the smaller model** (`brisk-toad-blender-backing-truck-2026-12-14`, pull request #2328) and, before it, mostly from today's
  drawing: the red cab over its engine with the gap behind it, the gray-blue ribbed box with a paler roof, the rear doors with two lock
  bars each, the red lamp under two lit white ones that go round the rear corners, the lit lamp low on each side, the black bar under
  the rear, no writing.
- **The cab** is hollow behind its glass: two seats, the engine's cover between them, the dash and the steering wheel. Its door starts
  over the wheel, with two steps ahead of the wheel and a rail on either side of the door to climb in by.
- **The box** has twelve ribs a side where there were six, 0.37 m from one to the next, and six bows on its roof.
- **The rear doors** are 1 m wide each, their handles 1.8 m over the ground, where a hand reaches them.
- **Under it** hang the fuel tank and the silencer on the right, the batteries and two air tanks on the left.
- **The wheels** are a truck's steel ones with five round holes, double at the rear with the disc deep inside, as before.

## For the install

1. **How it stands.** A rule of its own in `SidewalkStance`: so much in the wall, at least 32 pixels, that the nose stays within its
   half of the road.
2. **What is solid and what kills.** Today a circle of 28 pixels round its middle is solid and one of 46 ends the day. The truck reaches
   88 before its middle, so with those numbers she could stand at its bumper, or walk through its cab, unharmed. Both have to follow the
   rectangle of 176 by 56; today's 18 pixels from the solid circle to the edge of the one that kills, kept all round it, is a proposal.
   The beeper's reach of 175 is from the middle too.
3. **The traffic.** Today it stands on the sidewalk alone. This one takes one half of the road, so the cars of that lane have to stop,
   turn round or pass on the other half, and nothing else may stand on the other half beside it. It should keep away from junctions and
   crosswalks.
4. **Her way past.** She has the other sidewalk, or the free half of the road among the cars. The other sidewalk has to be free wherever
   it stands.
5. **What is drawn over what.** The building goes over the tail and over its shadow.
6. **The gate, if it is wanted**: an opening 72 pixels deep up the screen, 4.5 m on the ground, in a building's side, with the yard
   behind it, the back of the house north of it, the posts and the leaf. The row then asks for such a gate and not for any wall to the
   east or the west.
7. **The pictures**: the two in play, east and west, and two long shadows in place of the two ovals. The other six are never seen. The
   west is not the east mirrored: 698 of its 15,700 pixels differ by more than a tenth, by the tanks, the batteries, the intake and the
   exhaust.

## Sentences on main that are untrue today

The pull request #2328 corrects the first five; none of the corrections is on main, and they are listed here and not changed.

- `docs/EVENTS.md`, "Which lane of the pavement": "The whole event is that the danger is **behind** a wall of metal". Its tail is in the
  wall, so nothing is behind it; the danger is to walk up to it.
- `docs/EVENTS.md`, on act I: "the lorry is static and the danger is *behind* it", for the same reason.
- `docs/EVENTS.md`, the row of `reversing_lorry`: "the danger is behind it" and "the answer is not to walk into the gap it is backing
  into". There is no gap.
- `docs/GRAPHICS.md`, the row of the ice-cream van and the lorry: "the lorry backing along its own short route at 26px/s". It stands
  still.
- `docs/GRAPHICS.md`, "The vehicles that move roll on wheels of their own", which names the riot van and the lorry, both parked.
- The comment on `_reversing_lorry()` in `src/events/data/event_catalogue.gd` has the same gap between the metal and the wall.

## What looks weak

- With no gate the truck looks cut off at the roof's edge.
- The mirror stands before the front corner heading east and west and hides part of the turn lamp there.
- The box's roof is nearly half of the box in the picture from the side, as on every high vehicle under this camera.
- Beside it the crowd's cars, which stay 3.5 m long by the player's word (inbox #2442 in plush-yak), look small.
- The gate's near post covers a strip of the box, and its leaf is mostly behind the truck.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
1db409f4cc3edf56da40a0dffda35c1aef188d69. The truck before is that of 8bb302d3cb61d7ef47bd9bd081af083aee35eb55
(`refs/pull/2328/head`), the streets are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf (`refs/pull/2422/head`), the ground of
b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of f736e398283ff062cd9269e3dacbe797432fa666
(`refs/pull/2424/head`), as in the mail truck's README.

```bash
E=docs/evidence name=brisk-toad-backing-truck-real-size-2026-12-21
mkdir -p DIR/all DIR/parts
git fetch origin refs/pull/2328/head refs/pull/2422/head refs/pull/2410/head refs/pull/2424/head
git archive f791aec5326abc44aa3e4f9abe6b5d76da8044bf $E | tar -x -C DIR/all
git archive 1db409f4cc3edf56da40a0dffda35c1aef188d69 $E/brisk-toad-a-mail-truck-2026-12-19 \
  $E/brisk-toad-a-larger-fire-truck-2026-12-21 | tar -x -C DIR/all
git archive 8bb302d3cb61d7ef47bd9bd081af083aee35eb55 $E/brisk-toad-blender-backing-truck-2026-12-14 | tar -x -C DIR/all
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b $E/sandy-penguin-the-ground-2026-12-19 | tar -x -C DIR/parts
git archive f736e398283ff062cd9269e3dacbe797432fa666 $E/azure-lynx-all-the-fronts-2026-12-19 | tar -x -C DIR/parts
cp -r $E/$name DIR/all/$E/
DIR/all/$E/$name/render.sh DIR/runs     # writes models/, measures.json and the .blend beside itself
cp -r DIR/all/$E/$name $E/
uv run python $E/$name/sheets.py --evidence DIR/all/$E --parts DIR/parts/$E
```

Two runs into empty folders wrote the same pictures, shadows and measures byte for byte, and `sheets.py` the same sheets. The `.blend`
carries a date and differs.
