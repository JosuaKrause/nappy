priority: next

# tiny-lynx — The opening-shot title test fails now and then under the shuffle · filed 2026-11-28

**The ask.** None: the orchestrator's finding. `tests/test_main.gd`'s check "the title's press starts the opening shot" fails now and then under CI's shuffle: on feature-gray-bunny-cyclist-field's CI on 2026-11-26 and on #1815's run 46213577147 (shard 2) on 2026-11-29, on a change that touches nothing it reads; it passed on rerun, and once in four local shuffled runs failed on the branch and passed on main.

**Items.** `isolate.md`.

**Proposed, not asked for:** the band `next`; the plainer alternative is `now`, since a flaky check costs every pull request a rerun.
