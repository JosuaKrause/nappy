# Round 1 — Opus answers the Fable design (design-fable.md) and proposes the joint plan

Read whole, checked against the code at a9b5a1e9e, Fable's `game-runs-fable.txt`, its three stills, and the 450-seed probe
outputs of the record fluffy-wombat (`docs/evidence/fluffy-wombat-glow-moment-plans-2026-12-07/build/probe/merged-day1.txt`,
`after-day2.txt`). No Godot was run.

## 1. Step 1, settled exactly (it ships first and alone)

**Scope: no plain person in a cloud.** Fable is right that this covers three rows, not only the dog walker:
- **The dog walker:** the cloud holds `events/person`. Fable's still for seed 4400 shows it is the same grey figure
  as the crowd around her. It goes up on 450 of 450 day-1 seeds, on both probe walks.
- **The neighbor:** I missed him. `ResistanceHappenings._send_the_neighbor_to_work()` sends him out of her door
  48 px beside her (`NEIGHBOR_BESIDE_HER`) every morning until day 10. On day-2 seeds 4431 and 5165 he is
  "That one is quiet. We can walk past it." at 0.0 s, the first thing the day says. It breaks docs/NARRATIVE.md,
  "Nothing points at them". The probe never sees him because it runs no happenings.
- **The chatting mother:** the probe does put her up, on 2 of 450 day-1 seeds (both walks) and 1 of 450 day-2 seeds,
  as `walk_past/fine_room/chatting_mother`. That contradicts Fable's "never put up". The words are false: she stops her for 5 s.

**The build** (I take Fable's step 1, with these exact pieces):
1. `src/events/data/parts/thought_spec.gd` (new, a value): `ThoughtSpec.by_its_case()` (the default),
   `ThoughtSpec.none(why: String)`, `raises() -> bool`, `why() -> String`. Also `EventDraft.thought()`,
   `EventDef.thought()` and `EventInstance.has_a_thought()`.
2. `event_catalogue.gd`: `neighbor` declares `none` ("Nothing points at them", docs/NARRATIVE.md), and
   `chatting_mother` declares `none` (she stops her for 5 s, so neither harmless line is true; her own lesson is
   fork F2). Every other row keeps the default. The file is under the balance and events skills: no number moves.
3. `EventPictures.thought_picture_of(look)`: `[DOG]` for `DOG_WALKER`, `silhouette_of(look)` for every other look.
   **`DOG` is `DOG_BY_VIEW["side"]`**, the picture the street draws the walker's dog in (`event_pictures.gd`, the
   table shared by "the dog walker's own dog and the loose dog"), so the cloud shows the street's own dog and is not an
   icon in its likeness (speckled-elk #1811). Also `EventInstance.thought_picture()`.
4. `SeenThings._is_a_thing()` also asks `has_a_thought()`, and `SeenThing` takes `event.thought_picture()`.
   **Not changed:** the screen-edge badge (`DangerEdge`, `silhouette_of`; the one-silhouette test stands), turn back,
   the hut, every case and every count.

**Tests, each with the mutation that fails it:**
- `test_event_views.gd` (the suite named for `EventPictures`): the dog walker's thought picture is `[DOG]` and
  `DOG == DOG_BY_VIEW["side"]`. Mutation: return `silhouette_of`, which gives `[PERSON]`.
- `test_seen_things.gd`: a dog walker's `SeenThing` carries `events/dog`. Mutation: `SeenThing` reads `event.silhouette()`.
- `test_seen_things.gd`: a neighbor on her sidewalk ahead, in view, after her first step, is offered in no case, and
  the same for a chatting mother within room. Mutation: drop `has_a_thought()` from `_is_a_thing()`; they come back
  *fine, quiet* and *fine, with room*.
- `test_events_catalogue.gd`: exactly `neighbor` and `chatting_mother` declare none, each with a reason that is
  not empty. Mutation: remove either declaration.

**Before → after:**
- **The 450-seed probe** (`tests/probes/dotted_hare_glow_cross.gd`, with each show's picture regions printed):
  `events/person` in 900 of 900 day-1 walks → 0. *fine, with room* for the chatting mother 2/2 (day 1) and 1 (day 2)
  → 0. Every other thought, glow line and the "frames holding two texts 0" stay identical.
- **The game's own run** (Fable's twelve `shot.sh` walks, then the 24 seeds of the city suites, days 1 and 2):
  `walk_past/fine_quiet` at 0.0 s on day 2 seeds 4431 and 5165 → none. Every other line is unchanged.

**Captures in the PR body:** the dog walker's cloud, day 1 seed 4400, before and after (Fable's command), and day 2
seed 4431 at 1.2 s with no cloud. **Docs:** docs/EVENTS.md's bubble row and dog-walker row. **Record:** one record.
**Review item:** does a dog with three sound lines read as "the dog barks, cross"?

