# tiny-badger: the crowd's car, rendered in its three parts

Evidence for the queue entry tiny-badger: the car modelled in Blender for the trial rosy-dolphin
(`../rosy-dolphin-blender-car-2026-12-13/`) as the crowd's car in the game.

## What it shows, and its limits

**Claim.** The trial's model, rendered as body, trim and wheels for each of the five views, gives
fifteen pictures on the canvases and ground rows of today's fifteen SVGs. Registered under
`art/illustrated/svg-transfer/crowd/`, they are drawn by the game with no change to its code, in the
six paints and eight directions, and the body and trim ride over the wheels with no road showing in
the gap.

**Limits.**

- The before and after pictures share a seed and flags, not a frame: the capture is timed by the
  clock, so cars and walkers stand a few pixels apart between the two.
- The crowd has no parked cars. Its cars drive, turn and stand still in traffic, and that is what is
  shown.
- The event vehicle shown beside crowd cars is the delivery van. No capture has a police car close
  to one.
- The two crashed cars that close a street (`art/closures/crashed_car*.svg`) are drawn as the SVG
  crowd car and are not converted here.
- The shadows are today's ovals.

## What is in the folder

- `sheet.png`: the parts of each view, the car put together at rest and lifted a pixel, and the six
  paints in the eight directions. Assembled from the pictures, not captured.
- `style.png`: the street before, with the car in the trial's own style, and as it is.
- `captures/`, each `-before` and `-after`, and two with a `-trial-style` as well:
  - `main-road`: cars on a main road by day; `delivery-vans`: beside drawn event vehicles.
  - `turn`: eight frames of one car turning round in an ordinary street that is closed ahead.
  - `red-light`: a car waiting at a red light.
  - `marks`: a car with the halo round its outline, under the red marks over the mother.
  - `checkpoint-night`: cars at a checkpoint in the blackout.
- `large/`: the fifteen parts at sixteen times the game's size.
- `parts.py` renders the parts, `sheet.py` makes `sheet.png`, `compare.py` makes `style.png`.

## Making the pictures again

Source revision: `1446f755acd89fcf706bd73050cf1a65ca9b1558`, reachable through
`refs/pull/2202/head`, the pull request that adds this folder. The pairs `turn`, `red-light`,
`marks` and `checkpoint-night` are from that commit, with the fifteen PNGs and without them;
`main-road` and `delivery-vans` are from `52a9c72d953581a55507d12af4855331ef5840b2` on main, without
them and with them added. Blender 5.2.5 LTS, run as a script with no window; no server, add-on or downloaded asset is
used. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/tiny-badger-blender-car-parts-2026-12-13
blender --background --factory-startup --python-exit-code 1 --python $HERE/parts.py -- \
    --out "$SCRATCH/street"
blender --background --factory-startup --python-exit-code 1 --python $HERE/parts.py -- \
    --out "$SCRATCH/trial" --style trial
uv run python $HERE/sheet.py --parts "$SCRATCH/street" --trial-parts "$SCRATCH/trial" \
    --trial docs/evidence/rosy-dolphin-blender-car-2026-12-13 --out "$SCRATCH"
cp "$SCRATCH"/street/car_*.png art/illustrated/svg-transfer/crowd/
```

Run twice into fresh folders on one machine, every PNG came out byte for byte the same.

The captures are `tools/shot.sh <out.png> <seconds> --invincible --player-view` with these flags.
For a "before", the folder `art/illustrated/svg-transfer/crowd/` is moved away first.

| Capture | Seconds | Flags |
|---|---|---|
| `main-road` | 8 | `--seed 4242 --day 4 --force police_patrol --spawn signal --zoom 0.8` |
| `delivery-vans` | 6 | `--seed 4242 --day 4 --spawn event:delivery_van` |
| `turn` | 19 | `--seed 7 --spawn closure:0 --walk 1.2s`, `--press snapshot_burst` at 4, 8, 12 and 16; the first burst |
| `red-light` | 20 | `--seed 4242 --spawn signal --walk 1.3w`, `--press snapshot_burst` at 5, 9, 13 and 17; the last frame of the fourth burst |
| `marks` | 8 | `--seed 4242 --spawn arterial --walk 1.2e` |
| `checkpoint-night` | 14 | `--seed 4242 --day 13 --blackout --spawn arterial` |

The last four are cut from the 1280 by 720 frame.

## The settings

The art style stays and the model under it is what changes (inbox #2201 in bouncy-hedgehog), so the
street's drawing wins where the trial's departs from it. The model, the camera (40 degrees down), the light's direction and the renderer are the trial's:
`parts.py` runs the trial's `car.py` and holds no copy of it. What differs is how it is drawn.

| | The trial | The street, as installed |
|---|---|---|
| Line round the car | 0.8 pixels outside the edge, near-black | 0.8 pixels centered on the edge, `3b2d32`, darkened by the paint on the body: the SVG car's stroke |
| Steps of the paint | 100, 84, 74 and 62 percent | 100, 95.7 and 86.3 percent: the SVG car's fills |
| Lines at folds | 0.55 pixels | 0.55 pixels, in the outline's color |

**Where the street's style gives way:** the fold lines stay thinner than the outline. At 0.8 pixels
the posts between the windows, and the sides of the front and back views, close up into one dark bar.

**How the parts are cut.** Every point of the large picture belongs to one part. Where a pixel at
the game's size holds more than one, a lower part's alpha is what makes the three, laid over each
other, the whole picture's own mean. The dark recess a wheel stands in, and the slivers of the
far-side wheels under the body, are trim: the paint must not tint them and they ride with the body.
The recess goes on 2 pixels behind each wheel, more than the body's 1 pixel lift.

## What was measured

- **The parts put together against the trial's whole pictures** (the trial's style and paint), of
  255 levels: at most 5.0 in any view, 0.46 or less on average.
- **The road showing through a pixel inside the car**: at most 1 percent at rest and 5 percent with
  the body lifted a full pixel.
- **The crowd's atlas page**: 272 by 218 before and after, so no more graphics memory; its file goes
  from 32,581 to 38,652 bytes.

## What was hard to match

- **The side view shows the roof**, as about two fifths of the car's height, since one camera sees
  every view from 40 degrees up. The SVG car
  and the drawn event vehicles are seen from level in theirs.
- **The front and back views stand narrower on the road**: the modelled wheels sit inside the body's
  width, where the SVG car's stand out past it.
