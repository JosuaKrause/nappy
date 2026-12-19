# How a parked van fills its sidewalk

Pictures for the queue entry `docs/todo/2026-12-14-golden-pelican/`. As planned, a van parked on a street running across the screen
leaves a strip of its sidewalk empty on both sides, and that street's road looks narrow (inbox #2419). Nothing in the game changes.

**The streets as they stand now are `j-wider-van.png`**: a street running up has sidewalks of 80 pixels and a road of 128, a street
running across sidewalks of 72 and a road of 96, and the delivery van is as big as a real one. The other pictures are the way there, each
answered by the player before the next; of G (72) and H (80) they chose neither in words, and 72 is what the van was then drawn on.

| Picture | What it shows |
|---|---|
| `j-wider-van.png`, `long-van.png` | J, the van of real size on those streets, parked and driving (inbox #2428), and beside G |
| `d-chosen.png` | **D**, put together from what they said (inbox #2425), as large as on the screen |
| `d-chosen-large.png` | The piece of D with both parked vans and her, three times as large |
| `wider.png`, `e-72-54.png`, `f-80-60.png` | D with wider sidewalks, as the player asked (inbox #2427): E, 72 pixels running up and 54 across, 11 free on each side of a parked van; F, 80 and 60, 14 to 15 free. A walker is 18 to 20 wide and she needs 28. `wider.py` draws out the ground of D's sidewalks; the roads are D's |
| `deeper-walks.png`, `g-80-72.png`, `h-80-80.png` | The player took F's street running up and found the sidewalk of the one running across still too narrow (inbox #2427): G, 72 deep, about 20 free on each side of a parked van; H, 80 deep, 24 free |
| `d-beside-c.png`, `d-beside-0.png` | D beside each of the two looked at before, the same corner of the crossing at the same size (`beside.py`). D alone has the new ground, so the slabs and marks differ for that too |
| `0-and-c.png` | What was looked at before: 0, as planned, and C, with the vehicles drawn 1 / 0.643 times as deep and every road 96 wide |

## D: what the player chose first

"use the new ground for the picture as well. C I like the street layout can you use that with the cars from 0? position each in the middle
of the sidewalk/road", then "also the vertical road needs some more space" and "btw you can make the tiles rectangular instead of square"
(inbox #2425).

- **A tile is 32 wide and 24 deep.** Both kinds of street have two tiles of sidewalk, four of road and two of sidewalk: 64, 128 and 64
  pixels on a street running up, 48, 96 and 48 on one running across. A street running across is 192 in all, as today. That four tiles of
  road and a depth of 24 are what the words ask for is the orchestrating session's reading.
- **The vehicles are those of 0.** The camera's tilt shows ground that runs up the screen at 0.643 of its length, so a tile as deep as the
  tilt makes it would have 20.6.

Free on each side of the ground under its tires, in pixels, printed by `chosen.py`; she needs 28 to pass:

| Vehicle | Street running across | Street running up |
|---|---|---|
| Delivery van, in the middle of its sidewalk | 8.1 toward the house, 7.6 toward the road | 6.9 and 6.9 |
| Car, in the middle of its half of the road | 7.9 and 10.1 | 8.6 and 8.6 |

As planned the van leaves about 16 on a street running across.

## What looks weak, and what is not shown

- **Two people pass on a sidewalk 48 deep, but closely.** She and the walker beside her stand 24 apart, and his legs are partly behind her.
- A vehicle driving across looks a little too far from the lower edge of its half, since its body is drawn up the screen from its tires.
- **The ground is pressed, not rendered again**: the pieces of the modelled ground are laid in square tiles and made 0.75 times as deep,
  so its joints and specks are a little softer. Those pieces are made for a road of 96 running up and one of 64 running across; the
  crossings, the lines and the waiting bars are laid out here for four tiles from their own pixels. The curbs, the corners and the rest
  are the same pieces, pressed.
- The depth of a block is not settled and not shown. Ten rows of 24 are 240; thirteen are 312, the nearest to the 320 of before.
- The roofs are the plain ones, and it is day. The picture is put together and not captured from a run.

## Make them again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made from main at
772757e4b64520b063c752d073571b05c7c6bf68, the ground from b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b of `refs/pull/2410/head` and the fronts from
d24b86fb88cb5acca0c144a2ef626c035786130b of main. `deeper.py` renders the vehicles of C, `models/` has them, `ways.py`
puts 0 and C together and `chosen.py` D.

```bash
here=docs/evidence/golden-pelican-a-van-fills-its-sidewalk-2026-12-19
ground=docs/evidence/sandy-penguin-the-ground-2026-12-19 fronts=docs/evidence/azure-lynx-all-the-fronts-2026-12-19
git fetch origin main refs/pull/2410/head
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b $ground | tar -x -C DIR
git archive d24b86fb88cb5acca0c144a2ef626c035786130b $fronts | tar -x -C DIR
uv run python $here/chosen.py --ground DIR/$ground --fronts DIR/$fronts

for vehicle in car delivery_van; do
  blender --background --factory-startup --python-exit-code 1 --python $here/deeper.py -- \
    --vehicle $vehicle --size 1.9 --out DIR/$vehicle
  docs/evidence/how-big-the-vehicles-are-2026-12-14/keep.sh DIR/$vehicle $here/models/1.90/$vehicle
done
uv run python $here/ways.py
```

## A delivery van of real size

The people and the houses are 25 pixels a metre. At that scale the planned delivery van is 3.4 m long and 1.8 m high, so
nobody could stand in it. `long_van.py` models one 5.6 m long, 2.5 m high and 2.2 m wide over its tires, with a hood, doors for the cab and three
panels along the hold; it is 140 pixels long and 55 wide where the planned one is 86 and 50. `long.py` puts it on the
crossing with G's sidewalks: `j-wider-van.png`, and beside G in `long-van.png`. On the street running across it stands 27
pixels from the houses, which she cannot pass and the van hides, and 10 from the curb. One drives in
each kind of street: 4 pixels are free on each side of it in its half of the road going up, 6 in the one going across, and
its mirrors, which stand out 2 pixels, stay inside. Its pictures are in `models-long/`. Its folds are thin beams of the
model itself, since Blender's line tool draws hidden edges through the hood (inbox #2434). Shadows end at the foot of the houses.

    blender --background --factory-startup --python $here/long_van.py -- --out DIR/van
    docs/evidence/how-big-the-vehicles-are-2026-12-14/keep.sh DIR/van $here/models-long/1.90/delivery_van
    uv run python $here/long.py --ground DIR/$ground --fronts DIR/$fronts

The cars are short by the same measure: 3.5 m, where a real one is about 4.5.
