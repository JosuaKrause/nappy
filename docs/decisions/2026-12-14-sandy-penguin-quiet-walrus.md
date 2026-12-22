# sandy-penguin — The ground is drawn from the models · 2026-12-22

What was left of M2 for the streets, squares and parks, and step O, of the plan for the city at people's scale (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5), on the player's words that the planned graphics go into the game now, since the city is hard to judge otherwise (inbox #2451 in bouncy-finch, inbox #2611 in quiet-quail). They found the first pictures of it good (inbox #2613 in merry-alpaca, read as covering the ground); the three flaws named beside those pictures, the alley, the trees in a path and the sand over the round place, are mended.

**Built.** Sidewalks, curbs, roads with their lines and crossings, alleys, the squares, the courtyard, the precinct, her steps and a park's paths are the family `art/illustrated/ground/`, cut from the renders of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`. 134 old tiles are gone.

- `GroundKit` is the ground's table: names, sizes, the part of a curb that takes the yellow of her route. It is a table of its own beside the fronts' `CityKit`, since a ground picture has neither foot nor shadow.
- `GroundPaving` works out what lies on the floors from the px of a street's section, once per junction, street, alley and park. A tile lays the part of each thing that is over it, so a region of the ground needs nothing of its neighbor, and any width `CitySizes` allows is laid by the same rules.
- `ParkTrees` holds where a park's trees stand, moved out of the city unchanged, because the paths have to go round them.
- Which tile is what, which one cracks and where a thing may stand do not change (`GroundTiles`).

**The alley was rendered twice.** In the game the first stones were still too near the road's gray, in the shade most of all, which is what the player had found of the old alley (inbox #2451 in bouncy-finch). The distance to the road (CIE Lab) went from 13.0 to 24.1 in the open and from 10.6 to 19.6 in the shade. The resistance's chalk mark loses a little against the lighter stones and still reads at a glance, in the shade too (`what-has-to-read.webp`).

**Found on the way.**

- A first set of paths ran through trees and sand; they now meet where neither stands, in a round place or a plain crossing, and a park with room for neither has none.
- On streets of another size a road's yellow line ended in a dash cut short at the crossing, and the bar where a car waits had a gap. The line is whole dashes on the middle of its block, and the bar's pictures lie over each other's ends.
- The engine keeps a padded copy of the sheet for every source of a tile set, as big as the rest of the sheet. With a source per picture that was 96 MB of textures in all, against 67 before this work. Only a `TileMapLayer` draws from the copies and the ground has none, so they are switched off (56.5 MB).

**Measured** against main at 363acaf8e, both sides alternating on a loaded machine (`docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/`, "What it costs"): draw calls are the same and fewer objects are drawn; a frame takes no longer than before within the noise; preparing one region of the ground takes 1.6 ms where it took 0.9; composing the sheet at the start of a day takes 43 ms where it took 18; textures take 56.5 MB where they took 66.9.

**Not seen in a capture**: day 12's cordon round a park, a courtyard, a quiet square, chalk in the blackout.

**Choices of the builder, open to overturn.** The player's words name none of these; the notes above and the plan's section 3 were read for them.

- The alley's colors.
- Where a park's paths meet, and that they run into the sand and on behind it. A park's people and benches are placed by the day and can stand on a path.
- One asphalt for the main road and the side streets.
- The curb at a block's corner never takes the yellow of her route.
- The curb's own tile never cracks, though the models would allow it.
- On sidewalks wider than the corner's picture, plain curb goes on to the houses.
- Her steps lie on the sidewalk's slabs.

**Left**: the sand, the forest, the grass, the spoiled calm places and the land round the city, which have no model yet (the plan's rows M2 and O). The landing, the side walls and the front gardens of her home come with the new fronts (row N).
