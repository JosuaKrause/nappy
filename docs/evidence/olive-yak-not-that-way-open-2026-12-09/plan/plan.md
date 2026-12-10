# "Not that way" only where that way is open: the joint plan for the two forks (a change to step 3 of the olive-yak plan)

Planners: Fable and Opus. Drafted by Fable from `design-fable.md`, `plan-opus.md`, `discussion/r1-fable.md` and `discussion/r1-opus.md`; Opus signs. For the builder of branch `game-not-that-way-open` (WIP 5f0f88bdd), the queue entry "Not that way only where that way is open" of olive-yak. It changes step 3 of `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/plan.md` as the feathery-sparrow plan already changed it. The player's words held to: one true lesson a thought, the next does not undo it (inbox #2066 in velvet-kestrel); the lessons and their order (gentle-owl #1253); not too much at once (inbox #2040 in dappled-hawk); few bubbles (curly-moose #819); no aid only the tutorial has (merry-wombat #1841). **Nothing here goes to the board:** no pick overturns the player's words.

Measured with `tests/probes/dotted_hare_glow_cross.gd`, seeds 1 to 150 and 1000 to 1299 (450), the line walker at the middle of her sidewalk unless said. Names used here and found nowhere in the repo:
- **main**: step 2's head, `docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/gates/send-in-view/mid-instant-*` and `day2-line-*`.
- **the WIP**: the builder's run of 5f0f88bdd, `/tmp/after/v4-*`.
- **H2**: Opus's run of the tile fix, the wait, part (e) and part (a) as "her tile is sidewalk, and the thing's place has a far side", 450 seeds day 1 and day 2 (`probe-opus/H2-*`).
- **R1**: the same with part (a) as "her tile is a sidewalk tile of a street" and no far-side test, 25 seeds (`probe-opus/R1-corridor-nofarside-d1-some.txt`).
- **the flash**: a *not that way* thought ("That's loud. Let's not go that way.") replaced by another before it has stood a second, on day 1 by the dog walker's "That's loud. Let's cross at the crosswalk."
The patches are evidence and not code to ship (`probe-opus/experiments.patch`, `probe-fable/experiments.patch`).

## What is built, in one paragraph

Part (b) of the WIP stays. Four parts join it, all in `src/player/hints`, every day alike: **(c)** `OpenStreet` asks whole tiles; **(d)** a thing sorted *not that way* is offered only a second after it was first sorted; **(e)** *not that way* needs the thing on the tiles of the street straight on; **(a)** "sorted where she stands" holds only while she stands on a sidewalk tile of a street. Step 2's part (g) (a thought that asks a move replaces a standing *not that way* at once) stays, and the dog walker's send does not move.

## The four facts

1. **`OpenStreet` on the WIP answers by her place within a tile.** It samples the street in 32 px steps from her exact place and 12 offsets across. On seed 102 the cafe tables beyond a shut tile read open on 2 looks of 5. Asked tile by tile, 22 of the WIP's 56 *not that way* walks go, 11 of them flashes (`probe-opus/C-tiles-d1-differing.txt`).
2. **The other 21 flashes are true, and nothing in view predicts them.** The thing on the street straight on is sorted 0.2 to 1.0 s before the dog walker's thought; on the walks of 0.6 s and more none of him is in view yet (`probe-fable/dbg-wip-seeds.txt`; `probe-opus/F-waitpartly-*`: holding the thought while a thing is coming into view leaves 5).
3. **A thing is *not that way* for well under a second.** Day 2 seed 1's crash is that case from 7.0 to 7.4 s. A wait counted from the case removes the day's lesson: 0 of 300 walks at 1.0 s (`probe-opus/E-d2-*`), 0 of 60 at 1.5 s (`probe-fable/d2-wiplanes-dwell1.5-1:60.txt`).
4. **Part (a) on the WIP reads a line with no sidewalk under it.** At her door's junction a leaf blower, pigeons or the man shouting down a side street are sorted against "her sidewalk straight on" while she is in the box or on its corner, and whichever case the look lands on speaks before lesson (2)'s market stall (67, 1057, 56, 1066, 1090).

## The crossed concessions, settled

