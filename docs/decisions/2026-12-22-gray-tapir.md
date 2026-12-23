# gray-tapir — The south water pushes in and eases off · 2026-12-22 · not from an entry

No queue item: inbox #2696. The player asked "is the voronoi weighting interpolated linearly? can we do sinusoidal?" The cells' weights and the wall's swell follow sines already, so only the slide of the pattern toward the wall was even. Asked whether it should follow a sine too, so that the water pushes in and then eases off: "yes on the water". Whether it stays is judged on a clip beside the even slide.

**Built.** `slid()` in `assets/shaders/south_water_cells.gdshaderinc` takes the distance slid as the even one less a sine, so the speed is `INFLOW * (1 - SURGE * cos(TAU * t / SURGE_PERIOD))` with the mean unchanged at 5 px a second. `SouthWaterTile.SURGE` is 1: the water comes to a stop and pushes at double the mean, never back. `SURGE_PERIOD` is 5 s. The open water's tile is the one drawing that asks `slid()`; the wall shows that tile under its edge and reads its splashes from it, and the edge itself does not slide, so it needs no change.

**Picks, open to the player's overturn:**
- A swing of 1 over 1.8, which draws back a little between two pushes.
- 5 s from the 4 to 6 asked: it drifts against both of the swell's waves (it meets the 4.5 s one again every 45 s and the 7.3 s one every 16 s). At 4.5 s, the larger wave's own, each place of the wall would keep one place in the swell for good.

**Measured**, over 60 s at two wall feet: about six splashes a second as before; no more restarts than before, around the stop included; the splashes' groups are weak (the evidence README's table), because the swell and the cells' breathing move edge and lines at speeds near the slide's own.

**No test of the rule.** The slide's integral is in the shader and a headless run draws nothing; a copy of the formula in a suite would hold only the copy. It was checked once on a graphics card against the even slide.

**Evidence:** `docs/evidence/gray-tapir-water-pushes-and-eases-2026-12-23/`.
