# golden-magpie: both parents carrying the baby, in the game

Evidence for the queue entry golden-magpie and its record golden-magpie-velvet-pigeon: how the pictures under
`art/illustrated/mother-carrying/` and `father-carrying/` are made, and the running escape that draws them.

**Claim.** In the escape the run's parent is the model that pushes the stroller on every other day, with the baby in the left arm,
standing, walking and running in all eight directions. On the model, in every picture both palms lie on the blanket (0.5 px from it,
half a palm's thickness), a standing foot slides 0.0 px over the ground and the arms are as long as when pushing (`carry.py` measures
it and stops where it does not hold). In the running game a standing foot stays put going sideways, walking and running.

**Limits.** Up and down the screen and on a slant, the stairs included, the foot slides in the game, walking and running: the camera
of the pictures shortens a step there, and the player allows some sliding going up and down ([the table](#the-feet-in-the-running-game)).
The run while pushing the stroller strays 10 px going sideways in the game, as before this work. The clips are recordings of a
scripted walk at a fixed 60 pictures a second, one seed, and say nothing about speed. The player has not judged the pictures.

## What is in the folder

- `standing-the-baby-looks-out.png`: both parents standing, five times the game's size. `standing-walking-running.png`: the game's
  pictures laid together, three times as large, a row each for standing, two steps of the walk and two of the run.
- `beside-the-drawn.png`: each parent beside the drawing that stood in the game before.
- `street-{mother,father}.webp`: the running escape's street, walking and running, 50 ms a picture, at the size on screen. There is
  no clip of the hallway or the stairs, since their rooms are still the drawn ones.
- `carry.py`: the pose, the baby and the render. `pictures.py`: the game's pictures from the renders, with `pictures.json`, their
  canvases. `shown.py`: the sheets and clips. `walker.gd`: walks the parent by a script in a capture.
- `feet.py`: where each shoe stands in each picture, from the models. `planted.gd`: walks the parent by a script and writes down where
  they are drawn in every drawn frame. `slide.py`: how far a standing foot moves over the ground in what it wrote, with
  `slide-before.json`, `slide-after.json` and `slide-pushing-planted.json`, its tables.

## The pictures

| | Mother | Father |
|---|---|---|
| Pictures: standing, walking, running, in eight ways | 8 + 256 + 128 | 8 + 256 + 128 |
| Canvas, from the side, slanting, front and back | 36, 30, 18 by 52 | 38, 32, 18 by 52 |
| Ground covered by a cycle of two steps, walking and running, px | 47.02 and 72.84 | 48.45 and 75.05 |
| The page carrying, in memory | 533×911, 1.94 MB | 627×825, 2.07 MB |
| The page pushing, before and now | 2.03 and 1.72 MB | 2.19 and 1.77 MB |

The ground point is in the middle of a canvas across and seven rows over its lower edge. Memory is 4 bytes a pixel.

## The feet in the running game

**Claim.** Going sideways the carrying parent's standing foot stays where it was put down, walking and running; before the run was
planted it strayed 6 to 7 px a step running. Up and down the screen and on a slant the run now slides as the walk does.
**Limits.** Measured headless at a fixed 60 pictures a second on one seed, from where the game draws the parent and where the model
says the shoe stands in the picture drawn, not from the screen's pixels. A way has few steps in the hallway and on the stairs, and
only the ways the rooms allow. A frame at which a wall holds the parent or bends their way is left out.

The stray of one step, in px of the game (one is two on the screen), the mean over the steps, mother and father:

| | Walking | Running, before | Running, now |
|---|---|---|---|
| East and west: hallway and street | 0.0 and 0.0 | 6.3 to 6.7 and 6.5 to 6.6 | 0.0 and 0.0 |
| Stairs, up and down | 9.6 and 9.6 to 9.9 | 11.0 to 11.2 and 11.6 to 12.3 | 9.3 and 9.6 |
| North and south: street | 13.6 and 14.0 | 14.7 and 16.3 | 13.1 and 13.5 |
| The four diagonals: street | 9.3 to 9.6 and 9.9 | 11.2 to 13.3 and 10.9 to 12.0 | 9.3 and 9.6 |

**Pushing the stroller**, running, in a day's street: east and west 10.0 to 10.5 px for the mother and 10.2 to 10.3 for the father,
north and south 17.3 to 19.4, the diagonals 13.2 to 13.4. With the same planting turned on for it, which the game does not do:
0.3 to 0.9 sideways, 11.2 to 11.4 north and south, 7.9 to 8.1 on the diagonals. Its run has 8 pictures of 9.5 px each, so planted it
would move the parent and the stroller in steps of 9.5 px; the carrying run's steps are 4.6 px and the walk's 1.5 px.

## Making it again

The models are those of `docs/evidence/golden-magpie-front-diagonals-2026-12-14/` and
`amber-tapir-her-torso-upright-2026-12-15/`. The branch started from main at 5adba71637ac78fd5af885550c14fff47ad2493e; the clips and
the measurement were taken with main e8cc8ae76dd04171ffcb8745f93bd634cb404eef merged in. Blender 5.2.5 LTS,
Godot 4.7.2. `tools/render-models.sh mother-carrying father-carrying` renders, installs and bakes the pictures. By hand, with
`$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/golden-magpie-parents-carrying-the-baby-2026-12-24
BLENDER="blender --background --factory-startup --python-exit-code 1 --python"
$BLENDER $HERE/carry.py -- --who mother --out "$SCRATCH/made/mother"
$BLENDER $HERE/carry.py -- --who father --out "$SCRATCH/made/father"
uv run python $HERE/pictures.py --made "$SCRATCH/made" --out "$SCRATCH/game"
```

A clip: copy `walker.gd` into the git-ignored `.godot/`, add the lines `[autoload]` and `Walker="*res://.godot/walker.gd"` to the
checkout's git-ignored `override.cfg`, run the game, and take both away again. Both clips are this, once a parent:

```sh
WAIT=2 WALK="1:- 1:s 2.4:e 1:se 1.2:s 2:rw 2:re 1:rn 1:ne 1:-" $GODOT --path . --resolution 1280x720 \
  --write-movie "$SCRATCH/street/f.png" --fixed-fps 60 -- --player-view --no-focus-pause --no-save --no-telemetry --seed 4242 \
  --invincible --parent mother --start-escape city --screenshot "$SCRATCH/last.png" --after 17
uv run python $HERE/shown.py clip --frames "$SCRATCH/street" --from 180 --to 890 --box 440,200,840,500 --out street-mother.webp
```

The measurement: `feet.py` for each parent, then, with `planted.gd` in `.godot/` as the autoload `FootLog`, a headless run for each
place and parent, and `slide.py` over what they wrote. `WAIT` is 2 in all of them.

```sh
$BLENDER $HERE/feet.py -- --who mother --out "$SCRATCH/feet-mother.json"
WALK="..." FOOT_OUT="$SCRATCH/after-street-mother.json" $GODOT --headless --path . --fixed-fps 60 -- --no-focus-pause --no-save \
  --no-telemetry --seed 4242 --invincible --parent mother --start-escape city --press run 900
uv run python $HERE/slide.py --rows "$SCRATCH"/after-*.json --feet-mother "$SCRATCH/feet-mother.json" \
  --feet-father "$SCRATCH/feet-father.json"
```

| Place | The words after `--parent` | `WALK` |
|---|---|---|
| Hallway | `--start-escape` | `1:- 1.6:w 1.6:e 1.6:rw 1.6:re 0.8:sw 0.8:ne 0.8:nw 0.8:se 0.6:rsw 0.6:rne 0.6:rnw 0.6:rse 0.6:n 0.6:s 0.5:rn 0.5:rs 1:-` |
| Stairs | `--start-escape stairwell:left` | `1:- 3:e 3:w 2:re 2:rw 1:-` |
| Street | `--start-escape city` | `1:- 1:s 3:e 3:w 3:re 3:rw 1.5:se 1.5:nw 1.5:rse 1.5:rnw 1.5:sw 1.5:ne 1.5:rsw 1.5:rne 2:s 2:n 2:rs 2:rn 1:-` |
| Pushing | `--day 1 --spawn arterial --no-title` | the street's |

`--press run 900` makes the run a rig, which has the escape's brief pressed for it; it is never reached.

For `slide-before.json` the run is not planted (`CarryingFigure` hands `false` to `ParentFigure`), and for
`slide-pushing-planted.json` `PushingFigure` hands `true`.
