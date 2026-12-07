# Discussion round 1: the Opus planner

Answers `critique-of-opus-by-fable.md` point by point. Then there is one line per difference for the joint plan.
Checked again in the code: `CONTRIBUTION_FLOOR` 1.0 and the rate test (`src/ui/excitement_halo.gd:44` and
`:76`), `MIN_MAGNITUDE` 0.2 (`:94`), the yeller's field 20/45/210 with a 5 s pulse (`event_catalogue.gd:847`),
the stall's 14/38/64 (`:1383`) and the cart's 10/16/38 (`:1700`). All are as Fable quotes them.

## A. Fable's points against my plan

- **1.1 The cart's rim. Concede.** A rim is chosen by its rate, not by what it nets, so the cart is drawn
  at floor strength for 0.7 s. I adopt Fable's 3.6: the glow lesson waits for a clear rim (half
  strength, a net of about 4). At the cart's alpha 0.15 it never fires.
- **1.2 No quiet thing is taught. Concede.** I adopt a harmless thought for quiet things. Hold on one
  point: a quiet body that *shuts her sidewalk* is not harmless. It gets cross the street, the
  existing ask, made from first sight. Fable's 3.3 already grants this. The same van is then
  harmless across the street and a crossing on her side, which the seed decides: it is on her side
  on 4400, 4431 and 71808 (my critique, 1.1).
- **1.3 The stall drawn without the sign. Concede.** The sound lines go beside every loud thing,
  and "fine" is carried by the words (Fable 3.4). A bare picture is kept for quiet things.
