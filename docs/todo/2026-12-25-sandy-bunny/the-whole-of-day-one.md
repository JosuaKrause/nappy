# The whole of day 1

**Step 3 of the plan** ([plan.md](plan.md), sections 4, 5, 8 and 9).

**What the player gets:** all of day 1: its events, the baby, the way home, the menus. They judge whether it feels like the game, and whether it is still smooth.

**What it is:** the day's plan and what is drawn at dawn, the live events and their looks, what is sent to her, the hints, the screens and the day's beginning and end.

**What of the pictures loaded on demand belongs here:** the start downloads no sheet that the first day cannot draw. **What may not happen:** a picture that pops in during play, or a day that starts before its pictures are there.

**Done when:**
- day 1 plays from any seed;
- its plan, its steps and its whole walk agree with the old game's recordings (section 8, rungs 3, 4 and 6 for these parts);
- the start is measured again with people and events in it, and the phone's speed again;
- the player has played it.

## Found by the builds and reviews

**Rules that are missing.** What is named is right today, and going wrong it would pass the checks that run. Each is done when a test without the old game's recordings fails on it.

- **The street's judge**, which says whether a place may hold an event (`game/crates/street-judge`, review of #2976). Write first: a question taken in steps (`go_on_with_room`) begun with one candidate and gone on with another has to begin anew, which `dawn-draws` relies on. Then `weights()` with the rim's and the gap's numbers swapped; and, smaller, both sides of a street given the same places when one side is asked for, the cost of walking through as one of the things that make a row a wall, and her start as an end of the escape's walk. A second judge that is not told the quiet ground, or a ground made too early, goes wrong without a word; done there is a head that cannot be called so.
- **The chasers** (`game/crates/an-event/src/that_chase/pursuit/tests.rs`, review of #2991): the half-speed case in `one_that_slides_along_a_wall_by_a_sliver_looks_for_a_way_round` cannot fail until its `-0.9` is `-0.5`, and nothing holds that he faces her for a moment when he lets go in the middle of his way round.
- **The dawn's phases** (`game/crates/dawn-phases`, review of #2986). Write first: nothing holds the marks `Standing::of` sets on the seals and on the wall's bodies, which two unmarked bodies would show. The two lists are of one type, so a caller can swap them without a word. Held by the recordings alone: a roadblock's cover asked without it standing, the ground read again after each roadblock, shut ground in a park, and day 2's pinch on the near sidewalk. Held by nothing: a silenced mast's own announcement of the curfew, a scar's exact place in its tile, and that the thing in sight of the way on may stand too far in.
- **The seals that shut a street** (`game/crates/seals`, review of #2981), held by the recordings alone. Most worth a rule first: a missing body in a row of burnt cars or of the last night's craters, through which she could walk. Then a street left open where every picture shuts a way in, the scaffold pair's other form (two skips on a street running up), and a seal moved off a door without the region's walls being asked. Held by nothing: yesterday's emptied tree pits staying empty on a day that fells no tree, and a chute in the far half of a first walk's side street.
- **The log's word for a torn poster's marble**, `pursuit` or `no-pursuit` (`game/crates/the-event-manager/src/manager/posters.rs`, review of #2993).
- **The badge at the screen's edge**, which shows what is coming: its dark disc lies under its picture and its distance over both, and a disc drawn over the picture passes every check (`game/crates/screens/src/badges/tests.rs`, review of #2989).
- **What a new day holds on to** (`game/crates/the-game`, review of #3010). A list of sheets cut down to what the day before did not name passes: assert after the change that every sheet a fresh day 12 page names is named. And nothing says that a row called in by another (`calls_in`, the fire engine) or sent by name brings nobody drawn from a model, which `who` in `comers.rs` does not ask about: an assert names the first that does.

**Faults and leftovers.**

- **Somebody leaving walks on where the old game ends him** (`be_over` in `game/crates/an-event/src/the_event/turn.rs`, review of #2990): one with no pace of his own, saved while he leaves by a way and sent again with no pace, since `be_over` asks `leaves_at()`. Nobody can meet it today. Done: he ends as in the old game.
- **A dawn begun anew midway says nothing** (`dawn_phases::Dawning`, review of #3014). Done: a line in the dawn's log, so that a caller who makes it happen shows; and the test comment at `ROADBLOCKS + 2` claims no more than the checked-in dawns do, which go on from no restart while roadblocks are under way.
- **A piece of the next day's dawn took up to 218 ms** on a loaded computer (review of #3004); the day's streets and the live events are one piece each. Done: the phone's saved figures (`a_piece_of_a_dawn_ms`) are read, and a piece that shows as a hang is cut.
- **The page's check is unsure on a busy computer** (`game/crates/shell/page/check.mjs`, review of #3018): `logged()` gives up after 5 s where `until` waits 40 s, and the finger's case waits a fixed 4.5 s. Done: both wait for what they look at.
- **Five rows of `game/suites.tsv` still owe cases to `an-event`'s module `that_drive_or_leave`, which is in** since #3005: `test_barrier_stays`, `test_event_grab`, `test_events_pursuit`, `test_events_scenery`, `test_pursuer_on_foot`. Done: its tests are checked against them and the rows set right.
- **The row of `test_invincible.gd`** says the debug header is both owed by `screens` and carried for it (review of #3012). Done: it says which.
- **`game/README.md` names the module `sent_to_her`**, what is sent to her while she walks, nowhere, though #2994 says it lists it. Done: the next pull request that touches the file adds it.
- **The pictures' names are made anew as texts for every picture** (`game/crates/rows`, all looks, #2996). A number or a borrowed name would save the work. It is measured first; it was small when last measured.
