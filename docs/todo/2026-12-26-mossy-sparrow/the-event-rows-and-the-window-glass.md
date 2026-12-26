# The event rows and the window glass

**What there is,** in the crate `rows`:
- Two sweeps of the fairness tests ask for less than the old suite did: the old one wants more than 20 rows with a warning of their own where the new one wants more than none, and 25 different pictures where the new one asks no number (`tests/test_events_catalogue.gd` beside `game/crates/rows/src/event_catalogue/tests.rs`).
- Where the glass lies on a window, the corner `room_moves::glass_of()` gives, is held by the recording alone.

`glass_of()` also makes its piece anew at each ask, as the old game does, where `piece_at()` beside it lends one. If that gets in the way of whoever builds the part that moves the rooms, which takes either, the glass is made once and lent too.

**Built when:** each of the two fails a test of its own with the recordings taken away.
