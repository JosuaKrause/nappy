priority: next
after: 2026-12-29-leafy-quail

# woolly-ibis — The route rig walks in a loop at a checkpoint's hut, and a probe calls open streets shut · filed 2026-12-21

**It is about the old game** (a rig and a probe of the old game), which gets no more work: it closes when that code goes (leafy-quail), unless the game in Rust has the same.

**Found by the assistant, not asked for by the player**, while the game was measured on the new streets (golden-pelican's step G, pull request #2511). Both are faults of the project's own measuring tools. Neither is made by the new streets; what they cost, as first seen, is a wrong number in a measurement, and a player is not held or shut out by either. Whether a player is held at the door of day 12 that the first item names too is not known.

- **The route rig** (`src/dev/route_rig.gd` and its planner `src/dev/route_rig_planner.gd`) is the walker that plays a day by itself to a calm area and home. At a checkpoint it can be taken in by a hut it meant to walk past, set down on the wrong side, and come back, over and over.
- **The probe** `tests/probes/curly_marmot_uneven_days.gd` asks, among other things, whether her body fits along every planned route. It counts 23 of 315 routes shut on the new streets, and all 23 are open.

**Items.**
1. [the-rig-does-not-loop-at-a-hut.md](the-rig-does-not-loop-at-a-hut.md)
2. [the-probe-lets-her-step-round-the-posts.md](the-probe-lets-her-step-round-the-posts.md)

**The band `next` is the assistant's proposal.**
