# rosy-dolphin: one car modelled in Blender, beside today's

Evidence for the queue entry rosy-dolphin, a trial of graphics modelled in Blender and rendered to
the game's raster art.

## What it shows, and its limits

**Claim.** One model of a parked car, seen by one camera, gives all five views the game draws of a
crowd car, on the same canvases, standing on the same ground row, in the same palette, with dark
lines of about the same weight. `sheet.png` sets it beside today's car in all eight directions.

**Limits.** A trial: nothing here is in the game, in `art/` or on an atlas page. The sheet is put
together from the art, not captured from a run, and holds one paint, no light level and no bob. The
whole car is one picture per view. **A wider use has to render the body, the trim and the wheels
apart**, since the game tints the body alone, in one of six paints, and lifts the body and trim over
wheels that stay on the ground.

## What is in the folder

- `sheet.png`: both cars, at the size on screen (two screen pixels for each pixel of the picture,
  as the game's camera shows it) and at twice that.
- `car_<view>.png`: the five renders at the game's size. `large/`: the same at sixteen times it.
- `car.py`: the model, the camera, the light and the lines. `car.blend`: the scene it builds, opened
  on the side view. Rendered from that file, a picture lacks the line round the whole car, which the
  script draws afterwards.
- `sheet.py`: reduces the large renders, assembles today's car as `CarLook.draw_body()` does, and
  lays out the street.

## Making the pictures again

Source revision: `2ce0c6a741e90e5dec1ea0e6406974b2581c4250`, reachable through
`refs/pull/2188/head`, the pull request that adds this folder; the scripts, today's car, the walker,
the tree and the street tiles are the ones at that commit. Blender 5.2.5 LTS, run as a script with
no window; no server, add-on or downloaded asset is used. From the repository root, with `$SCRATCH`
a fresh folder:

```sh
HERE=docs/evidence/rosy-dolphin-blender-car-2026-12-13
blender --background --factory-startup --python-exit-code 1 --python $HERE/car.py -- \
    --out "$SCRATCH/large" --blend "$SCRATCH/car.blend"
tools/svg-preview.sh --out "$SCRATCH/svg" --scale 1 \
    art/crowd/car_{side,front,back,front_diagonal,back_diagonal}_{body,trim,wheels}.svg \
    art/crowd/walker_front_{body,trim}.svg
uv run python $HERE/sheet.py --svg "$SCRATCH/svg" --renders "$SCRATCH/large" --out "$SCRATCH"
```

Run twice into two fresh folders on one machine, every PNG came out byte for byte the same. The
`.blend` did not, though its scene is the same. A view took 0.3 to 0.5 seconds on a 24-thread CPU.

## The settings

- **Camera**: orthographic, looking 40 degrees down from level, the same for every view; only the
  car's heading turns (0, 45 and 90 degrees to either side). It is moved up or down per view so that
  the car's lowest point stands on the canvas's ground row, which is the game's own rule for the
  five views (`CarLook.body_anchor()`).
- **Light**: from above and from the viewer's side, with nothing from the left or the right, since
  the game mirrors the east views for the west. A surface shows its paint at 100, 84, 74 or 62
  percent, by how squarely it faces the light.
- **Colors**: surfaces give off their color instead of reflecting a lamp, and Blender's dithering is
  off, so nothing shifts a flat color. Every flat area of the large renders is one of the colors
  named at the top of `car.py`, or, on the paint and the bumpers alone, that color at 84, 74 or 62
  percent, which are not palette colors. The named ones are one of the game's six car paints, the
  colors of today's car's trim and wheels, and for the line round the whole car a near-black brown
  close to today's outline as the paint tints it. Between two flat areas, and all over the small
  pictures, colors are blended.
- **Lines**: folds and the edges of parts by Blender's Freestyle, 0.55 pixels at the game's size; the
  line round the whole car, 0.8 pixels, is the picture's own outline grown outward.
- **Renderer**: Cycles on the CPU, 4 samples, no bounces, transparent background, no shadow.
- **Size**: rendered at 16 times the game's size. Each pixel of the small picture is the average of
  the 16 by 16 block it covers, weighted by how much of it the car fills.

## What the model showed about the hand-drawn views

The five drawings are not five views of one car from one place:

- **The side view looks from level** (no roof shows) and **the front and back look steeply down**
  (roof, glass, bonnet and lamps stacked over 37 rows). The diagonals lie between: their ground
  edges slope 25 to 28 degrees, which is a camera looking about 30 degrees down.
- **The diagonal car is smaller.** Its body is 41 pixels wide, where a car as long as the side view
  (48) and as wide as the front view (24) would span about 51 at 45 degrees.
- **The front and back show more glass than one car has**: a dark band, a light pane and a second
  dark band, the same three in both views. The model shows one pane in each.
- **The tires stand out past the body in the front and back views** and lie inside its length and
  under it in the side view.

**Picked:** the length, the cabin's place and the wheels from the side view, the width from the
front view, and the camera at 40 degrees, where one car fills the rows today's side, front and
diagonal pictures fill (29, 37 and 36). At 32 degrees the front is five rows shorter than today's.
The car's height is what is then left for it.

## What was hard to match

- **The side view.** One camera for all views has to look down on the side too, so the roof takes
  the upper half of the picture and the doors and windows get less room. A level side view, as
  today's is, means a second camera pitch, and then the car's height changes as it turns.
- **The two ends of the side view.** The lamps wrap round the body's corners, so that the side view
  shows red at the tail and yellow at the nose, as today's does. They sit lower than today's, and the
  yellow one runs into the light strip beside it, which is nearly its color, so the red end is the
  clearer of the two.
- **Thin details at the game's size.** A line drawn by hand sits on whole pixels; a rendered one
  falls between them, so the light strip along the door breaks into dots on the diagonals.
- **Lines round small parts.** At this size the bumper, the lamps, the strip and the wheels read
  only without lines of their own, so each part says whether it has any.
