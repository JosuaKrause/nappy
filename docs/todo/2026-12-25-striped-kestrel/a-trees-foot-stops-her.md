# A tree's foot stops her

**What the player gets:** she cannot walk through a tree's trunk. She walks round it and still passes under its crown.

**What it is:** a body at the foot of each tree, about the trunk and no more. The parks' trees first: they are the new trees in the game (`ParkFurniture`, which stands them and has no body for them).

**Then the trees on the sidewalks, a question this item answers by measuring.** A street tree stands in a pit and takes room from a sidewalk that is narrow for the stroller: at least her 28 px have to stay free past the trunk. Measured over generated cities, with the trunk of each street tree's model where it stands on both kinds of street. Where they stay free, the street trees get the body too, so that both kinds are treated alike (PLAYTEST-58); where they do not, that difference is put to the player, who has objected to one before. The models of the street trees come with their step (the entry spotted-moose, `street-trees-of-three-kinds-at-real-size.md`).

**What else has to be found out before it is built.**

- **Who else goes round them.** The crowd's walkers, the dogs and whoever chases her. A chaser runs straight over a bench today, since the map's record of solid ground holds whole tiles (`WorldMap.obstruct_body()`), and a trunk is smaller than a bench.
- **Every way stays free.** From every way into a park she reaches the calm ground and the swing with her way (`ParkLayout.HER_WAY`, 32 px) past every body, and past a street tree at least her 28 px. A place is checked before it is accepted: a tree whose foot would close a way is not planted there, and none is thinned out afterwards.
- **The trees of squares, courtyards and woods** are still today's pictures; they get the body with their models.
- **What it costs a frame**, since the phone lags already: measured in the largest park and along a street with trees, on the player's report of the lag (inbox #2808 in grassy-pelican).

**Checks:** over generated cities, the ways through every park from every way in and past every street tree that has a body; what every mover does at a trunk. **Shown:** her walking round a trunk and under a crown, as a clip. **city**, **events**, **crowd-traffic** and **godot** govern the files; **balance** where a count of what stands moves.

## What the player said of it

- 2026-12-25: "also the new trees maybe we should add a small collision" · "at the base" (inbox #2846 in gentle-sparrow). Open: this item.
- 2026-09-12: "trees shouldn't have a hitbox at all. trees in parks don't why should the ones in the street be treated differently?" (PLAYTEST-58). Replaced for the parks' new trees by the words above; for the street trees, open in this item, with the two kinds treated alike still asked for.
- 2026-12-19: "in park things I like the top left tree the most" · "instead of making only oak the main tree, let's fix the other trees to make them look like trees. then we can decide" (inbox #2444 in plush-yak). Met in the models; which kind stands where is the entry freckled-magpie's.
- 2026-12-19: "the trees look mostly good now but for example rotate the birch 180 so it doesn't look like branches were cut on the side the player sees. up there the trunk should mostly be covered by leafs. also the big versions of the trees generally look better than the small versions." (inbox #2451 in bouncy-finch). Met in the parks' models; open on the streets.
- 2026-12-24: "this looks like an early draft of the picture I just approved? those look a lot simpler" (inbox #2788 in olive-lemur), said of the parks with the new benches and trees. Open in the entry minty-ibis.
