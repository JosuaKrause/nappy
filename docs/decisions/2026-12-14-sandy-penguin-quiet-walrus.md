# sandy-penguin — The ground is drawn from the models · 2026-12-22

What was left of M2 for the streets, squares and parks, and step O, of the plan for the city at people's scale (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5), on the player's words that the planned graphics go into the game now, since the city is hard to judge otherwise (inbox #2451 in bouncy-finch, inbox #2611 in quiet-quail). They found the first pictures of it good (inbox #2613 in merry-alpaca, read as covering the ground); the three flaws named beside those pictures, the alley, the trees in a path and the sand over the round place, are mended.

**Built.** Sidewalks, curbs, roads with their lines and crossings, alleys, the squares, the courtyard, the precinct, her steps and a park's paths are the family `art/illustrated/ground/`, cut from the renders of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`. 134 old tiles are gone.

- `GroundKit` is the ground's table: names, sizes, the part of a curb that takes the yellow of her route. It is a table of its own beside the fronts' `CityKit`, since a ground picture has neither foot nor shadow.
- `GroundPaving` works out what lies on the floors from the px of a street's section, once per junction, street, alley and park. A tile lays the part of each thing that is over it, so a region of the ground needs nothing of its neighbor, and any width `CitySizes` allows is laid by the same rules.
- `ParkTrees` holds where a park's trees stand, moved out of the city unchanged, because the paths have to go round them.
- `ParkPaths` finds a park's paths, once a day when the ground is painted: in from the sides of the lawn to a round place near its middle, the largest of three sizes that fits, with one way to the playground's sand where one is clear. A path bends round what stands in its way, twice or four times at the most, and a side the round place does not reach may be joined to the sand. The round places and the bends are rendered from the model's gravel (`make_paths.py` in the evidence folder).
- Which tile is what, which one cracks and where a thing may stand do not change (`GroundTiles`).

**The alley was rendered twice.** In the game the first stones were still too near the road's gray, in the shade most of all, which is what the player had found of the old alley (inbox #2451 in bouncy-finch). The distance to the road (CIE Lab) went from 13.0 to 24.1 in the open and from 10.6 to 19.6 in the shade. The resistance's chalk mark loses a little against the lighter stones and still reads at a glance, in the shade too (`what-has-to-read.webp`).

**Found on the way.**

- **A park's paths took three attempts.** The first ran through trees and sand. The second looked for four straight paths clear of both, which a park with ten trees to a block and sand in it nearly never has: the review found the round place in none of 140 parks and no paths in 64 of them. The third bends. Measured over 40 cities (`tests/probes/park_paths_measured.gd`), 138 of 140 parks have paths and a round place on the game's blocks and 140 of 140 on blocks of 10 by 12, all the larger parks among them. The two without have no room for the smallest round place, 92 by 64 px (about 3 by 2 tiles) with some grass round it, and two ways out of it; they are plain grass.
- **A tree whose foot stood just below a path had its trunk drawn over the gravel**, which reads as a tree in the path. The whole trunk that shows is kept off, and the bench's picture with it: none in the 280 parks. A crown may hang over a path.
- The second search ran in play, when a park's first region was prepared, and took 8 to 16 ms there. It is done at dawn now, and a region only reads the answer.
- On streets of another size a road's yellow line ended in a dash cut short at the crossing, and the bar where a car waits had a gap. The line is whole dashes on the middle of its block, and the bar's pictures lie over each other's ends.
- The engine keeps a padded copy of the sheet for every source of a tile set, as big as the rest of the sheet. With a source per picture that was 96 MB of textures in all, against 67 before this work. Only a `TileMapLayer` draws from the copies and the ground has none, so they are switched off (56.5 MB).

**Measured** against main at 363acaf8e, both sides alternating on a loaded machine (`docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/`, "What it costs"): draw calls are the same and fewer objects are drawn; a frame takes no longer than before within the noise; preparing a region of the ground for the first time takes 1.6 ms in the middle and 3.3 ms at the slowest of a city's 575, where main took 1.2 and 2.1 (at ec1d5041f, the better of two runs a side), and about one region in twenty is over the 2 ms a frame gives to preparing; finding the paths of a city's parks takes 25 ms at the start of each day; composing the sheet at the start of a day takes 43 ms where it took 18; textures take 56.5 MB where they took 66.9.

**Not seen in a capture**: day 12's officers standing round the park. Three runs stood her at the swing and the cordon did not start. The review saw the courtyard, the quiet square and chalk in the blackout.

**Choices of the builder, open to overturn.** The player's words name none of these; the notes above and the plan's section 3 were read for them.

- The alley's colors.
- Where a park's paths meet and how they bend, that one leads to the sand, and the two smaller round places, which the player's first picture did not have. People stand on a path here and there, and on a day that keeps some of a park's ground for something else a bench may be placed elsewhere, on a path too.
- One asphalt for the main road and the side streets.
- The curb at a block's corner never takes the yellow of her route.
- The curb's own tile never cracks, though the models would allow it.
- On sidewalks wider than the corner's picture, plain curb goes on to the houses.
- Her steps lie on the sidewalk's slabs.

**Left**: the sand, the forest, the grass, the spoiled calm places and the land round the city, which have no model yet (the plan's rows M2 and O). The landing, the side walls and the front gardens of her home come with the new fronts (row N).
