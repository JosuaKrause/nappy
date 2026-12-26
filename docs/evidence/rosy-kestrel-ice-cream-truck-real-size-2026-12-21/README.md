# The ice cream truck at the mail truck's scale

For the queue entry rosy-kestrel. The player, of the mail truck's size beside her: "I'm okay with sizes like the mail truck"; "a lot
of the other ones look too small"; "we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk). So the ice cream truck
is modelled again, as large as people need it to be. Nothing in the game changes.

**Claim.** It is 5.80 m long and 2.86 m high to its roof, 25 pixels a metre like the people and the houses; a person stands in it and
sells from its window; with its mirrors it stays inside its half of the road. **Limits.** The pictures are put together from the art and
not captured from a run. Daylight only. Whether the seller is read at the size on the screen is the player's to say.

| Picture | What it shows |
|---|---|
| `beside.png` | Her, the mail truck, the smaller model from before (at the 1.9 it was planned at) and this one, heading east and north, four pixels for one of the game |
| `street.png` | Parked on both kinds of street, the mail truck driving past, as large as on the screen. Two of them, only to show both headings |
| `close.png` | The one on the street running across, twice as large as on the screen |
| `eight-directions.png` | All eight directions with their long shadows, three pixels for one of the game |

`models/1.00/ice_cream_truck/` has the game's pictures in all eight directions, the long shadow of each in `shadow/`, and in
`report.json` where a shadow is laid, in the form the mail truck's folder has. The wheels are in the one picture, since it stays
parked. `ice_cream_truck.blend` is the scene; rendered from that file it lacks the line round the whole truck.

## Its measures

Read off the model into `measures.json`.

| | Pixels | Metres |
|---|---|---|
| Footprint: long over the bumpers, wide over the tires | 145 by 53.6 | 5.80 by 2.14 |
| Wide, its box | 54.4 | 2.18 |
| Wide, over its counters | 60.8 | 2.43 |
| Wide, over its mirrors | 61.2 | 2.45 |
| High, to the roof | 71.5 | 2.86 |
| High, with the big cone | 98.3 | 3.93 |
| The sales window, wide and high | 33.5 and 27.5 | 1.34 and 1.10 |
| The counter over the ground, and over the floor inside | 36 and 20 | 1.44 and 0.80 |
| The cab's door, wide and high | 20.5 and 51 | 0.82 and 2.04 |
| The rear doors, wide and high | 40 and 46 | 1.60 and 1.84 |
| The room inside, high | 47 | 1.88 |

The table of every vehicle beside a person (`docs/evidence/sandy-lynx-every-vehicle-beside-a-person-2026-12-21/`) asks for at least
3.12 m, the first model's height and the 0.6 m its low room lacked. This one is 2.86 m high and its room is 1.88, enough to stand
in: what lies under its floor and over its ceiling takes 0.98 m, where it took 1.31 in the first model.

In the picture heading east it is 146 by 95 pixels with its line and its cone; the mail truck is 160 by 88. The length is the
assistant's pick, in the middle of the 5.5 to 6 m proposed for vans and boxy trucks, and so is the height.

Room, in pixels on the screen, printed by `sheets.py`. She needs 28 to pass.

| | Room | Free on each side |
|---|---|---|
| In its half of the road, street running up | 64 | 1.4 beside its mirrors |
| In its half of the road, street running across | 48 | 4.3 beside its mirrors |
| Parked in the middle of its sidewalk, street running up | 80 | 12.8 beside its box |
| Parked in the middle of its sidewalk, street running across | 72 | 18.5 beside its box |

## Part by part

It is longer by its parts and not stretched: the door, the window, the wheels and the seller are each at a person's size.

| Part | From |
|---|---|
| Tall straight box, short sloped hood, upright windshield in two parts, door slid back behind it with the cab inside | the photo of a real one, `docs/reference/ice-cream-truck-at-kerb-01.jpg` |
| Sales window high in the side with its counter, the panel of treats beside it, a sundae and a cone painted on the side | the photo; shapes only, no writing |
| Band along the foot that runs round the hood, round front lamps, lamps along the roof's edge | the photo |
| White air unit in front and two hatches at the rear of the roof, two tires on each side at the rear | the photo |
| Light blue, the darker blue of the band, the red line, the cream of the roof, the black round the window, the big cone, two doors at the rear | today's drawing, `art/events/ice_cream_van*.svg` |
| The flat of the roof, a darker `#cbc0aa` | nowhere: it sets the scoop off, which has the cream of the roof's edge |
| The room: a soft-serve machine, a freezer with cups, shelves, a lamp | how such trucks are built |
| Wheels with muted spokes | the crowd's cars |

The two sides are alike, as in today's drawing. A seller stands at either window, since no direction shows both. The toy's photos were
not needed.

## What looks weak

- The seller's head is 7 pixels wide. The paper cap, the white shirt and the cone held out say what the person does; the face does not.
- The roof takes over a third of the picture from the side, as on every tall vehicle under this camera.
- Heading north or south neither window is seen, only the end of either counter. The cone and the rear or the hood have to say
  what it is.
- The cab behind the open door is dark, and heading east the driver's seat shows only its foot.
- It hides 1 row more of what is behind it than the mail truck along its roof, and 7 at its cone.

## Tried and left

- The smaller model of this pull request, 3.40 m long with nobody at its window: `44c0cfc125c2e5825df3dbec382a6011f42149ab`
  (`refs/pull/2318/head`), with its version in the photo's white and blue.
- The seller upright behind the counter: from above, the window's top edge cut the head off. So the seller leans out.
- The red board that swings out beside the real one's door: it carries a word.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f. The streets are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf (`refs/pull/2422/head`),
the ground of b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of
f736e398283ff062cd9269e3dacbe797432fa666 (`refs/pull/2424/head`), as in the mail truck's README. The scripts here are at
`refs/pull/2318/head`.

```bash
here=docs/evidence/rosy-kestrel-ice-cream-truck-real-size-2026-12-21 name=ice_cream_truck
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

Two runs into empty folders wrote the same pictures and shadows byte for byte, the finer ones that are not kept included. The
`.blend` carries a date and differs; unpacked, it holds no folder of the machine it was made on.
