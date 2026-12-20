# The owner holds what stands today

**Step 1 of the plan** (sections 2.1 and 2.2). **She sees:** nothing; no rule, number or picture changes.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak); one owner is how every later thing is placed with care.

**What it is:** `CityFixtures` (model layer) and `Fixture` (data layer) hold today's street trees and nothing else. The map builds the owner once for a finished map, where `index_posts()` runs, and for a recipe's map from its listed trees; `WorldMap.fixtures()` hands it out and answers an empty owner on a map that is no city. `StreetTrees` stays the placer, called once, by the owner; what its other static functions answer (`footprint_tiles()`, `pit_nearest()`, `pits_nearest_first()`, `segment_keys_with_trees()`) is asked of the owner, and the three readers of `footprint_tiles()` and `City._spawn_street_trees()` change over.

**Files:** new `src/city/city_fixtures.gd`, `src/city/fixture.gd`; `world_map.gd`, `city_map.gd`, `street_trees.gd`, `row_ground.gd`, `seal_planner.gd`, `scene_recipe_runtime.gd`, `city.gd`, `tools/layer_map.py`. **Waits for:** W1 of the entry curly-marmot (pull request #2457, which writes `world_map.gd` and `city_map.gd`). It touches no picture and not `membership.json`. **city**, **designing-classes**, **godot**, **verify** and **writing-tests** govern the files.

**Checks:** `tests/probes/placement_fingerprint.gd` equal to main, read on the builder's own main first; a suite of the owner alone (its trees are `StreetTrees.planted()`'s and its tiles `footprint_tiles()`'s; asked twice it answers the same objects and has called the placer once; an interior's map answers an empty owner; a recipe's map holds the trees it lists); `tools/check_layers.py` passes; `tests/probes/m115_tree_rarity.gd` reads as on main.
