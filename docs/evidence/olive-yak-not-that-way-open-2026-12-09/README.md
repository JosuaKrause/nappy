# olive-yak step 3: "not that way" only where that way is open and the box she turns in is quiet, 2026-12-09

**Claim.** After this change the thought "That's loud. Let's not go that way." is said only of a thing that stands on the tiles of the street straight on, with that street open to her tile by tile up to it (or the thing itself what shuts it), whose noise at the top of its beat is no more than the walking decay (6.0 a second) everywhere on the junction box where her route's line turns off that street, and only once the thing has been sorted for 1.2 s. On day 1's 450 seeds it is said on no walk (main: 230); none stands under 2 s; day 2's loud crash in the route's mouth keeps it (419 of 450 walks, the same seeds as before the box test, at all three places and both readers). The signed plan is `plan/plan.md` (the joint plan of Fable and Opus, "not-that-way-forks"), on top of step 3 of the olive-yak plan and step 2's record (`tools/decisions.sh feathery-sparrow`); the box test is the planners' ruling on seed 1001 (`plan/ruling-1001.md` in this folder, with Fable's six conditions), built as its experiment patch measured it.

**What the runs are today.** The gate runs under `gates/` are of the code of the olive-yak step 3 pull request, which reached main as 62897a18c. They no longer match main: against runs of 648fb22c4, 419 of the 450 day-1 line walks say other thoughts and none is identical: 390 of the 419 differ only in the man shouting's thought (its "between the bursts" case is gone), 29 in another thought, and the other 31 walks differ only in seconds, and the stall gate "we're fine" standing 3.8 s or more, 407 on main at the time, reads 325 on main now, because 98 walks stand 3.7 s: a gate that reads failed with no real change. The folder is the evidence of its own step and is not a baseline for the code of today; `docs/evidence/curly-llama-design-2026-12-11/` counts against runs of 648fb22c4 instead. The tables below are as measured at 62897a18c.

**Limits.** Seeds 1 to 150 and 1000 to 1299 only (each range run apart), the probe's three walkers, three places on her sidewalk, two readers; the probe's crowd is off. The game runs and bursts are one machine, one run each, her walk replayed from the probe's trail (bearings rounded to whole degrees: a fractional bearing makes the rig drop the walk), so the thought times in a burst differ by a tenth or two from the probe's. The game runs and bursts below are from before the box test (the code of the commit "The 1.2 s wait is named in the header and EVENTS.md"); the box test only takes a "not that way" away and adds none, and the probe's gates were run again on its code. The 1.2 s wait has no margin: 1.0 s flashed a "not that way" for 0.1 s on seed 65 at the wall (see below); a longer wait would take the day 2 crash on more seeds (1201 already loses it).

**Revisions.** The probe runs on the ruling's code are of branch game-not-that-way-open at 87972ca59 (the box test is in 53b573aaf, the hint watchers' fixture in 87972ca59). Main for the "before": c630d17fc, a detached checkout.

## Commands

