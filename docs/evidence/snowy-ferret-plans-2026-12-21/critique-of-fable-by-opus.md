# Critique of the Fable plan, by the Opus side (snowy-ferret)

I took this side over from the planner who wrote `plan-opus.md`. I read both plans whole, their probes, inbox #2506, #2512, #2514 and #2515, and the code at 798427686 (the tree with the new streets on). I also read the uncommitted state of V1 in the working branch `speed-setting`. No game was run for this. The one new piece of arithmetic is `opus/lights.py`, with its output in `opus/lights.out.txt`.

**Words.** The **share of speeds** says how fast things go up and down the screen beside sideways, the **share of distances** how far a reach goes there. A **pair** is both, speeds first. **Up** means up or down the screen. V1 to V9, B1 and P are the steps of `design.md`; S1 to S6 are the steps of `plan-opus.md`.

## The verdict

- **The joint plan is built on `design.md`.** Its object with two shares, handed out by the map, answers inbox #2514. My side's plan does not: it has one fixed share, switched on in its fifth step.
- **Its steps should be fewer and in another order.** The player can first try a noise by the second number in V5, and V5 waits for the vehicles' step I, which waits for models that are being made again. I propose five steps and the pick. Both numbers can be tried after the second.
- **Four things in it would go wrong in play**: the checkpoint and the backing truck going up the screen (a1), pairs with the distances under the speeds (a2), the lights (a3; my side made the same mistake), and step V8's dawn half, which is mostly unneeded (a4).

## (a) What is wrong in `design.md`

**a1. A hold and a deadly core round a solid body stop working going up the screen.** Section 4 gives both to `reach()`, the share of distances. The body that stops her keeps its size on the screen. At 0.643:

| Thing | Its reach today | Going up at 0.643 | Where her centre is stopped | What happens |
|---|---|---|---|---|
| The checkpoint's hut (`checkpoint_hut`, and the alley's `checkpoint_post`): the guard inspects her when she comes near | 80 px (32 of body and 48 past it) | 51 px | 46 px by her own body, **54 with the stroller pushed ahead** (32 + 14 + 8) | walking straight at it, **the inspection never starts** |
| The truck backing in (`reversing_lorry`), which ends the day | 46 px | 30 px | 42 px (28 + 14) | **it cannot catch her** when she passes above or below it |

- The hut fails at every share of distances under 0.68, the truck under 0.91.
- `EventDef.validate()` refuses a deadly thing whose body stops her first, but it adds plain px and reads no share. So the catalogue's suite would pass.
- **The fix:** whatever is measured round a solid body stays in px of the screen, as touch does. That is one rule for the core and the hold. Pursuers have no body while they hunt, so their catch goes by the share of distances, as both plans say.
- The firefight is safe either way: 54 px against 44.

**a2. `slowest_way_out()` covers only half of the unequal pairs.** It answers 1 where the distances are under the speeds, and probe N5 then reports no unfair row at 1 and 0.643. But a chase has less room there and the same speed to cross it. From the day-3 dog's stand-off (`PursuitSpec.standoff()`, 0.6 s of its approach), dog above her, arithmetic:

| Speeds, distances | She stands | She walks at him |
|---|---|---|
| equal shares | 0.60 s | 0.35 s |
| 0.8, 0.643 | 0.48 | 0.28 |
| 1, 0.643 | **0.39** | **0.23** |

The first line is the timing the player approved. **The fix:** the rule also answers how much shorter the way in is (speeds over distances, where that is over 1), and the chase's contract uses it.

**a3. The lights' wave of two blocks stops the traffic it is meant to carry.** Both plans pick it. The wave serves cars going one way; `Tuning.SIGNAL_PROGRESSION_BLOCKS` says so in its comment. For a car going the other way, a wave of two moves the light by exactly half a cycle at each junction. With the main road green for less than half the cycle, that car meets red at every junction. One car alone, no queue (`opus/lights.out.txt`):

