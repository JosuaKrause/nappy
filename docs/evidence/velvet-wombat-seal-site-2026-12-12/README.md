# velvet-wombat: a seal's site is asked none of the line questions (the probe's figures)

Evidence for the record velvet-wombat (`docs/decisions/2026-12-12-velvet-wombat.md`), which follows from the record tawny-moose. It measures whether the
seals the day plans leave her line, and a way across the street, standing at the junction boxes a route crosses. The line questions are
`RouteLineGround`'s (the ground `RouteLineRule` and `WayAcrossRule` share); `SealPlanner` never asks them of a seal's site.

## Source revision

- **main**: `5c14340e4225448c4f8492da3da917125989356c` (tawny-moose, #2148). The probe `seal_and_far_end_probe.gd.txt` (here as text; it is a `.gd` under `tests/probes/` when it runs) was copied
  into a worktree of that commit as `tests/probes/seal_and_far_end_probe.gd`; nothing else differs from main.

## Claim and limits

- **Claim**: over the 560 city-days of the tawny-moose evidence and 1,400 more, no seal alone, and no region-wall body alone, takes her line or a way across
  at any of the 126,506 pieces (a junction box a route crosses, or an end of the home street), although a seal reaches 28,690 of them (22.7%).
  The seal planner is therefore unasked and has not been seen to need asking. The probe does not say why none fails.
- **What it does not show**: a seal beside a piece that the dawn's rows then close further is a different question (the line rules ask every row
  among the seals, and a row is refused rather than the seal moved); the probe reads each piece among the seals alone and among the wall's bodies
  alone, and counts the cases on each. It reads `RouteLineGround`'s private members, as a probe may. 1,960 city-days are a sample, not a proof.
- A piece whose line already fails with nothing standing would be counted apart; none is. **Every count of the table is printed by the probe, a zero included** (the run of the 40 cities and the run of the 100 more were both made again with that, after a first pair that printed only the counts it incremented, and gave the same figures), so a 0 is a line of the output and not a silence. **The positive control** is tawny-moose's probe on the commit before its fix, which prints the 18 seal-alone cuts of her line (`docs/evidence/tawny-moose-unwalked-boxes-fix-2026-12-12/probe-main-fd874a678.txt`, the `cause seal` lines); this probe asks the seals alone and the wall alone, which is a narrower question, and has not been run on that commit.

## How to run

From a worktree of the commit above, headless, never the editor, with the probe copied in:

```
ZQ_DAYS=1:14 ZQ_SEEDS=40 ZQ_SEALS_ONLY=1 tools/test.sh probes/seal_and_far_end_probe.gd > probe.txt        (about 10 minutes)
ZQ_DAYS=1:14 ZQ_FIRST=40 ZQ_SEEDS=100 ZQ_SEALS_ONLY=1 tools/test.sh probes/seal_and_far_end_probe.gd > wide.txt   (about 38 minutes)
grep "^ZQ " probe.txt | awk '{k=""; for(i=3;i<NF;i++) k=k" "$i; s[k]+=$NF} END {for(k in s) print s[k], k}' | sort -k2
```

The cities are `PlacementProbeDay`'s family (tag `placement_rows`, the first 40 as in `docs/evidence/tawny-moose-unwalked-boxes-fix-2026-12-12/`, then cities 40 to 139),
each day handed its tutorial route as the game hands it, so the seals stand as they do in play.

## What it printed (summed over the days 1 to 14 of each set of cities)

| | 40 cities (560 city-days) | 100 more cities (1,400 city-days) |
|---|---|---|
| seals planned | 130,390 | 324,539 |
| pieces | 35,853 | 90,653 |
| pieces a seal reaches (counts against the line inside its line reach) | 8,235 (23.0%) | 20,455 (22.6%) |
| pieces a region-wall body reaches | 2,774 | 7,111 |
| pieces her line fails on with nothing standing | 0 | 0 |
| pieces her line fails on with only the seals standing | 0 | 0 |
| pieces a way across is lost on with only the seals standing | 0 | 0 |
| pieces her line fails on with only the wall standing | 0 | 0 |
| pieces her line fails on with seals and wall standing | 0 | 0 |
| pieces a way across is lost on with seals and wall standing | 0 | 0 |

The seal rows that reach a piece, over the 40 cities: market stall 2,521, cafe tables 2,445, burst water main 1,593, car accident 1,283, collapsed
frontage 966, burnt-out car 929, construction 148, fallen tree 125, scaffolding 115, barricade 114, works fence 66, moving van 16, skip 10.
(A piece is counted once for each seal row that reaches it.)

## Files

- `seal_and_far_end_probe.gd.txt`: the probe, both parts (the far-end part's figures are in `docs/evidence/minty-plover-far-end-streets-2026-12-12/`).
- `probe-seals-40-cities.txt`, `probe-seals-100-more-cities.txt`: the `ZQ` lines of part one (one line a day and key); no `ZS` line (a piece that fails) was printed in either run.

**Footprint:** 4 files, 38.7 KB, none over 1 MB.