- Probe, one Godot at a time, per range: `GLOW_DAY=<1|2> [GLOW_ASIDE=18 (wall) | -18 (curb)] [GLOW_REACT=1.0] GLOW_MODES=LINE|CROSSING,HIS GLOW_SEEDS=a:b tools/test.sh probes/dotted_hare_glow_cross.gd` (that probe has been removed; its successor is `tests/probes/walk_thoughts_by_seed.gd`, which takes `WALK_DAY`, `WALK_ASIDE`, `WALK_REACT`, `WALK_MODES` and `WALK_SEEDS` for the `GLOW_` variables of the same names, and the lines it prints are not shown to match those named here); the lines it prints (DOGSENT, DOGTHOUGHT, SHOWS, TEXT, SAID, NOTTHATWAY, REACHPEAK, FIRSTASK, BLOCKED, PICTURES) are kept in `gates/ruling-1001/d<day>-<place>-<instant|react>-<line|xh>-<range>.txt.gz` (ruling's code; xh is CROSSING and HIS together; react is the 1.0 s reader) and, from before the box test, in `gates/<place>-<reader>-<walkers>-<range>.txt`. The place is the middle of her sidewalk (mid), 18 px toward the wall (wall), 18 px toward the curb (curb).
- **Recounting the gates from this folder:** `node recount.js <day> <LINE|CROSSING|HIS> <files>` prints every number of the tables below as one key (its header says which key is which row): e.g. `node recount.js 1 LINE gates/ruling-1001/d1-mid-instant-line-*.txt.gz`, and `node recount.js 2 LINE gates/ruling-1001/d2-mid-instant-line-*.txt.gz` for day 2's crash. `tally.js` is Opus's counting of step 2's plan (the dog walker's *cross*, *keep away* and the not-that-way rows); `recount.js` counts those rows the same way and the rest.
- `gates/wait-1.0s/`: the runs at the first wait, 1.0 s, kept for the finding that moved it to 1.2 s (wall-instant-1-150 holds seed 65).
- Game runs: the twelve of the olive-yak audit (`game-runs-fable.txt` there): `tools/shot.sh out.png <secs+3> --seed S --day D --walk W --player-view --no-save`, then `grep "thought bubble" run.log`. `game-runs-before.txt` is main, `game-runs-after.txt` the branch.
- Bursts: `bursts/<before|after>-<name>/command.txt` (windowed, --player-view, --no-save, --press snapshot_burst <t>), `sheet-every-third-frame.jpg` (12 of the burst's 36 frames), `burst.json` (frame times), `cues.txt` (the run log's thought and crossing lines).

## Gates (the plan's and the ruling's), 450 seeds, ruling's code

Mid place, instant reader (LINE / CROSSING / HIS walkers):

