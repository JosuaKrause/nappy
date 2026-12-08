# curly-trout: the glow line under the pause, 2026-12-08

The evidence of the pull request that makes the HUD's line clocks count seconds of play
(`docs/decisions/2026-12-08-curly-trout.md`). Nothing here is over 1 MB. The claim: while the tree is paused no HUD line's clock runs, so a line the pause covers keeps the seconds it had left. Its limits: one seed and one walk for the pause pair, and ten short played runs for the batch, which show no line standing at a day's end; the suites hold that case. Source revisions: the `before` runs are `origin/main` at `a9b5a1e9e`; the `after` runs of the pause pair ran on `a9b5a1e9e` with this change uncommitted in the working tree (the run folders are named `a9b5a1e9e-dirty`, 00:28); only the played batch ran on this branch at `a217cd76e`. The game ran windowed on the builder's display with the dev flags in the commands below; the run logs are kept under their own names inside `build/` with the seed, day and shot seconds in the file name.

## What is kept, and why

- `joint-plan.md`: the signed joint plan the build follows (the pick, what was measured, the change, the tests with their mutations, the played runs, the forks). Kept because it holds the reasoning the record summarises.
- `design-fable.md`, `plan-opus.md`: the two planners' own plans, from which the joint plan was made.
- `discussion/`: the planners' critiques of each other (`r1-fable.md`, `r1-opus.md`) and the signing round (`r2-fable.md`). They say what each conceded and held.
- `probe-fable/`: the Fable planner's played pairs before and after a scratch fix on `a9b5a1e9e`, seed 63, day 1: `commands.txt` (the exact commands and what each pair shows), `scratch-fix.patch.txt` (the measurement edit, never committed), the run logs, and `s63-pause-0.6s-after-up-shot-at-8.6.png`, the glow line standing behind the pause screen's scrim with the buttons across it, as it stood before the fix.
- `build/`: the played pair rerun by the builder, once on `origin/main` (`before-*`) and once on the branch (`after-*`), with each run log and its picture at 16 s (and the pause with no continue, shot at 11.5 s, on the branch); and `build/batch/`, the run logs of the played batch.

## The pause pair

Commands (the walk `W` and the flags `F` are the first lines of `probe-fable/commands.txt`; `Q` is `W` with `3.5p` after its seventh `0.70@90@` step):

    tools/shot.sh <name>.png 16 $F --walk "$Q" --press pause 7.24 --press pause 10.74
    tools/shot.sh <name>.png 11.5 $F --walk "$W" --press pause 7.6

The first line of the pause pair, from the run logs (stamps stand at 0.0, `--invincible`, so the order of the lines shows where the pause fell).

Before, `origin/main` at `a9b5a1e9e` (`build/before-s63-pause-7.24-continue-10.74-shot-at-16.run.log`): the line is gone directly after it goes up.

```
39:   0.0  near     dog_walker at (99,91), 109px, exc 0, in 0.0/s (crowd 0.0, events 0.7), sleep 3
41:   0.0  cue      glow line: cross text up
42:   0.0  cue      glow line gone: cross text after 3.0s
43:   0.0  near     dog_walker at (99,90), 59px, exc 0, in 0.0/s (crowd 0.0, events 25.3), sleep 3
44:   0.0  near     dog_walker at (99,90), 30px, exc 0, in 0.0/s (crowd 0.0, events 32.1), sleep 3
45:   0.0  near     dog_walker at (99,90), 13px, exc 0, in 0.0/s (crowd 0.0, events 32.9), sleep 3
46:   0.0  cue      thought bubble: walk_wide obsolete after 2.87 s
49:   0.0  near     moving_van at (96,99), 122px, exc 0, in 0.0/s (crowd 0.0, events 0.0), sleep 4
53:   0.0  near     skip at (105,99), 120px, exc 0, in 0.0/s (crowd 0.0, events 0.0), sleep 5
```

After, this branch (`build/after-s63-pause-7.24-continue-10.74-shot-at-16.run.log`): the line goes up, three seconds of play follow, and only then does it end.