The rule (step 1b) goes beside it in its own PR, since the two share no file.

## 2. Where Fable's design is better (conceded)

- **ThoughtSpec, a per-row declaration, over my behavioural guard** (`is_solid()`, `is_a_figure()`). The player calls
  the generalizing bad and asks for every bubble to be thought through (inbox #2066 in velvet-kestrel). A rule over solidity and looks is
  that same generalizing, one level down. Reversing the gray-llama record's rejection reverses a planners' pick, not the
  player's words, and the record says so. **Conceded:** the declarations as in Fable's §3.3 and §5 step 2, with the test
  that every drawn row declares, and docs/EVENTS.md "What each thought teaches".
- **The lesson's stall on the first street** (seeds 5152, 71717 and 5165). The still settles it: she is on the stall's
  sidewalk east of the junction, and her route crosses on the crosswalk right there and goes on west along the same
  street. So "not that way" names the way she is going. My rule (*not that way* only where the street straight on is
  open) **keeps** this one, because the first block is open. **Conceded:** Fable's 3(a). A thing on the street her way
  crosses is *cross* while she is on its side and *fine, far* once across, read from `HerPlace` at the sort. On this
  still the crosswalk is under her feet, so "cross at the crosswalk" is true. This is also lesson (2)'s design ("free
  on the line", `TutorialLessons.NOISE_PASSED_WIDE`).
- **Things that come at her faster than she walks** (loose dog, schoolchildren, street chase) are keep away, never
  cross. **Between only for rows built for timing** (the man shouting, the mast, the steam), never the night raid or
  the protest. **The burning building and the burnt scar** say nothing. I had none of these.
- **The alley post:** its own line, "The guard will let us through." Mine (prefer the hut) would never raise a
  thought at an alley post that has no hut, so it loses the lesson.
- **Three schoolchildren, not two:** the closure's three panels are the precedent. **The dead tint plumbing out**
  (`subject_tints()` has no override; `grep` confirms it). **One sheet of every cloud** for the player to judge.

## 3. Where Fable's design is wrong, or weaker

- **3(b), strangers silent before the park, is a tutorial-only rule that drops true lessons.** #2066 removes a bubble
  that teaches nothing or something false. A stranger's *fine, quiet* skip, or a stranger's *not that way* on the
  open first block where the turn is a real choice, teaches something true. Fable's own F6 says it narrows teal-gecko 1.
  The cases that are false have a cause the code can read: **past the first block, every street straight on at a bend
  is sealed** on both tutorial days (gentle-owl #1253; `TutorialRoute`, "Sealing the tree"; on day 2 the crash stands
  "in place of the rolled soft pair" in such a mouth). Saying "not that way" there gives the noise as the reason when a
  barrier is the reason. Fable's flood on seed 71717 (stall 1.5 s, leaf blower 11.6 s, café 17.9 s) is one false
  *not that way* (the stall, fixed by 3(a)) plus two past the first block, which the sealed-street rule removes, with no
  tutorial-only branch. Probe counts this rule takes down: day 1 leaf blower 123/180, café 51/65, stall 29/31, pigeons
  15/16, man shouting 12/14 → the first-block cases only. The crash, which is itself the seal, stays 420.
  **I hold mine against 3(b).**
- **3(c), a count apart for the lesson's own thing, reverses a rejection the record fluffy-wombat made on the player's
  words.** That record rejected "a count apart for the tutorial's own things" on merry-wombat #1841 (the player is not
  to rely on things that won't exist after the tutorial). Reading #1841 the other way reinterprets what the player
  asked, which the board rule forbids building on a pick. #2066 does not cover it either: on seed 4400 the stranger's
  thought at 1.5 s (`walk_wide/homeless_yeller`, keep away, stood 1.03 s) was **true**. The cost is a missing lesson,
  not a wrong one, and fluffy-wombat measured it on 2 of 450 seeds after its build. **Not in the joint plan.** If Fable
  holds it, it goes to the board as a reading of merry-wombat #1841, with that count.
- **The café keeps a bare table** in Fable's table. The words say "That's loud", and a table makes no noise. That is
  the dog walker's fault again, by the player's own reasoning (the walker doesn't make the noise, the dog does). Pick:
  the table with a sitter, laid as the street draws the café. The step-2 sheet shows both, and the player judges.
- **The words.** Fable keeps "Let's pass between them". The rows are restricted, but "them" still reads as two things.
  Fable's probe of whether timing pays is a good addition and stays in its step 4. Pick: "Loud in bursts. Let's pass
  when it's quiet." *Fine, with room*: "We can squeeze past on the far side." states what the case tests (the far
  lane), which is lesson (7)'s "on the building side". The sheet shows both wordings.
- **Turn back** "no row that reaches it is a person": the protest (solid, day 12 on) can shut a street, so turn back
  could show a protester. "The way is blocked" is still true there. Minor: keep.
- **The poster crews** are kept as harmless in Fable's §3.3, which is a man in the cloud with "We can squeeze past
  this one". They go on the step-2 sheet as a judged row. My pick: declare none, the pedestrian case.

## 4. The joint plan, one line per difference

| # | Item | Taken from |
|---|---|---|
| 1 | Step 1 as §1 here: dog picture + neighbor and chatting mother declare none, via ThoughtSpec | both (Fable's scope, my probe counts and exact tests) |
| 2 | Step 1b: the rule in cues, pointer in events, the hook row `src/player/hints/**` → cues, the CLAUDE.md row; flagged as a skill fix | both (same finding) |
| 3 | Rule text: Fable's (a named lesson, judged one at a time, a row declares its own) + mine ("the picture is the part that is the lesson, never a figure who only stands beside it; a passer-by is neither to avoid nor to point at") | both |
| 4 | Step 2: every row declares (ThoughtSpec.to_avoid / crossed_for / timed / fine_across / harmless…); `by_its_case` deleted; the five predicates of `_is_a_thing()` become declarations; dead tints out; the sheet | Fable |
| 5 | Step 2 declarations: cat, mouse, squirrels, burning building, burnt scar none; things faster than her keep away only; timed only for the man shouting, mast, steam | Fable (cat and mouse in mine too) |
| 6 | *not that way* never where the street straight on is sealed or closed, unless the thing is what shuts it (the crash) | Opus |
| 7 | A thing on the street her way crosses: *cross* on its side, *fine, far* across (the lesson stall) | Fable |
| 8 | No tutorial-only silence for strangers (3(b)) | Opus |
| 9 | No count apart for lesson things (3(c)); to the board only if Fable holds it | Opus |
| 10 | Pictures: dog (step 1); three schoolchildren; café table + sitter (sheet decides); the yeller, musician, leaf blower and protester kept whole, judged on the sheet | both |
| 11 | The alley post: its own line, "The guard will let us through." | Fable |
| 12 | Words: *between* "…pass when it's quiet."; *fine, with room* "…on the far side." Both on the sheet | Opus |
| 13 | Probe whether a timed pass of the man shouting pays; if not, to the board (it touches lesson (6)) | Fable |
| 14 | Poster crews: declare none (pick), shown on the sheet | Opus |
| 15 | The screen-edge badge keeps the walker; a new entry for it | both |
| 16 | Measures: the 450-seed probe (before numbers already counted) and the game's own run (happenings, strangers), both, for every step | both |

## 5. The lessons one after another (striped-newt's evidence, PR #2067; entry feathery-sparrow)

The evidence is the record striped-newt in PR #2067 (`docs/decisions/2026-12-07-striped-newt.md` in the striped-newt
worktree). Its `FIRSTASK` count is the one that matches play, since the probe's walker has no physics and walks
through the stall.

On day 1 the dog walker and lesson (2)'s market stall stand on the **same first lesson street, on opposite
sidewalks**. The stall is on the sidewalk opposite the route's line: "free on the line and a loud wall on its own
sidewalk" (`TutorialLessons.NOISE_PASSED_WIDE`). The dog walker comes toward her down the line's sidewalk. The day
then runs like this:

| Moment | Thought | Alone | In sequence |
|---|---|---|---|
| (2) the stall, seen from the line | *fine, far* "Loud, but across the street. We're fine." (427/450) | true | fine |
| (2) the stall, seen from her door on its own side (game run: seeds 5152, 71717, 5165) | today *not that way*; with item 7 of the joint plan, *cross* | *cross* is true: the route crosses there | fine |
| (3) the dog walker | *cross* "That's loud. Let's cross at the crosswalk." (450/450) | true | **it sends her onto the stall's sidewalk, with the stall 110 to 142 px ahead (432/450 first asks)** |
| (2) the stall again, now ahead on her sidewalk, a loud wall | "The sidewalk is blocked. Let's cross the street." 4.1 to 5.0 s later | true: no room, and the far side is clear of bodies | **it sends her back over the street she just crossed, toward the dog walker, on 372 of 372 walks that crossed** |

**What the sequence teaches is that crossing for the noise was wrong.** Each thought is true alone, but the second
undoes the first. This is #2066's case: a bubble that teaches a wrong lesson is altered or does not appear, and here
that holds for the two together. So feathery-sparrow belongs to this audit and does not stay an open question.
On seeds where she starts on the stall's side, item 7 would make it three crossings in a row.

**The cause is the order of the lessons in time, not either thought.** The record sunny-tapir (2026-12-07) sent the
dog walker earlier, so that he comes into view while the stall is still ahead. It recorded "the overlap with the
market stall (lesson (2))" as a pick open to overturn, and named the alternative: "a send that brings him into view
only once the stall is passed, which keeps the lessons apart at a shorter lead". Before that change, he came into
view after she had passed the stall. The order of the lessons is the player's (gentle-owl #1253) and is kept either
way. Only the overlap, a planners' pick, is reversed.

**Joint plan, step 3 (with items 6 and 7, `seen_things.gd`), plus the director:**
- **3(d), the lessons do not overlap.** `EventDirector._down_the_lessons_street()` sends the day-1 dog walker so he
  first comes into view once lesson (2)'s stall is behind her, which is sunny-tapir's named alternative. The test
  (`tests/test_tutorial_dog_walkers.gd`): his first sight comes after the stall is passed, and a crosswalk still lies
  ahead within the cross case's ten tiles. It fails with the head start back. Probe, before → after:
  - back over the street after the crossing: 372 → 0;
  - the stall as the first asker of "sidewalk blocked": 432 → 0;
  - the dog walker *cross*: 450/450 → at least 440/450, not *keep away*;
  - his sight-to-nearest-approach lead (3.0 to 4.1 s today, sunny-tapir's table) stays at least the time she needs to
    reach the crosswalk. **If it does not**, the stall's slot moves instead (`TutorialLessons`, "from the middle" →
    "from the arrival box", earlier along the street), so it is passed before the dog walker's crossing. The probe
    decides which.
- **3(e), every day: cross the street never sends her toward a thing to avoid.** The far sidewalk counts as open
  (`FarSidewalk.is_a_way_across()`, as `CrossStreetWatcher` reads it) only where no thing she has seen to avoid
  reaches that stretch. "The sidewalk is blocked. Let's cross the street." is then never the move into the noise
  she just left. Test: a shut sidewalk with the far stretch reached by a dog walker's field asks no thought; it fails
  with the guard removed. This is the general rule; 3(d) removes the case from the tutorial's own placement.
- **What the stall's thought is on the far side, after 3(d):** none is needed. She meets the stall from the line as
  *fine, far*, and is past it before she crosses. If a player still reaches its sidewalk ahead of it some other way,
  3(e) keeps cross the street from sending her into the dog walker's noise, and with no thing to avoid on the other
  side, cross the street is true and stays.

Joint-plan rows added:

| # | Item | From |
|---|---|---|
| 17 | 3(d): the dog walker comes into view once the stall is passed (sunny-tapir's named alternative); the stall's slot moves instead if the lead is too short | Opus, on striped-newt's evidence |
| 18 | 3(e): cross the street counts a far stretch a thing to avoid reaches as not open, every day | Opus |
| 19 | feathery-sparrow is answered by 17 and 18 and closes with this entry | both, to be agreed |
