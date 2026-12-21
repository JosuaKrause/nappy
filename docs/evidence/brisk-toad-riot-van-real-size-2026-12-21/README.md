# The riot van at the mail truck's scale

For the queue entry brisk-toad: the night raid's dark police van. The player, of the mail truck's size beside her: "I'm okay with
sizes like the mail truck"; "a lot of the other ones look too small"; "we don't have to match real world size exactly every time"
(inbox #2512 in olive-hawk). They had said yes to the smaller van's look: "the riot van and army truck look good" (inbox #2336 in
amber-lemur). So it is modelled again at the size of the people, 25 pixels a metre. Nothing in the game changes.

**Claim.** It is 5.92 m long and 2.76 m high; somebody with a helmet on stands in it and steps out of its side door; with its
mirrors it stays inside its half of the road. What the yes was given to is kept: dark, a cage over every window, a ram in front, no
lamps on its roof, its doors shut. **Limits.** The pictures are put together from the art and not captured from a run. Daylight only.

| Picture | What it shows |
|---|---|
| `beside.png` | Her, the mail truck, the van before (at the 1.9 it was planned at) and now, heading east and north, four pixels for one of the game |
| `side.png` | The side view beside her and the mail truck, three times as large as on the screen, and as large as on it |
| `doors.png` | The side door open: two guards on the spots where the game would put them beside this van, and one clear of the door; four pixels for one |
| `street.png` | Parked on both kinds of street, the mail truck driving past, as large as on the screen. Two of them, only to show both headings |
| `eight-directions.png` | All eight directions with their long shadows, three pixels for one |

`models/1.00/riot_van/` has the game's pictures in all eight directions, the long shadow of each in `shadow/`, and in `report.json`
where a shadow is laid, in the form the mail truck's folder has. The wheels are in the one picture, since it stays parked.
`models/1.90/riot_van/` is the van before, for `beside.png`, and `models-open/` the van with its right door open, for `doors.png`.
`riot_van.blend` is the scene; rendered from that file it lacks the line round the whole van.

Footprint: 36 files, 1.4 MB.

## Its measures

Read off the model into `measures.json`.

| | Pixels | Metres |
|---|---|---|
| Footprint: long over the ram and the step behind, wide over its box (its tires stand under it) | 148 by 54.4 | 5.92 by 2.18 |
| Wide, over its running boards | 60.4 | 2.42 |
| Wide, over its mirrors | 61.2 | 2.45 |
| High, to the roof | 69 | 2.76 |
| High, over the hatch on it | 71.6 | 2.86 |
| The sliding door, wide and high | 24 and 49 | 0.96 and 1.96 |
| Its way in, over the floor | 24 and 47 | 0.96 and 1.88 |
| The cab's door, wide and high | 22.6 and 47 | 0.90 and 1.88 |
| The two rear doors together, wide and high | 44.8 and 47.4 | 1.79 and 1.90 |
| The running board and the floor, over the ground | 10.2 and 16 | 0.41 and 0.64 |
| The room inside, long, wide and high | 85, 46.8 and 48 | 3.40, 1.87 and 1.92 |

Heading east its picture is 150 by 86 pixels with its line; the mail truck is 158 pixels long. The length is the assistant's pick
within the 5.5 to 6 m proposed for vans, and so is the height, a little under the mail truck's 2.80 m box.

Room, in pixels on the screen, printed by `sheets.py`. She needs 28 to pass.

| | Room | Free on each side |
|---|---|---|
| In its half of the road, street running up | 64 | 1.4 beside its mirrors |
| In its half of the road, street running across | 48 | 4.3 beside its mirrors |
| Parked in the middle of its sidewalk, street running up | 80 | 12.8 beside its box |
| Parked in the middle of its sidewalk, street running across | 72 | 18.5 beside its box |

## How it got longer

By its parts, each at a person's size, and nowhere by stretching:

- **Four windows a side for three**, all alike, 0.68 m wide: the cab's, the side door's and two behind it in place of one long one.
  Each has three bars a pixel wide with three pixels between them.
- **The side door** is one a person walks through, about the van's middle, with a running board under it and a rail beside it.
- **The windshield's cage** has four bars two pixels wide. From the side they lie slanted, one close over the other, and only a few
  broad ones stay apart there.
- **The roof** has a hatch of 0.80 m, three seams between its plates for two, and two vents.
- **The wheels** are the van's steel ones with five round holes, 0.85 m high.
- Kept from the van before: the colors, the ram with its two uprights and its tube, the blunt hood with its slots, the guards on the
  headlamps, the amber lamp behind the nose, the rail along the waist, the mirrors, the two doors behind with bolts and hinges,
  the blank plate, the step across.
