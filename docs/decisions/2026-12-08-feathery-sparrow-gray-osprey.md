# feathery-sparrow — Candidate 2, the dog's stop, clears the standing reader and all but ten line-following walks · 2026-12-11

Entry: "His thought gives a player who follows the line time to act" (feathery-sparrow), its candidate 2 of three. The player's words behind the entry: inbox #2066 in velvet-kestrel (a thought bubble that teaches nothing, or something wrong, does not appear or is altered) and inbox #2040 in dappled-hawk (she is not given too much information at once). Candidate 1's result is the record feathery-sparrow-round-stork. Evidence: `docs/evidence/feathery-sparrow-dog-stop-2026-12-11/`, whose README holds the commands and the revisions.

## The definition taken

The entry names candidate 2 only as "the dog's stop, with the send moved". The definition comes from the planners' plan (`docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/plan/plan.md`, "The cure tried"; `plan/discussion/r2-opus.md`, condition 2b; the plan's send-tile table): the first time the whole of the dog is in her view, the dog walker stands, his noise going on, and then walks on; it is a behaviour of the dog walker row on every day (merry-wombat #1841); the send tile is chosen again with the stop. The planners' experiment patch is not in the repository, so the stop is rebuilt from that description (`RouteSpec.stopping_to_look_for()`, read by `EventRouteWalk`; the row's `EventCatalogue.DOG_WALKER_STOP_SECONDS`). A 1.5 s stop with the send at seven tiles reproduces the planners' figure on seeds 1 to 30 (15 of 29 over the decay at 8.8 a second). The plan left the stop's length unrun, so it is swept here.

## The sweep

Seeds 1 to 30, 29 landed walks, walks over the decay (6.0 a second) as the line follower at 1.5 s / as the standing reader at 2 s; each cell is a stop length against a send distance in tiles short of the end of the stall's street:

| Stop \ send | 6 tiles | 7 tiles | 8 tiles |
|---|---|---|---|
| 1.5 s | 29 / 14 | 15 / not run | 0 / 14 |
| 2.0 s | not run | 15 / 0 | 0 / 14 |
| 2.5 s | not run | 15 / 0 | **0 / 0** |

Only the 2.5 s stop with the send at eight tiles clears both readers on seeds 1 to 30, so it is the version measured over 450 seeds. The planners' 1.5 s stop at seven tiles clears neither.

## The gate table

Godot 4.7.2 headless, `tests/probes/walk_thoughts_by_seed.gd`, day 1, 450 seeds (1 to 150, 1000 to 1149, 1150 to 1299), over the walking decay from his thought to her landing:

| Reader | Main | Candidate 2 alone | Candidate 2 with 1 | Limit |
|---|---|---|---|---|
| line-following, 1.5 s: landed / over the decay | 445 / 445 | 445 / 10 | 449 / 10 | 5 |
| standing, 2 s: landed / over the decay | 449 / 227 | 449 / 0 | 449 / 0 | 5 |

The standing reader passes, alone and with candidate 1. The line follower falls from 445 to 10 against a limit of 5, so the gate is not met. The ten are the same in both columns: seeds 1108, 1129, 1133, 1142, 1179, 1197, 1210, 1252, 1266 and 1279. Each lands at 33.0 a second except 1133, at 26.8. They are candidate 1's ten, so candidate 1 adds nothing for them. The two late sends the entry names, 1129 and 1279, stay at 33.0 in every column. Not run, since the gate failed: the plan's other gates (the instant walkers, day 2, the wall and curb places, the stall's thought), the game's twelve windowed runs and the stretch after her landing on seed 6.

## Why the ten stay over

What the evidence folder holds: the `DOGSENT` and `DOGTHOUGHT` lines of the gate outputs and the `REACHPEAK` lines. What it does not hold: the refusal of the send, which was read from a temporary diagnostic in the director that was reverted and is not kept.

- **Late sends (nine of the ten).** From the diagnostic: on seeds 1108 and 1129 `EventDirector._down_the_lessons_street()` is refused by `clear_to_send()` at every retry, since his path from the far end of his street would come through a placed plan's room or a region door, with the search start unchanged. He is created only when she is near enough that the first point out of her sight lies past that obstacle. From the evidence (the `DOGSENT` and `DOGTHOUGHT` lines): the six sends with `late 3.4` (seeds 1108, 1142, 1179, 1197, 1210, 1252) create him 209 px away at 7.1 s, the three with `late 3.8` (1129, 1266, 1279) 281 px away at 8.1 s, and his thought goes up with him 148 or 186 px away. From the planners' figures, not from this evidence: his noise reaches 105 px (the third argument of the row's `FieldSpec` in `EventCatalogue`) and she walks about 92 px a second (`plan/discussion/r1-opus.md` in `docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/`), so a 1.5 s read covers 138 px, which would put a line follower inside his field before she turns, whether he stands or not. The creation second (7.1 s or 8.1 s) is the same at seven and at eight tiles: the mark moves, the creation does not. The diagnostic was read on 1108 and 1129 only; that the other seven behave the same is inferred from their matching `DOGSENT` lines (same creation second and distance within each group) and is not shown. **The cause is a reading open to test, not a settled finding.**
- **Seed 1133 is sent on time** (created at 3.7 s, 349 px away). His thought goes up at 5.9 s with him 160 px away and her 62 px past the stall, so the same arithmetic would hold; it lands at 26.8 a second under the stop and 33.0 on main.
- **Stopping him from his creation instead of from his whole sight would not change the figure**: at 209 px away she would, on that arithmetic, still walk 138 px toward him in 1.5 s. Not run.

## Revisions

- Main: `e1a3b6503`, with no change under `src`, `tests` or `tools` since `9cbbe039c08f8c41de5f3f0d389d182bc35ad5b7`, the commit candidate 1's before-run was measured on.
- Candidate 2 alone: branch `game-feathery-sparrow-dog-stop` at `6065de41ece65f674e9da28c2876edeb8ffb2b6f` (the stop, the 2.5 s and eight-tile version, and the evidence folder). Work in progress, not for merge.
- Candidate 2 with 1: branch `game-feathery-sparrow-dog-stop-with-partial-sight` at `878b9ac0ac130666a4065d77c43a7f3e318e25f1`, the same code plus candidate 1's commit `ed006718b`. Work in progress, not for merge.

## What it leaves open

Candidate 2 clears the standing reader and all but ten line-following walks. The gate is not met. A reading of the ten, open to test: they are a sighting-distance limit (he is 148 to 186 px away at his thought, against a 105 px field taken from the planners' figures), so that no stop and no earlier thought would reach them; it rests on a temporary diagnostic read on two of the ten seeds and the planners' arithmetic. What is open is a mechanism for them, either candidate 3 (the cloud pointing at the crosswalk straight ahead) or a rule for the late sends, and whether a stop that reaches 450 seeds on one reader is worth carrying without it.
