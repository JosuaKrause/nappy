# Every thought bubble teaches one true lesson: the joint plan (inbox #2066 in velvet-kestrel)

Planners: Fable and Opus. Sources: `design-fable.md`, `plan-opus.md`, `discussion/r1-fable.md`, `discussion/r1-opus.md`, the record striped-newt and the entry feathery-sparrow (PR #2067, open). Code read at origin/main a9b5a1e9e. This file is the design: a builder of steps 1 to 3 needs nothing from the four files above, and the table of docs/EVENTS.md that steps 1b and 4 write is drafted in `design-fable.md`, sections 3.1 to 3.3.

**The player's words** (inbox #2066 in velvet-kestrel, three statements, not yet filed): a pedestrian in a thought bubble teaches a wrong lesson, since a pedestrian is not a thing to avoid; the tutorial is generalized badly, and each possible bubble is to be thought through for what it teaches and how, and one that teaches nothing or something wrong does not appear or is altered; the dog walker's bubble draws the walker, who makes no noise, where the dog does.
**Kept:** a thought at first sight, to avoid or harmless (inbox #2045 in teal-gecko); few bubbles (curly-moose #819); no flood (inbox #2040 in dappled-hawk); the picture is the thing as the street draws it (speckled-elk #1811); the lessons and their order (gentle-owl #1253, minty-dolphin #834); no aid that exists only in the tutorial (merry-wombat #1841).
**Reversed, planners' picks only:** the record sunny-tapir-gray-llama's rejection of each row naming its thought; the record sunny-tapir's pick that the dog walker is in view while the market stall is still ahead.

## What was found, in short

- Three event rows put a plain person in a cloud. **The dog walker**: the cloud is `events/person` (the walker alone) beside three sound lines, "That's loud. Let's cross at the crosswalk.", on 450 of 450 day-1 probe seeds on both walks. **The neighbor** (the man who leaves the door beside hers for work every morning of days 1 to 9): his picture alone, "That one is quiet. We can walk past it.", at 0.0 s of day 2 on game seeds 4431 and 5165 (2 of 6; the probe runs no story happenings and never sees him). **The chatting mother** (the mother with a pram who stops her 5 s to chat): "We can squeeze past this one." on 2 of 450 day-1 seeds (both walks) and 1 of 450 day-2 seeds. No crowd pedestrian can be a cloud's picture.
- After she crosses for the dog walker, "The sidewalk is blocked. Let's cross the street." goes up 4 to 5 s later and points back over the street she crossed, on 372 of 450 crossing walks; the lesson's market stall asks first on 432 (the record striped-newt). Seed 1's played walk: she crosses her first street to the stall's sidewalk, the stall stands four tiles on, and the cloud sends her back to the sidewalk the dog walker is on.
- "That's loud. Let's not go that way." is said about things beyond a sealed street mouth (day 1: leaf blower 123/180 of 450 on the two walks, cafe tables 51/65, stall 29/31, pigeons 15/16, man shouting 12/14), where the barrier and not the noise is why she cannot go there; and, rarely, about lesson (2)'s own stall on the street her way goes on along (game seeds 5152, 71717, 5165).
- The rule that sorts every row alike also gives "pass between them" to the night raid, "cross" to things that come at her faster than she walks, "Loud, but across the street" to any field at all, and "that one is quiet" to a burning building.

## Order

| Step | What | Waits for |
|---|---|---|
| 0 | Inbox #2066 in velvet-kestrel is filed (the orchestrating session; docs only) | nothing |
| 1 | No plain person in a cloud | step 0 (for the citation's name and the queue item) |
| 1b | The rule in the cues skill, its hook row | merges after step 1 (it names `ThoughtSpec`); built beside it |
| 2 | The dog walker no longer lands her at the market stall | PR #2067 merged; step 1 |
| 3 | "Not that way" only where that way is open | step 2 (`seen_things.gd`) |
| 4 | Every row declares its thought; the sheet of every cloud | step 3 |
| 5 | Pictures and words | step 4 (its words part may run beside step 3) |

Every step is one pull request with its record, its review item where a person judges, and its queue item resolved (`tools/ci_code_pr_queue.py`). Every step measures on both instruments: the 450-seed probe `tests/probes/dotted_hare_glow_cross.gd` (`GLOW_DAY=<1|2> GLOW_SEEDS=1:150` and `1000:1299` through `tools/test.sh`; it has no physics, no crowd, no happenings) and the game's own run (the twelve `tools/shot.sh` walks listed in `game-runs-fable.txt`, which has the neighbor and strangers).

## Step 0: the filing (the orchestrating session's)

Inbox #2066 in velvet-kestrel is filed as **inbox**'s `references/filing-a-batch.md` says: `tools/inbox.py draft 2066` into a playtest file from `tools/new-name.sh playtest`, the pull request's description carrying `Filed from #2066`, `close --pr P` after the push. Queue: one new entry (band now), "Every thought bubble teaches one true lesson", with one item file per step 1, 1b, 3, 4 and 5; step 2 is the existing entry feathery-sparrow (the sidewalk-is-blocked thought sends her back over the street she crossed for the dog walker), which this audit answers; and one new entry (band later), "The dog walker's screen-edge badge draws the walker alone", proposed and not asked for. From then on every citation reads `inbox #2066 in velvet-kestrel`; below, `<name>` stands for it.

## Step 1: no plain person in a cloud (ships first, alone)

**What the player gets.** The dog walker's cloud holds the dog, at its own size, beside the three sound lines; words unchanged. The neighbor and the chatting mother raise no thought on any day. Nothing else changes: the screen-edge badge still draws the walker, every case and every count is as before.

**Skills the brief names:** events, balance (`event_catalogue.gd`; no number moves), cues (by hand: no hook row covers `src/player/hints/**` yet), godot, designing-classes, writing-tests, verify.

**Code.**
1. `src/events/data/parts/thought_spec.gd`, new, a value like `WarningSpec` (nothing changes it once made): `static func by_its_case() -> ThoughtSpec` (a thing seen is sorted into its case as today), `static func none() -> ThoughtSpec`, `func raises() -> bool`. Its header says what it is for: whether a row may be the subject of a thought about a thing seen, and that a row with none is offered in no case.
2. `src/events/data/event_draft.gd`: `var _thought := ThoughtSpec.by_its_case()`, the writer `thought(spec: ThoughtSpec)` among the part writers, `drafted_thought()`, and `copy()` carries it (`build()` builds from a copy, so a writer `copy()` forgets is lost on every row). `src/events/data/event_def.gd`: reads it in `_init()`, `thought() -> ThoughtSpec` for the events folder and the question `raises_a_thought() -> bool`.
3. `src/events/simulation/event_instance.gd`: `has_a_thought() -> bool` (its row's `raises_a_thought()`; false with no row) and `thought_picture() -> Array[StringName]` (`EventPictures.thought_picture_of(_def.picture())`; empty with no row). `silhouette()`'s comment stops saying the thought bubble shows what the badge shows.
4. `src/events/simulation/views/event_pictures.gd`: `static func thought_picture_of(look: EventDef.Look) -> Array[StringName]`: `[StringName(DOG)]` for `EventDef.Look.DOG_WALKER`, `silhouette_of(look)` for every other look. `DOG` is `events/dog`, `DOG_BY_VIEW["side"]`: the 26x20 side view the street draws at the end of his lead, already on the `events` atlas page the bubble reads. One layer: no walker, no lead, no new art. The choice lives here because a part under `src/events/data` may not name a view class.
5. `src/player/hints/seen_things.gd`: `_is_a_thing()` also requires `event.has_a_thought()`; the header's list of what no case names gains "a row that declares no thought". `src/player/hints/seen_thing.gd`: takes `event.thought_picture()`; the field and reader `silhouette()` are renamed `picture()`. `src/player/hints/seen_thing_watcher.gd`: `subject()` returns it. `HintPictures`' header says a thing seen is shown as its thought picture.
6. `src/events/data/event_catalogue.gd`: `row.thought(ThoughtSpec.none())` in `_neighbor()` and `_chatting_mother()`, each under a comment with its reason. The neighbor: nothing points at him (docs/NARRATIVE.md), and a passer-by is neither to avoid nor to point at (inbox #2066 in velvet-kestrel). The chatting mother: neither harmless line is true of her (her hold reaches 48 px and costs a 5 s stop; her field is under the walking decay), and her own lesson has no words yet.
7. `tests/fake_event.gd`: `var no_thought := false` answering `has_a_thought()`, `var badge_names` and `var thought_names` answering `silhouette()` and `thought_picture()`.

**Not changed:** `DangerEdge` (the badge reads `silhouette()`), `EventPictures.icon_for()`, the turn-back and hut watchers (they keep `silhouette()`), `HintPictures.of()`, `HintSigns`, `Texts`. The thought picture is outside the rule that no two looks share a badge: the dog walker's dog and the loose dog (the dog that runs at her trailing its lead) show the same dog in a cloud, both a dog that barks.

**Tests, each with the mutation that fails it.**
- `tests/test_event_views.gd` (it already holds `silhouette_of()` and `EventInstance.silhouette()`):
  - the dog walker's thought picture is `[events/dog]`, `EventPictures.DOG == EventPictures.DOG_BY_VIEW["side"]`, and it holds no `EventPictures.PERSON`. Mutation: delete the dog walker's branch of `thought_picture_of()`.
  - every other look a shipped row draws has `thought_picture_of(look) == silhouette_of(look)`. Mutation: a second override.
  - a live dog walker's `thought_picture()` is its row's; a live reversing lorry's keeps its wheels; an instance with no row has none. Mutation: `thought_picture()` returns `silhouette()`.
  - `_test_a_live_event_is_shown_small_as_its_rows_silhouette`'s comment no longer says the bubble shows the silhouette. The badge needs no new test: a dog for the dog walker's badge already fails `_test_every_look_carries_its_own_silhouette`.
- `tests/test_seen_things.gd`:
  - a thing seen carries its event's thought picture, not its badge: a `FakeEvent` whose two differ. Mutation: `SeenThing` reads `silhouette()`.
  - a thing whose row declares no thought is offered in no case: the fake, quiet and on her sidewalk ahead, sorts *fine, quiet*; with a weak field, *fine, with room*; across the street, *fine, far* (the fixture proven live); with `no_thought` each is none. Mutation: drop `has_a_thought()` from `_is_a_thing()`.
- `tests/test_events_catalogue.gd`: every shipped row drawn as the neighbor or as the chatting mother declares no thought, and no other row does (step 4 replaces the second half). Mutation: remove either declaration.

**Numbers, before and after.** The probe gains one line a walk, `PICTURES`: per show, `hint/case/row` and the region names of the subject its watcher handed (`HintWatcher.subject()`), and a summary of how many walks held `events/person`. PR #2067 edits the same probe file: branch after it merges, or merge main when it does (**merging-main**).
- Probe, day 1, 450 seeds, both walks. Before (run at main with the new line): a show holding `events/person` on 900 of 900 walks, the dog walker's. After: 0, and `events/dog` on 900.
- Probe, the chatting mother's `walk_past/fine_room`: 4 of 900 day-1 walks and 1 of 450 day-2 walks before, 0 after; on those five walks any thought that takes its place is listed.
- Probe, everything else: the `SHOWS`, `SAID`, `NOTTHATWAY` and `TEXT` lines of every other walk are identical before and after (a diff of the two outputs, shown empty), "frames holding two texts 0" included.
- The game's own run, the twelve walks of `game-runs-fable.txt`: before, `walk_past`, case `fine_quiet`, at 0.0 s on day 2 seeds 4431 and 5165; after, no such line, and every other thought line as before (any difference reported). Then the same on the 24 seeds of the city suites, days 1 and 2.

**Captures, in the pull request's description** (**session-captures**): the dog walker's cloud before and after, `tools/shot.sh out.png 8 --seed 4400 --day 1 --walk 1.7e0.2s4.9e1.3n --player-view --press snapshot_burst 3.6`; day 2 seed 4431 with no cloud, `tools/shot.sh out.png 1.2 --seed 4431 --day 2 --walk 1.7e0.2s4.9e4.9n1.4e9.8n5.6e0.5n0.2e --player-view`, beside the before still (`pedestrian-neighbor-day2-seed4431.png` here).

**Docs in the same pull request.** docs/EVENTS.md: the parts table gains `thought()`; the "Thought bubble over the player" row of the cue table says a thing seen is shown as its thought picture, the dog walker's the dog; the dog walker's, the neighbor's and the chatting mother's rows say what each does about a thought. The decision record (`tools/new-name.sh decision --entry <entry>`): what was built, the numbers above, the rejected options (the dog on a taut lead, new art; the badge changed too; a derived guard on solid bodies and figures in place of a declaration; a harmless thought of her own for the chatting mother), and that it reverses the sunny-tapir-gray-llama rejection for these rows. The review item (`tools/new-name.sh review --entry <entry>`): walk day 1 to the dog walker; does a dog beside three sound lines read as the dog barks, cross. The step's item file leaves the entry's folder.

## Step 1b: the rule

**cues**, `.claude/skills/cues/SKILL.md`, opening the section "The thought bubble is a cloud, a picture and at most one sign":

> **Every thought bubble teaches one true lesson, and its picture, its sign and its words each teach it** (inbox #2066 in velvet-kestrel). Before a bubble is added, or its trigger or its picture is widened, its case is written down in docs/EVENTS.md, "What each thought teaches": what the player knows or does after it, and how the picture, the sign and the words each say that. A bubble is not raised, or is altered until it teaches its lesson, when it has no lesson; when its lesson is false for that thing; when its picture shows a part that is not the lesson; when she cannot act on it in the time it gives; or when the thought that follows undoes it. The picture is the part of the thing that is the lesson, the source of the noise for a thing to avoid and the obstacle for a harmless one, never a figure who only stands beside it: the dog and not the walker who holds its lead. A passer-by is neither to avoid nor to point at, so a person who makes no noise is in no cloud. A row says whether it raises a thought (`ThoughtSpec`), and a row that declares none raises none; no thought comes only from a rule that sorts every row alike.

Also: a pointer in **events**, "Adding a row" (a new row says what thought it raises, or none, and its line goes in "What each thought teaches"); docs/EVENTS.md gains the section "What each thought teaches", holding each hint and each case of a thing seen with its lesson, picture, sign and words as they stand, and the rows that declare none (draft: `design-fable.md`, sections 3.1 and 3.2); `.claude/hooks/project-rules.sh`, the cues row gains `src/player/hints/**`; CLAUDE.md's table row the same; `tools/test_rules_hooks.sh` passes. Gate: `./tools/lint.sh`. Flagged to the player as a skill gap (woolly-finch 24): cues, no row reached the files that decide a thought, shown by the dog walker's cloud, now reached by the hook.

## Step 2: the dog walker no longer lands her at the market stall (feathery-sparrow; after PR #2067)

**What is wrong.** Lesson (2)'s stall stands mid-street on the sidewalk across from the route's line of her first street. Lesson (3)'s dog walker is in whole view at 3.7 to 4.2 s, while the stall is still ahead of her (she passes it at 5.2 to 5.8 s; the record sunny-tapir). His thought says cross; a player who obeys crosses her first street onto the stall's sidewalk, and the next thought sends her back toward him. Each thought is true alone; together they teach that crossing for the noise was wrong. Inbox #2066 in velvet-kestrel's second statement covers it, stated as a reading. **The order of (2) and (3) is right and is kept** ((2) says across the street is far enough, (3) asks her to use that); only the overlap in time, a planners' pick the record sunny-tapir marked open with its alternative named, is reversed.

**2a, the lessons do not overlap.** `EventDirector` sends day 1's first dog walker so that he comes into whole view only once the stall is behind her: going to the park, the ground he may be sent from (`TutorialRoute.is_coming_to_lesson()`, which today begins at her front step) begins where her line has passed lesson (2)'s slot by the stall's reach, and `LESSON_WALKER_HEAD_START` is measured again (`tests/probes/sunny_tapir_dog_walker.gd`). Test, `tests/test_tutorial_dog_walkers.gd`: he is not sent while the stall's slot is ahead of her on her line, and when his thought can go up a crosswalk lies ahead of her within the cross case's ten tiles. Mutation: the coming ground from her front step.
**If the lead is then too short** (at his first whole sight she cannot reach the crosswalk before his field reaches her, on more than 10 of 450 seeds), the stall's slot moves instead: `Slot.new(NOISE_PASSED_WIDE, 0, Sidewalk.FAR, From.MIDDLE)` in `src/events/data/tutorial_lessons.gd` becomes `From.ARRIVAL_BOX`, so it is passed sooner, and the send stays as it is. The probe decides which; the record says which and why.
**2b, every day: a cross thought never sends her onto a loud sidewalk.** `FarSidewalk.is_a_way_across()` is the one test both cross thoughts ask (`SeenThings._crossing_answers()`, `CrossStreetWatcher`). Today it asks for open tiles, no shutting body and a crosswalk within ten tiles; it gains: no thing in her sight is louder than the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`) on that stretch's lane farthest from the thing, read with `EventInstance.loudest_at()`. Tests: `tests/test_far_sidewalk.gd`, a far stretch in a loud thing's reach is no way across (mutation: drop the check); `tests/test_hint_watchers.gd`, a shut sidewalk whose far stretch a dog walker's field reaches asks no thought; `tests/test_seen_things.gd`, a loud thing whose far sidewalk is in another thing's noise is *keep away*, not *cross*.
**Numbers** (the probe's `FIRSTASK` and `BLOCKED` lines, which arrive with PR #2067), before to after: the thought pointing back over the street she crossed, 372 of 450 to 0; the stall as first asker, 432 to 0; the dog walker's *cross*, 450 of 450 to at least 440, never *keep away* in its place; the stall's *fine, far*, 427 of 450, unchanged; the glow line's cross half as the record dotted-hare counts it, unchanged; frames holding two texts, 0. In play: the seven walks of the striped-newt evidence, their scripts drawn again from the probe's new trail, as bursts before and after in the description.
**Docs:** docs/EVENTS.md (the two dog walkers of lesson (3)'s street), docs/CITY.md if the slot moves, the entry feathery-sparrow closed with its record. **Review item:** play day 1 and obey every thought; do lessons (2), (3) and (4) read as one thing after another.

## Step 3: "not that way" only where that way is open

In `SeenThings._case_of()`: (a) a thing that stands across the street her way goes on along is *cross* while she is on its side and the crossing answers, and *fine, far* once she is across, before it can be *not that way*; (b) *not that way* needs the street straight on to be open to her from the junction to the thing (no closed tile, no seal body between), unless the thing is itself what shuts it, as day 2's crash in the route's mouth is. No tutorial-only branch.
Tests, `tests/test_seen_things.gd`: a loud thing beyond a seal on the street straight on is none (mutation: drop the check); one on an open street straight on stays *not that way*; the thing that is the seal stays *not that way*; the route's line changes side and goes on, and a loud thing on the sidewalk it leaves is *cross* from its side and *fine, far* from across (mutation: the old order).
Numbers: day 1's *not that way* (leaf blower 123/180, cafe tables 51/65, stall 29/31, pigeons 15/16, man shouting 12/14) falls to the open first block's; day 2's crash stays 420 of 450; thoughts a walk, the lesson's man shouting told, the glow lines and frames holding two texts reported; game seeds 5152, 71717 and 5165 no longer say it of lesson (2)'s stall at 1.1 to 1.5 s. Record.

## Step 4: every row declares its thought, and the player is shown every cloud

`ThoughtSpec` grows: `to_avoid()` with `.crossed_for()` (crossing may be the answer), `.timed()` (a pass may be timed), `.fine_across()` (worth saying it is fine from across); `harmless_with_room()`; `harmless_quiet()`; `none()`. `by_its_case()` is deleted. `SeenThings._case_of()` asks the row before each case: *cross* and *between* fall back to *keep away* where not declared; a harmless case, *fine, far* or *not that way* not declared is no case. The five predicates of `_is_a_thing()` go, their rows declare none.

| Row | Declares |
|---|---|
| dog walker; market stall; cafe tables; leaf blower | avoid, crossed for, fine across |
| man shouting | avoid, crossed for, timed |
| street musician; ice cream van | avoid, crossed for, fine across (not timed) |
| pigeons | avoid, fine across |
| loose dog; schoolchildren; street chase (they come at her faster than she walks) | avoid (keep away only) |
| loudspeaker mast; basement steam | avoid, timed |
| night raid; military convoy; protest; the crash seal | avoid (never timed, never crossed for) |
| food cart | harmless with room |
| delivery van; repair van; construction; skip; scaffolding; moving van; burnt-out car | harmless quiet |
| neighbor; chatting mother; poster crews; cat; alley mouse; squirrels; burning building; burnt scar; roadblocks, wide seals and craters; everything that pursues, drives, ends the day, inspects her or is a boom | none |

Tests: `tests/test_events_catalogue.gd`: every row that draws declares (mutation: a row with none written); a row that declares a harmless thought has a solid body (mutation: harmless on the neighbor); every row that pursues, drives, ends the day, inspects or is a boom declares none. `tests/test_seen_things.gd`, one test a fallback: a night raid in reach is *keep away*, never *between* (mutation: `.timed()` on it); a loose dog is *keep away*, never *cross*; a burning building is no case; a food cart across the street is no case.
Dead code out: `HintWatcher.subject_tints()`, the tints of `HintPictures.of()`, the `crowd` page in `ThoughtBubble.GROUPS`.
**The sheet.** A probe lays every cloud the game can raise through the real `ThoughtBubble` at its real size, with its words under it and its lesson in a line, and every row that declares none with its reason; it goes in the description and is what the player judges, with the alternatives of step 5 side by side. docs/EVENTS.md, "What each thought teaches", is the same table. Record; review item: the sheet.

## Step 5: pictures and words

- **Schoolchildren:** three children (`schoolchild_a`, `schoolchild_b`, `schoolchild_a`) side by side, laid as `HintPictures._closure()` lays the closure's three panels (`_silhouette()` draws every layer into the first region's rectangle and cannot). The sheet shows two as the alternative.
- **Cafe tables:** the table with a sitter, as the street draws the cafe; the bare table beside it on the sheet.
- **The hut thought:** the hut where the door has one; the alley post (a guard alone at an alley's mouth, no hut) has its own line, "The guard will let us through."
- **Words:** *between* becomes "Loud in bursts. Let's pass when it's quiet." *Fine, with room* keeps "We can squeeze past this one."; "…on the far side." is on the sheet.
- **A probe of the man shouting passed timed against untimed.** If a timed pass costs no less, "pass when it's quiet" teaches nothing true about lesson (6), the player's (gentle-owl #1253): that goes to the board, and nothing is built on a pick.
Tests: each picture (reverted, it fails); the hut thought's picture is never the guard when a hut is in sight; `HintWords` lines; every line fits the HUD box. Captures: each altered bubble in play. Record.

## The three open points, settled

1. **A declaration on the row, not derived guards.** Opus's reason for guards: one rule, and the gray-llama record forbids keying a thought on a row. Fable's: `is_a_figure()` has no behaviour to read (`EventLooks.for_row()` builds a `FigureLook` for the skip, the food cart, the steam and the mast as well as for people), and a rule over solidity and looks is the generalizing the player objects to, one level down; the record's rejection was a planners' pick. **Settled: the row declares** (Opus concedes in its round 1). Opus's solid guard is kept as a catalogue test: a harmless thought needs a solid body.
2. **The picture test is in `tests/test_event_views.gd`**, the suite that holds `EventPictures`; the catalogue suite holds which rows declare what. Both round-1 files say so.
3. **The alley post has its own line.** Opus's first pick, the hut preferred and a door with no hut waiting for one, loses the lesson at a post that never has a hut; Fable's own line alone left a hut door able to show its guard. **Settled: both**, the hut where there is one, the post's own line where there is none.

## Decided between the two round-1 files, for Opus to confirm or strike

Each was conceded by one side without the other having read it; the pick and its reason:
- **`ThoughtSpec.none()` takes no reason string** (Opus's round 1 has `none(why)` and a test that it is not empty). The reason stands in the row's comment and in "What each thought teaches"; a string only a not-empty test reads holds nothing.
- **Three schoolchildren** (each side conceded to the other's number): the closure's three panels are the precedent and the layout code; two is on the sheet.
- **The cafe's sitter is the pick** (Opus's): a bare table under "That's loud" is the dog walker's fault again.
- **No tutorial-only silence for strangers and no count apart for a lesson's own thing** (both Fable's, withdrawn): step 3's rule removes the false cases with no tutorial branch, and the record fluffy-wombat rejected a count apart on merry-wombat #1841.
- **Step 2b guards both cross thoughts**, not only "the sidewalk is blocked" (Opus's 3(e)): it is one test in `FarSidewalk`, and a noise thought that sends her into another noise is the same fault.

## Still disagreed

- **The words of *fine, with room*.** Opus: "We can squeeze past on the far side." names what the case tests. Fable: in this code and in English the far side is the other sidewalk, so it reads as cross. Built: today's line; the sheet shows both and the player picks.

## Forks that do not block, with the pick (each open to the player's overturn; none goes to the board)

- The dog alone, existing art, against a newly drawn dog on a taut lead. Pick: the dog alone.
- The screen-edge badge also draws the dog walker as the walker alone. Pick: its own entry, not built here.
- The chatting mother: no thought, against one of her own ("She'll want to chat."). Pick: none; put to the player with the sheet.
- A sign for a harmless cloud (none today). Pick: none; the sheet asks.
- The dog walker's cross thought names no street and has no arrow, so which crosswalk is hers to guess. Pick: left; step 2 removes the case where the guess was wrong.
- A thing told "we're fine" from across says nothing more once she stands beside it. Pick: left (few bubbles, curly-moose #819).

Signed: Fable, 2026-12-08, on both round-1 files. Opus's signature below, with any line of "Decided between the two round-1 files" it strikes.

Signed: Opus, 2026-12-08, on steps 0, 1, 1b, 2, 3 and 5 as written and the five picks above, none struck. "Fine, with room" is settled to today's line, "We can squeeze past this one." (conceded to Fable), which empties "Still disagreed". Step 4 is signed with one fix, in `discussion/r2-opus.md`: *not that way* is open to every `to_avoid()` row (step 3 decides where), so that day 2's crash (420 of 450) keeps its thought.
