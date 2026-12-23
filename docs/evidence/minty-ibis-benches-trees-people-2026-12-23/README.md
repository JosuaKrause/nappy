# Benches, trees and people beside the paths of a park

**Claim.** Benches stand on all four sides of the paths, the open place and the sand, and face them; the trees are the modelled ones and stand in groups off the paths; people sit on the benches or stand at the sand, in pairs beside a path, or alone at the open place.
**Limits.** Stills of two cities on day 1. In pairs today is on the left and the change on the right, from the same command. It is not the same park laid out again: the blocks are two tiles deeper on the right and the playgrounds lie elsewhere, so she starts at another spot of the city's nearest playground.

**Taken from.** Today: main at 599232de015f0296a42d072b5405cbfbf0c3a915. New: this branch at f2e296768361f91cb6387fc60da184eb6a956cea.

| Picture | How |
|---|---|
| `benches-and-trees-park-1-today-and-new.webp` | `tools/shot.sh out.png 4 --seed 4242 --spawn playground --invincible`, the right of each frame cut off |
| `benches-and-trees-park-2-today-and-new.webp` | the same with `--seed 102` |
| `benches-and-trees-park-3-large-today-and-new.webp` | `tools/shot.sh out.png 10.5 --seed 4242 --spawn zone --invincible --walk 1s5.6e3.2s`, cut the same way |
| `benches-and-trees-whole-large-park-new.webp` | the whole park of four blocks of seed 4242, one px of the picture to a px of the city (`tests/probes/park_stills.tscn`), taken before the last change to how close groups of trees may stand, so the trees of the build stand a little otherwise |
