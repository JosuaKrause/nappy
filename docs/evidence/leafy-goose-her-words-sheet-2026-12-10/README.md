# Her words, sheet and fit burst

Claim: every thought line is her own first-person words naming the thing she sees (`Texts.THING_NAMES`, `THING_SOUNDS`); the sheet lists all 70 clouds, and the fit frames show a line standing on one HUD line at 1280x720.

- `sheet.png`, `sheet.txt`: `tests/probes/olive_yak_thought_sheet.gd`, run with `tools/test.sh probes/olive_yak_thought_sheet.gd`; 70 clouds, 38 rows declare none, 0 problems. The sheet's cells are narrower than the HUD, so some lines wrap there; the HUD line does not (`test_hud.gd` holds that for every line).
- `fit-*.png`: frames of a windowed 3 s burst of day 1, `tools/run.sh --seed 4242 --day 1 --route calm --invincible --player-view --no-save --no-focus-pause --frame-trace --after 22 --press snapshot_burst 1.5 --press snapshot_burst 6`. Source revision: acc53c0c5 plus this branch's working tree (the PR head). Thoughts shown: the market stall ("That seller is calling out. I'm across the street.", two frames) and the wrong-way hint ("Wrong way. The park must be up from here.").
- Limits: two of the seven cases' lines and one hint appear in the burst; the fit of the others is held by the test, not shown. The run was on a busy machine, so no timing is claimed.
