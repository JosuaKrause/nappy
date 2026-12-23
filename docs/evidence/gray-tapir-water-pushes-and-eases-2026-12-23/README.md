# The water pushes in and eases off, 2026-12-23

**What this shows.** The south water at the sea wall with its slide toward the wall as it was (even), and following a sine
(`SouthWaterTile.SURGE`, inbox #2696): **A**, a swing of 1, comes to a stop between two pushes; **B**, a swing of 1.8, draws back
a little. A is the one built; B is in the clip and the counts only.

| File | What it is |
|---|---|
| `water-slide-20fps-today-a-b-game-size.webp` | Today, A and B one above the other at the game's size, the same moments of the same game, 10 s (two surges) at 20 pictures a second, looping. |
| `water-slide-20fps-today-a-b-2x.webp` | The same, a narrower piece of it twice as large. |
| `rig.gd`, `splashes.py` | The count of splashes: the water and the wall drawn through the game's classes, and the reading of what they recorded. |
| `clip.py` | Composes the two clips from three movie recordings. |

**Source revision.** The clips: 3853359c1f84daa7b747266558b0c285e3de2b8f. The counts and the check of the slide:
4b4e0734be095fcddf297fcdab369e04a9eece8f, with the same shaders and settings. Both under the pull request's `refs/pull/<number>/head`, with
`SURGE` in `src/city/south_water_tile.gd` set to 0 for today, 1 for A and 1.8 for B. Godot 4.7.2, a desktop graphics card.

**Commands.** For the clips, the game through Godot's movie writer, once for each of the three:
`godot --path . --resolution 1280x720 --write-movie <folder>/movie-<today|a|b>/f.png --fixed-fps 60 --quit-after 1322 --
--no-title --no-save --no-telemetry --seed 4242 --spawn edge:s --invincible`, then `clip.py <folder> <out>` (Pillow). For the
counts, `rig.gd` as the script of a scene of one node, placed in the project, run with `ZZ_OUT` an empty folder, then
`splashes.py <that folder>`. The rig runs 60 s of the water's clock at 60 frames a second from 40 s on, over 384 px of wall,
at two wall feet.

**Splashes**, at A and B with a surge of 5 s. Each pair is the two wall feet:

| | today | A | B |
|---|---|---|---|
| splashes a second | 5.75, 6.28 | 6.52, 5.57 | 7.00, 6.02 |
| pixels starting a splash again within 1 s | 6.8%, 6.3% | 5.3%, 5.7% | 7.9%, 6.8% |
| swing of the splashes started over the surge, to either side of their mean | 20%, 14% | 16%, 23% | 21%, 25% |
| the same for the pixels of line that start one | 44%, 27% | 46%, 72% | 41%, 84% |

Today has no surge, so its swing is what five seconds cut out of the same minute show by chance and by the wall's own swell.

- **Not fewer in all.** The mean of the two feet is about six a second in all three.
- **The groups are weak.** A wider stretch of line reaches the wall in the push than in the stop, most at about the middle of
  the surge, which shows most at one of the two feet. The count of splashes swings no more than today's. The swell lifts and
  lowers the edge, and each cell breathes, at speeds near the slide's own, so lines come to the edge in the slow part too.
- **A line at the edge does not start again and again as the water stops.** At A the restarts are spread evenly over the
  surge and are no more than today's, so `COME` and `GONE` in `sea_wall_touch.gdshader` stand as they are.

**The surge's length.** A was also counted at 4, 4.5 and 6 s: none gathers the splashes clearly better. At 4.5 s, the period of
the wall's larger swell wave, each place of the wall would keep one place in the swell for good.

**The slide itself**, checked on the graphics card with the cells' breathing off: at A and B the surging tile matches the even
tile at the clock that has slid the same distance within one step of 255 up to 76 s of the clock, and neither the surge's wrap
of the clock nor the pattern's shows a jump.

**Limits.** One seed and one place in the game for the clips; twelve surges a count, so the swings are rough. A phone and a
browser are untried. The clock in a shader is a 32-bit number: after a day of running clock the tile is a part of a pixel off,
with the surge as without.
