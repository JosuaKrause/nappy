# The sewer crew's repair van and its work site at the mail truck's scale

For the queue entry quiet-bunny. The player, of the mail truck's size beside her: "I'm okay with sizes like the mail truck"; "a lot
of the other ones look too small"; "we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk). So the sewer crew's
van is modelled again as a work van one stands in, with a work site a person has room in. Nothing in the game changes.

**Claim.** The van is 5.52 m long and 3.00 m high to its roof, 25 pixels a metre like the people and the houses; with its mirrors
it stays inside its half of the road. Its site stands wholly on the sidewalk with it, and van and site together are 7.84 m
long. **Limits.** The pictures are put together from the art and not captured from a run. Daylight only. The worker stands still.
The cable crew's and the power crew's vans are not made.
The pictures do not show the place the player wants: there the van stands 12 px lower than the middle of the upper sidewalk of a
street running across and in the middle on a street running up, with cones on the road (inbox #2572).

| Picture | What it shows |
|---|---|
| `beside.png` | Her, the mail truck, the smaller model from before (at the 1.9 it was planned at) and this one, heading east and north, four pixels for one of the game |
| `street.png` | Parked on both kinds of street, the mail truck driving past, as large as on the screen. Three of them, only to show the headings |
| `close.png` | The one on the street running across, twice as large as on the screen |
| `facing-down.png` | Facing down the screen: with its site behind it, where the van hides it, and in front of it, as picked |
| `eight-directions.png` | All eight directions with their long shadows, three pixels for one of the game; facing down with the site in front |

`models/1.00/` has the game's pictures, the long shadow of each in `shadow/`, and in `report.json` where a shadow is laid, in the form
the mail truck's folder has:

- `repair_van/`: van and site, the site behind, in all eight directions.
- `repair_van_ahead/`: facing down the screen with the site in front of its nose.
- `repair_van_alone/` and `work_site/`: the van and the site each by itself in the four directions a vehicle is parked in, so that
  the game may put the site at either end and another crew's van at the same site. The hose is in neither.

`models/1.90/repair_van/` is the smaller one from before. `repair_van.blend` is the scene of `repair_van/`; rendered from that file it
lacks the line round the whole.

## Its measures

Read off the model into `measures.json`.

| | Pixels | Metres |
|---|---|---|
| The van: long over its bumpers, wide over its tires | 138 by 53.4 | 5.52 by 2.14 |
| Wide, its box | 54.4 | 2.18 |
| Wide, over its mirrors | 61.6 | 2.46 |
| High, to the roof | 75 | 3.00 |
| High, over the pipes on it | 84.8 | 3.39 |
| The room inside, long, wide and high | 46.3 by 51.2 by 50 | 1.85 by 2.05 by 2.00 |
| The opening at the rear, wide and high | 42 by 47 | 1.68 by 1.88 |
| The cab's door, wide and high | 20.9 by 38 | 0.84 by 1.52 |
| The site: long, wide over its cones and feet | 58 by 59.5 | 2.32 by 2.38 |
| Inside the barrier: from the van to the far bar, side to side | 46 by 50 | 1.84 by 2.00 |
| The hole, across | 21 | 0.84 |
| The round rail, across and high | 24 and 27 | 0.96 and 1.08 |
| **Van and site, long** | **196** | **7.84** |

One steps up into the cab and sits, so its door is lower than a person. The worker is as big as the people walking by, 25 of his
41.5 pixels below the ground; `work_site.build(depth=...)` puts him higher or lower. The length and the height of the van are the
assistant's picks: 5.5 to 6 m and at least 2.9 m were proposed.

Room, in pixels on the screen, printed by `sheets.py`. She needs 28 to pass.

| | Room | Free on each side |
|---|---|---|
| In its half of the road, street running up | 64 | 1.2 beside its mirrors |
| In its half of the road, street running across | 48 | 4.2 beside its mirrors |
| Parked in the middle of its sidewalk, street running up | 80 | 12.8 beside its box, 10.2 beside its site |
| Parked in the middle of its sidewalk, street running across | 72 | 18.5 beside its box, 16.9 beside its site |

**How van and site share the length.** The van takes 138 and the site 58 of the 196, one behind the other, and nothing stands
beside the van. The spot the pictures stand on is the middle of the two together. Golden-pelican's plan offers a parked vehicle no
tile from whose middle it leaves under 28 of the crossing street's sidewalk. By that:

| The middle of van and site on | Street running up, 72 at the corner | Street running across, 80 at the corner |
|---|---|---|
| the first tile after a junction | 25.0 left: refused | none left, 2 over the road: refused |
| the second | 57.0 left: offered | 30.0 left: offered |

So a block of 10 tiles has 8 for it, on both kinds of street, whichever end the site is at. The plan before had withheld one tile, the
one at the van's back.

## Part by part

| Part | From |
|---|---|
| A van's cab with a taller, wider box behind it; the window high at the rear, the locker with louvers and round latches, the long drawer over the sill, the rub rail; the white air unit on the roof | the photo, `docs/reference/repair-van-at-manhole-01.jpg` |
| The barrier of posts on rubber feet with one striped bar on three sides; the round steel rail; the cover flat on the ground; the coil of cable, partly under the bar; a cone outside the barrier | the photo |
| Gray-green, the lighter roof, the cream stripe, red under amber lamps at the rear, the big reel in the side and its hose, three cones, a worker in a yellow hat and an orange vest, the yellow and red of the barrier | today's drawing, `art/events/repair_van_sewer*.svg` |
| The bay the reel stands in goes through from side to side, so that one reel is seen from both | how a hose van can be built |
| The room: a second reel for the suction hose, shelves with a pump, buckets, crates and a red toolbox, rubber boots, stock at the far end; the door rolled up over the opening | what a sewer crew has |
| Two lengths of sewer pipe and an amber beacon on the roof | the first model |
| The hole's iron ring, its brick shaft that gets darker downward, its rungs | how a manhole is built |
| Wheels with muted spokes, two tires on each side at the rear | the crowd's cars, and the photo |

No writing, sign or number is on it; the red mark on the photo's van is left out.

`repair_van.shell(paint)` is the van with an empty bay, an empty room and a bare roof in a crew's colors, for the cable crew's and the
power crew's; `sewer()` puts in what is this crew's. `work_site.build()` takes the end of any van.

## What looks weak

- Facing down the screen with its site behind it, the van hides all of it but the edge of one cone. With the site in front of the
  nose all of it is seen, and that is what is picked here; a crew that parks before the hole is as likely as one that parks behind it.
- Heading west, the near bar of the barrier crosses the worker's chin, and heading east the lower ring of the rail his neck.
- From the side the coil is mostly behind a post and the cover.
- From the side the two pipes on the roof are two brown bars; their open ends say what they are from the rear alone.
- On the dark road of the sheets the cable and the hole are fainter than on a sidewalk, where they stand in the game.
- Under this camera the roof takes over a third of the picture from the side, as on every tall vehicle.

## Tried and left

- The smaller model of this pull request, 48 pixels for van and site, its barrier a pixel from the hole's ring, its rail less than half
  round, the site beside the van: `e335d214ff29deeabb490158e5990558630d72f7` (`refs/pull/2316/head`).
- A site 48 long: the bars stood at the ring again.
- A cone beside the front of the cab, so that one was seen from the front: a sliver of it stuck out from behind the van on the way up.
- The two pipes side by side and as long as the box: from the side one brown plank.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
8b58e09dbba88ba51252d2722c101db4b90f3e62. The streets are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf (`refs/pull/2422/head`),
the ground of b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of
f736e398283ff062cd9269e3dacbe797432fa666 (`refs/pull/2424/head`), as in the mail truck's README. The scripts here are at
`refs/pull/2316/head`.

```bash
here=docs/evidence/quiet-bunny-sewer-repair-van-real-size-2026-12-21
blender --background --factory-startup --python-exit-code 1 --python $here/repair_van.py -- --out DIR/van --blend DIR/repair_van.blend
for name in repair_van repair_van_ahead repair_van_alone work_site; do
  mkdir -p $here/models/1.00/$name/shadow
  cp DIR/van/$name/shadow/${name}_*.png $here/models/1.00/$name/shadow/
  cp $(ls DIR/van/$name/${name}_*.png | grep -v -e _body -e _wheels) DIR/van/$name/report.json $here/models/1.00/$name/
done
cp DIR/van/measures.json $here/
zstd -dc DIR/repair_van.blend | zstd -19 > $here/repair_van.blend  # smaller, and Blender opens it as it is

git fetch origin refs/pull/2422/head refs/pull/2410/head refs/pull/2424/head refs/pull/2316/head
mkdir -p DIR/all DIR/parts
git archive f791aec5326abc44aa3e4f9abe6b5d76da8044bf docs/evidence | tar -x -C DIR/all
git archive e335d214ff29deeabb490158e5990558630d72f7 docs/evidence/quiet-bunny-sewer-repair-van-2026-12-14 | tar -x -C DIR/all
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x -C DIR/parts
git archive f736e398283ff062cd9269e3dacbe797432fa666 docs/evidence/azure-lynx-all-the-fronts-2026-12-19 | tar -x -C DIR/parts
# The one from before, into models/1.90/repair_van/:
blender --background --factory-startup --python-exit-code 1 \
    --python DIR/all/docs/evidence/how-big-the-vehicles-are-2026-12-14/sized.py -- \
    --vehicle repair_van --size 1.9 --view east --view north --out DIR/before
uv run python $here/sheets.py --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```

Two runs into empty folders wrote the same pictures and shadows byte for byte, the finer ones that are not kept included. The
`.blend` carries a date and differs; unpacked, it holds no folder of the machine it was made on.
