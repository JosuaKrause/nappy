# The clearance round where she steps out (snowy-yak)

The evidence for the record `docs/decisions/2026-12-11-snowy-yak.md`.

**The claim and its limits.** With the change, no lethal row of a day's first frame stands inside its clearance of where she steps out on the 22 runs and days 4 to 14 read, and the change moves two plans in 87,055, both a charging dog to another tile. The reading is of 22 runs; no rate over every city is claimed.

**The change moves the same two plans after the roadblock and the firefight were handed her start**: the probe was run again on the branch with them and its `PLAN` lines diffed against main's: the same two charging dogs, no other plan.

**Source revision.** Main at 7465017fa for the "main" side; the branch of the pull request that carries this folder for the other side. Both ran `tests/probes/start_clearance.gd` unchanged, one run each, in a worktree with its own save folder.

**Commands.** `tools/test.sh probes/start_clearance.gd` (seeds 5000 to 5019, 5024 and 1234567, days 4 to 14 of each run, each day started by `DayStarts`: the real `DayDirector`, her settling on calm ground and the day banked between days, nothing ticking) and `tools/test.sh test_events_start_clearance.gd`. The probe's `PLAN` lines (every placed plan, about 87,000 lines a run of the probe) were diffed by row and position per seed and day and are not kept.

**Files kept.**
- `test-on-main.txt`: the suite on main's source, failing on seed 5024 day 5 (a charging dog 173 px from where she steps out, inside its 199 px clearance).
- `test-on-branch.txt`: the same suite with the change, no failure.
- `density-main-vs-branch.txt`: what the change moves, the diff of the placed plans.
- `test-without-each-fix.txt`: the suite failing once for each of the two phases the first version of the change skipped (the firefight's and the roadblock's), the other fix kept.
- `guard-main-vs-branch.txt`: the alley robber a chalk mark sets at dawn, main against the branch over 40 cities and days 6 to 14: none moves.
- `probe-main-day-lines.txt`, `probe-branch-day-lines.txt`: the probe's `DAY seed day placed lethal` and `NEAR` lines for each day start of each side, which show the diff's totals and the one `NEAR` line.

Footprint: 8 files.
