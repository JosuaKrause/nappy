# A scar far off the map in a save

**What there is:** a save keeps where the scars of earlier days lie (`_dawn_scars`). One with a place of 1e300 is taken for a run, the place becomes infinite in 32 bits, and a test build stops as she walks out
(`TileGrid::tile_at()` asserts that a place is finite). By reading, the published page has that check off and plays on. No game writes such a place, so only a save changed by hand has one.

**Proposed, not asked for** (the review's): a scar's place is asked whether it is finite where a run says whether its numbers are ones a game writes (`game/crates/facts/src/run/attempt.rs`).

**Done when** a save with such a place begins a new run, as one with another number no game writes does (the record downy-walrus), and a test holds it.
