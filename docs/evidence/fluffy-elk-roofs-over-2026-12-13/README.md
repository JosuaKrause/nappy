# fluffy-elk: buildings over the people and the shadows beside and behind them

What a building hides of whoever stands beside, behind and in front of it, the same scenes drawn
three ways: with the buildings under every entity, with only the roof standing among the entities,
and with the whole building, walls and roof, standing among them at its lot's south edge.

**Claim.** With the walls and the roof among the entities, the wall hides what the roof hides: a pram
or a lorry beside a building passes behind its corner whole, with its shadow. Whoever stands in front
of the wall is over the wall and the roof, head included, and so are the people at her home's steps,
at a street door, at the power station's door, and the flames of a burning front.

**Limits.** In the stills she is the real one, stood at chosen feet by the rig, and the person
(`events/neighbor_side`) and the lorry (`events/army_truck`) are the game's own pictures stood there
by the rig, with the events, the crowd, the HUD and the thought over her hidden. The fire is the
game's own event, and its flames are each run's own. A still is one frame. The census is a sample,
fifteen days of four seeds, not every city. The frame times were taken on a machine at a 1-minute load of 5 to 8
and are read as a comparison only, the three versions alternating in one session.

## What is in this folder

- `*-today-roof-only-walls-and-roof.png`: one case each, the three versions side by side and labeled,
  each screen pixel enlarged to two by two (four to a world pixel). The cases: she and a lorry
  beside a wall and beside a roof; behind a building; in front of one; at its south corner; a lorry
  in an alley, and her; her home's notch, stepping out and turned at its side wall; a street door;
  the power station's yard and its door; a fire along a front.
- `cases.txt`: per still, where she stands and how many pixels of each placed figure's picture lie
  over a lot that the figure's feet are north of the south edge of. The three versions stand
  everything alike, so one file holds for all.
- `walking-up-the-side.gif`: her walking north along the east wall of a block with the pram pushed
  at it, with the walls and the roof among the entities and the street's own people about.
- `census.txt`: every kind of thing the city and the day stand on the ground, and the most a building
  takes of its picture, with where and in which run (`s<seed>d<day>`). `INSIDE` marks feet inside a
  lot: the one line is a third of a market stall's long picture, whose middle lies past the corner
  its own right end passes behind. A crowd car's half is the rig's doing: it moves her across the
  map at once, and a car that came back in out of her old view is met where its street ends at a
  wall, before it has driven off.
- `rows.txt`: per row of the catalogue that can end the day or drive into her, the most of its
  picture's width a building can take: placed at a tile's centre, and as near a wall as its body
  comes when it moves.
- `cost-today.txt`, `cost-roof-only.txt`, `cost-walls-and-roof.txt`: three runs each of 600 frames of
  the arterial street with its crowd, draw calls and frame time.

## Commands

Source revisions: today `d387bb8c68eee2aa07912a93872febcd4f809c8a` (main), the roof alone
`66f4ba6b998100f5c9200a30cb128389ae7760b4`, the walls and the roof
`1ed105c626bc17033ee02fb0a1c40eb1ae9f6c30` (the pull request's head is `refs/pull/2212/head`), each
with the rig as the last of them holds it, `tests/probes/roofs_over_cases.{gd,tscn}`.

```sh
# the stills
ROOFS_OUT=<dir> godot --path . --resolution 1280x720 res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed 4242 --day 1 --steady-camera
# the cost of a street (three runs each)
ROOFS_MODE=cost ROOFS_OUT=<dir> godot --path . --resolution 1280x720 --disable-vsync \
    res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed 4242 --day 4 --spawn arterial
# the walk, twenty PNGs to the second, then every second one through ffmpeg to a palette GIF
ROOFS_MODE=walk ROOFS_OUT=<dir> godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed 4242 --day 4 --steady-camera
# the census, one run per seed and day in census.txt, and the rows
ROOFS_MODE=census ROOFS_OUT=<dir> godot --headless --path . res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed <seed> --day <day>
ROOFS_MODE=rows ROOFS_OUT=<dir> godot --headless --path . res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed 4242 --day 1
```
