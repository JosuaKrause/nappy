# spotted-moose — One object owns what stands in the city · 2026-12-20

Step 1 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 2.1 and 2.2), from the player's "we need to be careful about placing them" (inbox #2445 in plush-yak). Nothing on the screen, no rule and no number changes.

## What was built

`CityFixtures` (`src/city/city_fixtures.gd`, model layer) holds the city's fixtures, the street trees so far (a precinct's posts and the main road's traffic lights are not in it), each a `Fixture` (`src/city/fixture.gd`, data layer: kind, place, tile, street, how far round it the day is refused). The map lays it (`CityMap.lay_fixtures()`) and hands it out (`WorldMap.fixtures()`), a map that is no city an empty one. `StreetTrees` is the placer alone, and its `planted()` has one caller in the game, the owner. That no reader asks a placer is a sentence in the **city** skill.

## Where the code and the plan differ, and why

- **The owner is laid at the end of the generator**, not where the posts are indexed: the posts are recorded before the dead ends and the big buildings take streets out, and the trees read which streets stand.
- **A scene recipe's builder lays it again** after it moves trees or keeps the ground of its dawn.
- **Four more files asked the placer** than the item listed and were changed over: `closure_planner.gd`, `city_decals.gd`, `recipe_city_builder.gd`, `scene_recipe_draft.gd`.
- **A `Fixture` has no foot, body, box that hides, or facing yet**: nothing would read them. The steps that bring their first readers (2 and 5) add them.

**The sets the owner hands out are read-only and shared.** `SealPlanner` takes streets out of the set of those lined with trees, so it works on a copy of its own; on the shared one it would have changed the city's answer for everybody after it.

## Measured, against main with the same probes and seeds

15554 placements with no line different (`placement_fingerprint.gd`), the same 42 dawns and crowds (`tile_grid_dawns.gd`), the rarity of trees equal on 54 cities (`m115_tree_rarity.gd`). Times in ms, three runs each: 42 dawns 74536, 75014, 74502 on main and 75387, 76534, 74464 here; making six maps 2303, 2233, 2297 and 2279, 2323, 2235; building six cities 832, 803, 835 and 821, 835, 804.

## Set aside

A script that holds the rule on the placers, beside the sentence. `TileGrid` and `StreetLattice` have one each because the arithmetic they replace can be written anywhere; a placer has one public answer about what stands, with one caller in the game. Open to overturn.
