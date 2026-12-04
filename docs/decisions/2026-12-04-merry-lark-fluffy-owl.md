# merry-lark — The remembered park is spoiled in sight of day 2's line: the picks · 2026-12-04

Part 3 of the design (section 12, with section 6): day 2's remembered park, the one she settled in on
day 1, is spoiled in sight of the line she walks to the second park. Every pick below is where the
design was silent; each is built as stated and is open to the player's overturn.

- **The sight is read from the route the context already holds.** `DawnContext.seen_from(block)` answers
  the box tiles of the park junction (`TutorialRoute.remembered_park_junction()`, the first junction
  after the door whose box touches the remembered park grown by a street's width) only for the block
  whose calm rectangle equals `TutorialRoute.remembered_park()` on a walked-again route, and nothing for
  any other block. No new hand-in from the day planner.
- **The strip is Euclidean from the open park tile nearest the box** (ties by row, then column), not
  measured along a whole side of the lot. If a grid spoiler already stands within `SIGHT_STRIP`
  (2 tiles) of that tile, nothing is added.
- **The extra roll is drawn only when a spoiler is added**, after the grid's rolls on the same stream and
  from the same pool, so the grid's spoilers are unchanged. When the strip holds one already, no roll
  is drawn, so a later park's rolls on the stream can differ by that one roll; day 2 has one used park.
- **The thing stands on the open tile nearest the box that `keeps_the_routes()` allows**; the pool holds
  nothing lethal and nothing that moves.
- **The roll note line names the sight spoiler and its tile** (", X at T in sight of the way on").
- **Fairness is measured, not assumed**: `tests/test_remembered_park.gd` integrates each row's
  emission less the walking decay over the line's exposed stretch on 12 seeds; the line's nearest
  approach to any spoiler is 223 to 249 px against a reach of 190 px, so the line nets 0, and the
  corner walk nets above 0.
