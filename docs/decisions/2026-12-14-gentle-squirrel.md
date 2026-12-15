# gentle-squirrel — No row is put down on ground that something standing takes · 2026-12-14

The height trial of the entry plaid-puffin (pull request #2275) counted, in its 40 runs, a café's tables meeting a van or a
works fence on the same ground, and left it out of its table. No player's words ask for this; the entry
was filed from the measurement, and its band, the check-before-accept shape and which of the two gives
way were the filer's proposals. This record closes it.

**How the two came to share ground.** The trial's ten meetings of the café with roadworks (5), a delivery
van (3) and a moving van (2) are five places in five runs, and at each one of the two was a **soft seal**:
the pair `SealPlanner` stands on both sidewalks of a street off the day's routes before the dawn, handed to
the day as what stands (`DayEvents.standing()`). The other was drawn later by its street's unit
(`UnitDraw`, through `RuledLocationGround` and the day's rules, `StreetInvalidation`). In four the seal was
a van or roadworks pair and the draw put the café on one of its tiles, 0 to 32px from the body; in one
(seed 555, day 5) the seal was the café pair and the draw put roadworks on it. **The check that did not see
the other** was the spacing: `StreetInvalidation.room_around()` refuses a candidate within
`EventScheduler.EVENT_SPACING_ANY` (64px) of a placed row, but `RoomAsk` weighs it among the placed rows
only, never among what stands, and of the rules handed what stands (the route rules) none asks whether
two things share ground. A soft seal's street is not held, its carriageway being walkable, so its
sidewalks are drawn on like any other's. The README's "15" and the numbers file's "10" differ because the
README counts every meeting of the café's tables, with a dog walker (1) and a cat (1) passing by and a
sack pile (3) too; only the ten are ground two placements took.

**Built.** A rule of the day's rules, `SharedGroundRule` (`src/events/model/street_rules/`), composed by
`StreetInvalidation` for every walk: a candidate whose body stands within the 64px of anything in the
list it is judged among, which carries what stands, is refused. So every placement that asks the day's
rules sees the seals and the region wall's bodies: the units' draw, the scripted rows, the tutorial's
lessons, the roadblock phase, her walk's beats and a recipe's rows. **The row gives way, never what
stands** (the builder's pick, open to the player's overturn): a seal closes a way off the routes, which is
a route decision, while the row has the rest of its location, its unit's other locations and at worst one
marble less, and nothing is moved after it is placed. **A row that walks is refused only where it would
set out inside what stands**, within the body's reach and her own radius (where the body would stop her),
since a walker beside a body is a passer-by and its route already stops a tile short of one; asked at the
full 64px, it took the man shouting's lesson on day 1 from two more of the 144 tutorial cities.

**Measured** (`docs/evidence/gentle-squirrel-cafe-ground-2026-12-14/`). The trial's 40 runs, run again: the
café's ten meetings are none, every other pair as before. A probe over 18 cities by days 1 to 14
(`tests/probes/shared_ground.gd`): 2780 pairs of standing bodies overlapping before and 29 after; 195
walkers setting out inside a body before and 6 after. Every row's mean a day moves by under 0.07 but the
ice cream van's, 2.52 to 2.04 (paired difference -0.48, standard error 0.05), on days 2 to 8: its wide field
keeps it to the middle of an off-route street, clear of the junction boxes her line and the unused calm
are kept at, which is where a soft seal stands. Of the plans of the 252 days, 86% are the same plan
after; the rule draws on no stream, so only a refusal changes a day. Day 1's lessons stand in the same
cities as before (144 routes, the man shouting in 138), and day 2's route the same (grassy-beaver's two
probes).

**What it does not break.** No fairness contract is the rule's: a refused row is not placed, so nothing
stands inside a lethal field or telegraphs differently. The routes' guarantees are rules a candidate
must pass besides this one, and the seals and the wall stand as their planners placed them. The declared
density is what a unit's bag holds, not what the day places (`docs/EVENTS.md`, "Scheduling"): a refused
row leaves the bag as it is and makes empty likelier, as every other rule does.

**Left as it is, reported.** Bodies wider than the 64px spacing (the protest's ranks, the raid van, a
roadblock's band, a car accident's) still touch what stands past them, 2 to 39px, a handful of times in the
252 days, among drawn rows as among what stands: a reading of the bodies' own shapes rather than of
places, which is a different fix. A café beside a garbage-sack pile is the city's dressing meeting a
placement, a third kind. A chatting mother setting out by a roadblock's band is the first kind.
