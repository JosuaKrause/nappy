# Round 2: Opus on the joint plan (plan.md, signed by Fable)

I read the plan whole against my round 1, the code at a9b5a1e9e and the striped-newt record.
**Verdict:** step 1 holds and is signed, and step 1b and steps 2, 3 and 5 are signed too. **Step 4 has one fault**,
below, with the fix as one line. It touches no other step, so step 1 builds now.

## Step 1 holds alone: checked against the code

- `EventDraft.copy()` (event_draft.gd:77) copies each part by name (`twin._warning = _warning` at :108), and
  `build()` (:126) builds from a copy. So the plan's warning that `copy()` must carry `_thought` is real, and its test
  of a live dog walker's `thought_picture()` catches the loss.
- `_neighbor()` (catalogue :558) and `_chatting_mother()` (:1779) exist. So do `tests/fake_event.gd`,
  `tests/test_event_views.gd` (it already holds `silhouette_of` and `_test_a_live_event_is_shown_small_as_its_rows_silhouette`,
  :1851), `test_seen_things.gd` and `test_events_catalogue.gd`.
- `DOG` is `DOG_BY_VIEW["side"]` (event_pictures.gd, the table "shared by the dog walker's own dog and the loose dog").
- The renamed `SeenThing.silhouette()` → `picture()` is read only by `seen_thing_watcher.gd:56`. The turn-back watcher
  (:190) and the hut watcher (:36-37) read `EventInstance.silhouette()` and stay as they are. So does the badge test at
  test_event_views.gd:1845 (the dog walker's silhouette has one layer), since the badge is not changed.
- The numbers are the right ones: `events/person` 900 → 0 on the probe; the chatting mother's *fine, with room* on 4 of
  900 day-1 walks and 1 of 450 day-2 walks → 0; the neighbor's `fine_quiet` at 0.0 s on day-2 game seeds 4431 and
  5165 → none; every other line diffed and empty.

## The five picks: all confirmed, none struck

1. **`ThoughtSpec.none()` takes no reason string.** Confirmed. The reason lives in the row's comment and in docs/EVENTS.md,
   "What each thought teaches", and a not-empty test on a string holds nothing. My round-1 test is withdrawn.
2. **Three schoolchildren.** Confirmed; two go on the sheet.
3. **The café table with a sitter.** Confirmed.
4. **No tutorial-only silence for strangers, and no count apart for a lesson's own thing.** Confirmed.
5. **2b guards both cross thoughts.** Confirmed, with an ordering note that the plan already gates. 2b alone would turn
   the dog walker's *cross* into *keep away* on any walk where the stall's field (14 at 64 px) reaches his far
   stretch. That would be honest, since it is the collision itself, but it is not the lesson. So 2b lands with 2a in
   the one step-2 PR, and the PR reports "the dog walker's *cross* ≥ 440 of 450, never *keep away*" with both in.
   If 2a falls back to moving the stall's slot, the same gate is read again.

## "Fine, with room": settled, conceded to Fable

Fable is right. In this code `FarSidewalk` is the other sidewalk, and in English "the far side" of a street is across
it, so "…on the far side." reads as *cross*, a wrong lesson by the plan's own rule. **Settled: keep "We can squeeze
past this one."** It is lesson (7)'s own verb (`TutorialLessons.A_PINCH`, "a pinch she squeezes past on the building
side"), and after step 4 only the food cart declares it. Strike the entry from "Still disagreed", which is then empty,
and drop the alternative from the sheet.

## Fault: step 4 leaves no way to declare *not that way*

Step 4 says "a harmless case, *fine, far* or *not that way* not declared is no case". But the grown `ThoughtSpec`
has only `to_avoid()` with `.crossed_for()`, `.timed()` and `.fine_across()`, plus the two harmless kinds and
`none()`. **No row can declare *not that way*.** So step 4 removes the case entirely:
- **Day 2's loud crash** (the crash seal, its lesson *not that way*, "That's loud. Let's not go that way.", on 420 of
  450 seeds, the record fluffy-wombat) would say nothing. The loud crash is the player's own lesson moved to day 2
  (minty-dolphin #834, `TutorialLessons.THE_LOUD_CRASH`), and the plan keeps "the lessons and their order".
- **The open-first-block cases** that step 3 keeps on purpose, as a true routing lesson, would go too.
- design-fable.md, §3.3, gives the crash the lesson "keep away; not that way", so the intent is plain. Only the API
  leaves it out.

**Fix (one line in step 4):** *not that way* is open to every `to_avoid()` row, and step 3's rule (the street straight
on is open, or the thing is what shuts it) decides where. Strike "or *not that way*" from the "not declared is no
case" list. Step 4's numbers add "day 2's crash *not that way* 420 of 450, unchanged", and step 4's
`test_seen_things.gd` adds "the crash seal on the route's mouth stays *not that way* (mutation: *not that way* needs a
declaration)".

Nothing else is at fault. Rows that are copies of others (`building_fire`, `charging_dog_tutorial`, the escape's
heated copies) get the declaration through `copy()`, and step 4's catalogue test that every drawn row declares
covers them, if `CatalogueRows.every()` lists them, which the builder checks.

## Signature

Signed, Opus, 2026-12-08: steps 0, 1, 1b, 2, 3 and 5 as written; the five picks confirmed; *fine, with room* settled
to today's line. **Step 4 is signed with the fix above.** If Fable agrees, the plan's "Still disagreed" is empty.
