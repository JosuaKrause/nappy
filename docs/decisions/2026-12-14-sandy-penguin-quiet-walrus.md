# sandy-penguin — The ground is drawn from the models · 2026-12-22

What was left of M2 for the streets, squares and parks, and step O, of the plan for the city at people's scale (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5), on the player's words that the planned graphics go into the game now, since the city is hard to judge otherwise (inbox #2451 in bouncy-finch, inbox #2611 in quiet-quail). They found the first pictures of it good (inbox #2613 in merry-alpaca, read as covering the ground); the three flaws named beside those pictures, the alley, the trees in a path and the sand over the round place, are mended.

**Built.** Sidewalks, curbs, roads with their lines and crossings, alleys, the squares, the courtyard, the precinct, her steps and a park's paths are the family `art/illustrated/ground/`, cut from the renders of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`. 134 old tiles are gone.

- `GroundKit` is the ground's table: names, sizes, the part of a curb that takes the yellow of her route. It is a table of its own beside the fronts' `CityKit`, since a ground picture has neither foot nor shadow.
- `GroundPaving` works out what lies on the floors from the px of a street's section, once per junction, street, alley and park. A tile lays the part of each thing that is over it, so a region of the ground needs nothing of its neighbor, and any width `CitySizes` allows is laid by the same rules.
- `ParkTrees` holds where a park's trees stand, moved out of the city unchanged, because the paths have to go round them.
- `ParkPaths` finds a park's paths, once a day when the ground is painted: a round place near the lawn's middle, ways from it to the sides it can reach and to the playground's sand, and a short way from the sand to a side it does not reach. A way is straight where it can be and swings aside in long curves where something is in its way (three widths, `CURVES`), three times at the most. Of the places tried, in three sizes, the one is taken that joins the most sides, those it reaches itself counting twice. The paths and the round places are rendered with the model's gravel (`make_paths.py` in the evidence folder).
- A bench keeps off the paths on day 1 as well, in the park of the opening shot, where the people are placed anew round the squirrels (`City.people_the_parks()`). Only people in that park on that day move.
- Which tile is what, which one cracks and where a thing may stand do not change (`GroundTiles`).

**The alley was rendered twice.** In the game the first stones were still too near the road's gray, in the shade most of all, which is what the player had found of the old alley (inbox #2451 in bouncy-finch). The distance to the road (CIE Lab) went from 13.0 to 24.1 in the open and from 10.6 to 19.6 in the shade. The resistance's chalk mark loses a little against the lighter stones and still reads at a glance, in the shade too (`what-has-to-read.webp`).

**Found on the way.**

- **A park's paths took four attempts.** The first ran through trees and sand. The second looked for four straight paths clear of both, which a park with ten trees to a block and sand in it nearly never has: the review found the round place in none of 140 parks and no paths in 64 of them. The third turned round them in quarter circles, two or four to a path, with the model's rim of bricks, and read as pipes (`parks-first-bends-and-now-2.webp`). The fourth asks for a straight way first, goes round what is left in long curves none tighter than about 36 px at its middle, and has a worn edge in the place of the rim. Eight more pictures than the third, 121 in the family.
- **What the parks have**, by `tests/probes/park_paths_measured.gd` over seeds 100 to 139: 137 of 140 have paths on the game's blocks and 140 of 140 on blocks of 10 by 12, all the larger parks among them. The round place reaches one side in 18 and 3 of these, two in 90 and 83, three in 26 and 51, all four in 3 and 3. It has a way to the sand in 52 and 26. In 55 and 75 there are only short pieces between the sand and the sidewalk beside it, which touch nothing else. A larger round place would have found room somewhere in 41 and 51; the search tries six places of a size and takes the one that joins the most sides, so the size comes second. Over seeds 1 to 99, 10 of 342 parks are plain, all of one block: no room for the smallest round place, 92 by 64 px (about 3 by 2 tiles) with some grass round it, and two ways out of it. Of 452 ways on the game's blocks 401 are straight.
- **The round place's opening covered the row of dark stones at the sand** in most of the parks where the place leads there, since an opening reaches 12 px past the rim and the sand may be 8 px from it. The stones are laid last, and `test_ground_paving` asks for them with each size of round place.
- **On day 1 a bench stood on a path in about one start of seven**, in the park of the opening shot: the people there are placed again round the squirrels, and that placing did not know the paths.
- **A tree whose foot stood just below a path had its trunk drawn over the gravel**, which reads as a tree in the path. The whole trunk that shows is kept off, and the bench's picture with it: none in the parks counted. A crown may hang over a path.
- The second search ran in play, when a park's first region was prepared, and took 8 to 16 ms there. It is done at dawn now, and a region only reads the answer.
- On streets of another size a road's yellow line ended in a dash cut short at the crossing, and the bar where a car waits had a gap. The line is whole dashes on the middle of its block, and the bar's pictures lie over each other's ends.
- The engine keeps a padded copy of the sheet for every source of a tile set, as big as the rest of the sheet. With a source per picture that was 96 MB of textures in all, against 67 before this work. Only a `TileMapLayer` draws from the copies and the ground has none, so they are switched off (56.5 MB then; both are from before pictures were cut to their outline on their pages).

**Measured** against main at 30afb539f, both sides alternating, at commit dc27f9903 (`docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/`, "What it costs"): draw calls are the same and fewer objects are drawn; the frames of the two overlap from run to run; preparing a region of the ground for the first time takes 1.4 ms in the middle and 2.0 ms at the slowest of a city's 575, where main takes 0.9 and 1.1, against the 2 ms a frame gives to preparing; working out the ground's plan with the paths of a city's parks takes 26 ms at the start of each day; composing the sheet at the start of a day takes 62 ms where it takes 19; textures take 45.2 MB where they take 53.6.

**Not seen in a capture**: day 12's officers standing round the park. Three runs stood her at the swing, where the cordon does not start before the day's chalk mark is read. The review walked it and saw two officers and their poles at a path's mouth, with nothing hard to read, and it saw the courtyard, the quiet square and chalk in the blackout.

**Choices of the builder, open to overturn.** The player's words name none of these; the notes above and the plan's section 3 were read for them.

- The alley's colors.
- Where a park's paths meet and how they curve, their worn edge, the short ways to the sand, and the two smaller round places, which the player's first picture did not have. People stand on a path here and there.
- One asphalt for the main road and the side streets.
- The curb at a block's corner never takes the yellow of her route.
- The curb's own tile never cracks, though the models would allow it.
- On sidewalks wider than the corner's picture, plain curb goes on to the houses.
- Her steps lie on the sidewalk's slabs.

**Left**: the sand, the forest, the grass, the spoiled calm places and the land round the city, which have no model yet (the plan's rows M2 and O). The landing, the side walls and the front gardens of her home come with the new fronts (row N).
