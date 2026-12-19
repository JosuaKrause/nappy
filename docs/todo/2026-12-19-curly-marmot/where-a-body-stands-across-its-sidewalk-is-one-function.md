# Where a body stands across its sidewalk is one function

**Step S of the plan.** Section 5 of the plan: `BodyStance` says where a body stands across its sidewalk and what it leaves, from the row, the section and what the body stands on, and the role and `EventDef.validate()` call it. With today's bodies: the stance, the role by direction, the pin to the curb taken off the four vehicle rows and the skip, the junction corner's formula, the lane's line for a body on the road, and the suite. A hard seal is measured by all its bodies together.

**Files:** `src/events/model/body_stance.gd`, `event_scheduler.gd`, `src/events/data/event_def.gd`, `event_catalogue.gd`, `src/routes/seal_planner.gd`; new `tests/test_sidewalk_is_shut.gd`; `docs/EVENTS.md`. **Waits for:** W3, E2 and #2416 (E2 and S share `seal_planner.gd` and `event_catalogue.gd`). **She sees:** parked vans and skips in the middle of a sidewalk on a street running up, and inside the curb's line on a street running across, before the streets change.

**Check:** `tests/test_sidewalk_is_shut.gd` on today's lattice and on the fixture, every seal by all its bodies together; stills of a van on each kind of street; what a day places beside main's (`tests/probes/placement_rows.gd`). The builder runs the save's and the recipes' suites and redrafts a recipe whose drafted field moved. **events** governs the files.
