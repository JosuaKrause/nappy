# breezy-gecko — Her house is crafted: draft C, brick under plaster, installed · 2026-11-30

([PLAYTEST-124](../playtests/PLAYTEST-124.md), statement 6: the home block has fixed visuals so a
convincing house can be crafted to match the escape's interiors · inbox #1869: every open item is
continued so the whole game can be judged once it is stable; inbox #1831: a choice left open is built
on a pick.)

**What is built.** Her home block's three buildings draw the escape's own pieces instead of the
district's tinted brick: plaster (`art/interior/hallway_wall.svg`'s colour, with its scuff marks on
two cells in five and a thin course at each floor line) on the floors above the ground floor, the
basement's brick (`basement_wall_brick.svg`'s colours) under a plaster band on the ground floor with
a plinth over it, and `hallway_wall_window.svg`'s square four-pane window, dark or lit, with a
plaster lintel on the ground floor. Eight pictures in `art/buildings/` (`home_wall`,
`home_wall_marked`, `home_brick`, `home_plinth`, `home_window_{dark,lit}`,
`home_window_ground_{dark,lit}`) in the `buildings` atlas group, painted untinted. `Building`
swaps them in for exactly the cells it already drew (`_draw()`'s wall cell, `window_texture()`,
`_ground_floor_texture()`), keyed on `is_on_home_block()`, so the roof, the edges, the street door,
the neighbor's sealed window, the lit-window roll, the day and condition changes and every other
building are unchanged. Which plaster cells carry marks follows the cell's column and row alone, so
the front is the same on every seed.

**The pick, open to overturn.** Three drafts were drawn on one sheet beside the interiors they match
(A, plaster everywhere, as the hallways; B, brick with plaster bands, as the basement; C, brick on
the ground floor and plaster on the three floors above). C is built: it uses both of the escape's
walls in the order the escape meets them going down, hallways then basement. The drafts stay in
`docs/evidence/breezy-gecko-crafted-house-2026-11-07/`; `docs/review/2026-11-01-breezy-gecko.md`
asks the player to judge the front in the stable game.

**Not built, and why.** All three drafts show the escape's double lobby door
(`art/interior/entrance_door.svg`), but the game keeps its own narrow street door
(`art/props/door.svg`) and the front is built around that one; whether the lobby door belongs on
the front is asked in the review item. The drafts also drew a stone hood over the door and an unlit
sconce either side of it. The street door is its own sprite (`City._spawn_home()`) placed over the front,
and a hood or lamp is a second overlay whose drawing order against the door, the sealed door of day
10 and the dawn's silenced mast has not been looked at; the front reads without them.

**Rejected.** A whole-front sprite per lot: it would replace the cell loop that already carries the
covered columns, the boarded and burnt conditions, the lit-window roll and the door's two empty
cells, for a picture that cannot be told from the cells at this scale.

**Held by.** `tests/test_home_block.gd` (her block paints none of the shared tinted wall or plinth,
brick on the ground floor only and plaster above only, the lintel window on the ground floor only,
another block still paints the tinted wall) and `tests/test_ground_floor.gd` (her windows are the
home pictures with the same lit roll). A capture of the front in the game is
`docs/evidence/breezy-gecko-crafted-house-2026-11-30/installed-seed4242-day1.png`.
