# The water pushes in and eases off, and the splashes come in surges, 2026-12-23

**What this shows.** The south water at the sea wall as it was (an even slide and even splashes), and with both halves of
inbox #2696: the slide toward the wall follows a sine (`SouthWaterTile.SURGE`), and the splashes at the wall come in surges
with it. **A**, a swing of 1, comes to a stop between two pushes; **B**, a swing of 1.8, draws back a little. A is the one
built; B is in the clip and the counts only, with A's splashes.

| File | What it is |
|---|---|
| `water-surge-splashes-today-a-b-game-size.webp` | Today, A and B one above the other at the game's size, the same moments of the same game, 10 s (two surges) at 20 pictures a second, looping. |
| `water-surge-splashes-today-a-b-2x.webp` | The same, a narrower piece of it twice as large. |
| `rig.gd`, `splashes.py` | The count of splashes and of the white over the edge: the water and the wall drawn through the game's classes, and the reading of what they recorded. |
| `clip.py` | Composes the two clips from three movie recordings. |

**Source revision.** 88c0eddc8a15b687697419b8c428f5c90818fc62, under the pull request's `refs/pull/<number>/head`. Godot
4.7.2, a desktop graphics card. Today is `SURGE` 0.0 in `src/city/south_water_tile.gd` and `SPLASH_MOST` 9.0 in
`src/city/sea_wall_water.gd`, which draws the water as before; A is the tree as it is; B is `SURGE` 1.8.

**Commands.** For the clips, the game through Godot's movie writer, once for each of the three:
`godot --path . --resolution 1280x720 --write-movie <folder>/movie-<today|a|b>/f.png --fixed-fps 60 --quit-after 1322 --
--no-title --no-save --no-telemetry --seed 4242 --spawn edge:s --invincible`, then `clip.py <folder> <out>` (Pillow). For the
counts, `rig.gd` as the script of a scene of one node, placed in the project, run with `ZZ_OUT` an empty folder, then
`splashes.py <that folder>` (numpy, scipy). The rig sets its own variants. It runs 60 s of the water's clock at 60 frames a
second from 40 s on, over 384 px of wall, at two wall feet, with a surge of 5 s.

**Splashes.** Each pair is the two wall feet. "Slide only" is A's water with every splash of one size and stay.

| | today | slide only | A | B |
|---|---|---|---|---|
| splashes started a second | 5.75, 6.28 | 6.52, 5.57 | 6.52, 5.57 | 7.00, 6.02 |
| their number's swing over the surge, to either side of the mean | 20%, 14% | 16%, 23% | 16%, 23% | 21%, 25% |
| white over the edge, px², mean | 436, 401 | 492, 386 | 420, 363 | 515, 409 |
| its swing over the surge | 30%, 25% | 36%, 53% | 81%, 91% | 81%, 99% |
| its px² by quarter of the surge, first wall foot | 433 339 391 581 | 367 398 590 612 | 150 284 670 578 | 186 383 871 621 |
| the same, second wall foot | 298 433 481 393 | 235 365 604 342 | 112 280 700 362 | 117 278 848 391 |
| pixels of wall with a splash 4 px high or more, by quarter, first foot | 28 24 27 43 | 25 30 44 48 | 0 15 56 28 | 0 23 79 32 |
| pixels starting a splash again within 1 s | 6.8%, 6.3% | 5.3%, 5.7% | 5.3%, 5.7% | 7.9%, 6.8% |

The first quarter of a surge begins as the water stops, and the third as it is fastest. Today has no surge, so its figures
are what five seconds cut out of the same minute show by chance and by the wall's own swell.

- **The surges are in the splashes' size and stay.** White over the edge is about five times as much in the third quarter as
  in the first, the tall splashes gather where the slide is fastest, and low ones go on in the ease.
- **Not in their number.** About as many splashes start in the ease as in the push: each cell breathes at speeds near the
  slide's own, and brings lines to the wall while the pattern stands.
- **Not fewer.** The surge's size and stay leave which lines splash alone, so A starts what the slide only does. At one of
  these two feet that is fewer than today and at the other more; over twelve places of a wall's foot, 32 px apart through
  the pattern's whole repeat, counted with a numpy copy of the wall's shaders, it is 6.1 a second for A and 6.0 today.

**What was tried for the number of splashes**, in the same copy, which gives the rig's numbers of splashes a second to within
a quarter of one. The swell's height on the slide's sine, in four forms (the whole edge, the waves about their middle, above
their troughs, their troughs filled), at two strengths and three shifts, left the number's swing where it was. Running the
cells' breathing and the swell on the surging clock too gathered the splashes themselves (a swing of 54% and 77%), at more
restarts, and breathes the open water in surges, which is not built.

**The surge's length.** With the slide only, the number of splashes was also counted at 4, 4.5 and 6 s, at revision
4b4e0734be095fcddf297fcdab369e04a9eece8f with that revision's rig: none gathers them clearly better. At 4.5 s, the period of
the wall's larger swell wave, each place of the wall would keep one place in the swell for good.

**The slide itself**, checked on the graphics card at that revision with the cells' breathing off: at A and B the surging tile
matches the even tile at the clock that has slid the same distance within one step of 255 up to 76 s of the clock, and neither
the surge's wrap of the clock nor the pattern's shows a jump.

**Limits.** One seed and one place in the game for the clips; twelve surges a count, so the figures are rough. A phone and a
browser are untried. The clock in a shader is a 32-bit number: after a day of running clock the tile is a part of a pixel off,
with the surge as without.
