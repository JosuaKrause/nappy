# calm-osprey — The water's shaders are ready sooner at the start · 2026-12-21

Owed from the last review of pull request #2516, which let the water rise against the sea wall as a whole (the record
calm-osprey): the boot draws each of the water's shaders once so that none compiles at the shore, and nobody had said what that costs.

**What the start pays**, in ms, the middle of five cold runs with the least and the most:

| | Before #2516 (aa79be6a9) | With it (2fdb3cf34) | Now |
|---|---|---|---|
| the boot's frame that draws the warm pass | 155 (147 to 167) | 631 (612 to 764) | 358 (344 to 364) |
| all the water's shaders, timed alone | 84 (77 to 97) | 630 (590 to 667) | 335 (318 to 350) |
| the water's tile | 57 | 63 | 64 |
| the wall's strip | 28 | 28 | 28 |
| the wall's picture | none | 68 | 60 |
| the record of the edge | none | 170 | 102 |
| the edge now and its splash | none | 298 | 74 |

Warm runs cost the same within the spread: 156, 627 and 361 for the boot's frame, 83, 644 and 345 for the shaders alone. The driver
measured on keeps no compiled shader between runs (a shader text it had never seen took as long as one it had, and its
cache folder stayed empty), so there every start pays, and only the engine's own cache is warm. Where a driver does keep them,
a player pays once per version.

**The cause:** the driver writes a function out again at every place in the source that calls it. `height_in()` called
`height_over()` in four places, that walked the cells in two, and the search for the next outline under the edge in three.

**Built:** each of the three is one loop with one call in it (`height_in()` in `sea_wall_now.gdshader`, `height_over()` and
`edge_over()` in `sea_wall_edge.gdshaderinc`), asking at the same places in the same order.

**The picture is the same.** Over 60 s at 60 frames a second, for a wall at 5152 and at 7008, one value of 210 million in the
wall's picture differs, by one step of 255; the water's tile differs in none. In the record of the edge, how far down the next outline
lies differs in 45 of 1.7 million texels, by an eighth of a pixel. The same holds under OpenGL ES 3, the web's kind of the Compatibility
renderer. Thirteen whole frames of the game at the south shore differ nowhere but in the debug readout's own times, where two
runs of one version differ too.

**A frame costs no more**, in thousandths of a millisecond, the middle of five runs: the record 4.55 before and 3.54 now each time it is drawn,
the edge now 1.32 and 1.35, so about 1.70 and 1.65 a frame with the record drawn on one in twelve.

**What is left**, about 200 ms in the boot's own frame over the start before #2516 (358 against 155), and 250 ms with the shaders timed alone (335 against 84): three more shaders, each about 20 ms even with a
one-line body, and what they do, which is the walk over the cells in two of them and the look back for the wet stone
in the third. Taking that away means taking away part of the look.

**Tried and set aside**, three runs each or fewer:
- One walk over the cells for both searches of the edge: about 5 to 20 ms less, for a loop with two jobs that is hard to read.
- The record and the edge now as one shader told which it draws: 150 to 179 ms against about 177 for the two.
- The unused straight-line distance (`metric`) taken out, and the cells walked in one flat loop: nothing.

**How it was measured:** each shader's load and first drawing into a 2 by 2 picture, read back so that the drawing has finished; and the
game's own boot, from the start to the end of drawing of the frame that holds the warm pass. Cold is with the
engine's shader cache and the driver's cache folder, both the measurement's own, deleted before the run. The versions took
turns. A desktop graphics card, Godot 4.7.2, load 0.21 to 0.34 a core for the shaders and 0.47 falling to 0.25 for the boot.

**Not measured:** a phone, and a browser, whose own translation of the shaders comes on top.
