# The contracts, the recordings and two real parts

**Step 0 of the plan** ([plan.md](plan.md), sections 3, 5, 6 and 13).

**What the player gets:** nothing to open yet. A better figure for how long the whole takes, told before they see step 1, from what these first parts really cost.

**Under way. What is open:**
- The bodies of the contracts `ports` and `paint` (section 3); their heads, `base`, `rows` and `facts` are written.
- The recorder in the old game, on the tag `last-godot`, and the runner that compares the new game with what was recorded (section 8).
- The captures, which wait for no part.
- The named tasks of section 3, among them the old page's own line of seconds, which step 1 is measured against, and the list of moments the recorded walks have to meet.

**Done when** (section 3, "Stage 0 ends when"):
- each name that needs a contract has a line in `game/contracts.tsv` and each call one in `game/calls/`, the calls of the parts of steps 1 and 2 have an answer each, and `tools/game_contracts.py` finds each named thing in the crates;
- every recording came out the same twice;
- the order of a step is written into `ports`, which it is;
- two real parts are written against the contracts: the walkers, and what is sent to her while she walks, the hardest.

## Found by the builds and reviews

- **The call lists fail their own check.** `tools/game_contracts.py` fails on `main`: many lines of `game/calls/` are open ("nothing meets it") although their part has its body, first seen with the lines of `an-event` (review of #2992, from #2974). Nothing in CI or `tools/ci-local.sh` runs the tool against the real tree, so no green run shows it. Done: each such line is met by a head or says why nobody asks it, and CI and the local gates run the tool against the tree.
- **A new line of the comparer's table of questions makes every recorded walk unreadable.** A walk's head holds the sum of `answers.tsv`, so after a line is added the comparer refuses the checked-in walks until the old game plays them again (met in #2984 and #2986). It could compare what both know and name the rest, or the sum could be of the groups a walk has. Done: a walk that asks nothing of a new line is still compared.
- **A recording script waits for two hours without saying why.** A walk given to `game/recordings/steps/record.sh` with neither `--route` nor `--no-title` waits at the title until the script's time limit ends it (met building #2971). Done: the script's help says so, or it refuses such flags.
- **The test of what a comparison passes over is run by hand alone.** `game/recordings/steps/test_seen.py` (from #3004) is in no check. Done: `tools/test_game.sh` or CI runs it.
- **A head nobody asks.** `PlaceJudge::read_ahead` in `game/crates/ports/src/placing.rs` has had no caller since #2994. Done: it and its fakes are gone, with the next change of the contracts.
- **The plan names a crate the game does not use for this.** [plan.md](plan.md), section 2, names `indexmap` for a dictionary that keeps its order. `base` has its own ordered map, and `indexmap` is only what that map's tests hold it to (#3014). Done: the sentence says so.
