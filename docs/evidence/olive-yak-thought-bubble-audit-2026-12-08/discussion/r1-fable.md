# Round 1, Fable: on the Opus plan, and what the joint plan takes

Read: `plan-opus.md` whole, against the code on origin/main a9b5a1e9e (no Godot run this round), my own runs (`game-runs-fable.txt`, the three stills) and the record striped-newt with its entry feathery-sparrow (PR #2067, read in its worktree; its evidence folder is not on disk there, so its counts are the record's).

## 1. Step 1, settled: no plain person in a cloud (ships first, alone)

The two plans agree on the picture and where it is chosen. They differ on whether the neighbor and the other mother are in this step. They are: the player asked whether they saw a pedestrian in a cloud, and that has two true answers.

**1.1 The dog-only picture.**
- It is one region, `events/dog` (`EventPictures.DOG`, the side view and first step of `DOG_BY_VIEW`, `art/events/dog.svg`: the tan dog with the blue collar, "drawn low and braced"). No walker, no lead, no new art. It is the picture the street draws at the end of the lead (`FigureLook._draw_dog_walker()`), so the rule that a cloud shows the thing as the street draws it holds (speckled-elk #1811).
- Size: the region is 26x20; the room beside a sign is 28x20 (`ThoughtBubble.PICTURE_BESIDE`), so the dog is laid at its own size, where the walker (18x42) is shrunk to under half. The three amber sound lines (`HintSigns`, the noise sign, 12x20) stand beside it as today; the words are unchanged ("That's loud. Let's cross at the crosswalk.").
- Code: `EventPictures.thought_picture_of(look)` returns `[DOG]` for the dog walker's look and `silhouette_of(look)` for every other; `EventInstance.thought_picture()` reads it (empty with no row, as `silhouette()` is); `SeenThing` takes `event.thought_picture()` and its reader is renamed `picture()` (it is no longer the badge's silhouette); `SeenThingWatcher.subject()` returns it. The choice lives in `EventPictures` because a part under `src/events/data` may not name a view class.
- Untouched: the screen-edge badge (`DangerEdge` reads `silhouette()`, still the walker; the loose dog owns `events/dog` as a badge under `_test_every_look_carries_its_own_silhouette`, which reads `icon_for()` and is not changed), and the two other watchers with a subject (turn back, the hut), which keep `silhouette()`. The thought picture is deliberately outside the one-badge-a-look rule: the dog walker's dog and the loose dog (the dog that runs at her trailing its lead) show the same dog, and that is true, both are a dog that barks.

**1.2 The neighbor (the man who leaves his door beside hers for work every morning of days 1 to 9) gets no thought.**
- Opus describes him only as the day-10 task's neighbor and counts nothing for him, because the saved probe it counted from runs no story happenings. In the game's own run his cloud is the first thing day 2 says: `walk_past/fine_quiet` at 0.0 s on seeds 4431 and 5165 (2 of 6; `game-runs-fable.txt`, still `pedestrian-neighbor-day2-seed4431.png`): his picture alone, no sign, "That one is quiet. We can walk past it." `Happenings` sends him from 48 px beside her door on every day before `ResistanceSteps.NEIGHBOR_DAY`; its own comment and docs/NARRATIVE.md say nothing points at him. A cloud points at him.
- **None, by declaration on his row.** No case, any day, the day of the task included (that task has its red arrow).

**1.3 The other mother (the mother with a pram who stops her to chat for 5 s, from day 1) gets no thought.**
- Both plans pick none (Opus F6, my F2). Today the rule can give her "We can squeeze past this one." (4 of 900 day-1 probe walks, 1 of 450 on day 2, Opus's count) and "Loud, but across the street. We're fine." (sorted so once on my probe, day 1 seed 5165). Both are false: her hold reaches 48 px and the row's own comment says no line on her sidewalk walks past her; her field is 4.5, under the walking decay of 6. Her true lesson (she will stop us) has no words yet and is a fork for the sheet, not this step.
- **None, by declaration on her row.**

**1.4 How "none" is said: the row declares it.** New part `src/events/data/parts/thought_spec.gd`: `ThoughtSpec.by_its_case()` (the default, today's behaviour) and `ThoughtSpec.none()`; `EventDraft.thought(spec)`, `EventDef.thought()`, `EventInstance.has_a_thought()`; `SeenThings._is_a_thing()` also asks `has_a_thought()`. The reason stands in the row's comment, as the cat's `unannounced()` has its. I drop my `none(why)`: a string nothing reads is dead data.
- Why not Opus's guard (harmless only for a solid body that is not a figure, its step 2) for these two: see 2.1, `is_a_figure()` cannot be built from a behaviour that exists. The solid half alone would silence both of today's harmless lines, but not the mother's "Loud, but across the street" (`_case_of()` gives *fine, far* to anything with any field that stands across: `loud := event.peak() > 0.0`), and it would tie the neighbor's silence to a body flag that has other reasons to change. Each of the two has a reason of its own that is not about bodies. The solid guard is taken as a later, general rule (section 3).

**1.5 Tests, each with the mutation that fails it.**
- `tests/test_event_views.gd` (where `silhouette_of()` and `EventInstance.silhouette()` are already held, lines 1832 to 1861; Opus puts it in the catalogue suite, which tests rows, not the picture table):
  - the dog walker's thought picture is `[events/dog]` and holds no `events/person`. Mutation: delete the dog walker's branch.
  - every other look's thought picture equals its badge silhouette, wheels included. Mutation: a second override. (Each later override is then a listed decision.)
  - a live dog walker's `thought_picture()` is its row's, a wheeled row keeps its wheels, an instance with no row has none. Mutation: `thought_picture()` returns `silhouette()`. The comment of `_test_a_live_event_is_shown_small_as_its_rows_silhouette` stops claiming the bubble shows the silhouette.
  - The badge needs no new test: making the dog walker's badge the dog already fails `_test_every_look_carries_its_own_silhouette`.
- `tests/test_seen_things.gd` (its things are `FakeEvent`s):
  - Opus's test, taken as written: a fake whose badge silhouette and thought picture differ; the seen thing carries the thought picture. Mutation: `SeenThing` reads `silhouette()`. Better than mine, which used a real dog walker.
  - a thing whose row declares no thought is offered in no case: the same fake, flag off, sorts *fine, quiet* on her sidewalk, *fine, with room* with a weak field, *fine, far* across the street (the fixture proven live), and with the flag on is in none. Mutation: drop `has_a_thought()` from `_is_a_thing()`.
- `tests/test_events_catalogue.gd`: the shipped neighbor and other mother declare no thought and the dog walker has one. Mutation: remove either declaration.
- No new `test_hint_pictures` test (Opus is right: a subject wins already); I drop mine.

**1.6 Before and after, captures.** Opus's probe run for the picture (`dotted_hare_glow_cross.gd` printing each show's regions: `events/person` on 900 of 900 day-1 walks before, 0 after, the thought lists, glow lines and frames holding two texts identical). Mine for the neighbor, which that probe cannot see: the twelve game walks of `game-runs-fable.txt`, same commands; after, no `walk_past/fine_quiet` at 0.0 s on day 2 seeds 4431 and 5165 and every other line as before (any other difference is reported). Captures in the PR body: day 1 seed 4400 before and after (`tools/shot.sh out.png 8 --seed 4400 --day 1 --walk 1.7e0.2s4.9e1.3n --player-view --press snapshot_burst 3.6`), day 2 seed 4431 at 1.2 s with no cloud. Docs: the bubble's and the dog walker's rows of docs/EVENTS.md. One record. Review item: does a dog beside three sound lines read as "the dog barks, cross".
- The agent's brief names the **cues** skill by hand: no hook row covers `src/player/hints/**` until the rule step lands.

## 2. Where the Opus plan is wrong

**2.1 `is_a_figure()` has no behaviour to read.** Opus builds it from "the figure family, `EventLooks` building it a `FigureLook`". `EventLooks.for_row()` (lines 18 to 25) builds a `FigureLook` for the skip, the food cart, the two craters, the steam, the loudspeaker mast, the cat and the mouse as well as for people, and builds the cafe tables and the protest (people) as a `RankLook`. So Opus's own step-2 tests contradict it: "a skip stays fine, quiet; the food cart stays fine, with room" both fail if a figure is a `FigureLook`. A list of the looks that are a person is a table keyed on the row's picture, which section 4 of that plan says it must not be. And "or that holds her" folds a second, unrelated behaviour under the same name. A row saying what it is to the player is the honest form of the same thing.
**2.2 The record it leans on is the one #2066 overturns.** The record sunny-tapir-gray-llama, line 65, rejects naming the thought of each row "(a table of lessons): the cases are decided in `SeenThings` for every row, and nothing is keyed on a row's id or picture". That is a planners' rejection, and the rule it protected is what the player now calls generalizing badly, asking for each possible bubble to be thought through (inbox #2066 in velvet-kestrel, second statement). Opus answers a complaint about deriving by deriving more (two new predicates in `_case_of()`).
**2.3 The audit of the cases stops at days 1 and 2.** Section 2.2 lists "the rows that reach each on days 1 and 2", from a probe with no moments and no happenings. The player asked for every possible bubble. Missed, all from `_case_of()`:
- *between* ("pass between them") goes to anything that beats and reaches both sidewalks: the night raid (passing within 225 px lets its men out, `HuntSpec.letting_out(2)`), the protest, the street musician, the ice cream van. Changing the words does not fix the night raid.
- *cross* goes to things that come at her faster than she walks (the loose dog at 132 px/s toward her, the schoolchildren, the street chase), with a crosswalk up to ten tiles away.
- *fine, far* goes to any field at all across the street (1.4 above: the food cart at 10 over 38 px, a poster crew at 5), with words that begin "Loud".
- the burning building is sorted *fine, quiet* while its fire engine is on the way.
**2.4 "We can squeeze past on the far side."** In this code and in English "far side" is the other sidewalk (`FarSidewalk`, "Loud, but across the street"); the case means stay on this sidewalk, in its other lane. The new words teach crossing for a thing that needs none. Keep today's line.
**2.5 Step order.** Opus's step 0 (the rule) goes first; the coordinator has the dog walker's picture first and alone. The rule touches no shared file and runs beside it.
**2.6 Smaller.** The count after the crossing is 372 of 450 (377 with five walks that never crossed), by the record striped-newt, not 381. "A door with no hut in sight waits for one" leaves the alley post (a guard alone, `checkpoint_post`, no hut ever) with no thought for good. The cafe sitter layered on the table and two children side by side both need a new placement in `HintPictures`: `_silhouette()` draws every layer into the first region's rectangle, so a sitter would be stretched to the table (Opus notes this for the children only). Citations of inbox notes take the form "inbox #2045 in teal-gecko".

## 3. Where the Opus plan is better, and I concede

- **The counts.** 450 seeds on two walks against my six, and my six are the probes' hand-picked troubled seeds. "Not that way" about lesson (2)'s market stall on "3 of 6" overstates it: the stall is *fine, far* on 427 of 450. My still (seed 5152) is real but rare.
- **"Not that way" only where that way is open.** A geometric rule (the street straight on is open from the junction to the thing, or the thing is what shuts it, as day 2's crash) is a better criterion than mine (who placed the thing). My F6 and step 3(b) give way to it. One addition from my still: a thing that stands across the street her way goes on along is *fine, far* before it is *not that way* (in `_case_of()` the *not that way* test runs first; test: the line changes side and goes on, a loud thing on the sidewalk it leaves is *fine, far*; mutation: the old order).
- **The solid guard**, without the figure half: *fine, with room* and *fine, quiet* only for a solid body. True by the words themselves, and it catches the burning building. Taken as the rule's floor under the declarations.
- **"Loud in bursts. Let's pass when it's quiet."** "Between them" reads as two things. Taken, for the rows that declare timing.
- **Poster crews get no harmless thought.** A man alone in a cloud with no sign is the picture the player objected to. I had kept them.
- **The seen-thing test with a mock whose two pictures differ; no hint-pictures test; the hut preferred where a door has one; two schoolchildren (larger at 20 px than my three); the cafe's sitter as a fork for the sheet; the rule's sentence that the case is written down before a bubble is added or its trigger or picture widened.**

## 4. The lessons in order, with striped-newt's finding folded in

Day 1 (gentle-owl #1253; the slots are `TutorialLessons`, street 0 to 3):

| Lesson | Thought today | Joint verdict |
|---|---|---|
| (2) the market stall on the far sidewalk of her first street | "Loud, but across the street. We're fine." on 427 of 450 | keep; never *not that way* (section 3) |
| (3) the dog walker, sent toward her on the next street before she turns the corner | "That's loud. Let's cross at the crosswalk." on 450 of 450, with the glow line's cross half | keep, the dog in the cloud (step 1); **its crossing must be true to the end (below)** |
| between (3) and (4) | "The sidewalk is blocked. Let's cross the street." 4 to 5 s after she crosses, pointing back over that street, on 372 of 450 crossing walks; the stall asks first on 432, 110 to 142 px ahead on the sidewalk she stepped onto | **never raised there: a wrong lesson made by two true thoughts** |
| (4) the delivery van shutting her sidewalk | "The sidewalk is blocked. Let's cross the street." | keep: this is the lesson that line was written for, and it should be the first time she reads it |
| (6) the man shouting | *between* or *keep away*; none on 2 of my 6 game walks (a stranger took the row on seed 4400) | keep; counted under the lesson's own id; words per section 3 |

**Does the order of (2) and (3) make sense? The order does; the place does not.** (2) says across the street is far enough, (3) then asks her to use that: a ladder, and the player's order. But (3) sends her onto the sidewalk (2) put its noise on. The stall has just been called loud from across, the dog's thought sends her beside it, and the next thought sends her back toward the dog. A player who obeys every thought learns that the first one was wrong. The entry feathery-sparrow leaves open whether that is the player's to call a defect; inbox #2066 in velvet-kestrel's second statement settles it (a bubble that teaches a wrong lesson does not appear or is altered), stated as a reading, not sent to the board.

**Why it happens, in the code.** `FarSidewalk.is_a_way_across()` is the one test both cross thoughts ask. It checks open tiles, no shutting body, and a crosswalk within ten tiles, over a stretch: for a noise, only abreast of the noise (`_crossing_answers()`: the thing's position plus or minus `heard_within()`), never the sidewalk between where she steps off the crosswalk and that stretch; and it never asks whether the far sidewalk is itself in another thing's noise. And `SeenThings.spend()` makes the stall mute once "we're fine" is said, so beside it only the blocked-sidewalk thought can speak.

**The fix, one step of its own, second in the order** (it is what a player who obeys the first cross thought meets on 372 of 450 seeds):
1. *The rule:* a sidewalk a thought sends her to is open **and under the walking decay** from the crosswalk through the stretch she will walk (`FarSidewalk`, asked by both `SeenThings._crossing_answers()` and `CrossStreetWatcher`). Tests in `test_far_sidewalk.gd` and `test_seen_things.gd`: a loud solid thing on the far sidewalk between the crosswalk and the stretch abreast means no *cross* (mutation: the abreast-only stretch); a far sidewalk in a loud thing's reach is not a way across for the blocked-sidewalk thought (mutation: drop the noise check). The existing test that a body far past the noise does not shut crossing stands.
2. *The layout:* with the rule alone lesson (3) loses its cross thought, and the glow line with it, wherever the stall is in the way. So the stall's slot (`Slot.new(NOISE_PASSED_WIDE, 0, Sidewalk.FAR, From.MIDDLE)`) or the dog walker's send (`EventDirector`, he may set off before she turns the corner) moves so that she is past the stall's reach where the dog's crossing lands. Which of the two, and which street the probe's walker crosses, I could not settle from the record; the step's first act is to read the seven bursts.
3. *The number:* striped-newt's `FIRSTASK` and `BLOCKED`: the stall as first asker 432 to 0, `BACK` 372 to 0, with the dog walker's cross kept at 450, the stall's *fine, far* at 427 and the glow line's cross half as dotted-hare counted it.
Fork, not built: whether a thing told "we're fine" from across may speak again once she stands beside it (pick: no, few bubbles, curly-moose #819; with the layout fixed she is not sent there).

## 5. The joint plan, in order

1. **No plain person in a cloud** (section 1). Beside it: **the rule** in cues, Opus's opening sentences plus my list of when a bubble is not raised (no lesson; false for that thing; a part that is not the lesson; she cannot act in time; the game then does the opposite, which striped-newt now evidences) and "a row that declares none raises none"; the hook row for `src/player/hints/**`, CLAUDE.md's table, `tools/test_rules_hooks.sh`; flagged to the player as a skill gap.
2. **The lessons in sequence** (section 4): a cross thought never sends her to a shut or loud sidewalk; the stall and the dog walker laid so (3) is true.
3. **"Not that way" only where that way is open** (Opus's step 3, plus *fine, far* first). After 2: both touch `seen_things.gd`.
4. **Every row declares** (my step 2: `ThoughtSpec.to_avoid()` with `.crossed_for()`, `.timed()`, `.fine_across()`; harmless with room; harmless quiet; none), over Opus's solid guard as the floor; cat, mouse, squirrels, burning building, poster crews, and the rows `_is_a_thing()` names today declare none; things that come at her are *keep away* only; *between* only for rows that declare timing. One sheet of every cloud at its real size with its words and its lesson, in the PR body: what the player judges.
5. **Pictures and words** (Opus's step 4): two schoolchildren, the cafe's sitter if the sheet says the bare table fails, the hut preferred, the alley post's own line, "Let's pass when it's quiet."; the probe of the man shouting passed timed against untimed.

## 6. Open between us after this round

- Declaration on the row (mine) against derived guards only (Opus's): section 2.1 and 2.2 are my case; Opus's solid guard stays either way.
- The test file for the picture (views suite, mine; catalogue suite, Opus's).
- The alley post: its own line (mine) against no thought (Opus's).
