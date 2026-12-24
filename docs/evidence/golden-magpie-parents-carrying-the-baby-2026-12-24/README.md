# golden-magpie: both parents carrying the baby, in the game

Evidence for the queue entry golden-magpie and its record golden-magpie-velvet-pigeon: how the pictures under
`art/illustrated/mother-carrying/` and `father-carrying/` are made, and the running escape that draws them.

**Claim.** In the escape the run's parent is the model that pushes the stroller on every other day, with the baby in the left arm,
standing, walking and running in all eight directions. In every picture both palms lie on the blanket (0.5 px from it, half a palm's
thickness), a standing foot slides 0.0 px over the ground and the arms are as long as when pushing (`carry.py` measures it and stops
where it does not hold). **Limits.** The clips are recordings of scripted walks at a fixed 60 pictures a second, one seed, and say
nothing about speed. The escape's rooms and streets in them are the ones the game has today. The player has not judged the pictures.

## What is in the folder

- `standing-the-baby-looks-out.png`: both parents standing, five times the game's size. `standing-walking-running.png`: the game's
  pictures laid together, three times as large, a row each for standing, two steps of the walk and two of the run.
- `beside-the-drawn.png`: each parent beside the drawing that stood in the game before.
- `{hall,stairs,street}-{mother,father}.webp`: the running escape, 50 ms a picture, at the size on screen.
- `carry.py`: the pose, the baby and the render. `pictures.py`: the game's pictures from the renders, with `pictures.json`, their
  canvases. `shown.py`: the sheets and clips. `walker.gd`: walks the parent by a script in a capture.

## The pictures

| | Mother | Father |
|---|---|---|
| Pictures: standing, walking, running, in eight ways | 8 + 256 + 128 | 8 + 256 + 128 |
| Canvas, from the side, slanting, front and back | 36, 30, 18 by 52 | 38, 32, 18 by 52 |
| Ground covered by a cycle of two steps, walking and running, px | 47.02 and 72.84 | 48.45 and 75.05 |
| The page carrying, in memory | 533×911, 1.94 MB | 627×825, 2.07 MB |
| The page pushing, before and now | 2.03 and 1.72 MB | 2.19 and 1.77 MB |

The ground point is in the middle of a canvas across and seven rows over its lower edge. Memory is 4 bytes a pixel.

## Making it again

The models are those of `docs/evidence/golden-magpie-front-diagonals-2026-12-14/` and
`amber-tapir-her-torso-upright-2026-12-15/`. The branch started from main at 5adba71637ac78fd5af885550c14fff47ad2493e. Blender 5.2.5 LTS,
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
checkout's git-ignored `override.cfg`, run the game, and take both away again. The walks and starts of the six clips are in the table.

```sh
WAIT=2 WALK="1:- 1.6:w 0.5:sw 1.6:re 0.8:nw 0.6:s 1:-" $GODOT --path . --resolution 1280x720 --write-movie "$SCRATCH/hall/f.png" \
  --fixed-fps 60 -- --player-view --no-focus-pause --no-save --no-telemetry --seed 4242 --invincible --parent mother \
  --start-escape --screenshot "$SCRATCH/last.png" --after 10
uv run python $HERE/shown.py clip --frames "$SCRATCH/hall" --from 200 --box 0,150,1280,470 --out hall-mother.webp
```
