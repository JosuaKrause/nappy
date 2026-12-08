# tall-otter: the caret's projection geometry (the build's evidence)

**Claim.** The caret needs no course model: the disagreement the entry tall-otter reported between the amber
caret and the rim comes from two faults of the measuring rig, not from projecting each thing on a straight line.
The rig's route turns inside the caret's 5 s, and its three probes never retire a finished thing, so that thing's
ledger (`ExcitementSource.landed()`) never drains and raises every live rim; where she keeps her line and the
finished are retired, no rim reaches full red without a caret before it, except the policeman a patrol car lets out.

**Limits.**

- The 22 walks of `probe-opus/` and `probe-fable/` are the tutorial rig's route on days 1, 5, 8 and 11 with the
  crowd, on seeds 4400, 5152, 71717, 4431, 5165 and 71808 (day 11 has no path on 5152 and 71808).
- The straight-walk probe's rig is open ground with no walls and no crowd, one thing at a time, a calm bar at the
  start and walking pace only, with the bar stepped by a copy of `Baby`'s rule (walking decay, awake). The
  policeman is set up without his patrol car, and she keeps walking through his stop (nothing in the game holds
  her in place through it). Nothing here says how a caret looks.
- The planners' patches (`probe-opus/probe-geo.patch.txt`, `probe-fable/probe-geometry.patch.txt`) apply to
  `tests/probes/curly_puffin_sight.gd` at `15a22b8159487f07b681294f9c00cef7e203adb6` and were never committed.
- The raw lines are not kept (the planners' `.gz` files, the per-day `zg-day*.txt` files and the build's raw
  `ZF` lines, about 56,000 lines); the commands below regenerate them, and the walks are deterministic.

**Revisions and commands.** The planners' runs are at `15a22b8159487f07b681294f9c00cef7e203adb6` (their commands
are in section 2 of `plan-opus.md` and in the header of each reader below). The build's runs are at the head of
the pull request branch. The probe code the straight-walk, retirement-line and output-check runs read is at `ad0b53999825212f54b484eb78c38753cd330828`, except the sunny probe's rerun (its output is the glow-line folder's `probe-output.txt`), which is at `d6c26118c993018cb7f666b37ce750b908a14c2f`. Both are reachable from a fresh clone by `git fetch origin refs/pull/2062/head`, then `git checkout <the full id>`:

    tools/test.sh probes/tall_otter_follow.gd                       # ZZ_PATROL=1 adds the patrol car
    ZZ_PATROL=1 tools/test.sh probes/tall_otter_follow.gd > raw.txt 2>&1
    node built/follow.js raw.txt                                    # built/follow-summary.txt
    node built/follow.js raw.txt --walks <kind>                     # built/follow-walks.txt
    node built/officer-stops.js raw.txt                             # built/officer-stops.txt
    tools/test.sh probes/<probe>.gd > <fresh scratch file> 2>&1     # built/probe-output-check.txt, before and after

Rerun into a fresh scratch directory, one Godot at a time.

**Files, and why each is kept.**

| File | What it is |
|---|---|
| `plan-final.md` | The joint plan the build follows. |
| `design-fable.md`, `plan-opus.md`, `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md` | The two planners' working (working, not instructions). |
| `probe-opus/analysis.txt`, `analyze-geo.js`, `probe-geo.patch.txt` | The decomposition: each thing's projected landing with her real course, its real course and rate, or both put in. |
| `probe-fable/probe-geometry.patch.txt`, `geometry.js`, `geometry-retired.txt`, `geometry-not-retired.txt`, `ghost-compare.js`, `ghost-compare.txt`, `lilac-hare-analyzer-retired-vs-not.txt` | The same 22 walks with the finished kept and retired, and the lilac-hare analyzer's output both ways. |
| `built/follow.js` | The straight-walk probe's reader. |
| `built/follow-summary.txt`, `built/follow-walks.txt` | Its output per group and per walk, from the build's final probe with `ZZ_PATROL=1`. |
| `built/officer-stops.js`, `built/officer-stops.txt` | The policeman's nine walks: his raised hand, the stop, his rim at 40 and whether any caret stood before it. |
| `built/zfcheck.txt` | The `ZFCHECK` line: the ticks where the probe's own net of the caret and the source's `expected_impact_at()` differ by more than 0.05. |
| `built/probe-output-check.txt` | The three probes' output before and after the retirement line, with the differing lines. |
