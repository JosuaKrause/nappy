# round-quail — The basement walk rig is the probe's alone, and no suite pins what it measures · 2026-12-04

The entry (filed 2026-11-24 from a review of merged work) said the header of `tests/basement_walk_rig.gd`
named `tests/test_interior.gd` as sharing the rig, and the header of `tests/probes/basement_meter.gd` said
that suite "pins what this prints", while `test_interior.gd` never loads the rig: the probe is the only
file that does, and the suite shares only the corridor, the scene map's `basement_walk()`. It offered two
fixes: a suite loads the rig and pins the probe's numbers, or both headers say the rig is the probe's alone.

## What was built

The second fix. Both headers now say the rig is loaded by the probe alone and that no suite holds what the
walk measures. No code changed. The header of `tests/building_events.gd`, which lists the rig among the
files sharing that helper, was true and is untouched.

## Why the basement's cost is not a number worth holding

- **The figure is a restated setting.** What a walk costs the meter follows from the vents' settings (their
  clocks, their blow lengths, the field each blow charges) run through `Tuning.EXCITEMENT_DECAY_WALKING`,
  the sleeping sensitivity and `Tuning.WALK_SPEED`. A test pinning the probe's peaks would restate those
  settings, so every rebalance would edit the constants and the test, which writing-tests rules out ("A test
  never asserts what a setting is").
- **The probe is a measurement, not a guarantee.** Its job (inbox #765 in minty-lemur) is to print a table
  over 22 arrival phases and 25 start delays, for a person to read when balancing the basement. That is
  about 1100 walks, roughly two minutes of engine time (the figure `tools/test_only_members.txt` records
  for it), too slow for a suite, and a shorter run would be a different measurement.
- **The structural guarantees the walk rests on are held on the real objects.**
  `tests/test_interior.gd` checks that the basement's events stand on the corridor she has to walk and that
  each gate is one she cannot go round; the rig adds only a hand-driven timing of the steam vents alone.

## Rejected: a suite that loads the rig

A suite of its own, or a case in `test_interior.gd`, that walked the rig over a few phases and pinned a loss
count or a peak band. Rejected for the reasons above, and because a band wide enough to survive a rebalance
asserts nothing, while a narrow one only says the settings are what they are.

## Open to the player's overturn

The choice of headers over a pinning suite is the orchestrator's pick (the plainest that keeps every
recorded word of the player; the entry holds none and left the point to whoever built it). The band `later`
was the filer's.
