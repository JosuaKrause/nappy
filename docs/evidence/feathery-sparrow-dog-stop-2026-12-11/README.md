# feathery-sparrow: the dog's stop with the send moved, measured alone and with candidate 1

Evidence of the failed second candidate of the entry "His thought gives a player who follows the line time to act" (feathery-sparrow): every dog walker's dog stops to look at the pram the first time the whole of him is in her view, and the lesson's dog walker is sent earlier.

**What candidate 2 is.** The README of the entry names it only as "the dog's stop, with the send moved". The planners' text defines it (`docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/plan/plan.md`, "The cure tried"; `plan/discussion/r2-opus.md`, condition 2b; the plan's send-tile table): the first time he is wholly in her view the dog walker stands, his noise going on, and then walks on; it is a behaviour of the dog walker row on every day (merry-wombat #1841); the send tile is chosen again with the stop (6, 7 and 8 tiles short of the end of the stall's street; seven is the build's). The planners' stop was 1.5 s and the experiment patch is not in the repository, so the stop is rebuilt from that description (`RouteSpec.stopping_to_look_for()`, read by `EventRouteWalk`, the row's `EventCatalogue.DOG_WALKER_STOP_SECONDS`); a stop of 1.5 s at seven tiles reproduces the planners' number on seeds 1 to 30 (15 of 29 over the decay at 8.8 a second). The stop's length is swept here, which the plan left unrun.

**It proves** the gate counts of the entry's two readers, over 450 seeds of day 1 (1 to 150, 1000 to 1149, 1150 to 1299, each range apart), for the stop of 2.5 s with the send at eight tiles, alone and with candidate 1. **It does not prove** the plan's other gates (the instant walkers, day 2, the wall and curb places, gate 3a's stand of the stall's thought), the game's twelve windowed runs or the stretch after her landing on seed 6: the candidate failed the gate and none of those were run.

## What it shows

Godot 4.7.2 headless, `tests/probes/walk_thoughts_by_seed.gd`, the walking decay 6.0 a second, from his thought to her landing (the `REACHPEAK` lines):

| Reader | Main (candidate 1's `before/`) | 2 alone | 2 with 1 | Limit |
|---|---|---|---|---|
| line-following, 1.5 s: walks landed / over the decay | 445 / 445 | 445 / **10** | 449 / **10** | 5 |
| standing, 2 s: walks landed / over the decay | 449 / 227 | 449 / **0** | 449 / **0** | 5 |

The ten walks over the decay for the line follower are the same ten in both columns, each at 33.0 a second but seed 1133 (26.8): seeds 1108, 1129, 1133, 1142, 1179, 1197, 1210, 1252, 1266, 1279. They are candidate 1's ten: nine late sends and seed 1133. The late-send seeds the entry names, 1129 and 1279, stay at 33.0 a second in every column.

The sweep behind the pick (`sweep-seeds-1-30.txt`: the `REACHPEAK` lines of each run), seeds 1 to 30, 29 landed walks, walks over the decay as line follower at 1.5 s / as standing reader at 2 s:

| Stop \ send | 6 tiles | 7 tiles | 8 tiles |
|---|---|---|---|
| 1.5 s | 29 / 14 | 15 / not run | 0 / 14 |
| 2.0 s | not run | 15 / 0 | 0 / 14 |
| 2.5 s | not run | 15 / 0 | **0 / 0** |

2.5 s at eight tiles is the only cell that clears both readers on seeds 1 to 30 and is the one measured over 450 seeds. For reference, the plan's table (the one-second reader, no stop, on seeds 1 to 30) has his-street reader over the decay on 14 of 29 when sent at eight tiles and on none at seven; the 1.5 s line follower on main is over on 29 of 29 at seven.

## Why the ten stay over

- **The stop and the send reach every ordinary seed and the standing reader.** On seeds 1 to 150 the line follower is over the decay on none, as is the standing reader on every range.
- **A late send is created where the room test leaves him, and no send tile or stop moves that.** Read from a temporary diagnostic in the director (reverted, not kept): on seeds 1108 and 1129 `EventDirector._down_the_lessons_street()` is refused at every retry by `clear_to_send()` (his path from the far end of his street would come through a placed plan's room or a region door) with the search start unchanged, until she is near enough that the first point out of her sight lies past it. He is then created 209 px (`late 3.4` in `DOGSENT`, seeds 1108, 1142, 1179, 1197, 1210, 1252) or 281 px (`late 3.8`, seeds 1129, 1266, 1279) away, and his thought, at his whole sight, goes up with him 148 or 186 px away (`DOGSENT`, `DOGTHOUGHT`). That is what the logs show. The reading built on it is the planners' arithmetic, not a measurement here: his noise reaches 105 px (the third argument of the row's `FieldSpec`, `EventCatalogue`), and she walks about 92 px a second (`plan/discussion/r1-opus.md` of the planners' evidence folder), so a 1.5 s read covers 138 px, which would put her inside his field before she turns, whether he stands or not. The diagnostic was read on seeds 1108 and 1129 only; the cause is a reading open to test. The creation second (7.1 s or 8.1 s) is the same at seven and at eight tiles: the mark moves, the creation does not.
- **Seed 1133 is sent on time** (created at 3.7 s, 349 px away) and his thought goes up at 5.9 s with him 160 px away and her 62 px past the stall, so the same arithmetic would hold; it lands at 26.8 a second under the stop (33.0 on main).
- **Stopping him from his creation instead of from his whole sight would, on that arithmetic, not change the figure**: at 209 px away she would still walk 138 px toward him in 1.5 s. Not run.

## Revisions and commands

- Main: `e1a3b6503` (no code change since `9cbbe039c08f8c41de5f3f0d389d182bc35ad5b7`, the commit candidate 1's `before/` was measured on; `git diff 9cbbe039c e1a3b6503 -- src tests tools` is empty).
- Candidate 2 alone: branch `game-feathery-sparrow-dog-stop` at the commit that adds this folder; its code is the two commits before it (the stop, then the stop's 2.5 s and the send at eight tiles).
- Candidate 2 with 1: branch `game-feathery-sparrow-dog-stop-with-partial-sight`, the same two commits and candidate 1's commit `ed006718b` cherry-picked on them.
- Each file: `WALK_SEEDS=<a:b> WALK_MODES=HIS WALK_REACT=1.5 tools/test.sh probes/walk_thoughts_by_seed.gd > <scratch>/his1.5-<a>-<b>.txt` for the line follower, and `WALK_MODES=HIS WALK_STAND=1 WALK_REACT=2.0` for the standing reader, one Godot at a time. `gates/alone/` and `gates/with-candidate-1/` hold each range's whole output, gzipped. The counts are the `REACHPEAK` lines over 6.0.
- The `before/` column is `docs/evidence/feathery-sparrow-partial-sight-2026-12-11/gates/before/`.

Footprint: 14 files (12 gzipped gate outputs, the sweep and this README).
