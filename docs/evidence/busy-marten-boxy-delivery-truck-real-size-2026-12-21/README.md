# The boxy delivery truck at the mail truck's scale

For the queue entry busy-marten. The player, of the mail truck's size beside her: "I'm okay with sizes like the mail truck"; "a lot
of the other ones look too small"; "we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk). So the tall boxy
delivery truck they said yes to is modelled again, as large as people need it to be. Nothing in the game changes.

**Claim.** It is 5.92 m long and 3.20 m high to its roof, 25 pixels a metre like the people and the houses; a person walks in at its
open back and stands inside; with its mirrors it stays inside its half of the road. **Limits.** The pictures are put together from the
art and not captured from a run. Daylight only. Whether it looks right beside her is the player's to say.

| Picture | What it shows |
|---|---|
| `beside.png` | Her, the mail truck, the smaller model from before (at the 1.9 it was planned at) and this one, heading east and north, four pixels for one of the game |
| `open-back.png` | The open back in the three directions that show it, four pixels for one of the game |
| `street.png` | Parked on both kinds of street, the mail truck driving past, as large as on the screen. Two of them, only to show both headings |
| `eight-directions.png` | All eight directions with their long shadows, three pixels for one of the game |

`models/1.00/boxy_truck/` has the game's pictures in all eight directions, the long shadow of each in `shadow/`, and in `report.json`
where a shadow is laid, in the form the mail truck's folder has. The wheels are in the one picture, since it stays parked.
`boxy_truck.blend` is the scene; rendered from that file it lacks the line round the whole truck.

## Its measures

Read off the model into `measures.json`.

| | Pixels | Metres |
|---|---|---|
| Footprint: long over the bumpers, wide over the tires | 148 by 54.2 | 5.92 by 2.17 |
| Wide, its box | 54.4 | 2.18 |
| Wide, over its mirrors | 61.2 | 2.45 |
| High, to the roof | 80 | 3.20 |
| High, with the vent on it | 83.2 | 3.33 |
| The opening behind, wide and high | 45.2 and 52.5 | 1.81 and 2.10 |
| The room behind, long, wide and high | 85.5, 51.2 and 58 | 3.42, 2.05 and 2.32 |
| The aisle between the shelves | 26.4 | 1.06 |
| The floor over the ground | 17 | 0.68 |
| The cab's door, wide and high | 21 and 51.6 | 0.84 and 2.06 |
| **Free on either side, for the graffiti** | 91.5 by 50.6 | 3.66 by 2.02 |

In the picture heading east it is 150 by 97 pixels with its line; the mail truck is 160 by 89, so it hides 8 rows more of what is
behind it. The length is the assistant's pick, near the upper end of the 5.5 to 6 m proposed for boxy trucks. So is the height: the
roof is 0.40 m higher than the mail truck's, so that the opening under it is 40 pixels high in the picture, where a passer-by is 36 to 37.

**The free part of a side** goes from 5 pixels in front of the rear edge to 1 pixel behind the cab's door, and from 24 pixels over the
ground, just over the wheel, to the light edge under the roof. Seen from the side it is 91 by 39 pixels of the picture. The script
stops when anything lies on it. Both sides are alike.

Room, in pixels on the screen, printed by `sheets.py`. She needs 28 to pass.

| | Room | Free on each side |
|---|---|---|
| In its half of the road, street running up | 64 | 1.4 beside its mirrors |
| In its half of the road, street running across | 48 | 4.3 beside its mirrors |
| Parked in the middle of its sidewalk, street running up | 80 | 12.8 beside its box |
| Parked in the middle of its sidewalk, street running across | 72 | 18.5 beside its box |

## Part by part

It is longer by its parts and not stretched: the doors, the window, the wheels, the shelves and the parcels are each at a person's
size.

