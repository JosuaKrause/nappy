---
name: crowd-traffic
description: Rules for the crowd and the traffic — separation, lanes and junction boxes, traffic signals and the green wave, and the fairness contract a lethal carriageway owes. Load this BEFORE touching src/crowd/, Crowd, CrowdAgent, CrowdLanes, TrafficIndex, TrafficSignals, or anything about pedestrians, cars, zebras or lights.
---

# Crowd and traffic

**The rules not to miss:**

- **The traffic fairness contract**: a car is lethal and is not an event, so the painted
  carriageway and a horn long enough to walk its whole width stand in for the telegraph.
- **A crowd car is lethal only in front of it, while it drives**: horn, caret and strike share one box.
- **Whether a car covers her is asked once, of the way it will drive**, and its stand and every horn read that answer.
- **On the main road the light is the contract**: the side street's green is long enough to cross.
- **Anything else that becomes lethal outside the catalogue needs its own stated contract.**
- **Separation between bodies is positional, never a force**: move them apart.
- **Between the crowd and an event figure only the crowd moves** (plaid-raven #884); an event reaches the crowd only through the seams the composition root wires.
- **Nothing enters a junction box it cannot leave.**
- **A slot a body holds is given back on every way out**, through one function.
- **A rig that steps the crowd calls `Crowd.step()`**, the whole tick, never the agents alone.
- **A number that moves regenerates `docs/COSTS.md` in the same commit** (the **balance** skill).

The detail of one area each is in three reference files beside this one, to be read whole before the
first edit there:

| Before touching | Read |
|---|---|
| how a car or walker is placed, recycled, queued, stopped by a body or barrier, or let through a junction (`TrafficIndex`, `LaneMover`, `LaneStrategy`, `GroundShape`) | `references/lanes-and-junctions.md` |
| `CarTurn`, a turn, a turn-round, anything that reads a car's heading | `references/turns.md` |
| `TrafficSignals`, the cycle, the green wave, the car population | `references/signals.md` |

## Separation between bodies is positional, never a force

A brake, a repulsion, a steering weight — all of them keep a gap that already exists and **none of
them can open one that does not**, so two bodies that start inside each other stay there.

`Crowd._bump()` resolves the player against a pedestrian by moving both;
`Crowd.space_out_the_traffic()` resolves a lane of cars from the front backwards. **If a new pair of
things must not be inside each other, move them apart; do not ask them to want to be apart.**

**Between the crowd and an event figure only the crowd moves** (plaid-raven #884): each
crowd body's proposed step is cleared of, or held short of, the event figures, event cars and
cordon officers at its own step, before its check (`LaneStrategy.give_way_on_the_step()`, through
the map's `SeparationPass`), and an event reaches the crowd only through the seams the composition root wires (`SimulationBuilder`), three, the crowd choosing and moving in each and the event only asking: `PassersBy` (the nearest walker on a sidewalk or a crossing, whole in her view, that a van's stop and the man it lets out may choose, `Crowd.walker_near()`; the walker he already runs at, in her view or out of it and over a road tile on its way across the street, `Crowd.walker_still_near()`; and the one walker the crowd gives up when he reaches them, `Crowd.give_up_the_walker_at()`, which re-enters that walker at the field's edge in a new coat, so the crowd's count is the day's); `DoorHolds` (today's checkpoint huts as the crowd holds them, where the morning neighbor queues in the walkers' line); and the body listener (`Crowd.recycle_cars_on()`, which has the crowd recycle a car standing on the ground a body is placed on after dawn). **A move's body radius
(`MoveProposal.body_radius()`) is the circle round the whole body**, which for a vehicle is its
length: a car's lane test counts at most `CarStrategy.FIGURE_WIDEST` of it across the lane, or an
event car in the next lane stops the traffic in this one.

## The traffic fairness contract

A car is lethal and is **not** an event, so `validate_event()` never sees it.
`tests/test_tuning_fairness.gd`'s traffic check is its equivalent and fails the suite. Two things
stand in for the telegraph: the **painted carriageway**, which is permanent and learnable and which
she chooses to step onto, and the **horn**, which must be long enough to walk the whole width of it
with the doubled hard-fail margin.

**The rear half of a crowd car is safe on purpose.** `Crowd._strike()` and
`CrowdExcitement.will_be_lethal()` test only the box from the car's centre forward
(`Tuning.CAR_STRIKE_HALF_LENGTH` long, `Tuning.CAR_STRIKE_HALF_WIDTH` either side), never its whole
body: a car is lethal only in front of it while it drives (minty-hedgehog #433), and one that starts
moving while she walks behind it is driving away from her. Keep the horn, the caret and the strike
on the same box, and do not widen it back to the body.

**The horn can only be as early as the car is watching her, so it gets its own watch.** The crowd's
tick hands the strike and the give-way scan (`LaneMover.pedestrian_ahead`) only the cars within
`Tuning.CAR_ZEBRA_SIGHT` of her — both are about a car that has already noticed her, and neither
needs more — but the horn's own contract needs more warning than that much travel gives a fast car,
so it is checked against a second, wider watch instead: `Tuning.car_horn_watch()`, the fastest car's
travel over the longest horn the map's roads need and the half of it in front, so the watch is never
what clips a car's horn short.

**Whether a car reaches her is asked of the way it will drive, and nothing else asks it.**
`CarStrategy._way_to()` answers how far the car goes before a box in front of it (`CarStrike.covers()`, from its
centre forward the strike's length) first covers her where she stands, or never: straight on for a car on no turn,
worked out as within the box's half width of its line and not behind its centre (`CarStrike.straight_on_until()`,
which `tests/test_car_strike.gd` holds to the box asked along a straight way); for a car committed to a turn, its
straight run-up, then the rest of its arc (`CarTurn.covered_after()`, the box asked at each px) and the line of the
lane it lands in, its arc already begun included. It is asked at two widths, once each: **the strike's**
(`Tuning.CAR_STRIKE_HALF_WIDTH`, 14px) for whether the car stands for her, since only a car whose strike reaches her
has a reason to, and **the horn's band** (`CarStrategy.HORN_HALF_WIDTH`, twice that) for whether and when it sounds its
horn, so somebody at the edge of its path hears it before she steps into it, a straight car's horn is the band along
its line and a turning car's follows its arc. The crowd hands every car in the horn's watch her offset, ahead or
behind and to either side (`LaneStrategy.find_her_ahead()`), and asks it whether it sounds its horn
(`LaneStrategy.sounds_its_horn_at()`). **Never answer "is she in its way" with a stand-in for the way**: a band beside
its line holds cars for somebody they pass, a car's straight line misses an arc that swings its box over her beside
it and holds a car for somebody its turn leaves behind, and a run-up alone misses the arc's first moments and the
lane it lands in. So a car stands for nobody its strike will not reach, a car turning off short of her neither stands
nor sounds for her, and a car whose arc swings over her does both. **Nor narrow the horn to the strike**: the band is
the warning somebody beside a car's path gets before she steps in front of it, and narrowing it takes horn lead
from the strikes of somebody stepping in.

**The horn is as long as the road she stands on is wide, and timed by that way.**
`Tuning.car_horn_time()` is asked for the road under her (`WorldMap.road_px_at()`, the wider of the two
in a junction box), by the crowd's cars and the events' alike, so a street's width changes its horn
and no number has to follow. **A crowd car that speeds up counts the way it covers speeding up**
(`CarStrategy.travel_speeding_up()`: from the speed it has, at `CarStrategy.CAR_ACCELERATE`, to its lane's
own speed, and at that speed for the rest of the horn), one formula for every car, so one pulling off
toward her warns her a whole horn before its strike reaches her; a car at its speed counts that speed, and
is warned no longer for it. A crowd car under `Tuning.CAR_STRIKE_MIN_SPEED` and not speeding up times it
from its middle, half a car further: its nose is no danger, and one rolling to a stand beside her would sound
at every stop, so a car queueing beside her stays silent. So does one that slow speeding up with only its horn's
band over her, a queue car inching into a gap beside her, as on main. Never write the horn's seconds or the watch's px down
a second time.

**Nearer than that reach, a car does not start toward her** (`CarStrategy._stand_for_her()`): a crowd car
not yet speeding up, whose way covers her within the way it would cover speeding up in her road's horn,
keeps the speed it has instead of speeding up, so a standing car stays standing. It sounds its horn once it has
stood a horn's length for her, and drives off once it has stood two (`CarStrategy.STANDS_FOR_HER_HORNS`), so a
stand never holds its queue for good while she stands still there — the patience an event car has not
(`EventCarDriving` stands for as long as she stays in its lane), and it is counted only while nothing
else holds the car. Where its way does not cover her she holds no car: it drives past her, or turns away.
`tests/test_tuning_fairness.gd`'s traffic check holds the horn against `Tuning.required_horn_time()` and
the watch against the fastest car, and drives cars at her and lets standing ones go in front of her to
read the warning she gets, and `tests/way_table_rig.gd`, a suite a road width, lets a standing car go at every place
beside and in front of her its table names, straight on and committed to turns, so **a change
to the horn, to `CAR_SPEED`, or to either watch fails those suites rather than only on the street** if
they stop agreeing. Nothing checks it at boot.

**If anything else ever becomes lethal without being in the catalogue, it needs its own stated
contract in the same place.** A hard fail with no written contract is a bug waiting to be called a
difficulty setting. **The patrol car, the fire engine and the unmarked van are in the catalogue and keep this
contract instead of a telegraph** (`VehicleSpec`, `EventCarDriving`): each strikes only on the
carriageway, only ahead of its nose, and warns anybody standing in its lane a horn
(`Tuning.car_horn_time()`) of its own travel before the strike, wherever it is created, so the fairness suite's traffic check is its
check too. Where an event car gives way (a zebra she waits at, a red light, never inside a junction
box) is the **events** skill's rule, in its `references/event-cars.md`, which an edit to the car's
code loads.

**A car gives way at a crosswalk to somebody who plainly wants to cross there, never to somebody near it**
(inbox #2566 in fluffy-koala): on its road, walking toward it, or standing at the curb for the first seconds
of every turn. `CrosswalkWish` is the one answer, followed by the crowd once a tick and read by the crowd's
cars and the events'. **It holds no car for good for somebody who stands on the sidewalk, and always one
for somebody on the paint.** And a car that waits at the crosswalk past a junction waits before the
box (`Crowd._waits_for_her_past_the_box()`): one car standing in a box for her locks the streets for blocks
round it. **While the traffic has its turn, a car passes her no faster than it can come to a stand from before she could
touch it** (`CarStrategy.pass_her_at_a_crosswalk()`), and if she steps out in front of it, it stops where it is, on the
paint too: a turn for the traffic without that pass is a hit with no fair warning. **Four things that pass has to count,
each a way she was met by a moving car without it**: every angle she can step off at, since she runs along the road to
meet the car as well as over it; all of her ground, the stroller turned to the road included (`HerGround`), and not her
middle; the car's side until its tail is past her, and not its middle; and the pace of the tick before her step, since the
pace it may have shrinks as she comes. Where that leaves a car no pace at all, her stroller in its way the moment she
turns, it waits for her for as long as she stands there: the one case that holds a car for good for somebody on the
sidewalk. **The wait and the pass are for the crosswalk the car's way goes over** (`Crowd._goes_over_the_crosswalk()`), the one it
turns onto included: asked of the street it drives along now, a car about to turn stands in the junction for somebody on the
crosswalk straight past it, and strikes her on the one it turns onto. So both are asked of the way it will really drive
(`GiveWay.owes_her_the_crosswalk_past()`, `CarStrategy._nearest_on_its_turn()`), through the arc and after it.
**A car that turns onto the main road gives way there as well**, since a side street's green is the green she crosses the main
road on; a car that has landed is still coming out of the junction over that crosswalk (`LaneMover.Lane.has_just_turned_in()`),
so asking only while it turns lets it go at the paint. `tests/test_crosswalk_step_out.gd` holds the pass before a junction and
`tests/test_crosswalk_step_out_past_a_junction.gd` past one, straight on and turning, at a walk and a run, straight across and
turned up to 45 degrees either way; `tests/test_event_car_step_out.gd` asks the events' cars, and
`tests/probes/plush_lark_step_out.gd` thousands of steps more, up to 75 degrees.

**The main road replaces the courtesy with a clock, so the clock is the contract.** Traffic on the
spine does not give way at a zebra — what stops it is the light, and only a car that turns onto the spine owes her its
crosswalk — so the thing standing between her
and a hard fail is the length of the **side street's** green, and `tests/test_tuning_fairness.gd`'s
signals check states it in the same shape: long enough to walk the carriageway with the doubled
margin.

Two things are easy to get backwards. The green that matters is the **other** arm's, because she
crosses the main road while the main road is stopped. And the amber is a **clearance** period rather
than a warning — the crossing arm stays red through it and a car too close to stop is counted as
already in the box — so lengthening it buys her nothing and lengthening the side green buys her
everything. Its length is worked out from the box it clears (`Tuning.signal_amber_seconds()`): the slowest
car's last stopping distance, the box, and the front half of the car.

**A dark light hands the main road back to the side street's contract.** On the last night the
blackout cuts the power (`TrafficSignals.use_power()`), so `is_signalled()` answers false on the spine
and the box rule negotiates its junctions as it does every other street's — no crowd code knows the
difference, and none should. The spine's traffic still does not give way at a zebra, since that is
the street's kind rather than its light, so the clock is gone and nothing replaces the courtesy:
**what keeps a crossing of the dark spine fair is the painted carriageway and the horn**, and the
horn has to be long enough, at the spine's speed, to walk the spine's whole carriageway with the
doubled margin. The spine's carriageway is its street's (`StreetSection.road_px()`) like every street's and the
horn is seconds of the car's own travel, so the fairness suite's traffic check is the check, and
its signals check says so beside the green it checks.

**The two questions about a light are two functions.** `TrafficSignals.is_signalled()` is the
traffic's question, whether a junction is controlled now, and is false with the power off.
**Anything that asks whether a spine junction has lights standing on it — where to put a head — asks
`has_lights()`, never `is_signalled()`**, or a city built dark draws no heads at all.

## A shared slot has to be given back on every way out, not on the way you were thinking of

A checkpoint hut holds **one walker at a time** (`WalkerDoorHold`), so a walker occupying one that
no longer exists shuts that door to the crowd for the rest of the day — and nothing about it looks
wrong, because the hut is a point on the map and the walker was hidden anyway.

**The way out you will write is the one you are thinking about** — the inspection ending. The ones
that cost a door are the others: a walker **recycled** at the edge of the crowd's field (every
walker eventually, since the field moves with the player and she walks faster than they do), a
walker **turned away** by a barrier while it was still queueing, and the whole crowd being
**cleared** at the end of a day. All four go through one `release`.

**Ask what else ends a body's stay somewhere, and make every answer call the same function.** A
slot handed back in only the expected case is a leak with a picture on it.

## A rig that steps the parts is not running the whole

Several suites walk the crowd by hand — `for agent in crowd.agents(): agent.step(step)` — so that a
minute of traffic does not take a minute. That skips the rest of the tick *around* the agents'
steps: the crowd's own tick, which resolves the queue and rebuilds `TrafficIndex`. `claim()` is
written to outlive one frame and nothing bounds it, so with nothing rebuilding, every recycle stays.

**When a rig drives a subsystem by hand, ask what the engine was doing around it** — and if the
answer is "keeping something bounded", the rig is not slow, it is wrong. `Crowd.step()` is the whole
tick but the player half and is what a rig calls; it and the live tick run the same order, the
traffic and the doors first and the agents' steps last.

## The crowd is one picture on purpose

The whole crowd shares one figure (`WalkerFigure`, the modelled pedestrian in the coats of
`Palette.COATS`, walking one of two walks), because **a crowd is what an authored event has to stand
out from**. This is the deliberate opposite of the one-picture-per-row
rule for the catalogue.