**Part (a)'s form: she stands on a sidewalk tile of a street; no far-side test.** That is R1, the one form measured as a whole.
- Against H2's bare sidewalk tile: R1 puts the stall's "Loud, but across the street. We're fine." first again on 56, 1066 and 1079, and his thought back to 6.6 s on 56 and 1079 (H2: 7.4 and 7.1). H2 says "Let's cross at the crosswalk" at 2.0 s on 56 and 1066 of a leaf blower at tile (85, 93) while she is at (84, 88), turning onto the row she walks to column 99; its case reads none, *keep away*, *cross*, none, *keep away* within a second, and main says nothing of it. That is a false thought before lesson (2), and the player's order outranks what it buys.
- What it costs, measured: of the 13 sampled walks where H2 has a true *cross* of a leaf blower at the junction where the route changes side, R1 keeps 8; three say nothing (8, 37, 40) and two say main's "Let's keep our distance" (11, 46), since she is on the junction's corner when it is sorted. None is a false thought: main's *not that way* there is gone by (c) and (e).
- Against the far-side test: over the 138 seeds of `probe-opus/D-*` and `E-*` it changes the dog walker's thought on two walks, 1129 and 1279, where he is sent late and first stands in a junction box (and adds a leaf blower's "keep our distance" on 27). It gives main's *cross* back there, and main's *cross* on both is over the decay for the one-second reader (two of step 2's eight). So *keep away* stays on them and the rule keeps one condition. *Keep away* in his *cross*'s place: 27, 1133, 1266, 1129, 1279, which is step 2's limit of five.

**The wait's clock: the first look that sorts the thing.** `SeenThings` sorts a thing in the first look where it is in view, ahead of her and within her way's reach (`HerWay.covers()`), in any case, no case included. The second counts from that look. This is the clock the patch builds (`_exp_seen_at` is set after the `covers` test) and every number here is its. It is not the thing's first sight (the `_seen` set, which is filled before the `covers` test) and not the first look it is *not that way*. On day 1's corner the first sort and the case are the same look, so the thought waits its second. Day 2's crash is sorted a second or more before it turns *not that way*, so it is offered at once.

**The length: 1.0 s, with no margin, and an escalation as a gate.** On 65, 1107, 1109, 1200 and 1264 the thing is first sorted exactly 1.0 s before his thought; the two are offered in the same look and his watcher is asked first. A lead of 1.1 s would be a 0.1 s flash, and main's seed 1197 has a lead of 1.2 s. 1.0 s is the only length measured on 450 and 450 with this clock (flash 0, day 2's crash 421). Gate 2 below says what happens if a flash appears. The header gives the measured reason (the longest lead at the middle is a second) and claims no guarantee.

**No exemption** for the thing that shuts the street: with this clock the crash loses nothing.

## The parts: files, tests with their mutations

All in the simulation's hint layer; no branch on a row, a day or the tutorial. Built in this order.

