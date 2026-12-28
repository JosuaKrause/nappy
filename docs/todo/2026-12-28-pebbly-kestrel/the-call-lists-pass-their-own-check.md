# The call lists pass their own check

**What is seen:** `tools/game_contracts.py` fails on `main`: many lines of `game/calls/` are open ("nothing meets it") although their part has its body, first seen with the lines of `an-event` (review of #2992, from #2974). Nothing in CI or `tools/ci-local.sh` runs the tool against the real tree, so no green run shows it.

**Done when:** each such line is met by a head or says why nobody asks it, and CI and the local gates run the tool against the tree. The same change takes out `PlaceJudge::read_ahead` (`game/crates/ports/src/placing.rs`), which has had no caller since #2994, with its fakes.
