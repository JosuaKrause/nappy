# olive-yak step 3: "not that way" only where that way is open, 2026-12-09

**Claim.** After this change the thought "That's loud. Let's not go that way." is said only of a thing that stands on the tiles of the street straight on, with that street open to her tile by tile up to it (or the thing itself what shuts it), and only once the thing has been sorted for 1.2 s. On day 1's 450 seeds it is said on 9 walks (main: 230); none stands under 2 s; day 2's loud crash in the route's mouth keeps it (419 of 450 walks). The signed plan is `plan/plan.md` (the joint plan of Fable and Opus, "not-that-way-forks"), on top of step 3 of the olive-yak plan and step 2's record (`tools/decisions.sh feathery-sparrow`).

**Limits.** Seeds 1 to 150 and 1000 to 1299 only (each range run apart), the probe's three walkers, three places on her sidewalk, two readers; the probe's crowd is off. The game runs and bursts are one machine, one run each, her walk replayed from the probe's trail (bearings rounded to whole degrees: a fractional bearing makes the rig drop the walk), so the thought times in a burst differ by a tenth or two from the probe's. The 1.2 s wait has no margin: 1.0 s flashed a "not that way" for 0.1 s on seed 65 at the wall (see below); a longer wait would take the day 2 crash on more seeds (1201 already loses it).

**Revisions.** Code: branch game-not-that-way-open at 7fdfdc020 (the commit "The 1.2 s wait is named in the header and EVENTS.md"; the commits after it change documents only). Main for the "before": c630d17fc, a detached checkout.

## Commands

- Probe, one Godot at a time, per range: `GLOW_DAY=<1|2> [GLOW_ASIDE=18 (wall) | -18 (curb)] [GLOW_REACT=1.0] GLOW_MODES=LINE|CROSSING,HIS GLOW_SEEDS=a:b tools/test.sh probes/dotted_hare_glow_cross.gd`; `gates/<place>-<reader>-<walkers>-<range>.txt` are the probe's lines (DOGSENT, SHOWS, TEXT, SAID, NOTTHATWAY, REACHPEAK, FIRSTASK, BLOCKED, PICTURES), counted by tally.js (the dog-walker-stall-rethink designs folder). The place is the middle of her sidewalk (mid), 18 px toward the wall (wall), 18 px toward the curb (curb).
- `gates/wait-1.0s/`: the runs at the first wait, 1.0 s, kept for the finding that moved it to 1.2 s (wall-instant-1-150 holds seed 65).
- Game runs: the twelve of the olive-yak audit (`game-runs-fable.txt` there): `tools/shot.sh out.png <secs+3> --seed S --day D --walk W --player-view --no-save`, then `grep "thought bubble" run.log`. `game-runs-before.txt` is main, `game-runs-after.txt` the branch.
- Bursts: `bursts/<before|after>-<name>/command.txt` (windowed, --player-view, --no-save, --press snapshot_burst <t>), `sheet-every-third-frame.jpg` (12 of the burst's 36 frames), `burst.json` (frame times), `cues.txt` (the run log's thought and crossing lines).

## Gates (the plan's), mid place, instant reader (LINE / CROSSING / HIS walkers), 450 seeds

