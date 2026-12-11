# gray-bunny — A sent cyclist is not refused for what is placed; nothing of the field rule is built · 2026-11-26

The events skill's rule "nothing else happens inside a lethal event's field" is enforced at placement by
`StreetInvalidation.room_around()` for every plan that keeps its field clear (`EventPlan.keeps_its_field_clear()`:
it ends the day, is not a wall and does not pursue). Every lethal row a day places on a tile is a wall or a pursuer,
both exempt, so the one lethal row the rule binds is the cyclist, which the director sends at her and no dawn phase or
unit places. The finding is the Opus review of PR #1795, of the entry amber-ibis, left open in the record amber-ibis-quiet-stork:
nothing kept a placed plan out of the field of a cyclist the director sent.

**What was built first, and overturned.** The director refused a cyclist where a placed, unspent plan stood inside his
field, on the route he was sited on and on every route she could bring him onto while his badge was up (her shifted any
way within the badge's time, every half tile); let a cyclist with no room wait on the director's list as a row sent ahead
of her does; judged every beat her walk lays among the fields of the cyclists out; and drew the ground round his routes
before his badge. The player overturned the premise (inbox #1836 in crisp-hedgehog): "if something got drawn it will
appear. the only way to avoid something appearing if it's not allowed to be drawn. but here, we have to live with it if it
makes things harder". A placed event near a sent cyclist's route that makes things harder is lived with, and nothing drawn
is refused, withdrawn or held back because of him. **Nothing of it is built**: the pull request changes no code in play and
carries this record, the docs, the filing of the note and one defect found on the way.

**The city is a board of slots** (the player's own picture, inbox #1836 in crisp-hedgehog): each slot is unknown until it
is drawn, drawing replaces it with its event once and it is never redrawn, and a slot decided before the day is already
filled. The code is that board: `UnitDraw` draws a unit once (`PlacementUnit.is_drawn()`), the dawn's phases, the
tutorial route's among them (`DawnTutorial`), place their rows before the day, and a walk drawn whole before she sets off
(`DaySpec.draws_before_she_sets_off()`) draws every unit at dawn. Only a unit not yet drawn can draw while she walks.

**Not kept, and why.**

- **The refusal and the waiting**: they refuse a thing drawn because of him, which the player ruled out.
- **A beat judged among his field**: the same, and it would make a unit's draw depend on when she walks past, which the
  events skill rules out ("The day follows from its seed").
- **Drawing the ground round his routes before his badge** (the pre-draw, built and removed). The Opus review of this pull
  request measured it: it builds 366 routes on average per cyclist sited, 86 ms mean and 182 ms at most on the frame his
  badge goes up, and the farthest disc it hands the drawer lies 884 px from her, inside `Tuning.EVENT_STREAM_RADIUS` of
  900 px, where the streaming has drawn every unit already: at the played radii it draws nothing, and nothing read its
  result. It is not "an order and nothing else" either: where it reaches an undrawn unit ahead of her it takes that unit
  from a beat `WalkSiting.lay_ahead()` would have laid there. A narrower band would need only the box round his route grown
  by her reach and his field's, not 366 routes; it is filed nowhere, since no band is narrower.

**The measurement** (`tests/probes/gray_bunny_cyclists_sent.gd`: six generated cities, days 1 to 14, a whole day of
walking the arterial's sidewalk per day, the director handed the day's whole plan; this branch's director is main's):

| Director | Rows handed out | Cyclists over 84 days | A day |
|---|---|---|---|
| main, and this branch | 815 | 66 | 0.79 |
| refusing a placed plan in his field, waiting for room (built, removed) | 808 | 15 | 0.18 |
| ... holding his turn until room (measured, not built) | 670 | 30 | 0.36 |
| ... holding five seconds, then giving way (measured; the orchestrator's pick, built and removed) | 792 | 21 | 0.25 |

On main and here 41 of the 66 cyclists have a placed plan inside their field, which is what "live with it" accepts.

**Two withdrawn badges are not that.** The same walk has 2 badges withdrawn at arrival, both at the map's north edge:
seed 772134 day 14 (sited start (2736, 47), her at (2736, 278)) and seed 772166 day 3 (sited start (2288, 26), her at
(2288, 226)). After his badge's second `PendingWarning.down_her_line()` finds no place, her place down her line having
gone off the map, and `EventsAhead._warn_down_her_line()` withdraws the warning. Main gives the same two. It is a badge
coming down with nothing appearing, a breach of minty-dolphin #852, and a defect of its own, not something "lived with":
it is filed as the queue entry tawny-goose, not built here.
