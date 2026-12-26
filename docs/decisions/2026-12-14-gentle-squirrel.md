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
`StreetInvalidation` for every walk: a candidate whose body stands within the 64px of anything that
stands in the list it is judged among besides the rows the walk has placed (those are the room's) is
refused. So every placement that asks the day's
rules sees the seals and the region wall's bodies: the units' draw, the scripted rows, the tutorial's
lessons, the roadblock phase, her walk's beats and a recipe's rows. **The row gives way, never what
stands** (the builder's pick, open to the player's overturn): a seal closes a way off the routes, which is
a route decision, while the row has the rest of its location, its unit's other locations and at worst one
marble less, and nothing is moved after it is placed. **Its price is about half an ice cream van a day on
days 2 to 8** (2.52 to 2.04 a day, measured below), every other row within 0.07 a day; overturning the
pick, so that the seal gives way, buys that back at the cost of seals closed elsewhere or not at all. No
constant moves, so it is no matter for `COSTS.md`; the review item `docs/review/2026-12-14-gentle-squirrel.md`
puts the price and the look of a street with a café and a van side by side to the player. **A row that walks is refused only where it would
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

**Two recorded baselines move with the plan.** Where the rule refuses a row, the draw places another or
none, and the rest of that day's draw goes on from there, so a run that plays a changed day plays it
differently. Two baselines record such runs and are recorded again, each as its suite's header says.
The run log `tests/fixtures/observed_run_log.txt` (`test_observers`): day 2 of city 4243 plans one ice
cream van fewer (`ice_cream_van x2` where it had three), every other count of the line as before. The
route rig's golden walk of day 10 on run seed 2 (`tests/test_route_rig.gd`): the day's plan changed, and
from its 34th sample her walk takes another way to its target. The new walk holds the golden's two
conditions: it meets no body on a turn (no slide collision with anything but the city's static ground in
its 400 ticks, read from her `move_and_slide()` each tick; the suite's day starts no crowd), and it does
not reach its goal inside the window (its smallest step between two samples is 40px, and none of its last ten
is under 50px).

**What it costs to plan** (`numbers/planning-time.txt` in the evidence). The rule asks every candidate of
every walk. Asked of every plan of the list through the boxes the room reads (`PlanBoxes.near()`), it
took the escape's plan on a restart of the city section from a median of about 246ms to 369ms
(`tests/probes/escape_replan_time.gd`, 8 cities) and a day's dawn from a mean of 624ms to 721ms (6 cities
by days 2, 5, 8, 11 and 14, `SGTIME` in `tests/probes/shared_ground.gd`). Reading the list once a list,
as `StreetRule.reads_among()` offers, saved almost nothing (359ms, `numbers/planning-time.txt`): the escape announces a list for about
2.5 candidates at a time, and reading a list costs what asking it does. Nor did asking only what stands
(420ms, the same file; the placed rows are the room's, which spaces them more strictly and so refuses whatever this
rule would among them): in the escape what stands is most of the list, about 600 plans. What stands is
the same plans for every list of a walk, so **the rule keeps their boxes by the cells of a grid
(`RectBuckets`) across lists**, checked against each list's tail by plan and version and made again only
where it differs: about 285ms and 639ms, with every plan of the 30 days and every count the probe
prints the same. The events skill's "no spatial hash" is about the few dozen live events; this is the
plan's hundreds, kept the way the route rules keep their pieces.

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
