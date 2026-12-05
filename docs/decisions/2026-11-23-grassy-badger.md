# grassy-badger — CityMap.tiles_of_type() drops its cache wherever the scene's edges change · 2026-12-04

**What was wrong.** `CityMap.tiles_of_type()` cached each type's tile list, and `tile_at()` reads `_recipe_exterior` and `_stretch_active`, which `witness_only()`, `restore_edges()`, `show_stretch()` and `drop_the_stretch()` (the filing's "activate_stretch" is `show_stretch()` in the code) switch, and `show_recipe_window()` and `add_stretch_tile()` change what `tile_at()` answers too. None cleared the cache, so a list asked before a switch answered the other state's tiles.

**Shown.** `tests/test_city_map.gd` asks `tiles_of_type()` on a hand-drawn map with a recipe window and a stretch before and after each switch and compares with a fresh scan of `tile_at()`; before the fix six of those checks failed (the shown, edges-off and edges-restored states), after it none.

**Built.** Each of those six methods clears `_tiles_by_type`. No day plays differently: the cache only held stale answers on a map with a recipe or stretch, and a generated city has neither.

**Choice open to the player's overturn.** The cache is cleared at each switch rather than keyed on the two flags: the plainer of the two the filing allows. A keyed cache would keep the lists across `witness_only()` and `restore_edges()`, which the dawn's plans toggle often; the cost of a rescan was not measured.
