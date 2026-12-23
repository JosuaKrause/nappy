# A bench faces the path beside it

**What the player gets:** benches along the paths that run up and down the screen, and along the others, each facing its path, some with somebody on them.

**It covers:** the rule that picks the view by the way the path runs, and drawing the bench and who sits there from `ParkKit` (`src/city/park_kit.gd`), whose pictures are in the game's art and which nothing draws from yet. The 30 px bench seen from the front goes with it. What a bench blocks is its footprint in that view (the entry velvet-magpie, what a thing blocks is taken from its model); the ground each view covers is in `art/illustrated/park-benches/places.json`.

**Constraints.** A bench never narrows a path below what she needs, and a park's people keep the rules they have (clear of what stands there, never on her route's ground).

**What is judged:** by the player, on sight: that a bench beside a north-south path reads as a bench facing it.
