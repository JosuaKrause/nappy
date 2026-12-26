# A wall and a seal on the streets of the widths the player chose

**Why.** On a street running up the screen of 80, 128 and 80 px, a region's wall of three bodies 64 px wide leaves two holes of 40 px beside the road's body, and she is 28 px wide. The question is what is left open across every walled and hard-sealed street once the road's body is as long as its road, and what she sees there.

**Where.** The change is commit `e3bd114c8a0c7c4fdd34d0e4d1ee1e8b6f808884`, and "before" is main at `43f1d449b92fd6512591bf82c71253e9cc77455c`. The stills are the first of the two with `capture.patch` on top.

## The strips

`STRIP_CITIES=6 tools/test.sh probes/curly_marmot_street_strips.gd`, the widest strip none of the bodies' solid pieces covers, on six generated cities of the tests' lattice of those widths, all fourteen days and the escape. Each figure is a count of walls or seals, how many of them leave 28 px or more, and the widest strip.

| What stands there | Streets running up, before | after | Streets running across, before | after |
|---|---|---|---|---|
| A region's wall (`roadblock`) | 364, 364 open, 40 px | 364, 0 open, 8 px | 416, 0 open, 20 px | 416, 0 open, 4 px |
| The crash (`car_accident`), solid in its two cars alone | 501, 501 open, 124.2 px | the same | 513, 513 open, 96.4 px | the same |
| Every other hard seal of the days (barricade, burnt cars, burst main, collapsed frontage, fallen tree, works fence) | 1425, 0 open, 0 px | the same | 1676, 0 open, 0 px | the same |
| The escape's four (barricade, burnt cars, collapsed frontage, craters) | 679, 0 open, 0 px | the same | 624, 0 open, 0 px | the same |

The crash's gaps are the game's own: she is kept out of them by its noise and not by a body, and on today's streets they are 76.2 and 72.4 px. Where its two cars stand on a wider road is another step's.

With `STRIP_LATTICE=game STRIP_CITIES=50`, the game's own streets, every line and every digest is the same before and after: 32,700 bodies of the walls and doors, 161,388 of the days' seals and 29,567 of the escape's. `TILE_CITIES=6 tools/test.sh probes/tile_grid_dawns.gd` prints the same hashes for its 42 dawns and the same three crowds.

## The stills

- `wall.png`: the region's wall across a street running up the screen (sidewalks of 80 px, a road of 128). The picture of the road's barrier is as long as its body, with no guard on it, and the green outlines are the solid bodies.
- `seal.png`: a hard seal of burnt cars across such a street, six of them edge to edge where a street of 192 px has four.

Taken with `tools/shot.sh wall.png 3 --seed 4242 --day 9 --spawn event:across-roadblock --layers 3 --invincible` and the same with `event:across-burnt_out_car`, then cropped. `capture.patch` sets the game's street widths to the player's and adds that spawn, and is never committed to the game.

**What they do not show.** The ground is not laid on these widths yet, so the floor under both is missing or drawn at the place of a narrower street, and the black is no part of this change. Nothing here says how either looks on the finished street.

Evidence footprint: 4 files with this one.
