# The Opus plan, read by the Fable side (snowy-ferret, step 2 and round 1)

Written by a fresh planner standing for `design.md` (the Fable plan), after reading both plans whole, both sets of probes, `opus/prototype.patch`, the tree at 798427686 (a checkout of the tree with the new streets on) and the two branches under way (`src/city/city_sizes.gd` in the working branch city-settings; step V1 in the working branch speed-setting, which had no file changed yet when this was written). Nothing is built and no probe was run: every number here is from a probe's output, from the code, or worked out from a number named beside it.

**Words**, as in `design.md`: the **share of speeds** and the **share of distances** are the two settings of `--up-the-screen`, each how much of a length running up the screen counts (1 is today's game, 0.643 is what the street's camera shows of the ground). **The rule at full** is both at 0.643. **Seen** is px of the screen. **She** is the mother with the stroller. A step named V or B is `design.md`'s, one named S is `plan-opus.md`'s, one named J is this file's proposal for the joint plan.

**What the player said after both plans were begun**, and what it settles before any argument:

| Words | Settles |
|---|---|
| inbox #2514: speeds, distances, a tile's, a block's and a street's sizes are easy to change, to try by playing | no fixed share; no question answered from a picture or a table where a run can answer it |
| inbox #2506: the blocks have to be bigger, to fit a house | a block is 320 to 416 px deep; 256 and 208 are out |
| inbox #2515: sliding a little up and down the screen is fine, the speed there is free to play with | her pictures keep today's camera; no figure waits for an answer |
| inbox #2512: vans and trucks at the mail truck's scale | step H's footprints, nothing of the rule |

## In ten lines

1. **The Opus plan's object cannot stand**: one share in a static variable that only suites write, switched on for the game by one number in its fifth pull request. The player asked for two settings given at start, and the class rule is that a component is handed what it depends on.
2. **Its arithmetic, its probes and its lemma are sound**, and four of its choices are better than `design.md`'s: the deadly core round a solid body stays seen, the nearest place is the nearest to walk, the dawn's rules stay as they are, and the day's clock is left to T1.
3. **`design.md` is wrong about three facts**: the truck that backs in could be touched from above without ending her day (29.6 px of deadly core against 42 px where she comes to rest); all 26 scene recipes walk her by seconds; a trial never reaches the player's save.
4. **Both plans are wrong about the lights**: the wave needs no whole number of blocks, so the cycle can keep its seconds at every setting.
5. **Both plans move T2 for a reason that does not hold** if the crowd is counted by the street as seen: then the count does not depend on the shares, and T2 stays where it is signed.
6. **The joint plan is five build steps and the pick**, against eleven and six. Speeds and distances are tried together from the second pull request.
7. **Sent to the orchestrating session before this file was finished**: V1's object stands; V1 drops its lines in the save; a recipe is refused at a pair that is not the shipped one; two keys at once is the one open line of V1.
8. **Still disagreed: nothing that blocks a step.** Two points wait for the Opus critic's reading: two keys at once (I take the Opus plan's), and whether the second step is one pull request or two.
9. **Not measured by either side**: a whole day walked under the rule, the stopped share of the traffic at any pair, the gaps to cross a street running across.
10. **For the player, nothing new to answer**: each open thing is a run to play.

## (a) What is wrong with the Opus plan

### 1. Where the rule lives: a static share, switched once

**The plan keeps `UnshortenedGround` (`src/unshortened_ground.gd`, the class that turns a seen length into one on the ground, four static functions and the constant 0.643 today) static, adds a static variable `moved_share` that is 1.0 "that only the suites write", and deletes it in S5, where "everything reads 0.643".**

