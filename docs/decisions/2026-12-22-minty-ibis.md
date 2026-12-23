# minty-ibis — A park is laid out from its paths, the playground beside one · 2026-12-22

The paths' item of the entry minty-ibis: steps 1 to 4 of its rule. The benches, the trees and the people get their own places with the next items, and what a park is given (its kind, its middle, its corners, a larger sand, one owner of its things) is not built and stays an item of the entry.

**The player's words** (inbox #2672 in round-heron), direct quotes: "so a note on the parks. park benches and playgrounds should go next to paths..." and "right now everything is just randomly placed"; of the pictures of four laid-out parks and two long ones, "parks look good. long parks look good, too. ponds are fine, too"; and of the parks of this change, small and large, before and now, "parks look good." (inbox #2698). That is the look accepted, so nothing waits on the player's eye.

**Built.**
- **One object lays a park out once** (`ParkLayout`), from its ground, its ways in and the city's seed, and the map hands it around (`CityMap.park_layout()`). First the ways in, one on each side, where a park of one block leaves out its west or its east side; then the open place, near the middle and never at it; a path from each way in to it; and the playground just past the open place, its sand on the edge of a straight stretch of path along one whole side. No path ends in the sand, crosses it or runs under it.
- **It takes ways in handed to it** (the gaps of a hedge), paths that swing or paths that are straight, and a larger sand. The game hands it none of these yet: every park is open, swings, and has a playground of three tiles by three. The ways in of a hedged park are those `CalmEdge` (the object that says where a calm area can be entered) reads off the walkable ground: the layout is handed them and `CalmEdge` never asks the layout, so a hedge stands before a park's paths are laid.
- **The search for a way round what stands there is gone** (`ParkPaths`), since nothing stands there first; so are the short paths to the sand and the parks with no paths.
- **Trees and benches keep off paths and sand**, crowns included, and a tree keeps off the places a bench may have. **A bench stands beside a path already**: today's is drawn from one side, so it stands north of a path that runs across, of the open place or of the playground, and faces it. The first grown-up of a park sits, and a place is offered only where everything asked of a sitter holds, so that every park has its bench; who finds no place stands. Numbers are at most what they were.
- **The squirrels stand on grass off the paths** where the lawn has some.
- **On day 1 the squirrels leave a bench its place**: in the opening shot's park, whose people stand clear
  of the group, the group's tile is drawn from those that leave one, and from the whole lawn only where none does.
- The save's format is 6: every playground moved, so a seed makes another city, and a run in progress starts over. The blocks of 10 by 12 take 5 and go in first; a check that fails when two changes take one number is not asked for.

**Who asked where a park's things are, and asks the layout now:** the generator, which carves the sand; the ground's drawing; the trees; the people and their benches; the squirrels, the opening shot's among them. **Who needed no change:** day 12's swing, the playground's own row and the children, which read the sand off the block's carve; the dangers of a used park, which ask for open ground alone and may stand on a path or the sand as before; the police round the park on day 12 and the fence of a closed park, which ask for its edge; the tutorial's park, which is asked only to be of one block with a playground.

**An authored scene keeps its playground** where it lies, and a path is laid along it.

**Measured** (`tests/probes/park_paths_measured.gd`), the 342 parks of seeds 1 to 99, 296 of them of one block:

| | |
|---|---|
| parks with paths and the playground beside one | all |
| trees in a park of one block | 9.8 of the 10 it is owed at most |
| benches in a park of one block, and in a larger one | 1.5 and 6.8 |
| parks of one block with no bench | none |
| laying one park out, once when the city is made | 0.4 ms, 1.1 at the most |

At each dawn, over 20 cities of blocks of 10 by 10 on a machine with much other work on it (load about 21), one build after the other: the ground's plan 2 ms where it was 44, the trees and people 17 ms where they were 3, since each looks for ground clear of the paths; together 19 ms for 47.

**Tried and left.**
- Leaving the sand where it was rolled and leading a path to it keeps every run in progress, and was refused in the plan: in a large park the sand often lies far out in a corner.
- Benches placed after the trees with nothing kept free for them: two small parks in three had none.
- A place picked for a bench and then refused (it stuck 3 px out of the park, or lay within 4 px of the sand), and a tree's crown within the 4 px of room round the last place: a part of the small parks had no bench for it, 44 of 296 on blocks of 10 by 10, though each had room. All that is asked of a sitter is now asked before a place is picked, the trees keep off that room too, and a place exactly as far in as the edge's inset counts on the east and south sides as it does on the west and north (without which a park of one block of 8 by 8 can have no bench).
- A path that comes out exactly at the middle of a gap handed to it: the path beside the sand has its edge on a tile's line, and a gap of two tiles has its middle on one, so it may come out up to 12 px aside, inside the gap.

**The city's other rolls are unmoved**: the two numbers the sand's place took are still drawn, and over 25 seeds the ground but for the sand, the buildings and her home are the same as before.

**Proposed, not asked for:** which side a small park leaves out, how far from the middle the open place may lie, how often and how far a path swings, no crown over a path, that the first grown-up sits, 40 px between two benches.
