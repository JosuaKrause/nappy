# A charging dog placed inside her notice at control (snowy-yak)

The evidence for the queue entry snowy-yak (`docs/todo/2026-12-11-snowy-yak/`): the test audit's repro of
`test_full_run_c` at seed 1234567, day 4, written by an investigation agent on 2026-12-11 for downy-plover's
audit (its report is report-churn.md in the audit's design folder).

**The claim and its limits.** A charging dog is placed inside her notice radius at control on 1 of 100 day starts at 6c6f90fbf and 1 of 300 on main (days 1 to 5; no rate is claimed from one hit); the cause is a placement rule the doorstep leaves open. The scans place days and list lethal rows near
her start; none ticks the game, so the catch of seed 5024 day 5 is inferred from seed 1234567 day 4, which was ticked.
No burst was taken.

**Files kept.**
- `repro-full-run-c.md`: the repro report, whole (answers 1 to 5, the method, the suggested fix).
- `scan_old.txt`: the scan at commit 6c6f90fbf (the merge of #1965), seeds 1234567-1234586, days 1-5.
- `scan_main.txt`: the same scan on main at 02a4ac5c4.
- `scan_main2.txt`: the scan on main at 02a4ac5c4, seeds 5000-5039, days 1-5, where seed 5024 day 5 has a charging dog 147 px away.

A SCANDAY line is one placed day (her start and the home door); a SCAN line is a lethal row within 320 px of her
start, with its distance `d`, its notice radius and its field (`heard`). The probe suites that made them were
temporary copies of the full-run rig with signal logging and are not kept; the rig is `tests/full_run_rig.gd`.
