priority: later

# dappled-badger — A uniform walker's lane draws no corridor weight it throws away · filed 2026-12-13

**Where this comes from.** A reviewer of the pull request that made the crowd's corridor share a
measurement (the record gentle-otter-calm-yak, PR #2166) found it while reading
`WalkerStrategy.choose_lane()`. It is filed by the orchestrator with no inbox note.

*Not asked for:* the item is a defect found in review, not the player's request. The band `later`
is the filer's proposal, open to the player's correction; nothing the player sees changes except
which walkers a recipe's seeded crowd places and recycles, a re-roll of the same kind of crowd.

**What is there.** In `src/crowd/walker_strategy.gd`, `WalkerStrategy.choose_lane(roll)` (the walker's
pick of an axis, a corridor, a lane, a direction and a speed, called for a placement and for every
recycle at the edge of the field, `LaneMover._choose_lane()`) always begins by calling
`CrowdLanes.pick_corridor_in_range()`, which draws one `randf()` from the walker's generator and
returns the corridor chosen in proportion to its busyness. Then, when the field
`weighs_walkers_uniformly()` (a scene recipe's `background.uniform_walkers: true`, which gives every
pedestrian corridor equal weight on recycle), it overwrites that corridor with
`_rng.randi_range(corridors.x, corridors.y)`. The weighted draw is spent and its result discarded, on
a uniform field every time, recycled walkers included. A window with no weight in it returns early
without a draw, so the waste is on every uniform call whose window has any busyness.

**Items.** [uniform-lane-draw](uniform-lane-draw.md).
