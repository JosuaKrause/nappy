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
- **The ten left are the late sends and an earlier thought cannot help them.** Seeds 1108, 1129, 1133, 1142, 1179, 1197, 1210, 1252, 1266 and 1279 are the ten whose dog walker is sent 3.0 or 3.4 s after the mark and created just out of her sight down her line (`EventsAhead._send_down_her_line()`). His first glimpse falls at his creation, so the thought cannot go up before the send allows, and partial sight moves nothing there. Each of the ten lands at 33.0 a second. On seed 1129 he is created at 8.1 s, the thought goes up at 8.5 s and his noise is on her 1.6 s later, while she is 2.2 s from the stripes. The limit is 5 and the count is 10.
- **The standing reader is unmoved.** He reads for 2 s, and a thought 0.4 s earlier leaves 218 of 449 over the decay where 227 were.

So candidate 1 alone fails the gate. Not run, since the candidate failed the two readers: the plan's other gates (the instant walkers, day 2, the wall and curb places), the game's twelve windowed runs and the stretch after her landing.

## What it leaves open

Candidate 1 fixes the line follower on the ordinary seeds, so it may be one part of a combined answer with candidate 2 (the dog's stop, with the send moved), which has to answer the late sends. Whether to combine them is the next step's decision. Candidate 3 (the cloud pointing at the crosswalk straight ahead) is untouched.
