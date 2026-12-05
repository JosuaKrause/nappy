# grassy-badger — CityMap.tiles_of_type() drops its cache wherever the scene's edges change · 2026-12-04

**What was wrong.** `CityMap.tiles_of_type()` cached each type's tile list, and `tile_at()` reads the tiles, `_recipe_exterior` and `_stretch_active`. The writers of the tiles (`set_tile()`, which `fill_rect()` calls, and `restore_tiles()`) and the switches (`witness_only()`, `restore_edges()`, `show_stretch()`, which the filing calls "activate_stretch", `drop_the_stretch()`, `show_recipe_window()` and `add_stretch_tile()`) change what `tile_at()` answers, and none cleared the cache, so a list asked before one answered the other state's tiles.

**Shown.** `tests/test_city_map.gd` asks `tiles_of_type()` on a hand-drawn map on each side of every writer and switch above and compares each list with a fresh scan of `tile_at()`. Removing any one clear from `CityMap` fails that writer's "after" check (each tried in turn and restored).

**Built.** The six switches and `restore_tiles()` clear the whole cache; `set_tile()` drops only the lists of the type the tile leaves and the type it becomes, since a repaint writes per tile. No day plays differently: the cache only held stale answers on a map with a recipe or stretch or after a tile write, and no generated day asks a list before writing the tile it concerns.

**Choice open to the player's overturn.** The cache is cleared at each switch rather than keyed on the two flags, the plainer of the two the filing allows. The cost is known and small: the switches run once per scene install or dawn (`City.build()` calls `witness_only()` and `restore_edges()` before the repaint, which clears the cache anyway), so a switch costs at most one rescan per type, about 19 ms for the road tiles (merry-walrus-bouncy-chipmunk).
