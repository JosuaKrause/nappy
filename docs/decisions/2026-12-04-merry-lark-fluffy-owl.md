# merry-lark — The remembered park is spoiled in sight of day 2's line: the picks · 2026-12-04

Part 3 of the design (record sandy-hawk, section 12, with section 6): day 2's remembered park, the one she settled in on
day 1, is spoiled in sight of the line she walks to the second park. Every pick below is where the
design was silent, bar two the first names: pick 1 departs from the design's seam and pick 4 is the
design's own. Each is built as stated and is open to the player's overturn.

- **The sight is read from the route the context already holds.** `DawnContext.seen_from(block)` answers
  the box tiles of the park junction (`TutorialRoute.remembered_park_junction()`, the first junction
  after the door whose box touches the remembered park grown by a street's width) only for the block
  whose calm rectangle equals `TutorialRoute.remembered_park()` on a walked-again route, and nothing for
  any other block. **This departs from the design**, which has the day planner hand the box (section 6) and lists its
  hand-in (section 12 part 3): the context already holds the route, which is where the box and the
  remembered park derive from, so a second hand-in would store a fact the route already gives
  (designing-classes' derived state, held once).
- **The strip is Euclidean from the open park tile nearest the box** (ties by row, then column), not
  measured along a whole side of the lot. If a grid spoiler already stands within `SIGHT_STRIP`
  (2 tiles) of that tile, nothing is added.
- **The extra roll is drawn only when a spoiler is added**, after the grid's rolls on the same stream and
  from the same pool, so the grid's spoilers are unchanged. When the strip holds one already, no roll
  is drawn, so a later park's rolls on the stream can differ by that one roll; day 2 has one used park.
- **The thing stands on the open tile nearest the box that `keeps_the_routes()` allows**; the pool holds
  nothing lethal and nothing that moves.
- **The roll note line names the sight spoiler and its tile** (", X at T in sight of the way on"):
  this is the design's own (section 10), not a pick; the grid's clause is left out when the grid
  placed nothing.
- **Fairness is measured, not assumed**: `tests/test_remembered_park.gd` integrates each row's
  emission less the walking decay over the line's exposed stretch on 12 seeds; the line passes the
  sight spoiler at 223 or 249 px in most cities and at 182 px in six of the probe's 24 (seeds 5191,
  5243, 5256, 71808, 71899, 71990), inside the busker's and the leaf blower's 190 px reach, and nets
  nothing there because at that distance their fields charge less than the walking decay, not
  because it is out of reach. The corner walk nets above 0. The model's limits: it subtracts the
  flat `Tuning.EXCITEMENT_DECAY_WALKING`, not the ground's own rate (`City.decay_multiplier()`), and
  reads `emission_at()` with no clock, so the busker's pulse is not in it; at the edge of a field
  the margin is wide.
- **The probe's "wholly in view" counts the whole view rectangle**, under the HUD's meter panel too: in
  the seed-5165 still the spoilers are partly under the meters at the step 2 tiles before the box,
  and clear of them by the time she is in it, so the probe's in-view tiles are an upper bound there.