**(c) `src/player/hints/open_street.gd`.** `is_open_through()` walks from her tile (`world_to_tile(way.start())`) one tile at a time along the street's axis to the thing's tile inclusive, and across it from `-ACROSS_TILES` to `+ACROSS_TILES` inclusive. The test that a tile is a street's running along that axis, and the thing's own drawn box, stay. No pixel step. The header says why: a sample that skips a tile says *not that way* of a thing beyond a seal.
- `tests/test_open_street.gd` (new, the module's own suite, on `tests/fake_street_map.gd`): a seal one tile before the thing's tile, and one on the far sidewalk's outer tile, each shut the street from each of 32 places of hers across one tile along the street. Mutation: the WIP's 32 px walk from her place.
- The thing's own box leaves the street open; a seal beyond the thing does not shut it. Mutation: the box test dropped; the walk run past the thing's tile.

**(e) `src/player/hints/seen_things.gd`, `_case_of()`.** *Not that way* needs, besides today's distance, the thing's tile to be a tile of a street running along her straight-on's axis (`CityMap.street_runs_along()`).
- `tests/test_seen_things.gd`: a loud thing on a cross street beside the junction, within `ON_HER_STREET_PX` of her straight on, is not *not that way*. Mutation: (e) dropped.

**(d) `seen_things.gd`.** Per thing, the seconds since it was first sorted, cleared in `begin_walk()`. A thing sorted *not that way* is offered (`nearest()`) only once that is `NOT_THAT_WAY_AFTER_SECONDS` (1.0, new, its own constant; its comment names `HintWatch.STAND_SECONDS` as the second it mirrors, so the sorter does not depend on the watch). The comparison is the patch's: offered at the look where the seconds are at least 1.0 less a millisecond, ten looks after the first sort. Every other case is offered at its first sort, as today. The header's "First sight" section says it.
- `tests/test_seen_things.gd`: a loud thing on the open street straight on that is *not that way* at its first sort is not offered in looks that total under a second, and is at a second. Mutation: the wait at 0.
- One first sorted in another case more than a second before it turns *not that way* is offered at its first *not that way* look. Mutation: the clock from the case.
- One in view a second before her way reaches it waits its second from the first sort. Mutation: the clock from first sight.
- A *cross* and a *keep away* thing are offered at the first sort. Mutation: the wait for every case.
- `tests/test_hint_watch.gd`: a *cross* thing and a waited *not that way* thing offered in the same tick put the *cross* up. Mutation: the watchers asked in the other order.
- The WIP's tests of *not that way* (the open street, the seal, the thing that is the seal) look for a second before they read and keep their mutations.

**(a) `seen_things.gd`, `_look_at_what_is_in_view()`.** The WIP's switch to her own sidewalk straight on (where the route's line only changes side and goes on) holds only while her tile is a sidewalk tile that a street runs along (`CityMap.tile_at()` is sidewalk and `street_runs_along()` is not zero). In a junction box, on its corner and on the carriageway the route's line sorts, as on main. The header's "Where a thing is sorted" says it.
- `tests/test_seen_things.gd`: she stands in the junction box, on the carriageway, and on a junction's corner sidewalk tile, the route's line changing side and going on, a loud thing in the side street: it is sorted against the route's line, never *keep away* and never *cross*. Mutation: the condition dropped; for the corner tile, the condition as the tile's type alone.
- The WIP's test (*cross* from the thing's side, *fine, far* from across) stays, she on a street's sidewalk tile.
- `tests/fake_street_map.gd` lays a junction's box and corner if it does not yet.

**Docs in the same pull request:** `docs/EVENTS.md`, "What each thought teaches": when *not that way* is said (the thing stands on the tiles of the street straight on, that street is open to it tile by tile or the thing is what shuts it, and it has been sorted a second).

## Numbers (450 line walks; R1 where it differs, on its 25 seeds)

| | main | the WIP | H2 | expected at the head |
|---|---|---|---|---|
| walks with a *not that way* | 230 | 56 | 8 | 8: 148, 1099, 1130, 1163, 1196, 1217, 1265, 1288 |
| the flash | 42 | 32 | 0 | 0 |
| a *not that way* replaced before it has stood 2 s | 47 | 37 | 0 | 0 |
| the stall's "we're fine" / standing 3.8 s or more | 428 / 407 | 426 / 402 | 428 / 419 | at least 428 / at least 400 |
| walks where another thought comes before the stall's | 22 | 27 | 24 | at most 22; R1: 56, 1066, 1079 first again, 1090 not |
| his *cross* / *keep away* in its place | 447 / 3 | 445 / 5 | 447 / 3 | 445 / 5 (R1: 1129, 1279) |
| his thought later than on main by over 0.1 s | | 56, 1079, 1279 | 56, 1079, 1279 | 1279 only (9.9 s against 9.4) |
| a leaf blower's *cross* (walks) | 2 | 69 | 61 | reported; R1 keeps 8 of H2's 13 true ones |
| "That one is quiet. We can walk past it." of a delivery van | 0 | 3 | 3 | reported: 46, 138, 1108 |
| the man shouting: *between* / *cross* / *keep away* / *not that way* | 415 / 2 / 0 / 13 | 415 / 5 / 0 / 0 | 415 / 6 / 0 / 0 | *cross* at most 6, *keep away* 0, *not that way* 0 |
| day 2: the crash's *not that way* | 419 | 421 | 421 (lost 1059, gained 1163) | at least 419 |
| day 2: a *not that way* replaced before it has stood 2 s | 0 | 0 | 0 | 0 |

