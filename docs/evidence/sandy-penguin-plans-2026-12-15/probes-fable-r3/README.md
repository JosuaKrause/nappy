# Probes of the Fable side's answer, round 3

No Godot was run. Both are arithmetic on `docs/COSTS.md` as it stands on main at 3b96351b8
(`COSTS.main.md` here is that file, taken with `git show origin/main:docs/COSTS.md`), run with
`python3 -I`.

| Probe | How it was run | What it prints | Output |
|---|---|---|---|
| `../probes-opus-r2/r2_noise.py`, run again | `python3 -I ../probes-opus-r2/r2_noise.py COSTS.main.md` | the Opus side's round-2 figures; the output is byte for byte the one in `probes-opus-r2/` | `r2_noise.rerun.out.txt` |
| `r3_checks.py` | `python3 -I r3_checks.py COSTS.main.md` | what the bar's fall alone does to `walk_through_cost()` against the line of 48; every emitting row's `line_reach()` (where its peak emission crosses the fall) at a fall of 6.0, 5.1, 4.75 and 4.5 and with the 14 rows of the plan's 4.4 scaled, against the far lane's 32 px and the way-across bound's 112 px; the rows whose peak lies between the falls; the telegraph each of the 14 rows owes when scaled; the widest field against the stream radius | `r3_checks.out.txt` |

What it cannot see: a row's pulse, swell, core body or pursuit; whether a row ends the day (a lethal
row's `line_reach()` is its whole outer radius); what a day places. The cost table
(`tools/cost-table.sh`) and `tests/probes/placement_rows.gd` are the measurements, in T3.