- **1.4 The yeller's line. Concede the words, hold the lesson.** "While he walks away" is a pace
  claim that is not measured, and it is false while he comes toward her. What does move his cost is the
  phase of his yell: net 0.0 to 19.9 at 16 to 17 px (zz_noise_walk_out.txt). Lesson (6) is timing
  (gentle-owl #1253; docs/EVENTS.md, "The lessons on the tutorial route"), so his line names his
  yell ("He's loud. Let's pass between his yells."). It is held behind Fable's 4.2 measurement, and
  the row's own `pulsing_every` carries it, so it is not tutorial-only.
- **1.5 His rates and "the likeliest halo". Concede.** My 18.6 to 29.4/s were the readout's whole
  incoming line. The clear-rim test of 1.1 answers where the lesson lands.
- **1.6 The dog walker's first sight. Concede.** He is first seen at 177 px mid-block, with 1.4 s in
  hand. "Cross at the crosswalk" is then false. See B13.
- **1.7 The false cross-the-street bubble. Concede.** The ask is made only for a body that leaves no
  room, in view, within 10 tiles (agreed already). The cart on day 2 leaves room (a careful pass nets
  recovery), so it no longer raises the ask.
- **1.8 The van at the box. Concede.** Seed 5152 puts her on the stripes before the van is in view.
  I drop the box trigger, and the general rule of 1.2 replaces it.
- **1.9 Day 2's order. Concede the order, hold the lesson.** The cart is seen first (4.1 s), then
  the crash (6.9 s). The crash still has to be named (minty-dolphin #834), so a loud thing in reach
  cuts a harmless thought that is up (B6). A thought that only names asks no move, so it is not
  made obsolete by her turning away (B7).
- **1.10 merry-wombat #1841. Concede.** I take Fable's rule: every day names an event thing at first
  sight, once a run for its kind. On a tutorial day it is narrowed to things on her way (B3). I drop
  the per-lesson table, and the words come from the row's own data (B4).
- **1.11 The chalk mark and the hut silenced. Concede.** The park, the chalk mark and the hut go up at
  first sight regardless (Fable B1.5).
- **1.12 The arrow off at once. Concede.** An obsolete arrow is still true (she walks its way), so
  it stays through the grace and the fade. Only an *untrue* arrow comes off at once (`is_over()`,
  cues SKILL.md:245). Fable's 2.1 already holds this split.
- **1.13 How it goes. Concede.** The cloud and the line fade 0.4 s together, and one bus signal
  (`thought_leaving`) lets the HUD mirror the fade.
- **1.14 The start bubble and the HUD's clock. Concede the gap.** My fix: `HudLines` (view) puts
  `teaching_line_standing(bool)` on the bus. `HintWatch` holds every thought that asks no move
  while that is true, the same way it already waits behind the "!". A thought that asks a move
  still wins at once. No watcher reads `HUD._teach_left` (hud.gd:188).

## B. The joint plan, one line each

1. First sight is `sees_all()` of the drawn box. A spread row (the stall) or a long scaffold that
   is never wholly in view falls back to `sees_any()` for 0.5 s. That fallback is mine, to measure.
2. Every day names each event thing at first sight, once a run for its hint and row, in the
   ledger, with the show given back on a lost attempt. **agreed-already** (Fable 3.1 and 3.8; my
   critique adopted the counting).
3. A thing is named only while it is on her way: its outer reach (loud) or its solid reach (quiet)
   meets her walk ahead within 10 tiles. On a tutorial day her walk is the route. This rule is mine:
   it answers my critique 1.6 and Fable's 4.6 (the off-route leaf blowers are named when they reach
   her line).
4. There are four kinds, read from the row and the geometry, never from a lesson table:
   - a quiet thing that leaves room: harmless, bare picture, "That one is quiet. We can walk past it."
     (Fable's words);
   - a loud thing whose reach misses her line: sound lines, "Loud, but across the street. We're fine.";
   - a loud thing in reach: sound lines, "That's loud. Let's keep our distance." / "Let's cross the
     street." where the far sidewalk is out of its reach, or the yell line of A 1.4 for a pulsing row;
   - a body that leaves no room: cross the street, with its true arrow.
5. The case is carried on the bus as its own value (`thought_put_up(hint, direction, about)`), and
   `HintWords` never reads it from `direction()`. This is mine, from my critique 1.9; Fable's critique does not answer it.
6. The order: danger marks, then thoughts that ask a move (turn_back, back_to_route, use_zebra,
   cross_street), then a loud thing in reach, then the teaching line, then a loud thing out of reach,
   then a quiet one, the park, the chalk mark and the hut. A higher thought cuts a lower one.
   **agreed-already** for the top two bands (Fable B3); the bands that name are mine.
7. A naming thought stands its 4 s and is never made obsolete. A thought that asks a move is obsolete
   once she does the move: it gets a 1.0 s grace, cancelled if the test fails again before the fade
   begins, then the 0.4 s fade. **agreed-already** (Fable 2.2 and 3.5).
8. use_zebra is not asked while she is headed onto the stripes (`TOWARD_STRIPES_TILES` 4).
   **agreed-already**.
9. cross_street is asked only for a no-room body, in view, within 10 tiles. **agreed-already**.
10. One line of text at a time, held by `HudLines`, with the hold of A 1.14. **agreed-already** once
    1.14 is solved (Fable 2.3 and 2.10).
11. The glow lesson goes on the teaching line once a run, while a clear rim (half strength) is
    lit, waiting behind a thought: "The glow shows what's too loud for her." It names noise and asks
    no move. Fable's "upsetting her" does not say noise (my critique 1.7).
12. `EventManager.rows_in_sight()` stands beside `doors_in_sight()` and looks every 0.1 s, and the
    probe's leak fix is kept. **agreed-already**.
13. The dog walker's lead goes to the player as a fork: the director sends him so that he is in view
    from street 1's arrival box (my pick), or he keeps 1.4 s and his thought names him and asks nothing.
    **agreed-already** that it is a fork (Fable 4.1; my critique).
14. Two measurements come before any words are settled: the yeller's cost by pass (far sidewalk,
    timed, untimed), and the dog walker's lead after the fork. **agreed-already** (Fable 5).
15. Player questions: F1, the rim drawn in the cloud (**agreed-already**); whether harmless gets a sign
    (Fable 4.5; my pick is none, since a crossed-out obstacle reads as "blocked", which is cross the
    street's meaning); the bubble for day 2's spoiled park (minty-badger); the yeller on lesson 5's
    crossing.
16. World cues are never held back for a thought. **agreed-already**.