```
39:   0.0  near     dog_walker at (99,91), 109px, exc 0, in 0.0/s (crowd 0.0, events 0.7), sleep 3
41:   0.0  cue      glow line: cross text up
42:   0.0  near     dog_walker at (99,90), 59px, exc 0, in 0.0/s (crowd 0.0, events 25.3), sleep 3
43:   0.0  near     dog_walker at (99,90), 30px, exc 0, in 0.0/s (crowd 0.0, events 32.1), sleep 3
44:   0.0  near     dog_walker at (99,90), 13px, exc 0, in 0.0/s (crowd 0.0, events 32.9), sleep 3
45:   0.0  cue      thought bubble: walk_wide obsolete after 2.87 s
48:   0.0  near     moving_van at (96,99), 122px, exc 0, in 0.0/s (crowd 0.0, events 0.0), sleep 4
49:   0.0  cue      glow line gone: cross text after 3.0s
53:   0.0  near     skip at (105,99), 120px, exc 0, in 0.0/s (crowd 0.0, events 0.0), sleep 5
```

After, the pause opened 7.6 s in and never continued, shot at 11.5 s (`build/after-s63-pause-no-continue-shot-at-11.5.run.log`): the line goes up and no `gone` line is written.

```
40:   0.0  cue      glow line: cross text up
```

## The played batch

`tools/run.sh --seed S --day D --route calm,home --no-save --no-focus-pause` for S in 8, 63, 103, 4400, 5152 and D in 1 and 2, on the branch, with no `--invincible` so the stamps run. `--no-focus-pause` is there because a first pass without it stalled at the start when the window lost focus (the focus-loss pause opened on the player's screen); that pass is not kept. Each run stops at the rig's own limit or at its day's end. A fixed table, no conclusion drawn. Stamps are the day clock in seconds; the gap between `up` and `gone` equals the shown seconds (a line a new thought took away, or a lost day, can end sooner).

| seed | day | text | up (s) | gone (s) | shown (s) | given back | gone at the day's end | stamp gap equals shown |
|---|---|---|---|---|---|---|---|---|
| 103 | 2 | cross | 27.9 | 30.9 | 3 | no | no | yes |
| 4400 | 1 | plain | 15.8 | 18.9 | 3 | no | no | yes |
| 4400 | 1 | cross | 40.1 | 43.1 | 3 | no | no | yes |
| 4400 | 2 | plain | 7.3 | 9.3 | 2 | no | no | yes |
| 5152 | 1 | cross | 29 | 32 | 3 | no | no | yes |
| 5152 | 2 | cross | 22.8 | 23.8 | 1.1 | no | no | yes |
| 63 | 1 | cross | 16.3 | 19.3 | 3 | no | no | yes |
| 63 | 2 | plain | 25.3 | 28.3 | 3 | no | no | yes |
| 8 | 1 | cross | 16.8 | 19.8 | 3 | no | no | yes |
| 8 | 2 | plain | 6.9 | 9.9 | 3 | no | no | yes |

Per run:

| seed | day | thought bubbles up | glow lines said | how the run ended or its first end line |
|---|---|---|---|---|
| 103 | 1 | 4 | 0 | 42.4 route day 1: day won at 42.4s (day time), still walking to 'home' |
| 103 | 2 | 5 | 1 | 38.9 route day 2: day won at 38.9s (day time), still walking to 'home' |
| 4400 | 1 | 6 | 2 | 49.6 lost lost_crying after 49.6s to crowd — She started crying. There is no settling her  |
| 4400 | 2 | 5 | 1 | 14.8 lost lost_crying after 14.8s to homeless-yeller — She started crying. There is no set |
| 5152 | 1 | 4 | 1 | 33.7 route day 1: day won at 33.7s (day time), still walking to 'home' |
| 5152 | 2 | 6 | 1 | 33.7 route day 2: day won at 33.7s (day time), still walking to 'home' |
| 63 | 1 | 6 | 1 | 39.8 route day 1: day won at 39.8s (day time), still walking to 'home' |
| 63 | 2 | 7 | 1 | 35.1 route day 2: day won at 35.1s (day time), still walking to 'home' |
| 8 | 1 | 7 | 1 | 49.1 route day 1: route done, 49.1s (day time) |
| 8 | 2 | 5 | 1 | the rig's limit came first |

No line was standing when a day ended in these ten runs, so the day's end refund is held by the suites and not by a played run.