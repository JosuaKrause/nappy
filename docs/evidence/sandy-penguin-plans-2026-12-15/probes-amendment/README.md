# The probes of the amendment for a block of 10

What each probe is, how it was run, and what its output file holds. `amendment.md`, one folder up,
names them by file.

Every Godot run is on a copy of main at 7276d34413941174b06606f8b79b2071211c1552 (7276d3441) made with `git archive`, outside the repository,
with its own user folder (the three `XDG_*_HOME` variables point into the copy's side), no game
window, one run at a time. Main has no street of seven tiles, so **every Godot run is on streets of
six tiles in both directions**; the lattice of seven and six exists as a fixture only after the
signed plan's pull request A. Nothing in the repository was changed.

| File | What it is | How it was run | Output |
|---|---|---|---|
| `t1_city_at_10.gd` | the plan's `j2_city_at_12.gd` taken to a block of 10: over 40 seeds (4400 and every 31st after it), whether the seed itself makes a city and how far the search goes, the problems named, lots under the least rows by the block's purpose, her block's lots, courts and plazas by size, where an alley across a block is cut, her door to the nearest calm ground, beats of 8, 10 and 12 tiles, shade at one tile, street trees, lots by depth and width | copied to `tests/probes/` of the copy, `Tuning.BLOCK_SIZE` set to 10, then `tools/test.sh probes/t1_city_at_10.gd` | the three below |
| `t0_block10_plan_rule_as_signed.out.txt` | the copy with the plan's `j2_rows_rule.patch` exactly as signed (least rows 4, an alley across on an even row four from both edges, a court moved to keep four rows north of it, the dead end's wall, the two pieces beside her doorstep dropped from the building lots) | as above; an earlier form of the probe, so its lines begin `T0` and it prints fewer of them | 5 of 40 seeds make a city |
| `t1_block10_court_from_the_lot.out.txt` | the same with the court's depth taken from the lot (`t1_rows_rule_at_10.patch`); the plaza 4, the apartment court 10 and the park's distance 30 tiles, as on main | as above | 40 of 40 |
| `t1_block10_start_values.out.txt` | the same with the amendment's start values: the apartment court 12 tiles, the park at least 36 tiles from her door | as above | 39 of 40, and the 40th one seed on |
| `t1_rows_rule_at_10.patch` | the copy's `src/city/city_generator.gd` against main's, for the second run: the plan's `j2_rows_rule.patch` and nine lines in `_court_rect()`. A probe, not the build | `diff -u` | read by the runs above |
| `t4_suites_block10.out.txt` | the generator's, the home block's and the blocks' suites on the copy of the third run | `tools/test.sh test_generator test_home_block test_blocks` | 272 failing checks, in the four groups the amendment names |
| `t2_numbers_at_10.py` | arithmetic, no Godot: the factors; the calm zone's and the day's relations at each set of rates; the lights; the lengths written in tiles; the crowd's box, a street's sections and the cars a lane holds; every footprint in the middle of a sidewalk of 64 px; the water tower against the roofs of a block of 10 and of 12; the screen, the rings and the two sidewalks | `python3 -I t2_numbers_at_10.py --lots t1_block10_start_values.out.txt --lots-12 j2_block12_rows4.plan.out.txt` | `t2_numbers_at_10.out.txt` |
| `j2_block12_rows4.plan.out.txt` | a copy of the plan's own `probes-joint/j2_block12_rows4.out.txt`, read by the tower's section for the block of 12 | copied | |
| `t3_noise_at_10.py` | the plan's three noise probes (`r2_noise.py`, `r3_checks.py`, `r4_checks.py`) in one file, with the radius factor, the peak factor, the bar's fall and the mean period as arguments; it reads the geometry table of `docs/COSTS.md` | `python3 -I t3_noise_at_10.py COSTS.main.md 1.2 0.87 5.4 528` | `t3_noise_at_10.out.txt` |
| `t3_noise_at_12_check.out.txt` | the same probe at the plan's own values, to show it gives the plan's printed figures (the man who shouts 13.7, the protest 47.2, 11 of 20) | `python3 -I t3_noise_at_10.py COSTS.main.md 1.3333333 0.8 5.1 592` | |
| `COSTS.main.md` (not in this folder) | main's `docs/COSTS.md` at 7276d34413941174b06606f8b79b2071211c1552, the table the noise probe reads; left out since the commit holds it | `git show 7276d34413941174b06606f8b79b2071211c1552:docs/COSTS.md > COSTS.main.md`, then the command of `t3_noise_at_10.py` above | |

The Opus side's probes, `t5` to `t7`, are described in `README-opus.md` beside this file. After
the round the amendment rests on `t5` for the court inside a block (4 by 4, between houses three
rows deep); the three `t1` runs, `t1_rows_rule_at_10.patch` and `t4` stay as the record of the
court two rows deep that the first draft had.

What the runs do not say is in the amendment's section "Not measured".