| Gate | Plan | Measured |
|---|---|---|
| "Not that way" walks, day 1 | ruling: 0 | 0 / 0 / 0 (before the box test 9 / 9 / 3, main 230: seeds 148, 1001, 1099, 1130, 1163, 1196, 1217, 1265, 1288 and, for HIS, 1196, 1265, 1288; exactly those walks change, and only by losing that thought) |
| A "not that way" thought up under 1 s / under 2 s | 0 | 0 / 0 on every run at every place and reader, both days |
| Stall's "we're fine" / standing 3.8 s or more | 428 / 407 on main | 430 / 423 |
| First thought not the stall's | at most 22 | 20 |
| His *cross* said | at least 440 | 445 (keep away on 27, 1129, 1133, 1266, 1279: 1129 and 1279 are the plan's two) |
| Back over the street she crossed; stall first asker; *keep away* straight after his *cross*; two texts | 0 | 0 |
| A sidewalk-is-blocked thought before his | at most 5 | 0 |
| REACHPEAK over 6 a second, instant | his street at most 2, hers at most 6 | 0 (HIS) / 4 (CROSSING: 1110, 1114, 1118, 1163) |
| REACHPEAK over 6 a second, 1.0 s reader | at most 8 | 6 on both: 1108, 1142, 1179, 1197, 1210, 1252 (main 8) |
| Seeds 2, 17, 18, 82, 134 | pass | pass |
| Man shouting *cross* | at most 6 | 5 / 4 / 8 (see Findings) |
| Leaf blower *cross* (walks) | listed | 33 on the line walker |
| Delivery van "quiet" | listed | 46, 138, 1108 (LINE) |
| Day 2 crash "not that way" (line walker) | at least 419 | 419, the same seeds as before the box test (1163 gained, 1201 lost against main; main 419) |
| Day 2 "not that way" of anything but the crash | none (ruling) | none: the nine cafe table and market stall walks of the ruling (seeds 26, 42, 147, 1027, 1051, 1151, 1189, 1219, 1232) are gone |

The same gates at the other places and readers, all with "not that way" on 0 day-1 walks for every walker, none under 1 s or 2 s, no back-turn, no stall-first, no two texts, and every other count as before the box test:

- Wall, instant: stall "we're fine" 431, standing 3.8 s or more 422, his *cross* 448 (keep away 27, 1266); curb, instant: stall 431 (423), his *cross* 444 (keep away 121, 1078, 1087, 1133, 1159, 1164, which are main's own curb list).
- One-second reader, day 1: stall 430 / 431 / 431 at mid / wall / curb, his *cross* 445 / 448 / 444; REACHPEAK over 6 at mid 1108, 1142, 1179, 1197, 1210, 1252; at the wall 44, 1108, 1129, 1133, 1142, 1179, 1197, 1210, 1252, 1279 (a subset of main's list); at the curb 44, 1108, 1142, 1179, 1197, 1210, 1252.
- Day 2 crash "not that way": 419 at mid, wall and curb, with the instant and the one-second readers.

## Findings, reported not hidden

- **1.0 s flashed once.** At the wall, instant reader, the first wait (1.0 s) put the cafe tables' "not that way" up on seed 65 for 0.1 s before the dog walker's thought took its place. The plan's gate 2 sends the wait to 1.2 s; at 1.2 s every run in this folder has no thought under 2 s. With the box test there is none to flash on day 1.
- **Seed 1001** said "not that way" of the cafe tables at 11.7 s: the tables stand on the open street straight on and her route turns off, but they stand a tile or two inside the cross street's mouth, and the corner she rounds on her own route lands up to 10.2 a second of their noise on her (a market stall: 11.9), over the walking decay for 0.4 to 0.5 s, so keeping to the route is the way into the noise and the thought is not true. The same shape holds on all nine day-1 walks and nine day-2 walks the box test removes. On those eighteen walks no thought names the thing now, and it still lands on her; a thought for a thing whose noise reaches the box she turns in is a separate entry. Day 2's crash stands 8.5 tiles past the corner and is 0.0 on the whole box, so it keeps its thought.
- **Man shouting, HIS and crossing walkers.** His *cross* is on more seeds than the plan's limit of 6 on some runs. Instant reader: line walker 5 everywhere (58, 119, 129, 140, 1111); crossing walker 4 at mid and wall (58, 82, 140, 1172), 6 at the curb (58, 82, 129, 140, 1111, 1172); HIS walker 8 at all three places (58, 67, 84, 119, 129, 140, 1111, 1172). One-second reader: line walker 5; crossing walker 5 at mid (58, 67, 82, 140, 1172), 4 at the wall (67, 82, 140, 1172), 7 at the curb (58, 67, 82, 129, 140, 1111, 1172); HIS walker 7 at mid (58, 67, 84, 129, 140, 1111, 1172), 6 at the wall (67, 84, 129, 140, 1111, 1172), 7 at the curb (58, 67, 84, 129, 140, 1111, 1172). Seeds 58, 67, 84 and 1172 are new against main's HIS walker (main: his *cross* on 119, 129, 140, 1111 and his *not that way* on 6). **Why:** part (a) sorts a thing against her own sidewalk while she stands on a street's sidewalk tile, and the HIS and crossing walkers walk the sidewalk off the line's side; on seed 67 she walks the west sidewalk (column 56), he stands at (53, 98) on the cross street, and *cross* sends her back to the line's side, which is true. The plan's limit of 6 is read as the line walker's (the forks plan's table is headed "450 line walks"), and the player judges the rest with the review item `docs/review/2026-12-08-feathery-sparrow.md`, whose question about the man shouting from either sidewalk now has this answer.
- **Day 2 has no crossing-walker runs.** The probe leaves the line only once the dog walker's *cross* goes up, and day 2's 450 line walks have no dog walker thought at all, so the crossing and HIS walkers are the line walker by construction there (a rerun of day 2 seeds 1 to 12 with `GLOW_MODES=CROSSING,HIS` prints SHOWS lines identical to the line walker's). The ruling's gates 1 and 3 on both crossing walkers are day 1's.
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