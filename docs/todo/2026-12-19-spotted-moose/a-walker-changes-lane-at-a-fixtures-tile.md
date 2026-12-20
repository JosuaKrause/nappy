# A walker changes lane at a fixture's tile

**Step 8 of the plan** (section 3.2). **She sees:** the crowd's walkers of the curb lane step to the lane along the houses at a body, and back after it.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak); the run behind the choice is in the plan's "What is measured" (13 to 16 contacts on her careless line for a bend inside the lane against 3 for a change of lane).

**What it is:** the map's blocked record gets a layer of its own (`Mover.FIXTURES`, laid once by the map as the posts are), holding every curb tile a body's foot touches by 4 px or more along the side. Only the crowd's walkers name it; they then do what they do at a café's tables, and `LaneMover._keep_out_of_a_body()` keeps one who steps aside for her out of the tile. Nothing else reads the record, so no figure of an event, no chase and no route is cut.

**Files:** `mover.gd`, `blocked_layer.gd`, `city_map.gd`, `walker_strategy.gd`, `clear_ground.gd`, `crowd.gd`. **Waits for:** step 5, and goes in **before** the steps W2 and C of the entry curly-marmot, which write `walker_strategy.gd`. **crowd-traffic**, **city** and **godot** govern the files.

**Checks:** a suite with tiles laid by hand: a walker steps over and back, none ends a tick in the tile, a walker pushed by her is not pushed into it, a side whose other lane is shut too turns its walkers round, a walker rounding the corner toward a body in the third tile turns in.
