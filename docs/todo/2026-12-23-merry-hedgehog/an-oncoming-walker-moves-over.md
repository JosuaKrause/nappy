# An oncoming walker moves over

**What the player gets:** somebody coming toward her on her own line steps to a side before they meet, and she passes them.

**Why it happens:** `WalkerStrategy.make_way_for()` (`src/crowd/walker_strategy.gd`) points whoever is nearer her line than `Tuning.BUMP_CLEAR_RADIUS` along their own way of travel, and `step_aside()` reads that as hurrying on, at `YIELD_HURRY` times their pace. That clears her for somebody crossing her path, which is what the rule was written for. For somebody coming the other way it brings them to her sooner.

**What it also reaches:** the crowd's walkers give way to the figures of events through the same call (`give_way_on_the_step()`), so an oncoming figure on a walker's line does the same to them.

**What holds as it is:** somebody crossing her path still hurries over or waits, nobody steps into the road, and running still hits people.

**Built when:** a case on a drawn sidewalk has an oncoming walker on her line move aside in time, and the walk that counts who she walks into with her held on her line (`tests/probes/mossy_goose_at_the_light.gd`) meets fewer by the curb and by the wall.
