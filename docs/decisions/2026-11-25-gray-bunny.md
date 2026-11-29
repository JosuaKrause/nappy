# gray-bunny — The ground round a sent cyclist's routes draws before his badge goes up · 2026-11-26

The events skill's rule "nothing else happens inside a lethal event's field" is enforced at placement by
`StreetInvalidation.room_around()` for every plan that keeps its field clear (`EventPlan.keeps_its_field_clear()`:
it ends the day, is not a wall and does not pursue). Every lethal row a day places on a tile is a wall or a pursuer,
both exempt, so the one lethal row the rule binds is the cyclist, which the director sends at her and no dawn phase or
unit places. The finding is the Opus review of PR #1795 (amber-ibis), left open in the record amber-ibis-quiet-stork:
nothing kept a placed plan out of the field of a cyclist the director sent.

**What was built first, and overturned.** The director refused a cyclist where a placed, unspent plan stood inside his
field, on the route he was sited on and on every route she could bring him onto while his badge was up (her shifted any
way within the badge's time, every half tile); let a cyclist with no room wait on the director's list as a row sent ahead
of her does; and judged every beat her walk lays among the fields of the cyclists out. The player overturned the premise
(inbox #1836 in crisp-hedgehog): "if something got drawn it will appear. the only way to avoid something appearing if
it's not allowed to be drawn. but here, we have to live with it if it makes things harder". A placed event near a sent
cyclist's route that makes things harder is lived with, and nothing drawn is refused, withdrawn or held back because of
him. The refusal, the waiting and the beat judging are removed; the director's sending is main's, so he is sent where he
was.

**The city is a board of slots** (the player's own picture, inbox #1836 in crisp-hedgehog): each slot is unknown until it
is drawn, drawing replaces it with its event once and it is never redrawn, and a slot decided before the day is already
filled. The code is that board: `UnitDraw` draws a unit once (`PlacementUnit.is_drawn()`), the dawn's phases, the
tutorial route's among them (`DawnTutorial`), place their rows before the day, and a walk drawn whole before she sets off
(`DaySpec.draws_before_she_sets_off()`) draws every unit at dawn. Only a unit not yet drawn can draw while she walks.

**What the pre-draw does, in those terms.** `EventDirector._sited()` works out the routes a cyclist could be created on
once his badge has run (`_routes_while_its_badge_is_up()`: her shifted by up to `Tuning.RUN_SPEED` times his
`warned_for()` and a tile, along her line, across it and both, every half tile, wherever she can stand; about 275
routes on the director suite's street), and hands the box round them, grown by his reach and half a tile, to
`EventsAhead.draw_the_ground_round()` (`use_ground_drawer()`), in squares along the box's long side. That draws the
still-unknown slots round his routes, each after the slots it waits for. **It changes an order and nothing else**: a
unit's draw is the same whatever order the units are asked in (`UnitDraw`), so every slot draws what it would have drawn
anyway, a moment earlier, before his badge goes up rather than as he rides in; a slot already filled is not touched, and
no draw is refused or withdrawn because of him. What he rides past is known when he is sent. It is the one thing kept,
as the coordinator's reading of the player's correction asked: it keeps nothing out of his field and costs the sweep once
per cyclist sited, not per second he waits. `tests/test_event_director.gd` holds that a café drawn into his way as he
is sited does not refuse him and that the drawer is asked round every point within his reach of the route he is sent on.
By the bound his routes lie about 900px from her at most against `Tuning.EVENT_STREAM_RADIUS` of 900px plus
`Tuning.EVENT_DRAW_AHEAD` of 448px, so at the played radii the streaming has drawn them already and the pre-draw draws
nothing there: it is a guard for a narrower band.

**Not kept, and why.** A check inside a unit's draw against a live cyclist, or a beat judged among his field, would
refuse a draw because of him, which the player ruled out, and would make a unit's draw depend on when she walks past,
which the events skill rules out ("The day follows from its seed").

**The measurement** (`tests/probes/gray_bunny_cyclists_sent.gd`: six generated cities, days 1 to 14, a whole day of
walking the arterial's sidewalk per day, the director handed the day's whole plan; run again on this branch):

| Director | Rows handed out | Cyclists over 84 days | A day |
|---|---|---|---|
| main, and this branch | 815 | 66 | 0.79 |
| refusing a placed plan in his field, waiting for room (built, removed) | 808 | 15 | 0.18 |
| ... holding his turn until room (measured, not built) | 670 | 30 | 0.36 |
| ... holding five seconds, then giving way (measured; the orchestrator's pick, built and removed) | 792 | 21 | 0.25 |

On this branch 41 of the 66 cyclists have a placed plan inside their field and 2 badges are withdrawn at arrival, none
by a plan: the same as main, which is the player's reading of "live with it".
