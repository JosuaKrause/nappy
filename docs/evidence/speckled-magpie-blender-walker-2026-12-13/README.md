# speckled-magpie: a pedestrian modelled in Blender, walking beside today's

Evidence for the queue entry speckled-magpie, a trial: one pedestrian modelled in Blender with a full
walk cycle, shown moving beside today's pedestrian, and shadows rendered from that model and from the
Blender car's. Nothing here is in the game, in `art/` or on an atlas page.

## What it shows, and its limits

**Claim.** One model, on one skeleton, gives the five views the game draws of a pedestrian in eight
pictures a cycle, for two walks, with the standing foot on one spot of the game's ground, in the
line, the flat colors and the palette of today's pedestrian. The same model, pressed flat along the
light, gives a shadow for each of the eight directions that falls south and west as the buildings' do.

**Limits.** The clips are put together from the pictures, not captured from a run. One figure, one
coat color, no light level. There is no picture of a pedestrian standing still. The shadows are
shown for the Quaternius walk only.

## The two walks

Both are tables of joint angles that `walker.py` reads, on the same skeleton, canvas and stride, so
either can be given to a pedestrian, and to another figure whose script imports `walker.py` for its
skeleton (`skeleton()`, `key_walk()`, `skin()`; `shadow.py` imports it the same way).

- `walk_by_hand.json`: posed for this trial, from the poses a walk is taught by and the knee and arm
  angles an ordinary walk has.
