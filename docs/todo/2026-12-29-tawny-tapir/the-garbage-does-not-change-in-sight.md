# The garbage does not change in sight

**What a player sees:** a heap of garbage by a wall turns into a smaller one, or a sack lies 32 px further along from one moment to the next.

**Seen** in city 5, day 14, after 79.6 s at (3311, 4160), and in city 118, day 6, after 35.7 s. Three times in 50 cities, and all three are in the old game too.

**The cause:** whatever is put down after the dawn has the garbage on its ground make way (`make_way_for()`, `game/crates/city-dressing/src/sacks.rs`). Here it is a dog sent at her, put down just outside the picture; the heap beside it is up to 74 px long and reaches into the picture. The comment in the old game's code (`src/city/city.gd`) says that she sees neither go nor come, which holds for the dog and not for the heap.

**Smallest mend** (the assistant's proposal): what only runs through and never stands there asks no garbage to make way.

**Done when** no garbage changes in the picture.
