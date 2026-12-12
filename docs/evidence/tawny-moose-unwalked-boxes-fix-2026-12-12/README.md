# tawny-moose: her line ends where the route leaves the street (the fix's figures)

Evidence for the queue entry tawny-moose, which the pull request of the branch `bug-tawny-moose-unwalked-boxes` (#2148) finishes.
It measures `RouteLineGround` (the ground `RouteLineRule` and `WayAcrossRule` share) over the same 40 cities of
`PlacementProbeDay`'s family, days 1 to 14 (560 city-days), that `docs/evidence/tawny-moose-unwalked-boxes-2026-12-12/`
measured.

## Source revisions

- **main column**: `fd874a6783f164548fdbc22ed7f6e1f36ea8ba1a`, main with the way-across rule (#2143), which asks the park spoilers
  and the scars the line questions too. The probe was copied into a detached worktree of it.
- **branch column**: `3542b054059c79bfcad29793d447fbc88635d4fe`, the head of the code of the pull request when the figures were taken (the commits after it only
  add this folder and the record). Fetch it from a fresh clone, where the branch is gone once the pull request is merged:
  `git fetch origin refs/pull/2148/head` and `git checkout 3542b054059c79bfcad29793d447fbc88635d4fe`.

## Claim and limits

- A box is a piece only where a route cell stands in it, or it is an end of the home street; an arm is the run of walked cells
  that runs on from the box. The routes are the same on both sides (the 38,182 boxes the corridor's list and the home street
  name, and the 2,329 of them with no route cell, are identical), so the pieces differ only by the fix; the placements differ by
  what the rule then lets stand.
- The probe cannot tell a park spoiler from a judged row on main (a scratch hook in `DawnContext.keeps_the_routes()` that appends
  each plan it is asked to `Engine.get_meta("zz_unjudged")` is not committed), so a spoiler's pieces count under the rows in the
  causes. The counts that matter here, nothing standing and the examples, do not depend on it.
- The probe asks the flood with every placed plan and the day's seals and wall standing, and reads `RouteLineGround`'s private
  members, as a probe may.

## Files

- `probe-main-fd874a678.txt`, `probe-branch.txt`: the `ZQ` (sums over the cities of a day), `ZX` (a piece whose line fails)
  and `ZE` (the named examples) lines of `tests/probes/unwalked_boxes_pieces.gd`; its `ZP` progress lines are left out.

## How to run

From a worktree of the commit named (headless; never the editor), with `tests/probes/unwalked_boxes_pieces.gd` present
(on the branch it is; for main, copy it in):

```
tools/test.sh probes/unwalked_boxes_pieces.gd > probe.txt     (about 20 minutes)
grep "^ZQ " probe.txt | awk '{k=""; for(i=3;i<NF;i++) k=k" "$i; s[k]+=$NF} END {for(k in s) print s[k], k}' | sort -k2
```

## What it printed (summed over the 560 city-days)

| | main | branch |
|---|---|---|
| boxes the corridor's list and the home street name | 38,182 | 38,182 |
| of them with no route cell in the box, not the home street's | 2,329 | 2,329 |
| pieces with a route cell in the box | 34,733 | 34,733 |
| pieces at an end of the home street | 1,120 | 1,120 |
| pieces with no route cell in the box, not the home street's | 2,329 | 0 |
| pieces in all | 38,182 | 35,853 |
| pieces where her line fails with everything placed standing | 128 | 0 |
| of them, nothing standing | 70 (28 crossed, 42 with no route cell in the box) | 0 |

Main's 128 is main at fd874a678, which asks the park spoilers too (the 156 of `027805d4f` counted 14 park-spoiler pieces and one judged
row that the way-across rule has since closed). Its causes: nothing standing 70, one seal alone 18, several rows 40 (the probe's
classification, without the spoiler hook).

The five named examples (`ZE` lines; a city is the probe's seed):

| example | main | branch |
|---|---|---|
| day 2, city 2, junction (4, 9) | a piece, her line fails | no piece |
| day 5, city 7, junction (3, 8) | a piece, her line fails | no piece |
| day 5, city 10, junction (5, 2) | a piece, her line fails | a piece, 3 arms, her line survives |
| day 2, city 4, junction (1, 9) | a piece, her line fails | a piece, 2 arms, her line survives with the seal standing |
| day 2, city 4, junction (2, 9) | a piece, her line fails | no piece |

## Density, balance's four counts (summed over the 560 city-days; the cells are the route tree's, 321,554 in all)

| | main | branch | change |
|---|---|---|---|
| placed | 54,974 | 55,097 | +0.22% |
| met on a route (placed on a depth-zero tile) | 13,752 | 13,835 | +0.60% |
| live inside the stream radius, mean over cells | 8.480 | 8.508 | +0.3% |
| on screen at once, mean over cells | 0.925 | 0.929 | +0.5% |
| most live in one cell, summed over the city-days | 9,612 | 9,644 | +0.3% |
| most on screen in one cell, summed over the city-days | 2,512 | 2,519 | +0.3% |

No balance number moves, so `docs/COSTS.md` stays as it is.

**Footprint:** 3 files, about 30 KB, none over 1 MB.
