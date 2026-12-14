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
by the rig, with the events, the crowd, the HUD and the thought over her hidden. The crowd still walks
unseen and can nudge her: at the street door she stands 3px nearer the wall in the third version than
in the other two. A still is one frame. The count of what a building takes is a sample, sixteen days
of four seeds, not every city. The frame times were taken on a machine at a 1-minute load of 5 to 8
and are read as a comparison only, the three versions alternating in one session.

## What is in this folder

- `*-today-roof-only-walls-and-roof.png`: one case each, the three versions side by side and labeled,
  each screen pixel enlarged to two by two (four to a world pixel). The cases: she and a lorry
  beside a wall and beside a roof; behind a building; in front of one; at its south corner; her in
  an alley, two tiles wide, and in the one-tile archway out of a courtyard, the stroller turned at
  the wall; her home's notch, stepping out and turned at its side wall; a street door; the power
  station's yard and its door; a fire.
- The `fire` one is the game's own `burning_building`, which the rig stands where the game sites a
  fire, on the frontage lane of a real sidewalk: the whole front burns, the flames on the wall line
  and the event's feet half a tile south of it. The flames flicker, so each version has its own.
- `cases.txt`: per still, where she stands and how many pixels of each placed figure's picture lie
  over a lot that the figure's feet are north of the south edge of, from the third version.
- `reversing-lorry-in-play.png`, `sack-piles-in-play.png`: two crops of the game as it runs, with
  the walls and the roof among the entities: a reversing lorry on the sidewalk beside a side wall
  (day 4), and sack piles leaning on one (day 14).
- `walking-up-the-side.gif`: her walking north along the east wall of a block with the pram pushed
  at it, with the walls and the roof among the entities and the street's own people about.
- `census.txt`: what a building takes of each kind of thing, walls and roof among the entities: the
  largest share of its picture over the sixteen runs, with where and in which run (`s<seed>d<day>`).
  An event and a walker are measured by the picture the game says they have; every other kind by the
  rectangle the renderer holds of what the thing drew, its own ground shadow included where it draws
  one with the picture. A line says one of four things: how much is taken; `nothing taken`, which is
  measured; `not measured`, a kind that was met and drew nothing itself (the crash and the burst main
  are drawn whole by the event and not by its slices; the curfew announcement and the playground's
  noise have no picture); and `never met`, a row or a prop none of the runs had near her. The
  one kind with feet inside a lot is a third of a market stall, whose middle lies past the corner its
  own end passes behind. A crowd car's half is the rig's doing: it moves her across the map at once,
  and a car that came back in out of her old view is met where its street ends at a wall, before it
  has driven off.
- `rows.txt`: per row of the catalogue, met or not, the most of its picture's width a building
  could take: placed at the center of a tile beside a lot, and, for one that moves, as near a wall as
  its body comes. `danger` marks those that can end the day or drive into her. The scenes wider than a
  tile that close a street or an alley stand in the middle of it, not at a tile beside a lot, so
  their line is a bound they do not reach; `census.txt` has what is taken of them.
- `cost-today.txt`, `cost-roof-only.txt`, `cost-walls-and-roof.txt`: three runs each of 600 frames of
  the arterial street with its crowd, draw calls and frame time.

## Commands

Source revisions: today `d387bb8c68eee2aa07912a93872febcd4f809c8a` (main), the roof alone
`66f4ba6b998100f5c9200a30cb128389ae7760b4`, the walls and the roof
`2b1dea857fab021f51c54ac7f036d41c6ffd570b`, and `1ed105c626bc17033ee02fb0a1c40eb1ae9f6c30` for the
cost and the walk, which draw the buildings the same (the pull request's head is
`refs/pull/2212/head`). The rig is `tests/probes/roofs_over_cases.{gd,tscn}` as the branch holds it,
copied into the two older checkouts.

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
# the count, one run for each seed and day: 4242 on days 1, 5, 9, 13 and 14, 77 on 3, 6, 8, 11 and
# 14, 901 on 2, 7, 10 and 12, 555 on 9 and 12; census.txt keeps the largest share of the sixteen
ROOFS_MODE=census ROOFS_OUT=<dir> godot --headless --path . res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed <seed> --day <day>
# the rows
ROOFS_MODE=rows ROOFS_OUT=<dir> godot --headless --path . res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed 4242 --day 1
# the two crops of the game as it runs
tools/shot.sh <file> 5 --seed 4242 --day 4 --spawn event:reversing_lorry --invincible --no-save
ROOFS_CATCH=sack_pile ROOFS_MODE=census ROOFS_OUT=<dir> godot --path . --resolution 1280x720 \
    res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed 4242 --day 14
```
