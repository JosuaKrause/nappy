# Everybody drawn has a body

**What it is:** a body for each of these, who are walked through:
- **The parks' people, their children and the benches**: one who stands or sits and a bench as solid ground, one who walks as the crowd's walkers.
- **Day 12's officers and those they lead out of the park** (`src/resistance/park_cordon.gd`): they walk, so they are bumped into. Their walks are timed against the park's closing, so a step aside may not make one late, and nobody may be left without a way past them.
- **The two onlookers of the crash** (`car_accident`), one on each sidewalk: they stand, so they are solid, as two more of the row's pieces. A body there must leave her a lane, since the crash is squeezed past on day 2. The open pull request #2342 draws that crash with people round it; whichever comes second takes the other's places.

Everybody else outside the parks has one: whoever walks in the events is bumped into through `Bump` and `EventBump`, and whoever stands is solid with its row (the record plush-badger has the list).

**What may not change:**
- A park stays easy to walk and to settle in: from every way in she reaches the calm ground, and no person and bench together, nor with the park's other things that have a body, shut a way or hold her in a corner. Trees have none and get none (`docs/CITY.md`; the record spotted-moose). A place is checked before it is accepted, never thinned out afterwards.
- Day 12's people who are walked out of the swing's park, and the swing itself, can be passed and reached.
- Nobody is stood on top of her when a day begins.

**Goes with:** minty-ibis (a park is laid out, not strewn), whose bodies item is this entry's parks' half:
whichever is built second takes over the first one's bodies and makes no second ones; spotted-moose's step 19c (benches, and the park's people on them; both touch `park_people.gd`): whichever comes second takes over the first one's body for a sitter and a bench and makes no second one; velvet-magpie (what a thing blocks is taken from its model), minty-ibis (the benches seen from the side are set beside the paths) and tiny-finch (the larger parks): the size of a body is asked of the picture then in the game.

**The check:** on a drawn park, she is stopped by one who stands, one who sits, a child and an empty bench, and walks round each; over generated cities the ways through every park stay open.
