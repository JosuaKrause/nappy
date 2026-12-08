# gentle-tapir: the policeman a patrol car lets out carries the amber caret before his stop (the build's evidence)

**Claim.** The amber caret reads his stop whole while he is about to stop her, so he carries it from the frame he gets
out (hollow and flashing through his raised hand, filled while he runs) until the frame he stops her, on every ground
and every walk the planners measured, and nothing else moves: the other rows' carets, the excitement fingerprint
and the tutorial rig's 22 walks are unchanged. The record is `docs/decisions/2026-12-07-gentle-tapir.md`.

**Limits.**

- The walks are open ground with no walls, no crowd, no patrol car and one source, a bar stepped by a copy of
  `Baby`'s rule, her pace constant and her own noise not on the bar; she keeps walking through the stop, which in the
  game does not hold her either. The bar's decay is the walking decay times the ground's multiplier on every walk,
  the standing and running ones included.
- Where the ground gives much back and the bar is not calm, the caret stands over a rim that then reads under it
  (from a bar of 30: 3 of 9 walks in a precinct, 9 of 9 on calm ground; rims 21.5 to 28.8). It is the pick's stated
  limit, open to the player's overturn.
- **No picture of the caret in the running game is kept.** A patrol car stops for her only at heat 3 and up, which is
  the resistance's progress; no dev flag sets it and the plan adds none, so no seed and day reaches the stop with
  `--walk`. What is drawn is held by the new test of `tests/test_event_carets.gd` (one amber caret, hollow on a frame
  with his hand up, one amber caret, filled, on a frame while he runs), through the recording drawer. The review item
  `docs/review/2026-12-07-gentle-tapir.md` asks for it in play.
- The rig's `ZP` lines carry an object id that differs between runs; the comparison leaves that column out.
- The precinct and calm ground's rise reads 0.1 under the planners' figure at one end; before and after are identical.

**Revisions and commands.** The base is `ba760f89b` (main when the build began); "after" is the head of the pull
request's branch, reachable from a fresh clone by `git fetch origin refs/pull/<PR>/head`. One Godot at a time, each
into a fresh scratch file:

    tools/test.sh probes/gentle_tapir_stop.gd > gs.txt 2>&1                 # built/gs-before.txt, gs-after.txt (the GS lines)
    tools/test.sh probes/tall_otter_follow.gd > raw.txt 2>&1                # the nine officer walks
    node docs/evidence/tall-otter-caret-geometry-2026-12-07/built/officer-stops.js raw.txt         # built/officer-before.txt, officer-after.txt
    node docs/evidence/tall-otter-caret-geometry-2026-12-07/built/follow.js raw.txt                # the summary, identical but for the officer lines
    tools/test.sh probes/excitement_fingerprint.gd > before.txt             # the XF lines without XF_COST, compared
    git apply docs/evidence/lilac-hare-caret-plans-2026-12-07/built/probe-instrumentation-built.patch.txt
    ZZ_DAYS=<day> tools/test.sh probes/curly_puffin_sight.gd > day<day>-raw.txt   # days 1, 5, 8, 11; then git apply -R
    tools/test.sh test_event_carets.gd                                      # with each change undone in turn

**Files, and why each is kept.**

| File | What it is |
|---|---|
| `joint-plan.md` | The plan the build follows. |
| `design-fable.md`, `plan-opus.md`, `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md`, `discussion/` | The two planners' working and the rounds that joined it (working, not instructions). |
| `probe-fable/gentle_tapir_officer.gd.txt`, `gentle_tapir_peak.gd.txt`, `analyze.js`, `analyze-peak.js`, `officer-analysis.txt`, `peak-analysis.txt` | The Fable planner's probes (the candidate rules and the peak) and their analyses. The raw lines are not kept. |
| `probe-opus/summary.txt`, `perfect-forward.txt`, `peak-summary.txt`, `prototype.patch.txt` | The Opus planner's prototype (the stop written into the projected series, the peak) and what it measured, including what really landed read forward. |
| `built/gs-before.txt`, `built/gs-after.txt` | The 88 `GS` lines of `tests/probes/gentle_tapir_stop.gd`, at the base and with the rule: the four grounds, the extra walks and the asleep walk. |
| `built/grounds-and-extras.txt` | Those lines read per ground and bar: the rise, the top rim, the walks under 30, the amber walks. |
| `built/officer-before.txt`, `built/officer-after.txt` | The nine officer walks of `tall_otter_follow.gd`, with its `ZFCHECK` line. |
| `built/amber-runs-of-the-extra-walks.txt` | Where the amber caret stands in the away and run-across walks, from a throwaway per-tick print that is not kept. |
| `built/fingerprint-verdict.txt`, `built/rig-walks-verdict.txt` | Nothing else moves: the fingerprint and the rig's four days. |
| `built/test-failures-with-the-change-undone.txt` | The failure messages of the new test with each change undone. |

**Not kept:** raw lines (the planners' `officer-raw.txt`, `peak-raw.txt` and `raw-*.txt`; the build's `ZF`, `XF`, `ZT` and `ZP` output).
