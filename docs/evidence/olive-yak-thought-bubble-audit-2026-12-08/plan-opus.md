# Thought-bubble audit — Opus plan (inbox #2066 in velvet-kestrel)

Planner: Opus. Design only. No Godot was run: the before numbers are counted from the saved fluffy-wombat probe outputs
(`docs/evidence/fluffy-wombat-glow-moment-plans-2026-12-07/build/probe/merged-day1.txt` and `after-day2.txt`: 450 seeds,
the route's-line walk and the crossing walk, `SHOWS` lines give hint/case/row per thought). The per-row catalogue facts
(look, field, flags, days) were tabulated from `event_catalogue.gd` and `event_pictures.gd`.

## 1. The pedestrian, exactly

**It is the dog walker, and the bubble draws the walker only.** `EventPictures.icon_for(DOG_WALKER)` returns `PERSON`
(`events/person`). The code comment on it says it is "the *walker* half of a dog walker", and it is the one generic
figure in the table. `silhouette_of()` adds no other layer (no wheels), and `SeenThing` takes `event.silhouette()`.
So the dog walker's thought is a lone man next to amber sound lines, with "That's loud. Let's cross at the crosswalk.":
**the dog, which is what makes the noise (33 at 105 px, a 3.5 s beat), is not in the picture at all.** The player's two
notes are one fault. The first says it teaches avoiding a pedestrian. The second says the walker is drawn, which is
true, and in fact he is all that is drawn.

- **How often:** day 1, *cross* for the dog walker on **450 of 450 seeds, on both walks** (the first dog walker of the
  two the day-1 director sends, his row told once a run). Up at 4.4 to 5.0 s. Example seeds: 4400 (4.4 s) and 5152 (5.0 s).
  Day 2: no dog-walker thought on the route in the probe, but the row is drawn on every day (weight 4.5, at most 26 a
  day), so later days repeat it whenever no thought for his row has been told yet.
- It is also the thought the glow line's cross text ("A glow means its noise is reaching her. That's why we cross.")
  is said under on 441 of 450 route's-line walks (record dotted-hare), so the wrong picture carries the run's main noise lesson.

**Other paths for a person-shaped thing to reach a bubble** (every row that passes `SeenThings._is_a_thing()`, the test
that leaves out things that end the day, chase her, drive, inspect her or are a boom):
- *Harmless, with a person in the picture:* `chatting_mother` (a mother pacing the sidewalk who stops her 5 s to chat;
  field 4.5, under the walking decay of 6, not solid) gets **fine, with room**, "We can squeeze past this one", on 2 of 450
  day-1 seeds and 1 of 450 day-2 seeds. `neighbor` (the day-10 task's neighbor she must reach and warn; field 0, walks the
  sidewalk, not solid) is sorted **fine, quiet**, "That one is quiet. We can walk past it.", whenever she sees him on her
  sidewalk. `poster_crew` and `poster_crew_square` (field 5, solid, day 4 on) get **fine, with room**.
- *Loud, where the person is the noise or holds it:* `homeless_yeller` (the man shouting), `busker` (the street
  musician), `leaf_blower`, `protest`, `schoolchildren` (one child, `schoolchild_a`, though the noise is the group)
  and `street_chase` (the fleeing robber alone).
- *The hut thought:* `EventManager.doors_in_sight()` is every body that `inspects_her()`, so the **checkpoint post**,
  whose picture is `guard_standing` (a standing guard), can be its picture, under the words "We can walk through the guard hut."

## 2. The audit, every thought

The verdicts: **keep** (it teaches one true lesson), **alter** (how), **never** (it teaches nothing or a wrong lesson).
The player's words they rest on: thoughts come at sight and teach which obstacles to avoid and which are harmless (teal-gecko 1);
the player must learn that a halo marks a noise source and is the reason to cross (inbox #2041 in dappled-hawk); no flood of
information, the important thing first (inbox #2040 in dappled-hawk); no bubble while she already does the right thing
(inbox #2042 and #2043 in dappled-hawk); a pedestrian is not something to avoid, and every bubble is judged by what it
teaches (inbox #2066 in velvet-kestrel). The records are cozy-finch, speckled-egret, striped-llama, sunny-tapir and its gray-llama record,
quiet-bison, fluffy-wombat, dotted-hare and grassy-beaver.

### 2.1 The hints not about a seen thing

| Hint (picture / sign / words) | When | Lesson, and how it is taught | Misread? | Verdict |
|---|---|---|---|---|
| Turn back (the barrier she is pressed against, or the closure's barrier and sign / U-turn arrow when head-on / "The way is blocked. Let's go back.") | any day, pressed into a shutting barrier for `PRESS_SECONDS` (the poster tear's press) | this way is shut, go back: the picture is what stops her, the arrow is the way out | no: it shows the very body she is held by | keep |
| Back to route (park tree / U-turn / "Wrong way. The way to the park is …") | day-1 and day-2 route walks, every time she leaves (gentle-owl #1253) | the park is the goal and this is not the way | no | keep |
| Use the crosswalk (the pram on the stripes / – / "Not on the road. Let's use the crosswalk.") | on the road away from a crossing; kept down off the day-1 route before the park | cross where it is safe | no; it is already obsolete on the stripes (striped-llama) | keep |
| Cross the street (the stripes with the arrow on them / – / "The sidewalk is blocked. Let's cross the street.") | a solid body that leaves no room on her sidewalk ahead, far side open, a crossing near | a blocked sidewalk is passed by crossing | no; the body is in view and the words name it. The ping-pong after crossing for the dog walker (381 of 450 crossing walks) is the open entry striped-newt (which thing asks for "the sidewalk is blocked") | keep |
| Way to the park (park tree / – / "A park will get her to sleep.") | route walks: the start and the park's first sight | the goal | no | keep |
| Chalk mark (the mark / ? / "What is that mark?") | the mark's first sight (gentle-owl #1234) | go and look | no | keep |
| Walk through the hut (the door's body / – / "We can walk through the guard hut.") | a door's first sight, act 2 | a checkpoint can be walked through | **yes, when the body picked is the guard post**: a standing guard with words about a hut | **alter**: the picture is the door's hut where the door has one, and a door with no hut in sight waits for one |

### 2.2 The seen-thing cases (`SeenCase`), with the rows that reach each on days 1 and 2

Counts are line / crossing walks out of 450 seeds.

| Case (words; sign) | Rows seen on days 1 and 2 | Lesson, and how | Misread? | Verdict |
|---|---|---|---|---|
| **cross** ("That's loud. Let's cross at the crosswalk."; sound lines) | dog walker 450/450; leaf blower 5/6, yeller 5/2, pigeons 1/1; day 2 ice-cream van 4, yeller 4, pigeons 2 | its noise reaches her side, so cross: the thing, the sound lines and the glow line | **dog walker: yes, a man is drawn, not the dog**; the rest show the source | **alter the picture** (§3), keep the case |
| **between** ("Loud in bursts. Let's pass between them."; sound lines) | yeller 315/103 (day-1 lesson 6) | it beats, so time it | "them" can read as two things to walk between rather than two bursts | **alter the words**: "Loud in bursts. Let's pass when it's quiet." |
| **keep away** ("That's loud. Let's keep our distance."; sound lines) | yeller 97/315, leaf blower 49/47, pigeons 2/2; day 2 leaf blower 31 | noise reaches her way, so give it room | no | keep |
| **not that way** ("That's loud. Let's not go that way."; sound lines) | day 1: leaf blower 123/180, café tables 51/65, stall 29/31, pigeons 15/16, yeller 12/14. Day 2: crash 420, leaf blower 76, café 46, ice-cream van 39, stall 25 | a loud street is a route to skip | **yes, wrong cause.** The case exists only on a route walk (`way.is_the_routes()`), and past the first block every street straight on at a bend is sealed (gentle-owl #1253; `TutorialRoute`, "Sealing the tree"), so she cannot go that way anyway: the barrier is the reason, not the noise. It also takes the one cloud from the lesson's man shouting (record fluffy-wombat) | **alter**: raise only where the street straight on is open to her from the junction to the thing, or where the thing is itself what shuts it (day 2's loud crash, the player's own lesson, minty-dolphin #834). Otherwise never |
| **fine, far** ("Loud, but across the street. We're fine."; none) | market stall 427/427 (lesson 2, "noise passed wide") | across the street is far enough | no | keep |
| **fine, with room** ("We can squeeze past this one."; none) | day 2 food cart 403 (lesson 7, "a pinch she squeezes past on the building side"), café 5 to 7, stall 3; **chatting mother 2/2 and 1** | a solid thing whose noise does not reach the far lane can be passed on the far side | **chatting mother: yes**: she is a figure, not solid ("squeeze" is false), and she *does* stop her (a 5 s hold), so "harmless" is false. A poster crew is a man shown as an obstacle. The words leave out the condition the case tests (the far lane) | **alter**: only for a **solid** thing that is **not a figure** (§4), and the words "We can squeeze past on the far side." |
| **fine, quiet** ("That one is quiet. We can walk past it."; none) | day 2 roadworks 6/6; on later days skips, vans, scaffolding; **the neighbor** whenever he is on her sidewalk | a quiet solid thing costs nothing | **neighbor: yes**: a person, and on day 10 the person she must reach. A non-solid quiet thing is no obstacle at all, so there is nothing to learn | **alter**: only for a solid thing that is not a figure |
| none | – | – | – | – |

**Things gone before she reaches them** (`cat_dash`, a cat on the road that holds 2.8 s and then crosses in 1.8 s;
`alley_mouse`): either can be sorted *cross* or *keep away* while it holds still, and "cross at the crosswalk" for a cat
on the road that is gone in two seconds teaches a move that answers nothing. They were not in the probe, which ran no
moments. **Verdict: never.** A thing whose remaining time is shorter than her walk to it raises no thought. This is
separate from PLAYTEST-145 20, which only exempts these rows from a telegraph.

## 3. The pictures: what each row's thought should hold (the coordinator's relay)

The rule: **the picture is the part of the thing that is the lesson**, which is the noise source for a thing to avoid
and the obstacle for a harmless thing. It is drawn from the street's own regions, as `HintPictures` already requires
(speckled-elk #1811). Today every row's thought is its badge silhouette (`silhouette_of`: the badge's body, then the
wheels of a wheeled vehicle). A new `EventPictures.thought_picture_of(look)` defaults to that and overrides only where
the two differ. **The badge is not changed.**

| Row (look) | Today, back to front | Should hold | Why |
|---|---|---|---|
| dog_walker (DOG_WALKER) | `events/person` (the walker only) | **the dog alone**: the dog's own side view from `DOG_BY_VIEW`, the picture the street draws on the lead | the dog barks; the walker makes no noise (inbox #2066 in velvet-kestrel) |
| cafe_tables (CAFE) | `events/cafe_table` | **the table with a sitter**, the sitter layered as the street draws the café (`CAFE_SITTER_BY_VIEW`, then `CAFE_TABLE`) | the chatter is the noise; a bare table read as "loud" teaches that furniture is loud |
| schoolchildren (SCHOOLCHILDREN) | `schoolchild_a` (one child) | **two children side by side** (`schoolchild_a`, `schoolchild_b`) | the group is the noise; one child reads as a passer-by |
| street_chase (STREET_CHASE) | `robber_fleeing` | **keep**, checked on the capture sheet | day 3 only, rare; the chase is the robber |
| homeless_yeller, busker, leaf_blower, protest | one figure each | **keep**: the person *is* the source (shouting, playing, a protester's sign) or holds it (the blower) and cannot be split | the capture sheet must show each reads as its noise and not as a passer-by; if one fails, it goes to the player as a fork |
| delivery/ice-cream/repair/moving vans, food cart | the body plus wheels | keep: the whole vehicle is the thing | – |
| stall, pigeons, loose dog, mast, steam, works and seals | one region | keep | – |
| checkpoint hut thought | the first door body in the list | **the hut** where the door has one | see 2.1 |

## 4. The standing rule, and where it lives

**cues, section "The thought bubble is a cloud, a picture and at most one sign"**, a new opening paragraph:

> **Every thought bubble teaches one true lesson, and its picture, sign and words each teach it** (inbox #2066 in velvet-kestrel). Before a bubble is added, or its trigger or picture is widened, the case is written down: what the player
> would learn from it, how the picture, the sign and the words show that, and how it could be read wrong. A bubble that
> teaches nothing, or teaches something false, does not go up or is changed until it teaches its lesson. Its picture is
> the part of the thing that is the lesson: the source of the noise for a thing to avoid, the obstacle for a harmless
> one, never a figure who only stands beside it. A harmless thought is about an obstacle a player could take for a cost,
> a solid body that is not a figure, and never about a person, since a passer-by is neither to avoid nor to point at.

The rule needs `src/player/hints/**` added to the hook's cues row (`.claude/hooks/project-rules.sh` line 114), to the
CLAUDE.md table and to `tools/test_rules_hooks.sh`'s comparison. Today no skill row covers the watchers, so a rule kept
only in cues would never reach the file that decides a case: that is the gap behind this note, and **a skill fix, flagged
to the player** (woolly-finch 24). `<its playtest>` is what `tools/inbox.py cite 2066` writes once the note is filed.

**"A figure" in code** is a behaviour, never a row id (the gray-llama record rejects keying a thought on a row): a row
whose look draws a person (`EventDef.Look`'s figure family, `EventLooks` building it a `FigureLook`) or that holds her
(a hold with no repeat, the chatting mother). The builder picks the reader, `EventInstance.is_a_figure()`, read once in
`SeenThings._case_of()`.

## 5. The build, in pull-request-sized steps

The order is rule, pedestrian, harmless, not that way, pictures and words. Steps 2 and 3 both touch `seen_things.gd`, so
they run one after the other. Step 4 touches `event_pictures.gd`, `walk_through_hut_watcher.gd` and `texts.gd`, so it
can run beside step 3.

**Step 0: the rule (process, goes first).** `.claude/skills/cues/SKILL.md` (§4), the hook row, the CLAUDE.md table row
and `tools/test_rules_hooks.sh`. Gate: `./tools/lint.sh` and `tools/test_rules_hooks.sh`. Flagged to the player.

**Step 1: the dog walker's thought shows the dog (ships first, on its own).**
- `EventPictures.thought_picture_of(look)` (default `silhouette_of`; DOG_WALKER gives the dog's side region),
  `EventInstance.thought_picture()`, and `SeenThing` takes that in place of `silhouette()`. Nothing else changes.
- Tests: `tests/test_events_catalogue.gd`, "the dog walker's thought picture is the dog the street draws on his lead
  and holds no person". It fails if the override is removed (back to `events/person`). `tests/test_seen_things.gd`,
  "a seen thing's picture is its event's thought picture, not its badge", uses a mock event whose two pictures differ.
  It fails if `SeenThing` reads `silhouette()`. `test_hint_pictures` still passes: a subject wins.
- Probe: `dotted_hare_glow_cross.gd` with each show's picture regions printed. Before: `events/person` in 900 of 900
  day-1 walks. After: 0, with the thought lists, glow lines and "frames holding two texts 0" identical.
- Capture: the dog walker's bubble in play, seed 4400 day 1 at about 4.4 s, before and after, in the PR body.
  Record: one decision record. Review item: the pick of the dog alone (F1).

**Step 2: harmless thoughts only about an obstacle; things gone before she gets there.**
- `SeenThings._case_of()`: *fine, with room* and *fine, quiet* only for `is_solid()` and not `is_a_figure()`, and
  any case only if the thing outlasts her walk to it.
- Tests in `test_seen_things.gd`, each failing with its guard removed: a quiet non-solid thing on her sidewalk is
  none; a weak-field figure on her sidewalk is none; a quiet solid figure (poster crew) is none; a skip stays *fine,
  quiet*; the food cart stays *fine, with room*; a thing with 1 s left 300 px ahead is none.
- Probe: chatting mother *fine, with room* 2/2 (day 1) and 1 (day 2) go to 0. The food cart's 403, the roadworks' 6 and
  the café's 5 to 7 stay the same. Add a moments-on walk (the director's cat dashes) to count cat thoughts before and after.
  Captures: none, since nothing new is drawn. Record.

**Step 3: *not that way* only where that way is open.**
- `SeenThings`: *not that way* needs the straight-on stretch from the junction to the thing free of closed tiles and
  seal bodies, unless the thing itself is what shuts it.
- Tests: a loud thing beyond a seal on the straight-on street is none (it fails with the check removed); one on an open
  straight-on street (the first block) stays *not that way*; day 2's crash in the mouth stays *not that way*.
- Probe, before → after: day 1 *not that way* totals (leaf blower 123/180, café 51/65, stall 29/31, pigeons 15/16,
  yeller 12/14) fall to the first-block cases only. Day 2's crash stays 420. Also report thoughts per walk, the lesson's
  man shouting told (fluffy-wombat's six losses), the glow-line counts and frames holding two texts (0). Record.

**Step 4: the other pictures and the words.**
- `thought_picture_of`: café (table and sitter), schoolchildren (the pair, which needs `HintPictures` to lay two
  figures side by side). The hut thought prefers the hut.
- `Texts.THOUGHT_BETWEEN` becomes "Loud in bursts. Let's pass when it's quiet." and `THOUGHT_FINE_ROOM` becomes "We can
  squeeze past on the far side."
- Tests: each picture override (it fails when reverted); the hut thought's picture is never `guard_standing` when a
  hut is in sight; `HintWords` lines; every line fits the HUD box (the existing check).
- Captures: a look sheet of every seen-thing row's thought at bubble size, before and after, plus in-play captures of
  the café, schoolchildren, hut, *between* and *fine, with room* bubbles, all in the PR body. Record. Review item: F3 and F4.

## 6. Forks that do not block, with my picks (each open to the player's overturn; none goes to the board)

- **F1** The dog walker's picture: **the dog alone** (pick), or the dog with the lead's stub (new art).
- **F2** The dog walker's **screen-edge badge** stays the walker in this entry (pick). It is a warning, not a bubble,
  and a dog badge needs a new picture because the loose dog owns `events/dog` under the one-silhouette rule
  (`_test_every_look_carries_its_own_silhouette`). It goes into a new queue entry, since the same reading applies.
- **F3** The figures that are their own noise (man shouting, street musician, leaf blower, protester) are kept whole
  (pick). The look sheet is the evidence.
- **F4** The words for *between* and *fine, with room*: the drafts above.
- **F5** *Not that way* narrowed, not dropped (pick): on the first block and for the crash, it teaches a real choice.
- **F6** The chatting mother gets no thought (pick), rather than a new "she will stop us" lesson nobody asked for.

The player's words are not overturned anywhere. Every verdict narrows only planners' picks (the seven cases are the
planners', per the gray-llama record), so nothing goes to the board.

## 7. What the player is shown to judge

The PR-1 before/after of the dog walker's bubble, the step-4 look sheet with every row's thought before and after, the
in-play captures of every altered bubble, and §2's table of what each bubble teaches, as the review item.
