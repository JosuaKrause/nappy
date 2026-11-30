# M204 — The escape flag's briefs are pressed for a rig · 2026-11-30

The investigation the trailer work left open: `tools/shot.sh --start-escape` with `--walk` or `--after`, which a report found misbehaving (the trailer's recipes advance on their own simulation clock and never met it).

**What goes wrong.** `--start-escape` opens each escape section on its brief, which holds the tree paused until a person continues. `--route`'s walkers press it themselves (`BriefPresser`); the other rigs did not, so a `--walk north` stood behind a brief nobody answered, and a still taken that way showed the brief over a motionless game. `--after` is bounded by the simulation clock, which a paused tree does not advance, so it waits behind the same brief.

**Fixed** in `Main._start_the_flags_run()`: a rig that is not a `--route` walker has the building's and the city's first brief pressed for it (`_press_the_escape_briefs_for_a_rig()`). The retry brief after a loss is left to a person, as it is for `--route`. `tests/test_escape_rig_brief.gd` boots the real `main.tscn` as `--start-escape --walk north` and fails without the call (brief standing, tree paused). Evidence: `docs/evidence/breezy-owl-held-key-and-escape-brief-2026-11-30/`.

**Picks, open to overturn.** Reproduced and tested with `--walk`; `--after` is covered by the same cause and the same fix, not by a run of its own. The rig presses the brief for every rig flag (`--walk`, `--after`, `--press`, a script), not only `--walk`, since none of them can answer it.