- **The player can try nothing before the fifth pull request, and one thing after it.** S1 to S4 "change nothing in play". Inbox #2514 asks for the opposite: speed and distance up the screen as two things to change when the game starts.
- **The way it rejected is the one the player asked for.** Its way D, the share handed in by the map, is turned down with "No caller ever wants another share. It is plumbing nobody would miss". Since #2514 every run of `--up-the-screen` is a caller who wants another share.
- **Its own prototype needed two.** `opus/prototype.patch` adds `pace_share` and `reach_share` to the class, set apart by `use(pace, reach)`, to run its three games (today, the speeds alone, the one rule). The plan then welds them into `between(a, b)`, one answer for a road's width as she walks it and for a noise's reach. Splitting them later means reading every converted line again to say which of the two it meant, which is the sorting `design.md` section 4 does once.
- **A static that suites write is what the class rule forbids** (designing-classes: "A component is handed what it depends on, never fetching it from an autoload, a group or a static, so a test hands it a fake"), and the brief of the city's sizes says the same of its settings ("no static mutable state, no global").
- **The cost it names for a handed object is its own cost too.** Probe N7 of the Fable side: a length asked through plain arithmetic costs 22 ns, through the static 113 ns, through a handed object 174 ns. The static is already five times the plain sum, so the remedy (a lane mover holds the two paces of its axis as numbers) is needed in either plan, and what handing costs over the static is 61 ns a call.

### 2. Written for blocks that got smaller

**Its first question to the player picks 256 px, and inbox #2506 rules 256 out.** Every column of its tables at 256 falls away, and there is none at 368 or 416. What it would have found there is in the Fable probes N2, N4 and W: at the rule at full and 416 deep a block and its street take 11.1 s going up, her door to the nearest calm area 27.1 s, and its own wave of two blocks leaves her waiting up to 20.9 s at the main road, not the 17 s it tells the player.

### 3. The lights: a constant changed for one setting