Both crossing walkers with the one-second reader, the 32 flash seeds, H2: none over the decay, no *not that way* said (`probe-opus/H2-react1-flashseeds.txt`; the WIP's run beside it is cut at 24 walks a walker).

## Gates for the builder

Run day 1 and day 2, `GLOW_SEEDS=1:150`, `1000:1149` and `1150:1299` apart, one Godot at a time. Day 1: `GLOW_MODES=LINE,CROSSING,HIS`, once instant and once with `GLOW_REACT=1.0`, at the middle and at the wall and curb places step 2 ran (`GLOW_ASIDE`, its `wall-*` and `curb-*` files). Every limit is on all 450 seeds.

1. **The numbers above at the head**, each row within its limit; every seed that differs from H2 and is not named here is listed with what it says.
2. **The flash 0, and no *not that way* replaced before it has stood a second**: day 1 and day 2, the line walker and both crossing walkers, instant and one second, at the middle, the wall and the curb. **If any appears, the wait goes to 1.2 s and then 1.5 s**; the first length that gives none anywhere and keeps gate 3 stays, with every gate run again. If neither does, stop and report the seeds; nothing else is tried.
3. **Day 2: the crash's *not that way* on at least 419**, and none replaced before it has stood a second.
4. **The stall's "we're fine" at least 428**, every walk without it named; standing 3.8 s or more on at least 400, every other walk named with the thought that cut it. **Another thought before the stall's on at most 22 walks**, each named with that thought; new against main, 1090 only ("Loud in bursts. Let's pass between them." at 1.0 s of a man shouting six rows down a side street). 56, 1066 and 1079 have the stall's thought first.
5. **His thought no later than on main by more than 0.1 s, except 1279.** Any other late seed passes the one-second reader on both crossing walkers, or the builder stops and reports. 56 and 1079 are at 6.6 s.
6. **His *cross* at least 440; *keep away* in its place on at most 27, 1133, 1266, 1129 and 1279.** 1129 and 1279 are run on both crossing walkers and what she does is reported.
7. **Step 2's rows on both crossing walkers, instant and one second:** back over the street she crossed 0; the stall asking first 0; his *keep away* straight after his *cross* 0; a sidewalk-is-blocked thought before his at most 5; frames holding two texts 0; the one-second reader over the decay on at most 8 walks a walker, step 2's seeds; instant, his street at most 2 and her street at most 6, the same seeds. Seeds 2, 17, 18, 82 and 134 pass.
8. **Reported with seeds, no limit:** the *not that way* walks left, each said to stand on an open street on the street straight on's tiles; the leaf blower's *cross* at the junction where the route changes side, and what each walk that loses it against H2 says instead (none may say *not that way*); "That one is quiet" of a delivery van, each said whether it is lesson (4)'s van and whether it is true; on day 2 the same of a construction site (H2: 8, main 6) and the man shouting's *cross*.
9. Every unit test fails under its mutation; `tools/test.sh` and `tools/lint.sh` clean.

## The game, the bursts, the record

- **The twelve game runs** of `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/game-runs-fable.txt` (`tools/shot.sh`, days 1 and 2, six seeds), at main and at the head, every thought-bubble line of the run log. Expected on day 1: seeds 5152, 71717 and 5165 no longer say *not that way* of lesson (2)'s stall at 1.1 to 1.5 s and say its "we're fine" first; no *not that way* stands under a second; no *keep away* in his *cross*'s place. Expected on day 2: the crash's thought as on main. Any other difference is reported.
- **The bursts**, in the description (**session-captures**), before and after: seed 2, where the cafe tables' *not that way* stood 0.3 s before his thought; seed 102, the cafe tables beyond a shut tile; seed 56, her first three seconds, the stall's thought first; seed 3, the leaf blower's *cross* from her sidewalk at the junction where the route changes side; day 2 seed 1, the crash's thought.
- **The record** of this entry (named as **committing** has it for an entry of olive-yak): the four facts with their numbers; the clock and why the other two clocks are rejected; 1.0 s, its lack of margin and what gate 2 found; part (a)'s form with what it restores and what it costs; the far-side test and why it is not built; the gates as measured at the head.
- **No new review item.** The player judges this step by the feathery-sparrow item's question (walking straight past the dog walker, does a *not that way* still crowd in).

## What changes in the plans

- **olive-yak step 3(a):** "a thing is sorted where she stands" gains "while she stands on a sidewalk tile of a street".
- **olive-yak step 3(b):** gains (c), (d) and (e). "Day 1's *not that way* falls to the open first block's" becomes the eight walks above; "day 2's crash stays 420 of 450" becomes at least 419 (main's count); the game seeds' line stays.
- **Step 2's gates that move:** gate 7 (counted, 42 on main) becomes 0, widened to gate 2 here. "*Keep away* in its place: at most 5, each named" is at its limit with 1129 and 1279. Gate 3 keeps 428 and gains the limit of 22 on another thought first; 3a keeps 400; 3b is reported again. Gate 4 keeps its limits; 4a's five walks no longer have a *not that way* at all. Gate 5: the man shouting's *not that way* is 0 and his *cross* at most 6. Gate 6 is 0. Gate 8 is gate 3 here. Gates 1, 9 and 10 are unchanged and run again.

## Forks that do not block, with the pick

1. **The leaf blower's *cross* lost on a junction's corner** (5 of 13 sampled). Pick: accepted and reported; silence or main's "keep our distance" is no false lesson. The alternative, the bare sidewalk tile, keeps it and says a false *cross* before lesson (2) on 56 and 1066.
2. **Seed 1090, and main's 21 other walks where another thought comes before the stall's** (most a man shouting drawn off the route by her door). Pick: not ranked here, since a harmless thought cannot outrank a noise sorted as reaching her; the cure is placement (no drawn thing whose noise reaches the route's first block), an entry of its own.
3. **The dog walker's *keep away* on 1129 and 1279.** Pick: accepted and named; the cure is his late send, which step 2 leaves open.
4. **Day 1's corner *not that way* is silent on every walk** where he follows. Pick: accepted; it is none of day 1's lessons.
5. **More seeds (1300 to 1449) and the 1.25 and 1.5 s readers.** Pick: not run; gate 2's places and walkers are the wider sweep.

## Rejected, and why

- **A wait counted from the case**, with or without an exemption for the thing that shuts the street: day 2's crash 0 of 300 and 0 of 60; the exemption was never measured.
- **Holding the thought while a thing is coming into view:** 5 flashes of 0.5 to 0.7 s remain.
- **Moving the dog walker's send:** step 2's table prices every tile.
- **Part (a) only for things on the street straight on's own tiles:** main's false *not that way* comes back at junction mouths on 29 walks (`probe-opus/A-*`). **Part (a) per thing by distance:** "That one is quiet" of lesson (4)'s van on 24 of 69 walks (`probe-fable/sub-thing3-dwell1.5.txt`).
- **The bare sidewalk tile and the far-side test:** above.
- **A rank for lesson rows:** it needs a branch on the row or the tutorial.

## What was not measured

Part (a)'s form on more than R1's 25 seeds; the wall and curb places; both crossing walkers on all 450 (H2 ran the 32 flash seeds); 1.2 s and 1.5 s; the twelve game runs; the walks home. The patch that made R1 is not in `probe-opus/experiments.patch`.

## For Opus to confirm or strike before signing

1. Part (a) is R1's form, with no far-side test (you conceded it; I conceded the opposite).
2. The clock's wording, "the first look that sorts the thing", and the constant's name without "sight".
3. The limit of 22 walks with another thought before the stall's, and gate 5's single named seed.
4. The patch that made R1 is added to `probe-opus/`.

Signed: Fable, 2026-12-09. Opus: see below.

Signed: Opus, 2026-12-09, on the plan as drafted, none struck. Confirmed: (1) part (a) is R1's form, her tile a sidewalk tile that a street runs along, no far-side test; (2) the clock is "the first look that sorts the thing", as the patch builds it (set after the `covers` test), and the constant is `NOT_THAT_WAY_AFTER_SECONDS`; (3) the limit of 22 walks with another thought before the stall's, and gate 5's single named seed 1279 (R1: 56, 1066 and 1079 have the stall's thought first and his thought at 6.6 s; 1090 keeps the man shouting's *between* at 1.0 s); (4) the patch that made R1 is `probe-opus/experiments-r1.patch` (the whole of `experiments.patch` plus the corridor test, `EXP_A=sidewalk,corridor`; R1 ran `EXP_OS=tiles EXP_SIGHT_SETTLE=1.0 EXP_A=sidewalk,corridor EXP_NTW_STREET=1`), checked to apply to 5f0f88bdd; `experiments.patch` itself now ends with its newline and applies.
