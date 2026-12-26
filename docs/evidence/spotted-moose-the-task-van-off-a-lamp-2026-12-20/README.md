# The task van keeps off a lamp's foot

**Claim.** Day 7's task van, which the resistance's director stands by itself and the red arrow leads
her to, no longer stands over the foot of a crossing's lamp. On a sweep of 120 generated cities (seeds
7000 to 7119, days 6 and 7), 3 city-days had the van's body across a foot; all 3 move to another sidewalk
tile and the other 237 draw exactly what they drew, with no task lost. **Limits.** Two stills of one
seed, one route, one build each; they show that seed's van, not the sweep. The "before" is this
branch's code with the director's question switched off, not an earlier commit. The numbers are the
probe's, over those seeds only.

- `before-the-lamp-through-the-van.png`: seed 7078, day 7, `--route mark,task`, the instant she arrives at
  the task: the lamp's shaft rises through the van's roof with the arrow on it.
- `after-the-van-off-the-lamp.png`: the same command with the question on. The route is timed in game
  seconds and the task is drawn from a different tile, so she walks a different street and arrives
  at a different place; the van stands on a sidewalk with no lamp under it.
- `probe-summary.txt`: what `tests/probes/spotted_moose_task_lamps.gd` printed: which rows have a body
  at all, the three city-days that moved, the totals, and how many tiles each standing row would reach a
  foot from.

**Command (stills).** `tools/record.sh --out NAME.mp4 -- --route mark,task --seed 7078 --day 7
--invincible`, then the last frame of the clip (`ffmpeg -ss 16 -i NAME.mp4 -frames:v 1 x.png`); the clips
themselves are not kept. **Command (sweep).** `tools/test.sh probes/spotted_moose_task_lamps.gd`.

**Source revision.** The code is commit 1933f5741cea395970018f912112a7d9aaf91201 on the branch of pull
request 2469 (`refs/pull/2469/head`). The "before" run had the line of `_stands_over_a_foot()` that
asks the rule replaced by `false`, in the worktree and not committed.

**Retained and why.** The two stills (the claim), the probe's summary (the totals and the three moved
cities). Everything else the runs wrote (logs, the clips, the 240 lines of the sweep) stays in scratch.

Footprint: 4 files, this README included.
