# The roof covers who is beside or behind it, and their shadow

**What the player gets:** where somebody or something beside a building overlaps its roof, the roof covers them, with their shadow; somebody behind it is hidden by it as far as they reach over it; and whoever stands in front of it, on the sidewalk along its wall, is drawn over the wall as today.

**The three cases, each shown before and after:**
1. **Beside**, going up and down the street: a pedestrian, her with the stroller, and something wide (a lorry, an event's vehicle). How much of each the roof takes is measured, since the old order was given up over a wide lorry and over her hugging a front.
2. **Behind**, at the north edge, her feet 6px inside the lot.
3. **In front**, at the south wall, for the lowest building there is, one row of wall (32px) under one of roof: a figure taller than its wall keeps its head (the filer's reading: the roof is behind whoever stands there, and the player's words speak of people and shadows under roofs without this case).

**What stays over the roofs:** the marks over her head and over anybody else's, the badges, the thoughts and the baby's marks. A figure that is a danger (a dog, a robber in an alley) may not disappear under an eave when she has to see it; the builder says where that can happen and how much of it is hidden.

**What it costs.** The shadows are drawn one after another from one texture, which the renderer batches, on a layer of their own (`DrawLayer.Layer.SHADOWS`); the builder measures what the new order does to the draw calls and the frame, and chooses an order that keeps the runs.

**What has to stay true:** the one list of the draw order (`DrawLayer`, `tests/test_draw_layers.gd`), the roof equipment and the chimneys that already stand among the figures, and `docs/CITY.md`'s "Rendering", which is rewritten with it.

*Proposed, not asked for:* the three cases, that what must be seen stays seen, and the measurement.
