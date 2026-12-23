# gray-tapir — The south water pushes in and eases off · 2026-12-22 · not from an entry

No queue item: inbox #2696 in spry-marten. The player asked "is the voronoi weighting interpolated linearly? can we do sinusoidal?" The cells' weights and the wall's swell follow sines already, so only the slide of the pattern toward the wall was even. Offered: that the slide follows a sine too, so that the water pushes in and then eases off **and the splashes at the wall come in surges**. The answer: "yes on the water". Both halves are agreed to; whether it stays is judged on a clip beside the water as it was.

**Built, the slide.** `slid()` in `assets/shaders/south_water_cells.gdshaderinc` takes the distance slid as the even one less a sine, so the speed is `INFLOW * (1 - SURGE * cos(TAU * t / SURGE_PERIOD))` with the mean unchanged at 5 px a second. `SouthWaterTile.SURGE` is 1: the water comes to a stop and pushes at double the mean, never back. `SURGE_PERIOD` is 5 s. The open water's tile is the one drawing that asks `slid()`; the wall shows that tile under its edge and reads its splashes from it, and the edge itself does not slide.

**Built, the splashes.** `pushing()`, the same sine read as how hard the water pushes, is asked by `sea_wall_now.gdshader` for the moment each splash's line touched. A splash begun as the slide is fastest stands up to `SPLASH_MOST`, 10.5 px, for `SPLASH_SECONDS` times `SPLASH_PUSH_STAY`, 2 s; one begun as the water stops stands `SPLASH_EASE_SIZE`, about a third, as high, for `SPLASH_EASE_STAY` of 1.6 s, about 1 s; none is lower than one at the waterline. Which lines splash is unchanged, so there are not fewer.

**What this gives.** The white over the edge swings by 81% and 91% to either side of its mean at two wall feet, against 30% and 25% before, with about as much white in all; tall splashes gather in the push and low ones go on in the ease. **The number of splashes started does not gather**: the cells' breathing brings lines to the wall at speeds near the slide's own (the evidence README's tables).

**Picks, open to the player's overturn:**
- A swing of 1 over 1.8, which draws back a little between two pushes.
- A surge of 5 s: the assistant tried within a range of 4 to 6 s of its own setting. It drifts against both of the swell's waves (it meets the 4.5 s one again every 45 s and the 7.3 s one every 16 s). At 4.5 s, the larger wave's own, each place of the wall would keep one place in the swell for good.
- The tallest splash 10.5 px in place of 9, so that a push's splashes stand above what stood before and the white in all is about what it was; the sizes and stays of the ease and the push.

**Ruled out.**
- The swell's height on the slide's sine, in four forms, at two strengths and three shifts in time: it left the number of splashes as it was.
- The cells' breathing and the swell on the surging clock: it gathers the splashes' number too (a swing of 54% and 77%), and was not built since it breathes the open water in surges, which the offer did not name, and starts more splashes again within a second.
- A higher bar for a touch in the ease: a line would hit the wall with no splash, against "the moment a white line hits the wall I get the splash" (2026-12-22).

**No test of the rule.** The slide's integral and a splash's size are in the shaders and a headless run draws nothing; a copy of a formula in a suite would hold only the copy. `test_sea_wall_water` holds that each drawing is handed every value it reads. The slide was checked once on a graphics card against the even one, and the splashes are counted by the rig beside the evidence.

**Evidence:** `docs/evidence/gray-tapir-water-pushes-and-eases-2026-12-23/`.
