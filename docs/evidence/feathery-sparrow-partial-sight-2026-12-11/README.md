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

His thought goes up 0.3 s earlier on 223 walks and 0.4 s earlier on 226 of the 450 (none changes case; one does not move). The ten walks over the decay for the 1.5 s reader, each at 33.0 a second, are seeds 1108, 1129, 1133, 1142, 1179, 1197, 1210, 1252, 1266 and 1279: the ten whose dog walker is sent late after the mark (3.0 or 3.4 s), created just out of her sight down her line, so his first glimpse falls at his creation and the thought cannot go up earlier than the send allows. On seed 1129 he is created at 8.1 s, the thought goes up at 8.5 s (8.9 s before) and his noise is on her 1.6 s after it, while she is 2.2 s from the stripes. The standing reader reads for 2 s and is unmoved by a thought 0.4 s earlier.
