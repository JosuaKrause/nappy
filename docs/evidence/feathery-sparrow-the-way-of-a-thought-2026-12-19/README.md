# The wrong-way cloud while she follows its arrow back onto the route

**The claim.** Under the wrong-way cloud (the park tree and the blue U-turn arrow, "This doesn't look right. I'll
try a different way."), a player who follows the arrow back onto the route keeps the arrow and her words until the
cloud's time is out. On main the arrow came off and her words became "I should find a park." the moment she stood
on the route again, though the watcher's own `is_over()` said she had followed it and **cues** says an arrow she is
following stays to the end. Nothing else about any cloud changes.

**The pictures.** `wrong-way-cloud-before.png` (main) and `wrong-way-cloud-after.png` (this branch): the same
walk, two moments each. Left, she has stepped one tile off the route and the cloud has gone up; right, she has
stepped back onto the route. Each cloud is the real `ThoughtBubble` over the real `HintWatch` and
`BackToRouteWatcher`, composed at the camera's play zoom (2), her words from `HintWords` over what the bus
reports. Before: the right cloud has no arrow and says "I should find a park." After: the right cloud is the left
one.

**Limits.** One generated day 1 (seed 1), one tile off the route, headless: the pictures are composed on the CPU from
the bubble's recorded draw calls and the baked pages, not captured from a window. They show what the cloud holds,
not how it looks over the street.

**How.** `tools/test.sh probes/wrong_way_cloud_followed.gd` with `OUT=<an existing folder>` (and `SEED=<n>`), run
once on the base commit (it fails there, on its check that the cloud keeps its arrow back on the route) and once on
the source commit below.

- **Source commit** (the pictures "after", and the probe): 527922b2b8deb2cc3011d4c419311aa00ead6980
- **Base commit** (the pictures "before"; the probe copied in, uncommitted): 03a99bcf5be5d49051a1a698aa59f75fcd37010e

**Kept.** The two pictures. Nothing else of the runs: the sheet of every cloud (`tests/probes/olive_yak_thought_sheet.gd`)
and the thought walk of seeds 1 to 30, both days, three walks each (`tests/probes/walk_thoughts_by_seed.gd` with
`WALK_MODES=LINE,CROSSING,HIS`) were run on both commits and are equal (the sheet byte for byte; the walks' `SHOWS`,
`PICTURES`, `SAID`, `TEXT`, `NOTTHATWAY`, `BLOCKED`, `DOGSENT`, `REACH`, `RIM`, `HELD`, `WHOLEPEAK` and `FIRSTASK` lines
equal but for each thing's instance id), and are left in scratch space.

Footprint: 3 files.
