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
- **The picture is one recipe on one ground.** `scene-recipes/patrol-car-stops.json` stands the investigating patrol car (an event entry with `heat: 3`) on day 12's city: the escape days do not keep the main road open, and the tiles tried on days 4 to 11 are all refused by the day's rules. `built/amber-caret-over-the-policeman.png` is four frames 0.25 s apart: his hand up with the hollow caret, the flash off, the filled caret while he runs, and him at her side having stopped her with no caret. It is one street, a calm bar, no park and no precinct. The test of `tests/test_event_carets.gd` still holds what is drawn, through the recording drawer.
- The rig's `ZP` lines carry an object id that differs between runs; the comparison leaves that column out.
- The precinct's rise reads 0.1 over the planners' figure at its low end (32.6 against 32.5) and the calm ground's 0.1 under at its high end (30.2 against 30.3); both ranges are inside the planners', and before and after are identical.

**Revisions and commands.** The base is `ba760f89b` (main when the build began); "after" is the head of the pull
request's branch, reachable from a fresh clone by `git fetch origin refs/pull/2063/head`. One Godot at a time, each
into a fresh scratch file:

    tools/test.sh probes/gentle_tapir_stop.gd > gs.txt 2>&1                 # built/gs-before.txt, gs-after.txt (the GS lines)
    tools/test.sh probes/tall_otter_follow.gd > raw.txt 2>&1                # the nine officer walks
    node docs/evidence/tall-otter-caret-geometry-2026-12-07/built/officer-stops.js raw.txt         # built/officer-before.txt, officer-after.txt
    node docs/evidence/tall-otter-caret-geometry-2026-12-07/built/follow.js raw.txt                # the summary, identical but for the officer lines
    tools/test.sh probes/excitement_fingerprint.gd > before.txt             # the XF lines without XF_COST, compared
    git apply docs/evidence/lilac-hare-caret-plans-2026-12-07/built/probe-instrumentation-built.patch.txt
    ZZ_DAYS=<day> tools/test.sh probes/curly_puffin_sight.gd > day<day>-raw.txt   # days 1, 5, 8, 11; then git apply -R
    tools/test.sh test_event_carets.gd                                      # with each change undone in turn

**The picture's command and revision.** Recorded on `0544944d5` (the pull request's first head) with `scene-recipes/patrol-car-stops.json` still uncommitted in the working tree; the recipe was committed unchanged afterwards, in the commit that added this folder's picture, and the game code is the same on every later head. Windowed on macOS (Apple M2, Metal), at the game's own resolution:

    tools/record.sh --out gentle-tapir-stop.mp4 -- --recipe scene-recipes/patrol-car-stops.json   # 14 s, scripted, --player-view added
    ffmpeg -ss 1.5 -t 1 -i gentle-tapir-stop.mp4 -vf "fps=4,crop=700:420:300:0,tile=4x1" -frames:v 1 amber-caret-over-the-policeman.png

`tools/scene-recipes.sh --recipe scene-recipes/patrol-car-stops.json` runs its headless check. `--press snapshot_burst` conflicts with a recipe, so the frames are cut from the recording.

**Files, and why each is kept.**

| File | What it is |
|---|---|
| `built/amber-caret-over-the-policeman.png`, `.mp4`, `recording-manifest.json`, `recording-settings.json` | The four frames (palette-reduced to 128 colours to stay under 1 MB), the 3.5 s clip they come from and the recording's own manifest and settings. |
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
