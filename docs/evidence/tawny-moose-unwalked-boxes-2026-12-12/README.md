# tawny-moose: the probes and runs behind the unwalked-boxes counts

Evidence for the queue entry tawny-moose (`docs/todo/2026-12-12-tawny-moose/`). Everything ran headless, one Godot at a time, on main at commit
`027805d4f3aa184fa8c7981ae28eda15e5949f8c`, with a scratch hook applied that is never committed.

## Files

- `experiments-way-across.patch`: the scratch hook. It touches `src/events/model/street_invalidation.gd` and `src/events/model/dawn_context.gd` so a probe can hand the prototype way-across rule and RouteLineRule to the dawn's context. With neither `EXP_WAY` nor `EXP_WAY_SPOILERS` set, nothing main does changes. The "main" readings below do not use the prototype.
- `zz_way_across_cost.gd.txt` (a `.gd` file under `docs/` would be loaded by the engine, so the copies end in `.txt`; copy each without the suffix): reads RouteLineRule's own pieces and flood over cities of PlacementProbeDay's family, per day, and prints `ZW <day> <main|rule> <key ...> <count>` lines. The keys that carry this entry's counts are `pieces <kind>` (kind: crossed, phantom, home; phantom is a box with no route cell in it) and `line-cut <kind> <cause>`.
- `zz_way_across_proto.gd.txt`: the prototype way-across rule the other two probes preload (`res://tests/probes/zz_way_across_proto.gd`); the `main` lines do not use its rule, but the probes do not load without the file.
- `zz_way_across_cut.gd.txt`: prints each piece whose line does not survive, as a `ZX` line, with its arms, open tiles, mouths and what decides it.
- `way-across-cost-40.txt`: output of the cost probe, days 1 to 14, 40 cities each (560 days, 359 KB).
- `way-across-cut-day-2.txt`, `way-across-cut-day-5.txt`: output of the cut probe, day 2 (12 cities) and day 5 (26 cities).
- `RERUN-way-across.txt`: the design agent's notes on every run the design made (the other probes it lists are not copied; this entry rests on the two above). Its paths name the design's own folder, which is untracked.

## How to run

From a worktree of main at the commit above (headless; never the editor):

```
git apply docs/evidence/tawny-moose-unwalked-boxes-2026-12-12/experiments-way-across.patch
for p in cost cut proto; do cp docs/evidence/tawny-moose-unwalked-boxes-2026-12-12/zz_way_across_$p.gd.txt tests/probes/zz_way_across_$p.gd; done
ZW_DAYS=1:14 ZW_SEEDS=40 tools/test.sh probes/zz_way_across_cost.gd     > cost-40.txt   (about 35 minutes)
ZX_DAYS=2:2 ZX_SEEDS=12 tools/test.sh probes/zz_way_across_cut.gd       > cut-day-2.txt
ZX_DAYS=5:5 ZX_SEEDS=26 tools/test.sh probes/zz_way_across_cut.gd       > cut-day-5.txt
git apply -R docs/evidence/tawny-moose-unwalked-boxes-2026-12-12/experiments-way-across.patch
rm tests/probes/zz_way_across_*
```

Sum a key over the days:

```
grep "^ZW " cost-40.txt | grep " main both2 " | awk '{k=""; for(i=3;i<NF;i++) k=k" "$i; s[k]+=$NF} END {for(k in s) print s[k], k}' | sort -k2
```

The probes read the pieces main builds, so the `main` lines are the same for every reading (`both0`, `both2`, `both8`, `either2`, ...); take `main both2`.

## What it printed (`main both2`, summed over the 560 days)

- `pieces crossed` 35,825, `pieces home` 28, `pieces phantom` 2,329: 38,182 pieces, of which the 2,329 phantom ones (6.1%) are at boxes with no route cell.
- `line-cut`, her line does not survive, 156 pieces: crossed/nothing-stands 28, crossed/seal 12, crossed/spoiler 14, crossed/judged 1, crossed/several 42; phantom/nothing-stands 42, phantom/seal 5, phantom/several 12. Nothing standing is 70 pieces; one seal alone is 17; the 14 park-spoiler pieces are not this defect.
- The cut probe prints 13 `ZX` lines on day 2 and 6 on day 5; the entry's named examples are among them.

**Footprint:** 9 files, about 400 KB, none over 1 MB.