| Part | From |
|---|---|
| Tall plain box, short steep nose narrower than it, flat windshield with two streaks, sliding door right behind it, square lamps round the corners, dark skirt, light edge under the roof with a lamp at either end, ribs and a vent on the roof, blue-gray paint | the first boxy truck, `docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14/`, which the player said yes to (inbox #2277 in sandy-heron) |
| No parcel and no other sign on its side | the player's word (inbox #2292 in teal-magpie) |
| The open back: floor, walls with ribs, two shelves on posts along both walls, parcels, two of them in the aisle, two straps, the door to the cab, the back's own door rolled up | the first boxy truck. A shelf is 0.50 m deep, a parcel 0.28 to 0.56 m |
| Three red lamps over the opening and one at each corner, the light frame, the sill | the first boxy truck and the player's photos, `docs/reference/delivery-truck-open-rear-0[12].jpg` |
| Boxes over the rear wheels inside, two tires on each side at the rear, grips beside the opening | how such trucks are built |
| The cab behind the glass, the rims, the width | the mail truck's |

**The inside is the darkest of the three**, the player's pick (inbox #2298 in jolly-newt), by the first truck's own numbers. The room is
deeper now, so the daylight fades over the 2.3 m nearest the opening, which is what one sees from above, and not over its whole length. Heading north, its middle
brightness is 46 of 255 and 73% of it is darker than 60; the first truck at 1.9 has 52 and 65%.

## What looks weak

- The side is bare: 91 pixels of one blue-gray, until somebody sprays it.
- She is drawn from a lower camera than the vehicles and the passers-by, so she is 42 to 46 pixels high in the picture and stands
  higher than the 40 of the opening, though on the model 1.75 m go through 2.10. It is so at the mail truck's doors too.
- Heading north the far end of the room is black, so the door to the cab is not seen.
- It is higher than the mail truck and hides more of the house behind it.
- Its paint is that of the plain delivery van. The two are told apart by their shape: this one is higher, with a square roof, a light
  edge round it and a short nose.
- At 148 pixels it is over the 136 above which golden-pelican's plan offers a parked vehicle no tile beside a junction on a street
  running across. The mail truck is over it too.

## Tried and left

- A roof 78 pixels high with an opening of 48: 37 in the picture, just what a passer-by is high.
- The door further back with a small window between it and the windshield: it made the cab the mail truck's, and the mirror and the
  small window ran together. The first truck had left that window for the same reason.
- The mirror's two arms seen beside it from the side: they made a letter on the bare front post.
- An orange strap hanging from the rolled door: a bright dot in the dark.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
eb1a73e304b8ee8eacb7731a4cac703ad85f4b8f. The streets are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf (`refs/pull/2422/head`),
the ground of b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of
f736e398283ff062cd9269e3dacbe797432fa666 (`refs/pull/2424/head`), as in the mail truck's README.

Two runs into empty folders wrote the same pictures, shadows and measures byte for byte, the finer ones that are not kept included. The
`.blend` carries a date and differs; unpacked, it holds no folder of the machine it was made on.

```bash
here=docs/evidence/busy-marten-boxy-delivery-truck-real-size-2026-12-21 name=boxy_truck
blender --background --factory-startup --python-exit-code 1 --python $here/$name.py -- --out DIR/truck --blend DIR/$name.blend
mkdir -p $here/models/1.00/$name/shadow DIR/all DIR/parts
cp DIR/truck/${name}_{north,south}{,-east,-west}.png DIR/truck/${name}_{east,west}.png DIR/truck/report.json $here/models/1.00/$name/
cp DIR/truck/shadow/${name}_*.png $here/models/1.00/$name/shadow/
cp DIR/truck/measures.json DIR/$name.blend $here/

git fetch origin refs/pull/2422/head refs/pull/2410/head refs/pull/2424/head
git archive f791aec5326abc44aa3e4f9abe6b5d76da8044bf docs/evidence | tar -x -C DIR/all
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x -C DIR/parts
git archive f736e398283ff062cd9269e3dacbe797432fa666 docs/evidence/azure-lynx-all-the-fronts-2026-12-19 | tar -x -C DIR/parts
uv run python $here/sheets.py --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```