- `walk_library.json`: measured from the clip Walk_Loop of the
  [Universal Animation Library](https://opengameart.org/content/universal-animation-library) by
  Quaternius, which is **CC0 1.0** (public domain dedication). Only numbers were taken; none of its
  files is here. Its swinging leg is lifted less than in the clip, because at this size the raised
  knee came through the coat: the thigh reaches 28 degrees instead of 46. The clip's own columns
  stand beside the changed ones in the file.

With that leg lowered the two are close relatives: the Quaternius walk keeps a deeper bend as the
weight comes down, a longer bent swing and more bent, higher arms, which show from the side and the
diagonals and hardly at all from the front and the back.

## What is in the folder

- `walk-east-west.gif`, `walk-south-north.gif`, `walk-south-east-south-west.gif`,
  `walk-north-east-north-west.gif`: today's pedestrian and both walks, enlarged three times, crossing
  the game's sidewalk at 50 pixels a second (71 on the diagonals), inside `Tuning.PEDESTRIAN_SPEED`.
- `walk-on-screen-straight.gif`, `walk-on-screen-diagonal.gif`: the same at the size on screen, two
  screen pixels for each pixel of a picture.
- `walk-slow.gif`: both walks at a third of the speed, enlarged five times.
- `walk-fewer-pictures.gif`: both walks in eight, six and four pictures a cycle.
- `walk-shadows.gif`, `shadows-sheet.png`: today's ovals, a short and a long rendered shadow.
  The sheet opens with a building and its own shadow beside both, put together from the game's wall and
  roof tiles by the game's rule, without windows; it lies over the two shadows that reach it.
- `frames-sheet.png`: every picture of every view, today's two and the eight of each walk.
- `frames_by_hand.png`, `frames_library.png`: the pictures themselves at the game's size, a row a view
  (side, front diagonal, front, back diagonal, back), the coat's eight and then the trim's eight, each
  26 by 42 pixels. `large_by_hand.png`, `large_library.png`: the two put together, at eight times that.
- `walker.py`, `shadow.py`, `compose.py` and the two tables. `walker_by_hand.blend`,
  `walker_library.blend`: the scene `walker.py` builds, with the walk keyed on the skeleton. Rendered
  from them, a picture has no lines, which the script draws.

## Making the pictures again

Source revision: `2a2d6c543f2dff0df33400dcc9453337922abc75`, reachable through
`refs/pull/2198/head`, the pull request that adds this folder; the scripts, the walk tables and the
pictures are the ones at that commit, and so is the modelled car, `car.py` and its five pictures in
`docs/evidence/rosy-dolphin-blender-car-2026-12-13/`. Today's art (the drawn pedestrian, the paving
and the building's tiles) is the art of `52a9c72d953581a55507d12af4855331ef5840b2`, which that
commit still holds unchanged. Blender 5.2.5 LTS, run as a script with no window; no server, add-on
or downloaded file is used. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/speckled-magpie-blender-walker-2026-12-13
CAR=docs/evidence/rosy-dolphin-blender-car-2026-12-13
RUN="blender --background --factory-startup --python-exit-code 1 --python"
for walk in by_hand library; do
  $RUN $HERE/walker.py -- --walk $HERE/walk_$walk.json --out "$SCRATCH/r/$walk" \
      --blend "$SCRATCH/r/walker_$walk.blend"
  for frames in 6 4; do
    $RUN $HERE/walker.py -- --walk $HERE/walk_$walk.json --view side --frames $frames \
        --out "$SCRATCH/r/${walk}_$frames"
  done
done
$RUN $HERE/shadow.py -- --car "$CAR/car.py" --out "$SCRATCH/r/shadows"
tools/svg-preview.sh --out "$SCRATCH/svg" --scale 1 art/crowd/walker_*.svg \
    art/buildings/wall*.svg art/buildings/roof.svg art/buildings/roof_edge_?.svg
uv run python $HERE/compose.py --svg "$SCRATCH/svg" --renders "$SCRATCH/r" --cars "$CAR" \
    --out "$SCRATCH/o"
```

Two runs into empty folders give the same clips, sheets and pictures, byte for byte, but for one
pixel of one picture at 16 times the size, which some runs draw otherwise and `large_library.png`
can show. The two `.blend` files do not come out byte for byte the same on a second run.

## The settings

- **Camera**: the Blender car's, orthographic and 40 degrees down. The anchor, the pixel the body
  stands over, is the same in every view and frame: (13, 35) of a 26 by 42 canvas. Today's canvas is
  18 by 38; the stride is 25 pixels wide from heel to toe, and a foot set down toward the viewer
  reaches 7 rows below the body's own spot.
- **Style: where the car's settings and today's drawing differ, today's wins.** Two flat steps (the
  color and 88 percent of it, the shade of today's coat hem) instead of the car's four down to 62; the
  fills of today's trim (trousers, shoes, skin, hair, eye, line); a hem band on the coat; the line
  round the figure 0.55 pixels and inside it 0.7, where today's stroke is 0.8, half of it inside the
  shape.
- **Head**: short hair that leaves the ears, the jaw and the nape free, and round dark glasses, as
  today's pedestrian has them. At the game's size the side view shows the near lens with skin round
  it, the front view both lenses, and the front diagonals the near lens whole and the far one at the
  edge of the face. The back diagonals show a strip of cheek and no glasses, and the back the hair
  between two ears.
- **The side view has hair and glasses of its own** (`HEADS` in `walker.py`): the hairline is higher
  over the temple and the lenses sit further round the head. With one pair for every view either the
  hair covers the near lens from the side, or the lens lands where a mouth would be on the front
  diagonals. The shadows are made with the other pair.
- **Lines**: drawn by the script from a second picture that says which part each pixel belongs to,
  not by Blender's line tool, which drew stray strokes where two parts of a bending figure meet.
- **Near and far**: the left leg has 72 percent of its color and the left sleeve 86, in every view. It
  is the far side wherever there is one, and it tells the legs apart from the front and the back.
- **Two layers**: the coat in white and greys for the game to tint, the trim over it. The coat runs on
  for two pixels under the trim, so no ground shows through the seam.
- **Renderer**: Cycles on the CPU, 4 samples, no bounces, no dithering, 16 times the game's size, then
  each pixel the mean of its block, as for the car.
- **Shadows**: the posed mesh pressed flat along the light. **They fall at 45 degrees on the screen,
  as far left as down, the angle of a building's shadow**, which `BuildingShadows` lays one tile
  west and one tile south with its eastern end cut on that diagonal. A point falls west and south by
  0.22 of its height (short) or 0.5 (long); a building's is one tile whatever its height. **The long
  one is the one the game tries**, by the player's choice; the short one is kept on the sheet for
  comparison. Measured on the rendered pictures of the pedestrian and the car, from short to long
  each shadow grows along that diagonal only: its two edges beside the diagonal stay within 0.2
  pixel in all eight directions. Color and strength are `Palette.SHADOW`'s, the edge smoothed over
  one pixel. West views use the mirrored model and the unmirrored light.

## The cycle

**One cycle covers 34.9 pixels of ground.** `WalkerLook.gait_frame_at()` swaps its two pictures on the
sine of twice the stride phase, and the phase turns 0.09 radians a pixel (`GAIT_RATE`), so the pair
repeats every pi / 0.09 pixels. The eight pictures are laid over that: 4.36 pixels each, and a step of
17.5, which this figure's legs (19.4 long) reach at an ordinary walk's angles.

**In these clips a foot never slides, and so a cycle covers 22.4 pixels walking north or south and
26.7 on a diagonal.** The game's ground is drawn flat, a pixel south as long as a pixel east, while
the camera sees the model's ground at 0.64 of its length. The clips therefore turn the stride phase
by the ground as the camera sees it, `Vector2(x, y / 0.643).length()`, and the diagonal views are
turned 57 degrees instead of 45 so that the feet step along the game's diagonal. With the phase as
it is today, the standing foot would slide 6 pixels a step in the front and back views.

**That is how the trial is built and not how often the game's pedestrians step.** Their rate follows
the one the player picks for the mother, whose clips show three (pull request #2208).

Where the standing foot's ankle is, in pixels ahead of the body (the lighter leg stands in frames 1 to
4, the darker one in 5 to 8, at the same places), and the hips' height:

| Frame | Standing leg | What it does | Ankle, by hand | Ankle, Quaternius | Hips, by hand | Hips, Quaternius |
|---|---|---|---|---|---|---|
| 1 | lighter | heel down | 6.8 | 6.4 | 20.8 | 20.7 |
| 2 | lighter | weight down | 3.2 | 3.2 | 20.5 | 20.3 |
| 3 | lighter | legs pass | -1.2 | -1.1 | 21.2 | 21.3 |
| 4 | lighter | push off | -5.2 | -4.6 | 21.0 | 21.3 |
| 5 | darker | heel down; the lighter toe is last on the ground | 6.8 | 6.4 | 20.8 | 20.7 |
| 6 | darker | weight down | 3.2 | 3.2 | 20.5 | 20.3 |
| 7 | darker | legs pass | -1.2 | -1.1 | 21.2 | 21.3 |
| 8 | darker | push off | -5.2 | -4.6 | 21.0 | 21.3 |

The ankle's way is uneven because the foot rolls over its heel and its ball; the sole itself moves
back 4.36 a frame.

**The foot check** follows the heel of each standing shoe, and its ball once the heel lifts, through
the posed mesh and the camera onto the game's ground. `walker.py` prints it and stops at half a pixel.
The furthest a standing foot moved, in pixels, the same for the cycle in eight, six and four frames
to within 0.005:

| Walk | Side | Front diagonal | Front | Back diagonal | Back |
|---|---|---|---|---|---|
| By hand | 0.012 | 0.017 | 0.019 | 0.017 | 0.019 |
| Quaternius | 0.001 | 0.001 | 0.001 | 0.001 | 0.001 |

That is at the moment a picture is the right one. **Between two pictures the figure glides**: the game
moves a pedestrian smoothly and the picture stays the same for 4.4 pixels of ground, so with the
nearest picture drawn a foot is up to 2.2 pixels off its spot. With six pictures that is 2.9, with four
4.4.

## What a wider use needs

| | Pictures | Pixels on the atlas page | Memory, four bytes a pixel |
|---|---|---|---|
| Today: five views, two frames, coat and trim, 18 by 38 | 20 | 13,680 | 55 KB |
| One modelled walk: five views, eight frames, coat and trim, 26 by 42 | 80 | 87,360 | 349 KB |
| Both walks | 160 | 174,720 | 699 KB |
| The long shadow, one walk: eight directions, eight frames, 39 by 32 | 64 | 79,872 | 319 KB |
| The long shadow, both walks | 128 | 159,744 | 639 KB |
| The long shadow of the car: eight directions, 51 by 36 | 8 | 14,688 | 59 KB |

A shadow is one shape in one black, so its pictures need no color. They cannot be mirrored for the
west, since the light stays where it is. Today's shadows are one circle for everything.

In the game it also takes: a frame picked from eight by the phase, the phase advanced at the rate
the player picks, an anchor seven rows above the bottom of the canvas, as the car's pictures already
have one above theirs, and a picture for standing still, for which "legs pass" is the nearest there
is.

## What was hard

- **The camera against the drawn style.** Today's figure is seen from level and the camera looks down,
  so whatever sits on the side of the head toward the viewer lands lower in the picture than it is. An
  eye at a face's usual height falls where a mouth would be on the front diagonals, so the glasses sit
  higher on the model's face than they would on a person's.
- **Glasses of two pixels.** Clear lenses blur into the skin at the game's size, so they are dark, as
  today's drawing has them. The ears show from the front and the back; from the side they are a shade
  in the skin and hardly a pixel.
- **Quick steps.** A pedestrian covers about one and a half times its own height in a second, so a
  foot that does not slide has to step quickly: 1.3 to 2.1 cycles a second to the east and west and
  2.1 to 3.3 to the north and south at the game's walking speeds, where a person takes about one.
- **The raised thigh and the coat.** What the coat covers of the thigh is coat too, so the hem rises
  with the knee.
- **Softer lines.** A drawn line sits on whole pixels and a rendered one falls between them, so the
  modelled figure's lines are a little softer than today's.

## Done and left

Done: both walks in all views, the clips, the sheets, and the shadows of the pedestrian and the car.
Left: nothing of the trial. A standing picture and the shadows of the hand-posed walk are not drawn.
