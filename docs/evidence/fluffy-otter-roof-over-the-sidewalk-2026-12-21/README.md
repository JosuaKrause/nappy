# fluffy-otter: a roof reaches 16 px over the sidewalk behind its building

What a roof drawn 16 px past its lot hides of whoever and whatever stands on the sidewalk behind it, and how
the reach ends where something other than a sidewalk lies there.

**Claim.** Whoever walks at the sidewalk's south edge is partly behind the roof, and everything that can hurt or
warn her there stays recognizable. Nothing had to be moved or drawn over the roof.

**Limits.** In the pictures of day 1 and of the night street she, the walkers and the animals are the game's own,
put on the edge by the rig as near the building as their bodies come, so they show the most that is hidden and not
how often it happens. The cat holds and dashes across a road in play, so it is this near a building only as it
runs off. The market stall, the sacks, the roadblock and the scaffolding stand where the day put them. "Before" is
the same city with the reach taken off its roofs; the one patch of shade by the wall at a street's near end is the
reach's in both. The night's light is set to dusk by the rig. The census is fifteen days of four cities, not every city.

## What is in this folder

- `*.png`: one scene each, before on the left and after on the right.
  - Who walks at the edge: `her-and-pedestrians`, `dog` (the charging dog), `cat-and-loose-dog`, `flock`.
  - What stands there: `roadblock`, `market-stall`, `scaffolding`, `sack-pile`, the four the census found to lose most.
  - `night-street`: day 14 at dusk.
  - Where the reach ends: `end-at-an-alley`, `end-at-a-building-across-the-sidewalk`, `wall-at-a-streets-near-end`.
  - Where there is none: `none-over-an-alley`, `none-over-a-road`. These two look the same twice.
- `walking-along-the-edge.webp`: her walking east behind one roof, across the crosswalk and behind the next, twelve
  pictures a second.
- `census.txt`: for every kind of thing that stood in the city on those days, the largest share of its picture that
  the reach is drawn over, with where and in which run (`s<seed>d<day>`). "Feet inside a lot" means feet on ground
  the reach is drawn over, and the px after it how far north of the lot. `never met` is a row none of the days had.
- `rows.txt`: the same worked out for every row of the catalogue from the size of its picture, standing on the lane
  along the buildings and, for one that moves, as near as its body comes. A row that never stands on that lane does
  not reach its line: a car, a crater, a scene that closes a whole street.

**Two of the counts are low.** "At the edge" in `rows.txt` takes a mover to come no nearer the lot than its own
body's reach, which nothing in the game holds it to: running along the building at her, the charging dog comes
within 8.8 px of the lot and loses about 7 of its 22 px, not 3 (measured by the review of pull request #2537), and
other rows that come at her can lose a few px more than their line says. And a walker's box ends at the feet, so
the shares of the crowd's people leave out the striding shoe, up to 7 px more.

## Commands

Source revision `b16dd7fc7c101bc0e5fe8e961af7a9863df47111`, which stands on pull request #2511
(`d5264a50e967758bacc0af8462c31504a9152627`, `refs/pull/2511/head`).

```sh
RIG="--path . res://tests/probes/fluffy_otter_roof_reach.tscn -- --no-save --no-title --no-telemetry --invincible"
# the pictures, on days 1, 2, 9 and 14; each scene as <name>-before.png and <name>-after.png
ROOFS_MODE=pictures ROOFS_OUT=<dir> godot --resolution 1280x720 $RIG --seed 4242 --day <day> --steady-camera
# the walk, a PNG every five ticks
ROOFS_MODE=clip ROOFS_OUT=<dir> godot --resolution 1280x720 --fixed-fps 60 $RIG --seed 4242 --day 1 --steady-camera
# the census: seed 4242 on days 1, 5, 9, 13 and 14, 77 on 3, 6, 8, 11 and 14, 901 on 2, 7, 10 and 12, 555 on 12
ROOFS_MODE=census ROOFS_OUT=<dir> godot --headless $RIG --seed <seed> --day <day>
# the rows
ROOFS_MODE=rows ROOFS_OUT=<dir> godot --headless $RIG --seed 4242 --day 1
```