| Gate | Plan | Measured |
|---|---|---|
| "Not that way" walks | few | 9 / 9 / 3 (main 230): seeds 148, 1001, 1099, 1130, 1163, 1196, 1217, 1265, 1288 (HIS: 1196, 1265, 1288) |
| A "not that way" thought up under 1 s / under 2 s | 0 | 0 / 0 on every run at every place |
| Stall's "we're fine" / standing 3.8 s or more | 428 / 407 on main | 430 / 423 |
| First thought not the stall's | at most 22 | 20 |
| His *cross* said | at least 440 | 445 (keep away on 27, 1129, 1133, 1266, 1279: 1129 and 1279 are the plan's two) |
| Back over the street she crossed; stall first asker; *keep away* straight after his *cross*; two texts | 0 | 0 |
| A sidewalk-is-blocked thought before his | at most 5 | 0 |
| REACHPEAK over 6 a second, instant | his street at most 2, hers at most 6 | 0 (HIS) / 4 (CROSSING: 1110, 1114, 1118, 1163) |
| REACHPEAK over 6 a second, 1.0 s reader | at most 8 | 6 on both: 1108, 1142, 1179, 1197, 1210, 1252 (main 8) |
| Seeds 2, 17, 18, 82, 134 | pass | pass |
| Man shouting *cross* | at most 6 | 5 / 4 / 8 (see Findings) |
| Leaf blower *cross* (walks) | listed | 33 / 39 / 63 |
| Delivery van "quiet" | listed | 46, 138, 1108 (CROSSING 46, 1108) |
| Day 2 crash "not that way" (line walker) | at least 419 | 419 (1163 gained, 1201 lost; main 419) |

The same gates at the other places and reader: wall instant, 450 seeds: "not that way" 9 / 11 / 5 walks, stall "we're fine" 431, standing 3.8 s or more 422, his *cross* 448 (keep away 27, 1266), REACHPEAK over 4 (CROSSING), flash 0, under 2 s 0. Curb instant: 9 / 9 / 3 walks, his *cross* 444 (keep away 121, 1078, 1087, 1133, 1159, 1164, which are main's own curb list), flash 0. One-second reader at wall, mid and curb: flash 0, under 2 s 0, no back-turn, no stall-first, no two texts, REACHPEAK over at most the seeds main has (wall: 44, 1108, 1129, 1133, 1142, 1179, 1197, 1210, 1252, 1279, a subset of main's list; main ran no HIS walker there).

## Findings, reported not hidden

- **1.0 s flashed once.** At the wall, instant reader, the first wait (1.0 s) put the cafe tables' "not that way" up on seed 65 for 0.1 s before the dog walker's thought took its place. The plan's gate 2 sends the wait to 1.2 s; at 1.2 s every run in this folder has no thought under 2 s.
- **Seed 1001** says "not that way" of the cafe tables at 11.7 s (line and crossing walkers; standing 4.0 s, not replaced): the tables stand on the open street straight on and her way turns off, so it is a true lesson, and it takes the place of main's leaf blower thought there.
- **Man shouting, HIS walker.** His *cross* is on 8 seeds against the limit of 6 (58, 67, 84, 119, 129, 140, 1111, 1172); main's HIS walker had his *cross* on 119, 129, 140, 1111 and his *not that way* on 6. Seeds 58, 67, 84 and 1172 are new. The line walker's count is 5 and the plan's limit of 6 is read as the line walker's. The four new seeds are the walker crossing his street where he is *between* in main; I found no list for it in the plan, so it is put to the reviewer.
- **Day 2, seed 1201** no longer says "not that way" of the crash: the crash is first sorted at 6.5 s, 1.2 s later is 7.7 s, and the food cart's *fine, with room* thought, up since 6.4 s, holds the bubble (its replacement rule). At 1.0 s it said it. The count stays at 419 because 1163 gains it.
- **Seed 56, first three seconds, burst.** The leaf blower's thought is "cross" at 1.8 s (main: "not that way"); in the replayed walk she steps into the road at 2.7 s and the thought's text goes obsolete after 0.53 s. The sheet shows the cloud and the line "That's loud. Let's cross at the crosswalk." beside the stall's scenery; the glow explanation follows.
- **Delivery van "quiet"** on 46, 138 and 1108 (the van is in sight, not loud enough to say anything): no thought of it, true: the plan's listed seeds.

## The game runs (twelve, days 1 and 2, six seeds)

Day 1: main says "not that way" on 4400 (leaf blower), 5152 (market stall), 71717 (market stall, leaf blower, cafe tables), 5165 (market stall, cafe tables); the branch says it on none. On 5152 the stall now says "cross" at 1.1 s (it is across the street while she is on its side), then the dog walker's "cross", on 71717 and 5165 the stall's "fine, far", then the dog walker's. Day 2 keeps the crash thought on all six seeds, and loses the leaf blower and the cafe tables beyond sealed mouths on 5165.

## Bursts

| Seed | Burst from | Before (main) | After (branch) |
|---|---|---|---|
| 2 | 4.6 s | cafe tables "not that way" for 0.17 s at 4.9 s, then the dog walker's "cross" | the dog walker's "cross" at 5.1 s alone |
| 102 | 5.8 s | the stall's thought then the dog walker's "cross" at 6.5 s; cafe tables "not that way" at 11.7 s | the same, no cafe tables thought |
| 56 | 0.2 s | leaf blower "not that way" at 1.8 s | leaf blower "cross" at 1.8 s |
| 3 | 9.8 s | leaf blower "keep away" at 9.9 s | leaf blower "cross" at 9.9 s |
| day 2 seed 1 | 6.8 s | the crash "not that way" at 6.8 s | the crash "not that way" at 6.9 s (kept) |
