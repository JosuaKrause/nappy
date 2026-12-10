# Her words, sheet and fit burst

Claim: every thought line is her own first-person words naming the thing she sees (`Texts.THING_NAMES`, `THING_SOUNDS`); the sheet lists all 67 clouds, and the fit frames show a line standing on one HUD line at 1280x720.

- `sheet.png`, `sheet.txt`: `tests/probes/olive_yak_thought_sheet.gd`, run with `tools/test.sh probes/olive_yak_thought_sheet.gd`; 67 clouds (70 before the *between* case went), 38 rows declare none, 0 problems. The sheet's cells are narrower than the HUD, so some lines wrap there; the HUD line does not (`test_hud.gd` holds that for every line).
- `fit-*.png`: frames of a windowed 3 s burst of day 1, `tools/run.sh --seed 4242 --day 1 --route calm --invincible --player-view --no-save --no-focus-pause --frame-trace --after 22 --press snapshot_burst 1.5 --press snapshot_burst 6`. Source revision: 1a78c07db (the burst ran on that commit's tree). Thoughts shown: the market stall ("That seller is calling out, but not on my side.", two frames) and the wrong-way hint ("Wrong way. The park must be up from here.").
- Limits: two of the six cases' lines and one hint appear in the burst; the fit of the others is held by the test, not shown. The run was on a busy machine, so no timing is claimed.

## The gates: the timed case goes

**Claim.** Taking the *between* case away changes day 1's and day 2's walks in one way only: the man shouting's thought is *keep away* where it was *between*, on every walk it was *between* on, and no thought's time, picture, text or order changes anywhere.

`tests/probes/walk_thoughts_by_seed.gd`, the #2095 gates' method (`WALK_DAY=1 WALK_MODES=LINE`, `WALK_DAY=1 WALK_MODES=CROSSING,HIS`, `WALK_DAY=2 WALK_MODES=LINE`; seeds 1 to 150, 1000 to 1149 and 1150 to 1299, each range apart; the mid place and the instant reader; one Godot at a time; bare). `gates/after-*` are this branch's runs at 62eb47bcc, the cross rule of the second review included; the before runs are main's at acc53c0c5, the files `gates/after-*` of `docs/evidence/olive-yak-every-row-declares-2026-12-10/` (#2095's own after runs, main as it stands). Counted by `recount.js` and `tally.js` of `docs/evidence/olive-yak-not-that-way-open-2026-12-09/` (`gates/day1-tally.txt` holds `tally.js`'s output for the three walkers) and compared walk by walk by `gates/compare.js`, whose output is in `gates/changed-walks-*.txt`:

    node gates/compare.js <before files> -- <after files>

| | before | after |
|---|---|---|
| day 1, LINE: walks (450) whose man shouting is *between* | 415 | 0 (*keep away* on the same 415) |
| day 1, CROSSING (450) | 416 | 0 (*keep away* on the same 416) |
| day 1, HIS (450) | 413 | 0 (*keep away* on the same 413) |
| his *cross* (LINE, CROSSING, HIS) | 5, 4, 8 | 5, 4, 8, on the same walks |
| every other `tally.js` and `recount.js` number on day 1 (not that way 0, the stall's "fine, far" 430, standing 3.8 s or more 423, his dog walker's *cross* 445 and *keep away* 5, back over the street 0, first asker 219 on the crossing walkers, two texts 0) | | identical |
| day 2, LINE: the crash's *not that way* | 419 of 450 | 419 of 450 |
| day 2: walks whose thought changes | | 7: seeds 56, 64, 122, 129, 1045, 1201, 1288, each the man shouting *between* to *keep away* |

Walks whose case changed: day 1 LINE 415, day 1 CROSSING and HIS 829 of 900 (the walks that meet him), day 2 LINE 7, all of the one kind (*between* to *keep away* on the man shouting) and listed in full in `gates/changed-walks-*.txt`. Walks whose only difference is a time: none, so no thought comes up or goes down at another second. **The cross rule of the second review changes no walk.** The cross test (`SeenThings._crossing_answers()`) is shared by every row that declares crossing (the man shouting, the dog walker, the cafe tables, the street musician, the market stall, the leaf blower, the ice cream van) and now refuses only a far-sidewalk noise above what walking recovers (6 a second, the far-sidewalk check's own line) in place of any noise. The runs above are after it, and the walks are the same as under the old test on every seed and walker: no row and no walk changes, the man shouting is *cross* on the same 5, 4 and 8 of 450 day-1 walks and 5 of the 12 day-2 walks that meet him (about 1 to 2 in a hundred on day 1), *keep away* on the rest. His field at the top of its beat is at least about 10 a second on the far sidewalk's farther lane (worked out from the row, peak 20 falling over 45 to 210 px, that lane 128 to 160 px away), so the rule never admits him there, where the review's own measure (a pass over the pulsing field nets -11 to -21) would; `tests/test_seen_things.gd` holds the rule on a thing whose noise is 5, 6 and 7 on the far sidewalk.

**Limits.** Only the mid place and the instant reader were run on day 1 (the wall and curb places and the one-second reader of the #2076 gates were not; a case change on a row does not depend on where she stands or how soon she reacts, so the same row changes the same way on them, which is a reading, not a count).
