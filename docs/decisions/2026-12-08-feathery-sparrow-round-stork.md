# feathery-sparrow — Candidate 1, his thought at his first partial sight, fails the gate · 2026-12-11

Entry: "His thought gives a player who follows the line time to act" (feathery-sparrow), its candidate 1 of three. The player's words behind the entry: inbox #2066 in velvet-kestrel (a thought bubble that teaches nothing, or something wrong, does not appear or is altered) and inbox #2040 in dappled-hawk (she is not given too much information at once). Evidence: `docs/evidence/feathery-sparrow-partial-sight-2026-12-11/`.

## What was built, and where it is

The dog walker's *cross* goes up at the first of his drawn box in her view (`ThoughtSpec.at_first_glimpse()`, read by `SeenThings._has_come_into_view()`) instead of at the whole of it. The code is on the branch `game-feathery-sparrow-partial-sight` at commit `ed006718b`, a work-in-progress commit that is not for merge; `main` does not hold it.

## What was measured

Godot 4.7.2 headless, `probes/walk_thoughts_by_seed.gd`, day 1, 450 seeds (1 to 150, 1000 to 1149, 1150 to 1299), before on `main` at `9cbbe039c08f8c41de5f3f0d389d182bc35ad5b7` and after on the branch, the entry's two open-gate readers, each over the walking decay (6.0 a second) from his thought to her landing:

| Reader | Landed | Over the decay, before | Over the decay, after | Limit |
|---|---|---|---|---|
| line-following, 1.5 s | 445 | 445 | 10 | 5 |
| standing, 2 s | 449 | 227 | 218 | 5 |

His thought goes up 0.3 s earlier on 223 walks and 0.4 s earlier on 226 of the 450; none changes case.

## Why it fails

- **The line follower's ordinary seeds are fixed.** 435 of the 445 walks that were over the decay on `main` are under it. A thought 0.3 to 0.4 s earlier is time enough for a reader who follows the drawn line while reading for 1.5 s.
- **Nine of the ten left are late sends; one is not.** Read from the `DOGSENT` and `DOGTHOUGHT` lines of `gates/`: seeds 1108, 1142, 1179, 1197, 1210 and 1252 are sent 3.0 s after the mark (created at 7.1 s), and seeds 1129, 1266 and 1279 3.4 s after it (created at 8.1 s), each just out of her sight down her line (`EventsAhead._send_down_her_line()`); his *cross* goes up 0.3 s earlier (7.6 s to 7.3 s) or 0.4 s earlier (8.9 s to 8.5 s), that is 0.2 s or 0.4 s after he is created, and the walk still lands at 33.0 a second. **Seed 1133 is not a late send**: he is sent on time (late 0.0, created at 4.1 s), his thought goes up at 5.9 s before and after (it does not move), and it lands at 33.0 a second in both runs; the logs do not show why, and it is left unexplained. Seed 27 is a late send (3.4 s) whose thought says *keep away*, not *cross*, so it is not among the ten. **Not shown by the logs:** that his first glimpse falls at his creation (no line holds the first-glimpse time), and how long his noise takes to reach her after the thought on any seed, so no figure for that is given. The limit is 5 and the count is 10. Where the thought can go up only 0.2 to 0.4 s after he is created, an earlier thought has little room, and it did not bring any of the nine under the decay.
- **The standing reader is unmoved.** He reads for 2 s, and a thought 0.4 s earlier leaves 218 of 449 over the decay where 227 were.

So candidate 1 alone fails the gate. Not run, since the candidate failed the two readers: the plan's other gates (the instant walkers, day 2, the wall and curb places), the game's twelve windowed runs and the stretch after her landing.

## What it leaves open

Candidate 1 fixes the line follower on the ordinary seeds, so it may be one part of a combined answer with candidate 2 (the dog's stop, with the send moved), which has to answer the nine late sends, and the on-time seed 1133 needs a reading of its own. Whether to combine them is the next step's decision. Candidate 3 (the cloud pointing at the crosswalk straight ahead) is untouched.
