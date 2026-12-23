# Benches, trees and people beside the paths of a park

**Claim.** Benches stand on all four sides of the paths, the open place and the sand, and face them; the trees are the modelled ones and stand in groups off the paths; people sit on the benches or stand at the sand, in pairs beside a path, or alone at the open place.
**Limits.** Stills of two cities on day 1. In pairs, main is on the left and the change on the right, from the same command and the same city, so each pair is one park twice. The used park's pair is this pull request twice.

**Taken from.** Left: main at 05fce8c45db62a83d5ce9ed58906a7af5fff2c09. Right: this pull request at 6c0508f63d25e1162ad93fbb693205bdc0e1a742, refs/pull/2717/head.

| Picture | How |
|---|---|
| `minty-ibis-large-park-beside-main.webp`, `minty-ibis-small-park-beside-main.webp` | whole parks of seed 4242, one px of the picture to a px of the city: `tests/probes/park_stills.tscn` |
| `minty-ibis-park-1-beside-main.webp` | `tools/shot.sh out.png 4 --seed 4242 --spawn playground --invincible`, the right quarter of each frame cut off |
| `minty-ibis-park-2-beside-main.webp` | the same with `--seed 102` |
| `minty-ibis-park-3-large-beside-main.webp` | `tools/shot.sh out.png 10.5 --seed 4242 --spawn zone --invincible --walk 1s5.6e3.2s`, cut the same way |
| `minty-ibis-used-park-before-and-now.webp` | a park she has used, on day 2: left at d29314c19eb03838668434532e88bf62c21f3a9c, right with `ParkGroundRule`. Five things stand in it each time, four men with leaf blowers and a musician; on the left a leaf blower and the musician are behind the trees at the west edge. City and day of `PlacementProbeDay` (day 2, city 4, park (2, 5), every second calm area used), each thing spawned where the day plans it, one px to a px |
