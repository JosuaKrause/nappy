# A park is laid out, not strewn: the plan

For inbox #2672 in round-heron ("park benches and playgrounds should go next to paths", "right now everything is just randomly placed") and the parks' half of inbox #2669 in fluffy-panda (people and benches stop her). Read on the branch of #2637 at 850d5eec5.

**Pictures**, on the branch of the page of pictures (#2231), each linked at the commit that holds it, put together by script from the game's own pictures, not captured from a run:

| Picture | Shows |
|---|---|
| [small-today-a-b.webp](https://github.com/JosuaKrause/nappy/raw/2749a1b84d639669fbf0b2caa8b1a3f128b91a56/docs/evidence/park-laid-out-a-or-b-2026-12-22/small-today-a-b.webp) | a park of one block: today, A, B |
| [large-today-a-b.webp](https://github.com/JosuaKrause/nappy/raw/2749a1b84d639669fbf0b2caa8b1a3f128b91a56/docs/evidence/park-laid-out-a-or-b-2026-12-22/large-today-a-b.webp) | a park of four blocks: today, A, B |
| [as-on-the-screen.webp](https://github.com/JosuaKrause/nappy/raw/2749a1b84d639669fbf0b2caa8b1a3f128b91a56/docs/evidence/park-laid-out-a-or-b-2026-12-22/as-on-the-screen.webp) | A and B at the size on the screen, with her |
| [more-of-a.webp](https://github.com/JosuaKrause/nappy/raw/2749a1b84d639669fbf0b2caa8b1a3f128b91a56/docs/evidence/park-laid-out-a-or-b-2026-12-22/more-of-a.webp) | six more parks by A, two of them two blocks long |

"Today" is cut from the evidence of #2637. The mock parks are other seeds, not the same park laid out again. The benches seen from the front, back and side are the models of dappled-gecko, which no park of the game draws yet; they are 48 px long where today's is 30. The scripts that made the pictures, the working sketch of the rule and the measurements are not in the repository.

## 1. The rule

The paths come first and cut the lawn into corners. Each corner gets a use: the playground, the open lawn, or trees. Everything else stands beside a path. Each step keeps off what the earlier ones laid; a place that breaks a rule is not taken, and nothing is moved or thinned afterwards.

1. **Ways in.** An open park has one on each side; a park of one block leaves out its west or east side, so one half stays whole. A hedged park has its gaps, handed in.
2. **The open place**, near the middle, never at it: half a tile to three tiles aside, by the seed. Large where the park is over 500 px both ways, otherwise small.
3. **The paths**, one from each way in to the open place, as #2637 draws them. With nothing in their way they swing only by choice (A) or never (B).
4. **The playground lies next to the path**, just past the open place. Its sand borders on the path's edge along one whole side. No path ends in it, crosses it or runs under it, and the path goes on past it. The stretch beside it is straight.
5. **The open lawn**: the largest round of grass. No tree, no bench. The squirrels stand here.
6. **Benches**, front to the path and on its edge, never on it. First one for the playground (at its far side facing the sand, or across the path from it), then beside the open place, then along the paths, 150 px apart in a large park and 90 in a small one. 40 px stay free between two benches, 28 to the park's edge. None covers the swing. 3 in a small park, 6 to 12 in one of four blocks; some stand empty.
7. **Trees**, today's number at most (10 for each block's worth of ground). No crown over a path, the sand, a bench or the open lawn. A: groups, the edges and corners first. B: rows beside the paths and along the edge.
8. **People.** Today's number at most, fewer where there is no reason to stand. About half sit. Who stands: one or two parents at the sand, pairs talking beside a path, at most two alone (at the open place, or looking over the lawn). The children play in the north half of the sand, so the swing is free from the path and from the south.

**A and B differ in steps 3 and 7 only**: one setting. A park of one block has room for no real curve, so there A and B differ by the trees and the size of the open place.

**Other calm places.** Woods: steps 5 and 7 (A) with their own number of trees, no paths. A quiet square: the monument is the open place, benches face it, trees stand in rows (B). Both are small and come last (P5). Courtyards stay.

## 2. What was measured

30 seeds a size, both ways; the ground she loses on the first 10 of them. Bodies as in section 3.

| Lawn | Benches | Under a body's foot | Where her middle cannot be |
|---|---|---|---|
| one block, 10 by 10 | 2 to 3 | 2.2% | 12% |
| one block, 10 by 12 | 3 | 1.9% | 11% |
| two blocks | 3 | 1.1% | 7% |
| four blocks | 6 to 12 | 0.8 to 0.9% | 4 to 5% |

- Every seed got a layout, the sand always bordered on a path, and no body stood on one.
- From the sidewalk she reaches all of the lawn, but for at most seven cells of 4 px between the children in some parks of one block. She cannot get into those, so nothing holds her there.
- The least gap between a bench and another body was 19 px, in parks of one block, at a child near a bench. She needs 28. The build refuses such a place or treats the two as one body; the sketch does not.
- No tile changes its kind of calm, so the baby settles everywhere she can stand.

**Not measured:** a chase through a park with benches, the dangers of a used park among them, the frame's time, a park with a hedge, the four-block park on the game's own tile lines (its middle strip has other tile sizes; the sketch used 32 px throughout).

## 3. Bodies

- **A bench** stops her with its foot as drawn: 48 by 12 px beside a path running across, 19 by 31 beside one running up. With somebody on it or not.
- **Who stands** stops her with the foot of a standing figure, a child with its own; two who talk are one body, since nobody fits between them.
- **The sand** has none, and the playground's pieces stop her (the record minty-ibis-pebbly-walrus).
- **A standing tree** has no body, and she passes under its crown (inbox #2979 in lilac-penguin; the parks' trees have one at the trunk until the entry gray-finch is built).
- They make no noise and are no part of the crowd.
- **28 px stay free** past every body, checked before it is placed; the sketch's flood over the lawn becomes a test over generated cities, from every way in, to the swing too.
- Day 12: who gets up and goes takes the body along; the bench keeps its own.

## 4. The code

**New: `ParkLayout`** (`src/city/park_layout.gd`, model, no node): handed a lawn with its tile lines, its ways in and a seed, it answers the paths, the sand, the open lawn, the benches, the trees and the places to stand. One stream for each kind, so a later change of the trees moves no bench. The generator asks it for the sand when it carves a park; the finished map holds one for each park and hands it out, and nobody works it out twice.

| Today | After |
|---|---|
| `ParkPaths` searches a way round trees and benches already strewn | keeps `Way`, the curves and the drawing's questions; the search goes, since nothing stands there first |
| `CityGenerator._build_block()` rolls the sand's place | takes it from the layout; the roll is still drawn, so nothing else of a city moves |
| `ParkTrees`, `ParkPeople` roll places | take them from the layout; who a person is, coats and motion stay as they are |
| `City.people_the_parks()` rolls a person again where squirrels stand | goes: the squirrels (`DawnAmbient`) stand on the open lawn |
| a bench exists only under a sitter and goes when the park is spoiled | a bench is a fixture, there all run |
| `DawnSpoilers` asks only for open tiles | also keeps off the benches' tiles |

**The seed and the save.** Every park of every city changes. The sand's tiles move, so a seed makes another city, and the save's format goes up by one (`GameSave.FORMAT_VERSION`): runs in progress are dropped once, with P2. Streets, houses, routes and which park is whose stay.
**The other way**, without dropping a run: leave the sand where it is rolled and lead a path along it. In a park of four blocks the sand often lies far out in a corner, so the path has to go there first; the parks look worse and the search stays. Not recommended.

## 5. The steps, and the other plans

| | Pull request | Waits for |
|---|---|---|
| P1 | **The bench from four sides, with who sits on it**, as pictures of the game, with their shadows. Nothing in play. Closes dappled-gecko's art | nothing |
| P2 | **Paths and playground**: `ParkLayout` steps 1 to 4, the sand beside a path in every park, trees and today's benches kept off both; the save's format | #2637 in main, the player's pick |
| P3 | **Benches, trees and people** where they belong: steps 5 to 8, the squirrels on the lawn, the dangers off the benches | P1, P2 |
| P4 | **Bodies** of the parks' people and benches, with the checks of section 3 and a chase probe | P3 |
| P5 | Woods and quiet squares | P3 |

P2 and P3 are best released together: between them a park is half laid out.

- **plush-badger** (everybody drawn has a body): P4 is its parks' half. If it is built first, P4 takes over its bodies and makes no second ones.
- **spotted-moose**: this puts forward 19a (one owner of a park's things), 19c (benches and who sits there) and from 19e where trees stand. For it stay: 19b, lamps, gateposts and bins (a bin at a bench's end, a lamp at a way in); 19d, beds and the playground's slide, seesaw and sandbox, which need a sand larger than 3 by 3 tiles; and 19e's new pictures of trees, whose larger crowns are the ones step 7 then keeps clear. Its limit of 1 to 3 benches a park becomes "3 in a small park, more in a large one".
- **19a waits for the hedges today**; it no longer has to. When feathery-hawk lays a hedge it hands its gaps in as the ways in and the ground inside it as the lawn.
- **tiny-finch**: the corners are where its "each corner with a reason" goes. A pond or a second lawn is one more use for a corner.

**Tests that change their subject:** `test_park_paths`, `test_park_people`, `test_ground_paving`, `test_generator`, `test_dawn_ambient`, `test_tutorial_park_squirrels`, `test_park_cordon`.

## 6. For the player

1. **A or B?** Pick: **A** for parks. It is closest to the soft paths they have seen, and the open lawn and the groups of trees make two parks tell apart. B is tidier and repeats itself; it fits the quiet squares.
2. **The runs in progress end once** when the playgrounds move (P2). Pick: yes, together with the next change that drops them anyway, if one is near.

Told, not asked: benches 48 px long, some empty; a park of one block has three ways in; fewer people alone on the grass.
