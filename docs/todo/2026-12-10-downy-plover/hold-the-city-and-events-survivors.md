# Settle the city survivors the first pass left open

**Not asked; the filer's reading** (inbox #2103 in curly-dolphin). The record downy-plover-striped-rabbit held eleven of the fourteen city and events survivors with a test each and argues one dead; it names the two left:

- `p2-end-clear-streets` (`src/routes/route_tree.gd` `_end_is_clear`: `or bars.streets.has(at)` dropped): no seed of the hand-drawn fallback map told it from the original. Either a hand-laid tree whose chain runs along an area's streets fails with it (a test in `tests/test_route_tree.gd`), or it is argued equivalent in a record and the dead half reported as a `src/` change for the player.
- `p2-trunk-not-adopted` (`_grow_the_trunk`: `_adopt(path, _any_colour_of(path[0]))` becomes `pass`): a tree grown on a tutorial day with a hand-laid `TutorialRoute` may show it; otherwise argued equivalent.

Build it as the record says: shown with `tools/mutation-run.py` to fail with the mutation and pass without it.

Beside them: the record argues the side-of-the-line check at the top of `CheckpointController._run_the_crossing_warning()` (`signf(...) != _crossed_to`, calling the warning off) dead, since `watch_the_door_lines` calls the same crossing off for every flip a walk can make; removing it is a `src/` change for a builder, as this item's procedure says, with the suite run after.