| Speeds, block depth | Way of building the cycle | Cycle | Her longest wait | A car against the wave waits, per light |
|---|---|---|---|---|
| 1, 320 (the flip's tree) | wave of three | 21.3 s | 16.3 s | 3.3 s |
| 0.643, 320 | wave of three | 33.2 | 28.2 | 4.8 |
| | **wave of two** | 22.1 | 17.1 | **10.2, stopped at 96% of lights** |
| | green keeps its 54% | 25.7 | 20.7 | 1.9 |
| 0.8, 416 | **wave of two** | 20.8 | 15.8 | **9.6, at 96%** |
| | green keeps its 54% | 23.5 | 18.5 | 1.5 |
| 0.643, 416 | wave of two | 25.9 | 20.9 | 0.4 |
| | green keeps its 54% | 25.7 | 20.7 | 1.0 |

- **The way out:** the wave with the traffic works at any length of cycle, so the cycle need not be a whole number of blocks. **Keep the main road's green at the 54% of the cycle it has today**: cycle = (side green + two ambers) / 0.46.
- That gives 21.3 s at 1, 23.5 at 0.8 and 25.7 at 0.643, at any depth of block. She waits up to 16, 18.5 and 21 s.
- In the nine cases I worked out it never makes that car wait longer than the 3.3 s it waits on the flip's tree.
- It also moves smoothly as the player changes the number, where "the wave nearest today's cycle" jumps.
- It is arithmetic. The traffic step measures it with a crowd, since step G already raised the stopped share from 0.24 to 0.33.

**a4. Step V8's dawn half is work with no effect the player asked for.** The plan's own section 3 says a length by any share is never shorter than its px, so "far enough apart" in px still holds. Nearly every dawn rule is of that kind: room round a field, a door, a mast, one notice from another. Left alone, a day places what it places today at every pair, which is also what a fair trial needs. Two rules ask the opposite, "near enough", and must be converted:
- **the park she used yesterday**, which the day fills with noises: the grid's rows are spaced by how far one noise reaches (`DawnSpoilers._spoiling_grid()`);
- **the guard near a mark**, who has to stand near enough to notice her there (`ResistanceDirector`, the upper end of his band: his notice and her reach).

I read the dawn's rules, not every one of their lines, so the brief looks once more for "near enough". Dropping the rest saves about 50 lines in some 15 files, and a new measurement of what a day places.

**a5. The order keeps the second number from the player too long.**
- V5 (noise) and V8 wait for the vehicles' step I; V4 and V6 wait for J. I, J and K need vans and trucks that inbox #2512 has made again, with a yes or no to each. The plan's escape, "a V step moves up" where a model is awaited, is already the case, so it should be the rule.
- The noise is a small step. Its distance is asked in **six places** outside `GroundShape`: two in `CrowdExcitement`, three in `EventInstance`, one in the debug view. Nothing in it needs I.
- V2 and V3 both write `crowd.gd`, `car_strategy.gd` and `street_lattice.gd`. V4 and V6 both write `event_pursuit.gd`, `event_grab.gd` and `event_instance.gd`. Each pair is one mechanism cut in two, and between the halves the player tries cars that are slow with horns that are short, or a chaser who is slow with a round reach.

**a6. The range stops at 0.643 for a reason that is not hers.** "Slower than its own picture allows" is true of the crowd's pictures (40 degrees). Hers are from 25 degrees, where a stride up shows at 0.423. The player wants to "play around with the speed / letting things slide a little bit" (inbox #2515). Nothing in the arithmetic needs more than "at most 1". **Range 0.4 to 1.**

**a7. Two keys held.** The plan walks her at 45 degrees on the screen and calls the other reading "the player's words taken to the letter ... Not taken". Its reason, that she would not go where a tap points, is about the pointer only. With the keys on the ground and the pointer turned once in `TouchControls`, both hold: keys give 33 degrees and 77 px a second, a tap goes where it points. Her diagonal picture then faces the way she walks at 0.643, which V9 was for.

**a8. Smaller points.**
- **V9 changes the game at 1 and 1** and serves planted feet on a diagonal, which inbox #2515 no longer asks for. Drop it; leafy-stork or polite-raven can take it up.
- **B1 is under way** as the city's sizes (`CitySizes`, 10 to 14 tiles each way). It leaves this plan. The plan's `--block-deep` is that branch's `--block 10x13`.
- **The save need not name the rule** while it is a flag: a debug run with any flag, and a page with a debug parameter, use no save (`GameSave._uses_save()`). The pick raises the save's format number once.
- **The questions about her pictures** (K, M, N) in its sections 7 and 13 are answered by #2515: today's camera, 32 pictures, one step rate.
- **The far sidewalk is missing from "For the player".** On a street running across, a man shouting there costs -4.7 points today and exactly 0 at 0.643 and 0.643, because he is not heard (Probe 1). The player should be told before trying it.

## (b) What is wrong in `plan-opus.md`, seen now

- **One share, fixed at 0.643, held in a static variable.** Inbox #2514 rules it out. The table in its section 1 turns down the handed object because "no caller ever wants another share"; the player does.
- **Nothing to try until S5.** Four pull requests that change nothing, then everything at once.
- **Blocks of 256** run through its sections 5, 7 and "For the player". They are out (#2506), and its question 1 with them.
- **The wave of two**, as in a3. It names the risk ("the share of cars met by green is not measured") and picks it all the same.
- **It leaves out the holds.** It keeps the deadly core round a body in px, rightly, and never names the checkpoint's inspection (a1).
- **No formula for the clock.** It says the days get longer and leaves everything to T1, so a trial would run on 210 s.
- **It says that no walked day should run out before T1.** That rests on nine walks at 320 with today's speeds, and no walk was made under the rule or on deeper blocks.
- **The crowd's new numbers (195, 146, 41, 68)** assume 0.643. They are a guess about a value nobody has picked.
- **S6 inside the main line.** Ranking calm areas by seconds matters only for the pair that ships.

What stands of it: the measured passes, chases and crowd (Probes 1, 3, 4), the lemma that keeps the dawn as it is, the core round a body in px, the keys' diagonal, and the traffic as one step.

## (c) Each difference, and whose way

| Difference | The joint plan takes | Why |
|---|---|---|
| Where the rule lives | **Fable's**: `GroundRule`, handed out by the map | two settings; a static share is out |
| The range of a setting | **Opus's**: 0.4 to 1 | a6 |
| Positions and tiles | the same in both: px of the screen | |
| Steps | **Opus's count on Fable's content**: five and the pick | a4, a5; below |
| When the noise can be tried | **Opus's, new here**: second, waiting for no vehicle | a5 |
| Traffic in one step or two | **Opus's**: one, after H | the same files; no trial with slow cars and short horns |
| Where T2 sits (how many people the crowd has) | the same in both: after the pick | the share changes what it measures; sidewalks stay about 1.3 times as full until then |
| What the crowd's factor becomes | **Fable's**: no number now; the people on each px of street stay, and T2 measures | mine assumed 0.643. T2 measures both kinds of street, since people gather on streets running up (walkers 91 to 115 there, 109 to 85 across, Probe 3) |
| The lights | **neither**: the main road's green keeps 54% of the cycle | a3 |
| A pursuer's catch | the same in both: by the share of distances | |
| A deadly core or a hold round a solid body | **Opus's, widened to holds**: px of the screen | a1 |
| Unequal pairs | **Fable's report in the log**, with the way in added | a2 |
| The dawn | **Opus's**: as it is, but for the two "near enough" rules | a4 |
| The clock and the sleep meter in a trial | **Fable's**: by formula, exactly today's at 1 and 1 on 320 | whole days can be tried; T1 still measures what ships |
| "Nearest" by seconds | **Fable's**: told now, a step of its own after the pick | at 0.643 another calm area is the nearest in 7 of 24 cities, by 3.6 to 8.9 s; near 1 it is not worth a step. "Closest here always means path closeness" (inbox #561 in coral-bunny) is then read again |
| A press on the diagonal | **still disagreed**: Opus's for the keys, both agree on the pointer | a7. Cheap either way, and the player can feel it in V1 |
| Which picture she is drawn in (V9) | **dropped** | a8 |
| The far sidewalk nearly silent | the same in both; **told to the player** at the noise step | the second number is there to try it, so it is no question |
| The check for missed lines | **Fable's**, with its list of what is still to do | it shows at any time what a trial does not follow yet |
| The tests | **Fable's** three statements, on pairs with unequal shares too | they find a line that asks the wrong share |

## The steps I propose

Every step ships 1 and 1 and changes nothing there.

| | Mechanism | Waits on | The player can try |
|---|---|---|---|
| **1** | V1: the two settings, and she walks by the first (under way) | the new streets (#2511) | her walk: `--up-the-screen 0.643 1` |
| **2** | V5: a noise is measured by the share of distances, the noise-filled park's grid with it | 1 | **both numbers together**: `0.643 0.643` beside `0.643 1`, with `--layers` |
| **3** | V2 and V3: the crowd and the traffic, with the horn, the amber and the cycle of a3 | 1, H | streets that are fair to cross at any pair |
| **4** | V4 and V6: whatever walks, chases, notices and catches among the events, with what is sent ahead of her or comes from off the screen | 1; not I, J or K: whichever lands second merges | the whole game by the two numbers |
| **5** | The rest of V7 and V8: the contracts name the rows a pair makes unfair, both ways; the clock and the sleep meter by formula | 3, 4 | whole days at any pair and any block |
| **P** | The player's pick ships: measured, the docs, the save's format number; then T2, T1, T3 | 5, the pick, K, T4 | the game as picked |

- **Steps 2 and H can run side by side**, and 3 follows H. Step 4 needs neither 2 nor 3.
- **Step 4 is the largest.** If its brief finds it too large for one builder, the resistance (the cordon's officers, the guard near a mark) is what comes off, as a step of its own.
- **Until 3 and 5 are in**, a trial runs with `--invincible`, and each description says what does not follow yet. After step 1 she needs 1.6 s to cross a street running across, and the horn is still 2.2 s where it should be 3.4.

## For the player, from this side

Nothing needs an answer now. To be told with the builds:
- **With step 1:** which diagonal two held keys give, 33 or 45 degrees, whichever is built.
- **With step 2:** on streets running across, the far sidewalk gets nearly silent when the second number is small. The pick stays the same number for both.
- **With step 3:** the wait at the main road is up to about 21 s at 0.643, where it is 16 now.

## Not verified

- The lights with a crowd on them.
- The checkpoint and the truck in a running game. a1 is worked out from the rows' own numbers.
- What a day under the rule takes to walk.
- Whether step 4 fits one builder.
