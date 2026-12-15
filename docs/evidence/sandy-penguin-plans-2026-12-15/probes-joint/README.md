# The probes of the joint plan (round 2)

Each ran on a scratch export of main (`git archive origin/main | tar -x -C <scratch>`), with
headless Godot one run at a time on a user-data folder of its own (`XDG_DATA_HOME`,
`XDG_CONFIG_HOME` and `XDG_CACHE_HOME` set into the scratch), and Python with `-I`. Nothing was
written to the repository. The scratch was deleted when done.

| Probe | How it was run | What it prints | Output |
|---|---|---|---|
| `j1_numbers.py` | `<repo venv>/bin/python -I j1_numbers.py --tree <scratch> --lots <j2's output with the row rule> --lots-today ../probes-fable/p6_block8.out.txt` | arithmetic over main's constants, `docs/COSTS.md`, the two tree pictures and the lots of `j2`: the factors; each row's reach against the street; the bar's fall and a pass's cost; the calm zone's and the day's relations; the lengths written in tiles; the curb-or-middle rule at thresholds of 28, 24 and 20 for every footprint and three curb lines; the water tower against the roofs; a tree's crown; a shadow's length | `j1_numbers.out.txt` |
| `j2_city_at_12.gd` | copied to `tests/probes/` of the scratch with `Tuning.BLOCK_SIZE` set to 12 (streets of 6, as main), then `tools/test.sh probes/j2_city_at_12.gd` | over 40 seeds: seeds that make a city, lots by depth and width (all, and homes and shops), beats of 8 and 12 tiles that pass a junction box or a side route (8 seeds), shade on sidewalk, road and alley under three rules, street trees planted | `j2_block12_rows2.out.txt` (main's generator), `j2_block12_rows4.out.txt` (with `j2_rows_rule.patch`), `j2_block8.out.txt` (main as it is) |
| `j2_rows_rule.patch` | `patch -p1` in the scratch | the row rule of the plan's 3.3 against `src/city/city_generator.gd`: `MIN_BUILDING_ROWS` 4; an alley across a block and a court kept four rows from the lot's north and south edges, on even rows; the wall across a dead end four rows deep on a street running up; the two pieces beside her doorstep taken out of the building lots (a stand-in for the front yards, which get a kind of their own in B) | |
| the suites | `tools/test.sh --serial test_generator test_home_block test_blocks` on the scratch with the block at 12 and the patch | which checks of today's suites the block and the row rule change | `j3_suites_rows4.out.txt` |
| `j4_walked_days.sh` | `j4_walked_days.sh <scratch> <godot> <user-data folder> "6 9 12" "4242 90210"`, once with the block at 12 (main's generator) and once on main as it is | the game's own `route` lines for each day walked mark, task, calm, home with the flags of `tests/probes/m184_route_timing.gd` (`--route mark,task,calm,home --no-save --no-title --invincible`) | `j4_block12.out.txt`, `j4_block8.out.txt` |

What none of them measured is in the plan's section 9.
