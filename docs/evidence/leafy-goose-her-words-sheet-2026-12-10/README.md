# Her words, sheet and fit burst

Claim: every thought line is her own first-person words naming the thing she sees (`Texts.THING_NAMES`, `THING_SOUNDS`); the sheet lists all 67 clouds, and the fit frames show a line standing on one HUD line at 1280x720.

- `sheet.png`, `sheet.txt`: `tests/probes/olive_yak_thought_sheet.gd`, run with `tools/test.sh probes/olive_yak_thought_sheet.gd`; 67 clouds (70 before the *between* case went), 38 rows declare none, 0 problems. The sheet's cells are narrower than the HUD, so some lines wrap there; the HUD line does not (`test_hud.gd` holds that for every line).
- `fit-*.png`: frames of a windowed 3 s burst of day 1, `tools/run.sh --seed 4242 --day 1 --route calm --invincible --player-view --no-save --no-focus-pause --frame-trace --after 22 --press snapshot_burst 1.5 --press snapshot_burst 6`. Source revision: 1a78c07db (the burst ran on that commit's tree). Thoughts shown: the market stall ("That seller is calling out, but not on my side.", two frames) and the wrong-way hint ("Wrong way. The park must be up from here.").
- Limits: two of the six cases' lines and one hint appear in the burst; the fit of the others is held by the test, not shown. The run was on a busy machine, so no timing is claimed.

## The gates: the timed case goes, and cross is the pass's net

**Claim.** Taking the *between* case away and drawing *cross* by the pass's net changes day 1's and day 2's walks in these ways only: the man shouting's thought is *cross* or *keep away* where it was *between* (and *cross* on 5, 4 and 8 walks already), the leaf blower and the dog walker are *cross* where they were *keep away* on a few walks (the same shared test), a leaf blower thought goes up beside the dog walker's on two walks, and `firstAsk` moves from 220 to 247 on the CROSSING and HIS walks; no thought's time, picture or text changes anywhere, and no walk gains or loses a *way to the park*.

`tests/probes/walk_thoughts_by_seed.gd`, the #2095 gates' method (`WALK_DAY=1 WALK_MODES=LINE`, `WALK_DAY=1 WALK_MODES=CROSSING,HIS`, `WALK_DAY=2 WALK_MODES=LINE`; seeds 1 to 150, 1000 to 1149 and 1150 to 1299, each range apart; the mid place and the instant reader; one Godot at a time; bare). `gates/after-*` are this branch's runs at 2999c47b5; `gates/main-*` are main's at ad63282b0 **run on that tree**, not main's earlier files: the walk rig's camera changed under them (#2097), which moves every walk's times, so the earlier files cannot be compared. Counted by `recount.js` and `tally.js` of `docs/evidence/olive-yak-not-that-way-open-2026-12-09/` (`gates/day1-tally.txt`) and compared walk by walk by `gates/compare.js` (`gates/changed-walks-*.txt`; the other rows' changes in `gates/changed-walks-other-rows.txt`):

    node gates/compare.js <main files> -- <after files>

| | main | this branch |
|---|---|---|
| day 1, LINE (450 walks, 420 meet him): the man shouting | *between* 415, *cross* 5 | *cross* 236, *keep away* 184 |
| day 1, HIS (450, 421 meet him) | *between* 413, *cross* 8 | *cross* 234, *keep away* 187 |
| day 1, CROSSING (450, 420 meet him) | *between* 416, *cross* 4 | *cross* 86, *keep away* 334 |
| day 2, LINE (12 meet him) | *between* 7, *cross* 5 | *keep away* 7, *cross* 5 |
| day 1, the leaf blower *keep away* to *cross* | | 11 LINE walks and 10 CROSSING and HIS walks (on 2 of them, seed 1266, a leaf blower thought goes up beside the dog walker's that main did not show; each keeps its *way to the park*) |
| day 1, the dog walker *keep away* to *cross* | | 2 LINE walks (seeds 1133, 1266), 4 CROSSING and HIS walks |
| day 1, `firstAsk` (walks on which the watcher first asks after the crossing), CROSSING and HIS | 220 | 247: 27 more, the man shouting's thought now being a *cross* one that asks |
| every `tally.js` and `recount.js` number not named above (not that way 0, the stall's "fine, far" 430, back over the street 0, two texts 0, standing 3.8 s or more) | | identical |
| day 2: the crash's *not that way*, every other thought | 419 of 450 | 419 of 450, identical |
| walks whose only difference is a time | | none |

The man shouting changes on every walk that meets him (415, 829 of 900 and 7), the walks in `changed-walks-*.txt`; the 13 LINE and 12 CROSSING and HIS walks where another row changes are in `changed-walks-other-rows.txt`. A first-run table of this section that read the earlier main files is superseded.

**How the test reads the pass** (`gates/far-pass.txt`, `tests/probes/leafy_goose_far_pass.gd`): the man shouting's pass nets by `M174Pass.pass_net_averaged()` (awake) and by the test's closed form, at the lateral offset from his centre to the far sidewalk's farther lane (128 px from his inner lane, 160 px from the outer one; the probe's own offsets to 176):

| offset | 120 | 128 | 144 | 160 | 176 |
|---|---|---|---|---|---|
| probe, awake | 2.2 | 1.0 | -1.5 | -3.7 | -5.4 |
| probe, asleep | -6.4 | -6.8 | -7.6 | -8.1 | -8.1 |
| test | 2.9 | 1.0 | -1.9 | -5.0 | -7.4 |

So from his outer lane (160 px) the pass nets -5.0 (a calm), from his inner lane (128 px) +1.0 (a small rise), which is the split above. The street musician and the leaf blower agree to a tenth or two; the dog walker and the cafe tables are beyond their reach on the far sidewalk (0).

**Limits.** Only the mid place and the instant reader were run on day 1 (the wall and curb places and the one-second reader of the #2076 gates were not; a case change on a row does not depend on where she stands or how soon she reacts, so the same row changes the same way on them, which is a reading, not a count). The test sums the pass with the thing held where it stands, and awake; the probe walks a pacing thing and averages eight phases of its beat.
