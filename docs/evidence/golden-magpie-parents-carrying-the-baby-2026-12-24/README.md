# golden-magpie: both parents carrying the baby, in the game

Evidence for the queue entry golden-magpie and its record golden-magpie-velvet-pigeon: how the pictures under
`art/illustrated/mother-carrying/` and `father-carrying/` are made, and the running escape that draws them.

**Claim.** In the escape the run's parent is the model that pushes the stroller on every other day, with the baby in the left arm,
standing, walking and running in all eight directions. On the model, in every picture both palms lie on the blanket (0.5 px from it,
half a palm's thickness), a standing foot slides 0.0 px over the ground and the arms are as long as when pushing (`carry.py` measures
it and stops where it does not hold). In the running game a standing foot stays put going sideways, walking and running,
and a parent whom a wall holds is drawn in place while the legs go on.

**Limits.** Up and down the screen and on a slant, the stairs included, the foot slides in the game, walking and running: the camera
of the pictures shortens a step there, and the player allows some sliding going up and down ([the table](#the-feet-in-the-running-game)).
The run while pushing the stroller strays 11 px going sideways in the game, and is not changed by this work. The clips are recordings of a
scripted walk at a fixed 60 pictures a second, one seed, every third one shown for 50 ms, so the parent goes as fast in them as in the
game (124 px of the game a second walking, 227 running). **They do not show the run as it is played**:
a recording turns off the drawing between two ticks (30 a second), so each tick is drawn twice in one place, and a clip keeps one
picture in 50 ms. How the parent hops beside the camera, and whether they tremble at a wall, is in no clip; it is measured in the game's window
instead ([the hop](#the-hop-beside-the-camera-and-the-wall)). The player has not judged the pictures.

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
  `slide-before.json`, `slide-after.json` and `slide-pushing-planted.json`, its tables. `hop.py`: how far the whole parent hops
  beside the camera, and trembles where something holds them, with `hop-before.json` and `hop-after.json`.

## The pictures

| | Mother | Father |
|---|---|---|
| Pictures: standing, walking, running, in eight ways | 8 + 256 + 256 | 8 + 256 + 256 |
| Canvas, from the side, slanting, front and back | 36, 30, 18 by 52 | 38, 32, 18 by 52 |
| Ground covered by a cycle of two steps, walking and running, px | 47.02 and 72.84 | 48.45 and 75.05 |
| Cycles a second at full speed, walking and running | 2.64 and 3.11 | 2.56 and 3.02 |
| The page carrying, in memory | 801×809, 2.59 MB | 1009×673, 2.72 MB |
| The same with 16 pictures of the run | 1.94 MB | 2.07 MB |
| The page pushing, before and now | 2.03 and 1.72 MB | 2.19 and 1.77 MB |

The ground point is in the middle of a canvas across and seven rows over its lower edge. Memory is 4 bytes a pixel, and only
the escape holds a page carrying. Every second picture of the run is, pixel for pixel, the one of the run in 16.

## The feet in the running game

**Claim.** Going sideways the carrying parent's standing foot stays where it was put down, walking and running; before the run was
planted it strayed 6 to 7 px a step running. Up and down the screen and on a slant the run now slides as the walk does.
**Limits.** "Now" is at the walk of 124.2 px a second and the run of 226.8 the game has; "before" was measured at 92 and 168, the pace it
had then. Measured at a fixed 60 pictures a second on one seed (before headless, now in a window), from where the game draws the parent and where the model
says the shoe stands in the picture drawn, not from the screen's pixels. A way has few steps in the hallway and on the stairs, and
only the ways the rooms allow. A frame at which a wall holds the parent or bends their way is left out; what happens there is
[below](#the-hop-beside-the-camera-and-the-wall).

The stray of one step, in px of the game (one is two on the screen), the mean over the steps, mother and father:

| | Walking, now | Running, before | Running, now |
|---|---|---|---|
| East and west: hallway and street | 0.0 and 0.0 | 6.3 to 6.7 and 6.5 to 6.6 | 0.0 and 0.0 |
| Stairs, up and down | 9.1 to 9.2 and 9.5 | 11.0 to 11.2 and 11.6 to 12.3 | 8.7 and 7.7 to 8.6 |
| North and south: street | 13.0 to 13.2 and 13.6 to 13.7 | 14.7 and 16.3 | 12.4 and 12.0 to 13.4 |
| The four diagonals: street | 9.0 to 9.2 and 9.5 to 9.9 | 11.2 to 13.3 and 10.9 to 12.0 | 8.4 to 8.7 and 7.7 to 9.6 |

**Pushing the stroller**, running, in a day's street: east and west 11.3 px for both, north 18.8 for the mother and 11.0 for the father (one
and two steps), the diagonals 11.2 to 14.5 and 9.4 to 14.2. With the same planting turned on for it, which the game does not do, measured at
the pace of before: 0.3 to 0.9 sideways, 11.2 to 11.4 north and south, 7.9 to 8.1 on the diagonals. Its run has 8 pictures of 9.5 px each, so planted it
would move the parent and the stroller in steps of 9.5 px; the carrying run's steps are 2.3 px and the walk's 1.5 px.

## The hop beside the camera, and the wall

**Claim.** The carrying run hops half as far beside the camera as it did in 16 pictures, and nobody trembles where a wall holds them.
**Limits.** The run still hops a third to a half as far again as the walk. "Before" is at the pace of 92 and 168 px a second and "now" at
124.2 and 226.8, which moves the hop little, since it is the ground from one picture to the next. Measured in the game's window with the drawing between two ticks on, 60
frames a second, one seed; at another rate the hop is as large and falls on other frames. The first frame in which a held parent sets off, or
the last before they stand, moves the picture by up to half a picture's ground (1.2 px), and is not counted as trembling.

The camera follows the body evenly and a planted parent goes on by one picture's ground at a time. How far the whole figure strays
from its even course on the screen, from end to end, in px of the screen (two to one of the game; the figure is about 90 tall), the
middle and the range over the ways and places in which the camera is steady itself. **Those are the stretches in which the parent's
body, with no planting, would stray at most 2 px** (`body` in the tables, `STEADY` in `hop.py`, which prints these numbers last): nine
of the walk and eleven of the run for each parent now, twelve and ten before.

| | Mother | Father |
|---|---|---|
| Walking, 32 pictures, before | 3.3 (2.5 to 4.3) | 2.9 (0.1 to 4.2) |
| Walking, 32 pictures, now | 3.1 (2.2 to 3.8) | 3.2 (2.2 to 4.4) |
| Running, 16 pictures, before | 8.8 (8.6 to 9.4) | 8.8 (8.5 to 9.2) |
| Running, 32 pictures, now | 4.2 (2.4 to 4.4) | 4.6 (3.0 to 5.1) |

48 pictures of the run would bring its steps to the walk's 1.5 px and the hop to about 3, for about 0.65 MB more on that page. That it is not built is the builder's choice, for that cost.

Held, the legs go on and the body stands. How far the parent is drawn about it, from end to end, in px of the game, over the steps of
the script in which something held them (4963 frames now):

| | Before | Now |
|---|---|---|
| Carrying, walking and running: into the street's and the hallway's walls and the ends and sides of the stairwell | 0.8 to 4.9 | 0.0 to 0.2 |
| Pushing the stroller, walking, the same | up to 1.5 | 0.0 to 0.1 |
| Carrying, sliding along a wall: aside of the way they go | up to 3.3 | up to 0.7, for a few frames in a corner |

The pushing run is not planted: it is drawn where the body is, before and now. A passer-by who is walked into slows the
parent and does not hold them (55 px a second against a walk's 124); the picture then goes by the ground they still cover.

## Making it again

The models are those of `docs/evidence/golden-magpie-front-diagonals-2026-12-14/` and
`amber-tapir-her-torso-upright-2026-12-15/`. The branch started from main at 5adba71637ac78fd5af885550c14fff47ad2493e; the clips and
the measurements were taken with main e8d361b7d73298ad66073367e106939515aa445c merged in, which has the parent's faster pace, those before
the run had 32 pictures at 3f6f756457d6088b771cbed3326e4874eaae1011 (`refs/pull/2790/head`). Blender 5.2.5 LTS,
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
WAIT=2 WALK="1:- 0.75:s 1.8:e 0.75:se 0.9:s 1.5:rw 1.5:re 0.75:rn 0.75:ne 1:-" $GODOT --path . --resolution 1280x720 \
  --write-movie "$SCRATCH/street/f.png" --fixed-fps 60 -- --player-view --no-focus-pause --no-save --no-telemetry --seed 4242 \
  --invincible --parent mother --start-escape city --screenshot "$SCRATCH/last.png" --after 14
uv run python $HERE/shown.py clip --frames "$SCRATCH/street" --from 180 --to 716 --box 420,130,850,510 --out street-mother.webp
```

The measurements: `feet.py` for each parent, then, with `planted.gd` in `.godot/` as the autoload `FootLog`, a run in a window for each
place and parent, not recorded, and `hop.py` over what they wrote, `slide.py` too but for the walls and the people. `WAIT` is 2 in all of them.

```sh
$BLENDER $HERE/feet.py -- --who mother --out "$SCRATCH/feet-mother.json"
WALK="..." FOOT_OUT="$SCRATCH/after-street-mother.json" $GODOT --path . --resolution 1280x720 --fixed-fps 60 -- --player-view --no-focus-pause --no-save \
  --no-telemetry --seed 4242 --invincible --parent mother --start-escape city --press run 900
uv run python $HERE/slide.py --rows "$SCRATCH"/after-*.json --feet-mother "$SCRATCH/feet-mother.json" \
  --feet-father "$SCRATCH/feet-father.json"
uv run --with numpy python $HERE/hop.py --rows "$SCRATCH"/after-*.json --art art --json hop-after.json
```

| Place | The words after `--parent` | `WALK` |
|---|---|---|
| Hallway | `--start-escape` | `1:- 1.6:w 1.6:e 1.6:rw 1.6:re 0.8:sw 0.8:ne 0.8:nw 0.8:se 0.6:rsw 0.6:rne 0.6:rnw 0.6:rse 1.5:rw 0.8:rnw 0.8:rsw 1.5:n 1.5:rn 1:-` |
| Stairs | `--start-escape stairwell:left` | `1:- 3:e 3:w 2:re 2:rw 1:rnw 1:rse 1:nw 1:n 1:rs 1:-` |
| Street | `--start-escape city` | `1:- 1:s 3:e 3:w 3:re 2.5:rw 1.5:se 1.5:nw 1.5:rse 1.5:rnw 1.5:sw 1.5:ne 1.5:rsw 1.5:rne 2:s 2:n 2:rs 2:rn 1:-` |
| The street's wall | `--start-escape city` | `1:- 2.5:rw 1:- 1.5:w 1.5:rsw 1.5:rnw 1.5:sw 1.5:nw 1:-` |
| Pushing | `--day 1 --spawn arterial --no-title` | the street's |
| Pushing, among people | `--day 5 --spawn arterial --no-title` | `1:- 8:e 8:w 4:re 4:rw 1:-` |
| Pushing, at the wall | `--day 1 --no-title` | `1:- 2:n 2:rn 2:ne 2:rnw 2:nw 1:-` |

`--press run 900` makes the run a rig, which has the escape's brief pressed for it; it is never reached.

For `hop-before.json` the parents are those of 3f6f756457d6088b771cbed3326e4874eaae1011: 16 pictures of the run, planted against a wall
too, and the pace is 92 and 168 px a second (`FULL` in both scripts, for every table of before). For `slide-before.json`, whose walks
were a little shorter, the run is not planted (`CarryingFigure` hands `false` to `ParentFigure`), and for
`slide-pushing-planted.json` `PushingFigure` hands `true`.