- **The room** has a ridged floor, a bench along either wall and shields in a rack. It is only in the model with a door open.

## The men it lets out

**The game lets two out, not four** (`HuntSpec.letting_out(2)` in the row `night_raid`), and only from the van parked elsewhere in the
city; the two at her own door let nobody out.

- **The door beside one of them.** A person is 1.75 m; the way in is 1.88 m high and 0.96 m wide, the floor 0.64 m up with the
  running board between. They go through one at a time.
- **Where they stand.** `EventInstance._door_at()` puts each beside the van's flank, clear of the circle it blocks (44 pixels) by his own
  reach (9) and 1 more: 54 from its middle, and 14 to either side along it. The door's middle is the van's middle, so the two
  spots lie at the door's two edges with no change along the van.
- **For the install: across the van it has to change.** The circle of 44 no longer covers a van of 148 by 54.4: 30 pixels stick out of
  it at either end. Once the van blocks its footprint, a rectangle, `rounding_radius()` is 0 for it and the men would be put 10 pixels
  from its middle, inside it. The spot is then half its width over the running boards and his reach: 30.2 + 9 + 1 = 40.2 from its
  middle, as `doors.png` has them.
- **The door is shut in all eight pictures**, as today, so the men appear beside a shut door unless the install opens it. Open, it stands out
  4.2 pixels and its cage 2.2 more, past the mirrors, which only a parked van can do.

**The pair at her door** stand 192 pixels apart, middle to middle (`RAID_VAN_OFFSET_TILES`, 3 tiles of 32 either side of the door), so 44
pixels are free between their ends.

**At a corner**: over 136 pixels long, it gets no tile beside a junction on a street running across (curly-marmot's plan, section 5).
Every length from 5.5 m up is over it.

## What looks weak

- Heading east or west the windshield's bars are slanted strokes in a strip 8 pixels wide.
- It is as dark as the road: its outline is faint there. On the sidewalk, where it stands, it is the darkest thing.
- The roof takes over a third of the picture from the side, as on every tall vehicle under this camera, and is mostly bare plates.
- The people who chase her are drawn from a lower camera than the vehicles, so a guard's picture is 44 pixels high and the door's 38. He
  fits through it by measure, and does not look it when he stands right in front.
- Through the open door one sees the floor and little else, since the camera looks down.

## Tried and left

- Bars a pixel wide over the windshield, ten, then six, then five: heading east a flat pale strip, then a checkered one.
- A line round each window's cut: a red-brown stripe behind the bars.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
eb1a73e304b8ee8eacb7731a4cac703ad85f4b8f. The streets are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf (`refs/pull/2422/head`), the ground of
b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of f736e398283ff062cd9269e3dacbe797432fa666
(`refs/pull/2424/head`), as in the mail truck's README. The scripts here are at `refs/pull/NUMBER/head`.

```bash
here=docs/evidence/brisk-toad-riot-van-real-size-2026-12-21 name=riot_van
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
keep() {
  mkdir -p $2/shadow
  cp $1/${name}_{north,south}{,-east,-west}.png $1/${name}_{east,west}.png $1/report.json $2/ 2>/dev/null
  cp $1/shadow/${name}_*.png $2/shadow/
}
run $here/$name.py -- --out DIR/shut --blend DIR/$name.blend
run $here/$name.py -- --out DIR/open --open --view east
run $here/before.py -- --out DIR/before
keep DIR/shut $here/models/1.00/$name; keep DIR/open $here/models-open/1.00/$name; keep DIR/before $here/models/1.90/$name
cp DIR/shut/measures.json DIR/$name.blend $here/

mkdir -p DIR/all DIR/parts
git fetch origin refs/pull/2422/head refs/pull/2410/head refs/pull/2424/head
git archive f791aec5326abc44aa3e4f9abe6b5d76da8044bf docs/evidence | tar -x -C DIR/all
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x -C DIR/parts
git archive f736e398283ff062cd9269e3dacbe797432fa666 docs/evidence/azure-lynx-all-the-fronts-2026-12-19 | tar -x -C DIR/parts
uv run python $here/sheets.py --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```

Two runs into empty folders wrote the same pictures, shadows and measures byte for byte. The `.blend` carries a date and differs;
unpacked, it holds no folder of the machine it was made on.
