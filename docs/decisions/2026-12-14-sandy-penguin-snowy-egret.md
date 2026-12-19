# sandy-penguin — The generator cuts every lot for a floor and a roof · 2026-12-19

Pull request B2 of the plan for the city at people's scale (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5), on the player's rule that every building has at least one wall and one roof (inbox #1957 in minty-gecko). **No city changes**: the one number, `CityGenerator.MIN_BUILDING_ROWS`, stays 2, the game's blocks stay 8 tiles, and every seed's city is what it was. What it is for is the flip (G), which sets the number to 4 on blocks of 10 and finds a generator that already makes a whole city on them.

**Built.** The generator is handed the number (`CityGenerator.generate(seed, lattice, least_rows)`, the constant by default) and lays it on the map (`CityMap.least_building_rows()`); every cut asks it.

- **An alley across a block** is cut on a multiple of half the number, at least that many rows from the lot's north and south edges.
- **A court inside one block** keeps 4 by 4 and leaves the same rows of building north and south of it: `(rows - 4) / 2` and never more than the number. Two on blocks of 8, three on blocks of 10 at 4, where its cuts fall on the third and seventh rows, the only ones on an odd row. **The apartment complex's court** keeps the number itself north and south and lies on a multiple of half of it from the lot's north edge.
- **The least rows are the lot's own** (`CityGenerator._least_rows_in()`): the number, or in a lot of one block holding a court what the block leaves beside it. The cut, the join of shallow pieces (`_without_shallow_pieces()`, once `_without_one_row_pieces()`) and `validation_problems()` ask that one function.
- **The wall across a dead end** is as deep as the number on a street running up the screen, and stays two columns on a street running across.
- **The two pieces beside her doorstep** are a lot of their own kind where they cannot hold the number: a **front yard** (`CityMap.front_yard_lots()`), solid, in no building lot and kept out of the join. Where they can, as on today's lattice, they stay the buildings they are.
- **The apartment court** is a block's side and two tiles (10 today, 12 on blocks of 10), and **the least walk from her door to a park** is 30 tiles over a reference period of 14 taken over the lattice's mean period and rounded up (30 today, 36 on streets of 7 and 6 with blocks of 10): both asked of the lattice the generator is handed.

**What holds it.** The fingerprints of `tests/probes/no_one_tile_buildings.gd` over 300 seeds are identical on main and on the branch. `tests/test_generator.gd` runs its structural cases on a third configuration, blocks of 10 on streets of 7 and 6 with the number 4 handed in: 40 of 40 seeds make a city themselves, no lot is shallower than its own least, courts are there (67 in 35 of 40 cities of the plan's own seeds), the front yard is no building and every city has two, two calm areas are reached from her door. The sentences that stated today's shape are relations on all three lattices: the dead end's wall, the home's notch (buildings or front yards), the covering of every building tile, "no piece is shallower than its lot's least". A front yard that is walkable or built over is a validation problem.

**Choices of the builder, open to overturn.**

- A front yard is a list of rects of its own on the map, apart from `building_lots()`, so a reader that stands something over every solid tile asks both. `City` reads only `building_lots()`: until it draws the yard (a later step's), a yard is solid ground with nothing over it. None stands on today's lattice.
- The least walk to a park is scaled by the mean of the two periods, rounded up, with 30 and 14 kept as the numbers it is set on; on the fixture it is 36 as the plan has it.
- The apartment court is `block + 2` tiles; the plan names 10 and 12 and "to the mass", and this reads both.
- The suite's third configuration runs every structural case but the calm zone's relation to the sleep meter, whose rate is set for the game's blocks, and checks 40 seeds where the other two check 200.
- The generator is handed the number as an argument with the constant as its default, so a test hands it 4 and nothing changes the constant at run time.

**Not done here.** `City` stands a building on each `building_lots()` entry only; the crane (`RoadClosure`) and the posters ask a tile's lot or its `BUILDING` type, and meet a yard as solid ground. A recipe file's context (`RecipeCityContext`) names no front yards and no number, so a recipe saved after the flip loses both until the recipes are written again by the flip's script.