**S5 changes `Tuning.SIGNAL_PROGRESSION_BLOCKS` (how many blocks apart the green wave repeats) from 3 to 2.** That is right at one pair of shares and one depth. With the shares as settings the game still ships 1 and 1 until the player picks, and there a wave of two is a cycle of 14.2 s with 4.4 s of green for the main road, 31% (arithmetic on probe N4's line for today: cycle 21.3 s, side green 5.0 s, two ambers of 2.4 s). Point (b) 5 says what both plans missed.

### 4. The test: one suite over every module, with a tolerance its own miss slips under

**`tests/test_quarter_turn.gd` builds her, a walker, a car, a chase, a beat, a route, a noise, a notice and the caret in one suite.** writing-tests makes it a hard rule that "`test_<x>` tests only `<x>` and builds no real object it does not test".

**Its tolerance is "within one tick (1/30 s) and 0.1 point".** Its Probe 4 shows what a missed line looks like: the prototype left the catch in seen px. For the robbery in the alley that miss moves the four answers by 0.02 s, 0 s, nothing and nothing (2.58 against 2.60 s standing, 1.78 against 1.78 walking at him), all under one tick, so the suite as specified passes with the line still unconverted. For the robber who gives chase two of three differences are 0.02 s. Only the day-3 dog (0.10, 0.07 and 0.39 s) fails it. `design.md`'s statement asks the same tick and 0.01 px, and the Opus plan's own Probe 1 shows that is reachable: 11 of its 12 rows give the same seconds and the same points to 0.001.

### 5. The check that holds the list sees 13 lines of 535

**`tools/check_ground_lengths.py` in the Opus plan "fails `velocity.length()` and a bare 0.643 outside the class".** In the list of readers (`fable/readers.out.txt`, every line under `src/` that measures a length or advances a place) 13 of 535 lines are a velocity's length, and 0.643 stands in one file under `src/`. 328 lines are a `distance_to` or a `distance_squared_to`, and the line its prototype missed is one of those. The plan says of its own count, about 90 lines in 35 files, "I did not trace each one".

### 6. The crowd's count worked out on the ground, with bodies on the screen

**The plan sets T2's numbers to about 195, 146, 41 and 68 (154, 115, 32 and 54 as signed), because the street in the crowd's box "counted on the ground" is 0.97 of the old streets' and not 0.77.** But both plans keep bodies, contact and the 28 px she needs in seen px. Its own Probe 3 shows that with the count unchanged the walkers already gather on streets running up, since they spend longer there: 91 up and 109 across become 115 and 85, and the other two places give 120 and 80, 125 and 75. A quarter more people on top (195 over 154) makes a sidewalk running up 1.5 to 1.6 times as full on the screen as today (1.21 to 1.26 times 1.27), where she is 14 px round as before. Balance has it that a number is measured, never derived, and this one is derived against the plan's own probe.

### 7. The nearest by walking, with two fixed weights

**S6 is right that the nearest place has to be the nearest to walk** (point (b) 4), and wrong to count "a tile sideways as 2 and one going up as 3". 3 over 2 is 1.5 where the rule at full is 1.555, at a share of 0.8 it should be 1.25, and the city's sizes under way make a tile 28 to 48 px each way and a block 10 by 13 tiles. Its own Probe 2 shows the tile count failing with no share at all once a block is not square: 20 of 799 pairs ranked wrongly on plain px at 256 deep, against 2 at 320.

### 8. The far sidewalk put to the player as a question, with one lever

**Its second question asks whether crossing should get her out of nearly every noise on a street running across, and offers one way back: a scale of 1.55, at which the man who shouts is heard 326 px sideways.** Since #2514 this is a run, not a question. And with two shares there is a second lever the plan cannot offer: at speeds 0.643 and distances 0.8 the middle of the far sidewalk of a street running across is 210 px away by the share of distances (168 over 0.8), inside the 262 px the man who shouts is heard at the signed scale of 1.25, for warnings that have to be 1.24 times as long (probe N5). Its numbers are the ones to put beside the run (point (b) 11).

### 9. The figures, and which picture is shown

- **Its section 6 waits on K, M or N**; inbox #2515 takes none and keeps today's camera, so nothing of the rule waits on a picture.
- **"Which of the eight pictures is shown is asked of the direction on the ground", with 0.643**, is wrong for the five figures rendered from 25 degrees (the mother, the father, the policeman, the guard, the robber): their diagonal picture is seen heading 22.9 degrees on the screen (the arc tangent of 0.423), not 32.7. `design.md`'s V9 makes the same mistake (point (b) 9).

### 10. The flip is not one number

**S5 is told as small, "taken back by one number".** It carries the share, the lights' constant, 26 recipes walked again, the cost table with a second kind of street, four docs and every measurement over 20 cities. What can be taken back by one number is a setting that ships 1 and 1, which is `design.md`'s.

## (b) What is wrong with the Fable plan, seen now

### 1. The truck that backs in could be touched without ending her day

**`design.md` section 4 measures "what ends the day at a distance" by the share of distances and adds only "a body's own touch stays seen".** `EventDef.validate()` (the check every row of the catalogue passes when the game starts) refuses a row that ends the day, does not pursue and is solid where `solid_reach() + Tuning.PLAYER_BODY_RADIUS >= lethal_reach()`, with the words "she is stopped before she can ever reach it". The truck that backs into a yard (`reversing_lorry`) is solid to 28 px and ends the day at 46: 28 and her 14 are 42, inside 46, and the row's comment says "the metal is solid and touching it is still fatal". At a share of distances of 0.643 the 46 are seen 29.6 px deep above and below it. She comes to rest at 42. So on a sidewalk running up the screen she walks into the truck and lives.

**The Opus plan has this right** ("a deadly core round a solid body stays seen"), with other numbers (30 against 29.9). It is `design.md`'s own principle, filed under the wrong heading: where the thing that ends the day is the body she bumps into, the end is a touch. The firefight (a solid band of 30, deadly at 84) would still end her day 54 px above and below it, outside the 44 where she comes to rest. So the rule is stated by kind, a row that ends the day at its core and is solid, and not for the one row that fails.

**What is left over, and told:** above and below such a thing her day then ends 16 px outside the field's full strength (46 seen against 29.6), in the band where the field is already falling off, so `validate()`'s second rule (a catch is never outside its own field's core) holds sideways only. And the mark over her head (`WarningBoard`, raised 0.7 s before the radius that ends the day) has to ask the same gap as the end itself: today two places measure it for themselves (`EventInstance.is_lethal_at()`, which ends the day, and `EventExcitement`, which projects the gap for the mark), and they become one answer of the event.

### 2. Every recipe walks her by seconds

**Section 12 says "none of the 26 scene recipes walks her by seconds (a search for `"seconds"` under `scene-recipes/` finds none)".** The search found none because the script is one string: each of the 26 has a `walk` such as `"2.33e0.47n0.47s1.43w4.33s1.78e"`, seconds and headings, pressed tick by tick through `WalkPlan` (what a movement script presses on each physics tick). 18 of the 26 have a leg up or down the screen, 132 s of such legs together. At another share of speeds she ends elsewhere and the scene is not the recipe's.

**The Opus plan has this right** ("the 26 scene recipes walked again"). With settings: a recipe is refused together with a pair that is not the shipped one, as the city's sizes refuse it (`CitySizes.are_the_games()`), and step P walks the 18 again. P's list in section 9 does not have it.

### 3. The save

**V1 has "the save naming it", and section 3 has a save of another rule "dropped for a fresh start".** `GameSave._uses_save()` (whether this run reads and writes the player's save) already answers no for a debug run with any dev flag and for a web page that used a debug parameter. A trial never reaches the save, so V1 needs no line in `src/autoload/game_save.gd`. The save meets a new rule only when the shipped pair changes, in P, and there it is the question every change of balance has.

### 4. The nearest by walking was put back to the player

**Section 12 lists "the hints point at a calm area that is not the quickest" (7 of 24 cities at 0.643, probe W) as "told; a walk ranked by seconds is a step of its own, if the player wants it".** The player's words already answer it: the red arrow's "closest here always means path closeness not crow closeness" (inbox #561 in coral-bunny), which `WalkField` (how far a figure on foot walks to a set of places, from every tile at once) quotes in its header, beside "the game has no weighted path cost". A tile count is path closeness only while every step costs the same. It is a step of the joint plan (J5), with what each step costs asked of the tile grid and the share of speeds, in px as walked.

### 5. The lights' wave by formula jumps, and needs no whole number

**Section 8 picks "the wave that brings the cycle nearest the one the lights have on the flip's tree", a whole number of blocks between 1 and 3.** On blocks 320 deep that number changes at a share of speeds of 0.833: at 0.85 the wave is three blocks, a cycle of about 25 s with about 15 s of main green and a wait up to 20 s; at 0.8 it is two, 17.8 s, 7.0 s of main green (39%) and a wait of 12.8 s (probe N4, and arithmetic on it). The player moving one setting by 0.05 would halve the main road's green.

**Neither plan read what the wave is made of.** `TrafficSignals._offset()` starts each junction's cycle one block's driving time after the last (`along * Tuning.signal_travel_seconds()`, taken modulo the cycle), and `Tuning.SIGNAL_PROGRESSION_BLOCKS`'s own comment shows that a car going with the wave sees a phase that never moves, whatever the cycle is. Nothing needs the cycle to be a whole number of blocks' driving. So: **the offset reads the block as driven, the amber reads the box as driven, and the cycle keeps its 21.3 s at every setting and depth.** Then she waits up to 16.3 s everywhere, as on the flip's tree, and the main road has 9.5 s of green (45%) at the rule at full and 10.5 s at 0.8, with no jump (arithmetic: 21.3 less the side green of 5.0 and two ambers of 3.4 or 2.9). Not measured, like both plans' wave of two: the stopped share is P's.

### 6. T2 behind the pick

**Section 9 moves T2 (how many people and cars the crowd has) behind P, "since the share of distances changes the floor", and accepts sidewalks 1.3 times as full until then.** That is every trial the player plays. And the floor is not something a count can hold under the rule: the Opus plan's Probe 3 has a quiet street running across falling from 0.67 to 0.03 points a second with the count unchanged, because a walker's 30 px of noise no longer reach across the 56 px between the two lanes of a sidewalk. No number of people brings that back; a walker's reach would, and that is the noise's step, T3.

**If the crowd is counted by the street as seen** (people on each px of street stay, which is section 8's own sentence), the count does not read the shares at all. Then T2 stays where it is signed, straight after H, the trials run on sidewalks as full as they will ship, and P measures the walkers' split, the cars passing and the gaps on the pick, as it measures the rest. T2 follows the block's depth, which is the city's sizes' business.

### 7. The dawn's half of V8 buys nothing a contract needs

**Section 3 states the lemma itself: a length by any share is never shorter than its seen length, so a check that something is far enough still holds.** Every near-enough comparison in the dawn that I read is of that kind: a field denies a point (`EventPlan.denies()`), a disc of ground is shut (`EventScheduler.block_a_disc()`), a row may not be loud on calm ground (`EventPlan.is_loud_on()`, asked by the rule for quiet ground), two notices may not meet (`OneNoticeRule`), a mast keeps off her door (`MastSites`). Measured as seen they shut more ground above and below a thing than play does, never less, so every guarantee stands with the dawn untouched, as the Opus plan says ("a day places what it places today").

**And it is better for the trials**: the same seed gives the same day at every pair, so the player compares two settings on one day. V8's dawn half (about 56 lines of the list, in ten files and the two folders of rules) makes each pair lay out another day. It also keeps every row's role where it is: probe R's two rows that stop being walls by reach (scaffolding and construction, 36.0 px against a far lane of 40) stay walls. Whether a day is too sparse up the screen at the pick is P's to measure, and a step then if it is.

### 8. The clock by formula

**V8 also makes the day's clock and the sleep meter's street rate follow the walk of a period by formula.** balance: a number is measured, never derived, and the Opus plan's figures say a trial does not need it: step G's nine walked days take 86.5 s of the 210 in the mean, and `docs/MECHANICS.md` aims a day "at being won in about a third". 1.27 times as long at the rule at full on 320, 1.39 times at 416, is 110 to 120 s. No trial day runs out, and T1 sets the clock on the pick as signed. The formula would also be one more thing T1 has to move.

### 9. V9 is not the rule's

**V9 picks a figure's picture by its heading "before the pictures' shortening", with 0.643 for every figure, and is the one step that changes the game at 1 and 1.** For the five figures rendered from 25 degrees the share is 0.423. Which picture is nearest a heading is each figure's own camera's business, and it belongs with the walks (leafy-stork) and the sixteen ways (polite-raven). It goes out of this plan.

### 10. The counts, and the check's table

- **"About 330 of 535 ask the object" is too high.** Section 5 puts "about 70 of its 90" of the resistance's lines under the share of distances. Of every fourth of those 90 lines (23 lines), 6 print a distance into the log, 5 order places by nearness, 5 are a walked length or a step, and 2 hold a reach. The true count is between the two plans' 90 and 330, and a builder's own sorting stays the measure, as section 5 says.
- **The check as specified cannot tell a vector's `length()` from a string's**, and 92 of the 535 lines are under `src/ui`, `src/dev` and `src/telemetry`. A table of functions excused one by one is a tax on every later pull request that measures a label. The check reads the folders that hold lengths of the world (her, the crowd, the events, the resistance, the world, the routes, the city) and leaves the rest out by folder.

### 11. The far sidewalk is not told

**Section 10 has "crossing a street across gets her furthest out of a noise" and the list of things told in section 13 does not.** The Opus plan measured it (Probe 1, today's radii): from the far sidewalk of a street running across the man who shouts goes from 4.7 points off the bar to never heard, the curfew's announcement from 2.0 points to never heard, the fire truck from 25.2 to 8.8. It brings back "crossing answers nearly everything" on half the streets, which azure-elk's plan set aside. It is told with those numbers beside the run that shows it.

### 12. A pair with the distances over the speeds only reports

**V7 "reports and still plays": at 0.643 and 1, 35 of 47 rows warn too briefly going up (probe N5), and the trial is played like that.** So the player judges round noises in a game that is unfair in one direction, while the horn and the lights do follow the settings. What would ship at such a pair is longer warnings, so the trial has them too: a row's warning is as many times longer as `GroundRule.slowest_way_out()` answers (1.56 at 0.643 and 1, 1.24 at 0.643 and 0.8, 1 where the shares are equal), applied where the catalogue is made, as the chargers' timing of `--chargers` is. The log still names the rows.

### 13. Eleven steps, and the distances come sixth

**The player has speeds and distances together for a pass after five pull requests and for a chase after six.** The cut by share and by module both gives V2 and V3 (after V2 alone a road running across takes her 1.62 s to cross against a horn timed for 2.2 s, a margin of 1.36 where 2 is asked, probe N3), V5 and V6, V7 and V8. The Opus plan's cut by module alone is four build steps. The joint list is in (c).

### 14. B1 is under way as another entry's

**`--block-deep <tiles>` and step B1 are the city's sizes now** (branch feature-curly-marmot-the-citys-sizes-are-settings: `CitySizes`, the object holding a block's width and depth, a tile's width and height and the streets' widths, with flags such as `--block 10x13`). B1 leaves this plan, and no second flag for a block's depth is made.

### 15. Smaller

- **The range ends at 0.643**, "under it a thing would be slower than its own picture allows". Her own pictures stay at 25 degrees, where a foot stays put at 0.423, and #2515 makes the speed up the screen free to play with. The range is 0.4 to 1, with the same sentence about which pictures slide where.
- **Two keys at once** is taken up in (c).

## (c) Each difference, and whose way the joint plan takes

| Difference | The joint plan takes | Why |
|---|---|---|
| Where the rule lives | **Fable's**: two shares in one object made at start and handed on by the map; `--up-the-screen <speeds> <distances>` | inbox #2514; designing-classes; (a) 1 |
| How it is switched on | **Fable's**: every step ships 1 and 1 and works at every pair; no flip | the player tries from the first pull request; (a) 10 |
| The share | **Fable's**, range widened to 0.4 to 1 | #2514 rules out one fixed number; (b) 15 |
| A block's depth | **neither**: the city's sizes, under way | #2506; (b) 14 |
| Catches | **both the same**: by the share of distances | a pursuer drops his body when he sets off; the Opus plan's Probe 4 shows the 0.10 to 0.39 s a catch left seen costs |
| A deadly core round a solid body | **Opus's**: seen, as a touch | 29.6 px against 42; (b) 1 |
| "Nearest" | **Opus's S6**, with each step's cost asked of the tile grid and the share of speeds, not 2 and 3 | the player's words (inbox #561 in coral-bunny); (a) 7, (b) 4 |
| The lights | **neither**: the offset and the amber follow what is driven, the cycle keeps 21.3 s | the wave needs no whole number; (a) 3, (b) 5 |
| Where T2 sits | **neither**: as signed, straight after H; P measures again on the pick | counted by the street as seen it does not read the shares; (b) 6 |
| What the crowd's factor becomes | **Fable's**: people on each px of street as seen stay (0.77) | bodies are seen px; the Opus plan's Probe 3; (a) 6 |
| The dawn's rules | **Opus's**: unchanged | the lemma both plans state; one seed is one day at every pair; (b) 7 |
| The day's clock, the sleep rate, the calm | **Opus's**: untouched until T1 | no trial day runs out; balance; (b) 8 |
| The far sidewalk, nearly silent on a street running across | **Fable's way to decide it** (a run at two pairs, the scale stays 1.25), **with Opus's numbers told** | #2514; (a) 8, (b) 11 |
| A pair with the distances over the speeds | **Fable's**, changed: warnings lengthen by the slowest way out, and the log names the rows | a trial is what would ship; (b) 12 |
| A press on the diagonal, pointer | **both the same**: she walks where it points | "A press is a heading" (`docs/MECHANICS.md`) |
| A press on the diagonal, two keys | **Opus's**: 45 degrees on the ground, 33 on the screen at the rule at full | below |
| Which picture is shown | **neither**: leafy-stork's and polite-raven's | (a) 9, (b) 9 |
| The test | **Fable's**: by module, on rules handed in, the same tick and 0.01 px; **Opus's probes as the cases** | writing-tests; (a) 4 |
| The check | **Fable's kind** (every distance and length), by folder | 13 lines of 535; (a) 5, (b) 10 |
| The recipes | **Opus's**: walked again, in P; refused at a pair that is not shipped | 18 of 26; (b) 2 |
| The save | **neither**: untouched before P | (b) 3 |
| Six steps against ten | **five build steps and the pick**, below | the aim |

**Two keys at once.** Every device presses the same four actions (`TouchControls.set_axis()`), and `Stroller._physics_process()` reads one vector, so it cannot tell two keys from a tap at 45 degrees. `design.md` reads that vector as a heading on the screen for all of them, which needs no line in `TouchControls`. The Opus plan reads it as a direction on the ground and turns a pointer's direction where it is pressed. I take the Opus plan's, for three reasons: it is the player's "take the expected speeds and shrink their vertical axis" to the letter wherever no aim is lost, and keys have no aim; the mother's step is then the same line as a lane mover's; and the eight headings of the keys are the eight the pictures are turned to, so her diagonal picture is 9.8 degrees off her heading at the rule at full and not 22.1 (0.17 of a stride slid sideways against 0.38, the sines of those angles; 22.1 is today's). Its price: `TouchControls` is handed the share of speeds, and a developer's walk script, which presses the same axes, means its bearings on the ground. At 1 and 1 both are today's game.

### The joint steps

**Each works at every pair, ships 1 and 1, and at 1 and 1 changes nothing.**

| | Mechanism | Made from | She can try |
|---|---|---|---|
| **J1** | The two shares are settings in one object handed on, and she walks by the share of speeds | V1, under way, less the save; a recipe refused at another pair | her walk |
| **J2** | A reach is measured by the share of distances: a field, a notice, a stand-off, a catch, the mark over her head; a solid thing's deadly touch stays seen; a warning lengthens by the slowest way out | V5, V6 and the contracts of V7; the Opus plan's S4 | **speeds and distances together**: a pass at `0.643 0.643` beside `0.643 1` |
| **J3** | Whatever walks or drives among the events covers its way by the share of speeds, and what starts off screen counts the screen's edge as it is walked | V4, the leads of V7, the event cars of V3; S3 | a chase and a warning in every direction |
| **J4** | The crowd and its traffic: a lane is covered by the share of speeds, and the horn, the amber and the lights' offset read the street as walked and driven | V2 and V3; S2 | the streets, fair to cross |
| **J5** | The nearest place is the nearest to walk | S6 | the arrow |
| **P** | The pick ships: the pair in `Tuning`, the 18 recipes, the measurements, the docs | P, and what S5 measures | the game as picked |

- **J2 second**, because it needs only J1's object and waits on none of the vehicles' steps once the dawn is left alone. Until J3 a pursuer still runs up the screen at his whole seen speed, so chases are tried from J3, and J2's description says so.
- **J4 after H**, which writes the same car code. J3's event cars after J, or before it with J merging main.
- **J2 is the largest**: about 85 of the list's lines by `design.md`'s own table (25 of fields, 60 of ranges), one method asked throughout. If its builder finds it more than one review reads, the cut is fields first and ranges second, and the first half is still the build with speeds and distances together for a pass. This is the one place I expect the Opus critic to differ.
- **Among the signed steps**: H, T2, I, J, K, T4 as signed; P after K and T4; T1 and T3 after P. No release from G until T3, as signed.

## What reached the orchestrating session early

Sent while V1 is being built, since V1's row of `design.md` is its brief: the object stands; no line in the save ((b) 3); a recipe is refused at a pair that is not the shipped one ((b) 2); two keys at once is open between the two sides and is one line in `Stroller._physics_process()`, worth holding V1's merge for and not its build.

## For the player

**Nothing new to answer.** The Opus plan's two questions fall away: the first by inbox #2506, the second because it is a run (J2). What the joint plan tells with the runs, beyond `design.md`'s list: from the far sidewalk of a street running across most noises are no longer heard at the rule at full; with two keys held she walks a flatter diagonal, 33 degrees and not 45; the truck that backs in ends her day at the same distance on the screen from every side.
