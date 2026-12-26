# A tree's foot stops her: the trees on the sidewalks

**What the player gets:** she cannot walk through a street tree's trunk either. She walks round it and still passes under its crown, as with the trees of the parks, which have their body (the record striped-kestrel).

**What it is:** a body at the foot of each street tree, the ground its model covers and no more. **It comes with the models of the street trees** (the entry spotted-moose, `street-trees-of-three-kinds-at-real-size.md`): the trees that stand there now are the old pictures, and the player's words are about the new ones.

**The room it leaves is measured, and it is enough everywhere.** The foot of each new model, with its iron guard or its stakes, where the street trees of twelve cities stand now (`tests/probes/striped_kestrel_street_trees.gd`), and what stays free of the sidewalk by the buildings. She needs 28 px.

| Tree | Its foot, across by up | A street running up, 133 trees | A street running across, 181 trees |
|---|---|---|---|
| Linden, acacia | 15 by 9 px | 52.5 px, at every tree | 49.5 px, at every tree |
| Birch | 19 by 6 px | 50.5 px, at every tree | 51 px, at every tree |

By the curb 10 to 15 px stay, which is no way for her. On seven days of four of the cities no trunk closes a way that a thing standing beside it leaves her. So no tree has to stay without a body, and both kinds of tree can be treated alike (PLAYTEST-58).

**What it still needs, which the measurement does not answer:**

- **The crowd goes round it.** The walkers' lane at the curb runs 8 px beside the trunk's middle, so they walk through it. A fixture with a body has the walkers leave its tile and keeps what a day stands off its part of the sidewalk (`CityFixtures.tiles_walked_round()`, `may_stand()`); a street tree is none yet (`FixtureKinds`). How many places of the day that takes is measured beside main, under **balance**.
- **Dogs and whoever chases her** run over a park's trunk as over a bench; on the street the same unless the walkers' rule says otherwise.
- **The trees of squares, courtyards and woods** are still old pictures too; they get the body with their models.
- **What it costs a frame** along a street with trees. In a park the trunks cost nothing that can be measured.

**Checks:** over generated cities, the way past every street tree; what every mover does at a trunk. **city**, **crowd-traffic**, **balance** and **godot** govern the files.

## What the player said of it

- 2026-12-25: "also the new trees maybe we should add a small collision" · "at the base" (inbox #2846 in gentle-sparrow). Met in the parks; open on the streets: this item.
- 2026-09-12: "trees shouldn't have a hitbox at all. trees in parks don't why should the ones in the street be treated differently?" (PLAYTEST-58). Replaced for the parks' new trees by the words above; that the two kinds are treated alike is still asked for, and is this item.
- 2026-12-19: "in park things I like the top left tree the most" · "instead of making only oak the main tree, let's fix the other trees to make them look like trees. then we can decide" (inbox #2444 in plush-yak). Met in the models; which kind stands where is the entry freckled-magpie's.
- 2026-12-19: "the trees look mostly good now but for example rotate the birch 180 so it doesn't look like branches were cut on the side the player sees. up there the trunk should mostly be covered by leafs. also the big versions of the trees generally look better than the small versions." (inbox #2451 in bouncy-finch). Met in the parks' models; open on the streets.
- 2026-12-24: "this looks like an early draft of the picture I just approved? those look a lot simpler" (inbox #2788 in olive-lemur), said of the parks with the new benches and trees. Open in the entry minty-ibis.
