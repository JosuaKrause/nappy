# Street trees of three kinds at real size

**Step 18 of the plan** (sections 1.2 and 1.4). **She sees:** linden, acacia and birch on the streets at about 5 m, one kind to a run, in place of today's trees; no more of them than today.

**The player's words:** the trees "look mostly good now" and "the big versions of the trees generally look better than the small versions" (inbox #2451 in bouncy-finch); trees stay rare because they hide events (PLAYTEST-58). A street tree has no body and is walked through, and gets none with this step: the player asks for no body on a standing tree (inbox #2979 in lilac-penguin). The parks' trees stop her at the trunk until the entry gray-finch takes that body out.

**What it is:** the three larger trees keep the rule of the entry freckled-magpie (on the upper sidewalk of a street running across the foot 38 px or more beside a door, an alley's mouth or a way in; on the lower one only the pit kept off a door's front; on a street running up 102 px or more south of an opening's south edge or 14 px north of its north edge). Rules 5 and 6 (8 px kept from every foot, nothing that stands still in a crown's `hides` box) begin for trees here. A row that walks is let through, hidden for a step at most.

**Files:** `tree_pictures.gd`, `street_trees.gd`, `fixture_kinds.gd`. **Waits for:** the widening (step G of curly-marmot), step 16, step 17 and the trees' family of step M4 of sandy-penguin's plan, which installs the trees' pictures once. This step is the one owner of the street trees (`tree_pictures.gd`, `street_trees.gd`); the parks' trees stand (`ParkFurniture`, the record minty-ibis-mossy-ibis). The pictures' modelling and the rule above are the entry freckled-magpie's; this step lays them. **city**, **cues**, **designing-classes** and **godot** govern the files.

**Checks:** no crown over a door, a mouth or a way in on the suite's seeds; nothing that stands still in a `hides` box; `placement_rows.gd` beside main with rules 5 and 6 on for trees.

Beside these three kinds, now and then a big old tree stands on an upper sidewalk: it is the one that falls and shuts a street, and the entry curly-walrus holds it (its item `the-big-old-tree-that-falls.md`).

## What the player said of it

- 2026-09-11: "can we make only some streets have trees? it should be continuous segments of 3/4/5 blocks randomly placed on the map in both directions." (PLAYTEST-57). Met on main, and stays.
- 2026-09-12: "trees shouldn't have a hitbox at all. trees in parks don't why should the ones in the street be treated differently?" (PLAYTEST-58). Met on main, and the words of 2026-12-26 below ask for it again.
- 2026-12-25: "also the new trees maybe we should add a small collision" · "at the base" (inbox #2846 in gentle-sparrow). Replaced by the words of 2026-12-26 below.
- 2026-12-26: "so for later. a few things I noticed. let's remove the tree bounding boxes again." · "we removed them before because they get in the way." · "this time with the new tree design it looked weird to go through them but gameplay wins and we can't put the bounding box there." · "when we look into this we need to think about how we can solve the graphic thing." (inbox #2979 in lilac-penguin). A street tree has none, as on main; how she passes a trunk in the picture is open: the entry gray-finch.
- 2026-09-12: "and we should place trees in the streets more sparingly as per my earlier comment. trees read like obstacles (they add noise) so it makes detecting actual obstacles harder." · "trees make it harder to spot events like yeller, dog walker, etc. so we need to be careful about how many we are placing" (PLAYTEST-58). Met on main; as many as today, and a larger crown hides more.
- 2026-09-12: "events can only be placed where no trees are" (PLAYTEST-58). Met on main, and stays.
- 2026-09-12: "the bed of the tree should be a tile not an object. it currently draws on top of the stroller" (PLAYTEST-64), then "Sorts right" (PLAYTEST-68). Met on main; the model's bed lies flat.
- 2026-12-19: "in park things I like the top left tree the most" · "instead of making only oak the main tree, let's fix the other trees to make them look like trees. then we can decide" (inbox #2444 in plush-yak). Met in the models; which kind stands where is the entry freckled-magpie's, open.
- 2026-12-19: "the trees look mostly good now but for example rotate the birch 180 so it doesn't look like branches were cut on the side the player sees. up there the trunk should mostly be covered by leafs. also the big versions of the trees generally look better than the small versions." (inbox #2451 in bouncy-finch). Met in the models, open on the streets.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](../2026-12-23-curly-walrus/README.md): every model.
