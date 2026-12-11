# feathery-sparrow: his thought at his first partial sight, measured

Evidence of the failed first candidate of the entry "His thought gives a player who follows the line time to act" (feathery-sparrow): the dog walker's *cross* goes up at the first of his drawn box in her view (`ThoughtSpec.at_first_glimpse()`, read by `SeenThings._has_come_into_view()`) instead of at the whole of it.

**It proves** the gate counts of the entry's two readers, before and after, over 450 seeds of day 1 (1 to 150, 1000 to 1149, 1150 to 1299, each range apart): the line-following reader at 1.5 s (`WALK_MODES=HIS WALK_REACT=1.5`) and the standing reader at 2 s (`WALK_MODES=HIS WALK_STAND=1 WALK_REACT=2.0`), each over the walking decay (6.0 a second) from his thought to her landing (the `REACHPEAK` lines). **It does not prove** the plan's other gates (the instant walkers, day 2, the wall and curb places), the game's twelve windowed runs or the stretch after her landing: the candidate failed the two readers and the other runs were not made.

## How it was made

Godot 4.7.2 headless, one process at a time, `tools/test.sh probes/walk_thoughts_by_seed.gd` with `WALK_SEEDS=<range>` and the reader's environment. `before/` is `main` at `9cbbe039c08f8c41de5f3f0d389d182bc35ad5b7` in a detached checkout; `after/` is this branch, the same commit plus the candidate. Each file holds the probe's `SHOWS`, `DOGTHOUGHT`, `DOGSENT`, `REACHPEAK`, `HELD`, `TEXT` and `DOGSENTSUMMARY` lines of a range, gzipped.

## What it shows

| Reader | Landed | Over the decay, before | Over the decay, after | Limit |
|---|---|---|---|---|
| line-following, 1.5 s | 445 | 445 | 10 | 5 |
| standing, 2 s | 449 | 227 | 218 | 5 |

His thought goes up 0.3 s earlier on 223 walks and 0.4 s earlier on 226 of the 450 (none changes case; one does not move). The ten walks over the decay for the 1.5 s reader, each at 33.0 a second, are seeds 1108, 1129, 1133, 1142, 1179, 1197, 1210, 1252, 1266 and 1279. Nine of the ten are late sends and one is not (read from the `DOGSENT` and `DOGTHOUGHT` lines of `gates/`). Seeds 1108, 1142, 1179, 1197, 1210 and 1252 are sent 3.0 s after the mark (created at 7.1 s), and seeds 1129, 1266 and 1279 3.4 s after it (created at 8.1 s), each just out of her sight down her line (`EventsAhead._send_down_her_line()`); his *cross* goes up 0.3 s earlier (7.6 s to 7.3 s) or 0.4 s earlier (8.9 s to 8.5 s), that is 0.2 s or 0.4 s after he is created, and the walk still lands at 33.0 a second. **Seed 1133 is not a late send**: he is sent on time (late 0.0, created at 4.1 s), his thought goes up at 5.9 s before and after (it does not move), and it lands at 33.0 a second in both runs; the logs do not show why, and it is left unexplained. Seed 27 is a late send (3.4 s) whose thought says *keep away*, not *cross*, so it is not among the ten. **Not shown by the logs:** that his first glimpse falls at his creation (no line holds the first-glimpse time), and how long his noise takes to reach her after the thought on any seed, so no figure for that is given. The standing reader reads for 2 s and is unmoved by a thought 0.4 s earlier.
