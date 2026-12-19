# A park bench and who sits on it, from the side

Benches for the park paths that run up and down the screen, facing the path, some with somebody on them. They are modelled
in Blender in the style of the new city (`docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14/`). Nothing in the
game changes: these are pictures to look at, for the queue entry `docs/todo/2026-12-19-dappled-gecko/`.

**What is asked:**

1. In `3-park-path.png`, which has the size on screen: do the benches beside the path read as benches that face it, the
   empty ones too?
2. Are the three ways of sitting in `2-who-sits-there.png` right, or is one to go?

## The pictures

| Picture | What it shows |
|---|---|
| `1-the-bench.png` | Today's bench, then the new one from the front and from both sides |
| `2-who-sits-there.png` | One of the crowd's pedestrians, standing and then seated in three ways, from the front and from both sides |
| `3-park-path.png` | A park path running up and down, three benches on each side of it, some taken and some free, the mother with the stroller between them |
| `4-park-path-three-times-as-large.png` | The same, enlarged |

The first two have the size on screen above and the same three times as large below. Every picture is in the game's own
pixels.

## The bench

- Two meters long, as in the planned city: 48 pixels, where today's is 30. The seat is 40 cm high and the back 90 cm.
- Nine wooden slats, five to sit on and four to lean on, bolted to three frames of cast iron with feet. The frames at the
  ends have arm rests, and a rod runs under the seat from end to end.
- The rough bench of `8-four-blocks.png` in that folder has a seat of 52 cm, too high for the feet of who sits on it to
  reach the ground, and wooden arm rests. These are iron: from the side, wooden ones could not be told from the seat.
- A brace under each arm rest was taken out again: at the size on screen it only made the near end messy.

## Who sits on it

The crowd's modelled pedestrian, the same body, clothes, face and coat colors, with the skeleton bent into a seat: the
weight on the slats, the back against the back rest, both shoes on the ground, or one with the legs crossed. No photograph of a
bench or of somebody on one is among `docs/reference/`; the seated street musician there (`street-musician-guitar-01.jpg`)
showed how the thighs and the shins lie.

## The ground each one blocks

Taken from the model: everything pressed straight down onto the map, and the rectangle round that. Pixels of the map.

| Seen from | Who is on it | Across | Up and down the screen |
|---|---|---|---|
| The front | nobody | 48.0 | 12.0 |
| The front | somebody who rests; leans forward; has the legs crossed | 48.0 | 16.6; 16.4; 18.8 |
| Either side | nobody | 18.6 | 30.8 |
| Either side | somebody who rests; leans forward; has the legs crossed | 25.7; 25.4; 29.2 | 30.8 |

**The mother needs 28 to pass, and the planned path is 40 wide.** What is left of it between two benches that face each other:

| Where the benches stand | Both free | Both rest | Both lean forward | Both with legs crossed |
|---|---|---|---|---|
| Set back on the grass, so that the shoes end at the path's edge (as in the pictures) | 40.0 | 40.0 | 40.0 | 33.6 |
| With the seat at the path's edge | 40.0 | 25.8, shut | 26.4, shut | 18.8, shut |

So a bench stands back from the path: its middle 15.5 pixels from the path's edge. Today's bench blocks nothing at all; she walks through it.

## What they cannot show

- They are composed stills and no capture of the game. The path, the trees and where everybody is are picked by hand.
- Everybody on a bench has the one face and hair the crowd has; today's elder with the gray hair is not modelled.
- A person sits in the middle of the bench. Nobody sits beside anybody.

## The other files

- `bench.py` models the bench, seats the pedestrian and renders them in Blender with no window. It takes the camera, the light
  and the way a thing is drawn from `corner.py` (sandy-penguin) and the pedestrian from `walker.py` (speckled-magpie) and
  `walkers.py` (teal-osprey).
- `parts/` has what it renders at the game's size, with the bench and the people seen from behind too, which no sheet shows. What an arm
  rest or a slat hides of a person is cut out of the person's pictures, so they are laid over the bench as they are.
  `report.json` has the canvases, the ground points and the ground in all four directions.
- `sheets.py` puts the pictures together and prints the room left on the path, and how far each side is from the other mirrored:
  the bench not at all, a person in 20 to 204 pixels a picture, since nobody sits the same on both sides. So a person has a
  picture of their own for each side.

## Make them again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made from main at
20e8d7ee2a0121db722c3cd2342053ced783cb4e. A second run gives the same bytes.

```bash
here=docs/evidence/dappled-gecko-bench-from-the-side-2026-12-19
tools/svg-preview.sh --scale 1 --out DIR/today art/crowd/park_bench.svg art/crowd/park_sitter_{body,trim}.svg
blender --background --factory-startup --python-exit-code 1 --python $here/bench.py -- --out $here/parts
uv run python $here/sheets.py --renders $here/parts --today DIR/today --out $here
```
