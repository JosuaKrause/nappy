---
name: crowd-traffic
description: Rules for the crowd and the traffic — separation, lanes and junction boxes, traffic signals and the green wave, and the fairness contract a lethal carriageway owes. Load this BEFORE touching src/crowd/, Crowd, CrowdAgent, CrowdLanes, TrafficIndex, TrafficSignals, or anything about pedestrians, cars, zebras or lights.
---

# Crowd and traffic

**The rules not to miss:**

- **The traffic fairness contract**: a car is lethal and is not an event, so the painted
  carriageway and a horn long enough to walk its whole width stand in for the telegraph.
- **A crowd car is lethal only in front of it, while it drives**: horn, caret and strike share one box.
- **What she means to a car is asked of the way it will drive**, never of a street, a light or a turn.
- **A standing car sets off only where its way touches her neither where she is nor where she walks**, whoever has the right.
- **On the main road the light is the contract**: the side street's green is long enough to cross.
- **Anything else that becomes lethal outside the catalogue needs its own stated contract.**
- **Separation between bodies is positional, never a force**: move them apart.
- **Between the crowd and an event figure only the crowd moves** (plaid-raven #884), but for the long car, which waits behind the crowd's cars (`RoadShare`); an event reaches the crowd only through the seams the composition root wires.
- **Nothing enters a junction box it cannot leave.**
- **A slot a body holds is given back on every way out**, through one function.
- **A rig that steps the crowd calls `Crowd.step()`**, the whole tick, never the agents alone.
- **Whatever writes to a walker outside his own step, or adds a question to it, ends or cuts his plan**: one nobody sees
  goes on by a plan and is asked almost nothing until it ends (`references/lanes-and-junctions.md`, "A walker nobody sees").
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
the map's `SeparationPass`), and an event reaches the crowd only through the seams the composition root wires (`SimulationBuilder`), three, the crowd choosing and moving in each and the event only asking: `PassersBy` (the nearest walker on a sidewalk or a crossing, whole in her view, that a van's stop and the man it lets out may choose, `Crowd.walker_near()`; the walker he is already after, in her view or out of it and over a road tile on its way across the street, `Crowd.walker_still_near()`; and the one walker the crowd gives up when he reaches them, `Crowd.give_up_the_walker_at()`, which re-enters that walker at the field's edge in a new coat, so the crowd's count is the day's); `DoorHolds` (today's checkpoint huts as the crowd holds them, where the morning neighbor queues in the walkers' line); and the body listener (`Crowd.recycle_cars_on()`, which has the crowd recycle a car standing on the ground a body is placed on after dawn). **A move's body radius
(`MoveProposal.body_radius()`) is the circle round the whole body**, which for a vehicle is its
length, but for a vehicle at its real size, which is a row of circles as wide as it is, nose to tail (`MoveProposal.use_a_long_body()`): one
circle round the fire engine pushes the walkers of the whole sidewalk aside. A car's lane test counts at most its own half width of it
across the lane (`CarStrategy.road_before_a_figure()`), or a long event car in the next lane stops the traffic in this one.

## The traffic fairness contract

A car is lethal and is **not** an event, so `validate_event()` never sees it.
`tests/test_tuning_fairness.gd`'s traffic check is its equivalent and fails the suite. Two things
stand in for the telegraph: the **painted carriageway**, which is permanent and learnable and which
she chooses to step onto, and the **horn**, which must be long enough to walk the whole width of it
with the doubled hard-fail margin.

**The rear half of a crowd car is safe on purpose.** `Crowd._strike()` and
`CrowdExcitement.will_be_lethal()` test only the box from the car's centre forward
(the front half of its ground, `VehicleFootprint.front_covers()`), never its whole
body: a car is lethal only in front of it while it drives (minty-hedgehog #433), and one that starts
moving while she walks behind it is driving away from her. Keep the horn, the caret and the strike
on the same box, and do not widen it back to the body.

**How long and how wide a vehicle is, is written once**, in `VehicleFootprint`'s table, on the ground before the screen
shortens it: 88.5 by 46.4 for the crowd's car and the taxi. The strike, the caret, the horn's band, the gap in a queue,
the stop line, the room past a junction, the ground a turn sweeps and how far off screen a car may appear are asked of it by
heading, since the same car is seen longer across the screen than up it. **Never write a car's length or width, or a half of
either, anywhere else**, tests included (`tests/the_car.gd`), and count a distance to a line from its nose. An event's
vehicle answers the same questions from the shape its row declares, at the size it is drawn, until its real size is installed.
**What the crowd's cars and the events' share is handed the vehicle and never asks for the crowd's car by name**: a turn is
laid for the vehicle that takes it (`CarTurn`).

**The horn can only be as early as the car is watching her, so it gets its own watch.** The crowd's
tick hands the strike only the cars within `Tuning.CAR_ZEBRA_SIGHT` of her — it is about a car that has already
noticed her — but the horn's own contract needs more warning than that much travel gives a fast car,
so it is checked against a second, wider watch instead: `Tuning.car_horn_watch()`, the fastest car's
travel over the longest horn the map's roads need and the half of it in front, so the watch is never
what clips a car's horn short.

**Whether a car's strike reaches her is asked of the way it will drive as well.**
`CarStrategy._way_to()` answers how far the car goes before a box in front of it (`CarStrike.covers()`, from its
centre forward the strike's length) first covers her where she stands, or never: straight on for a car on no turn
(`CarStrike.straight_on_until()`, which `tests/test_car_strike.gd` holds to the box asked along a straight way); for a car
committed to a turn, its straight run-up, then the rest of its arc (`CarTurn.covered_after()`) and the line of the lane it
lands in. It is asked at the car's own width and at **the horn's band**
(`CarStrategy.HORN_WIDTHS`, twice that), which decides whether and when it sounds its horn, so somebody at the edge of
its path hears it before she steps into it. The crowd hands every car in the horn's watch her offset
(`LaneStrategy.find_her_ahead()`) and asks it whether it sounds its horn (`LaneStrategy.sounds_its_horn_at()`). **Never
answer "is she in its way" with a stand-in for the way**: a band beside its line holds cars for somebody they pass, a
car's straight line misses an arc that swings its box over her beside it and holds a car for somebody its turn leaves
behind, and a run-up alone misses the arc's first moments and the lane it lands in. **Nor narrow the horn to the
strike**: the band is the warning somebody beside a car's path gets before she steps in front of it.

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

**A car that stands does not set off while its way touches her** (`WayPastHer.ask_to_set_off()`): where she is, within the
way it would cover speeding up in her road's horn, or where she walks to within `VehicleTouch.SEES_HER_COME`. **No right
and no light is in that question**: a car that stood for her on the paint must not start into her because her light has
changed. It asks where she is and goes, never where she could be, or somebody at the curb would hold a green. One that
has not come to its lane's speed since brakes as hard as it can for somebody who turns back into its way. It stands
for as long as she is there, sounds its horn once it has stood a horn's length for her while nothing else holds it, and
goes on sounding and pausing for a horn's length each. Where its way does not touch her she holds no car: it drives past
her, or turns away.
`tests/test_tuning_fairness.gd`'s traffic check holds the horn against `Tuning.required_horn_time()` and
the watch against the fastest car, and drives cars at her and lets standing ones go in front of her to
read the warning she gets, and `tests/way_table_rig.gd`, a suite a road width, lets a standing car go at every place
beside and in front of her its table names, straight on and committed to turns, so **a change
to the horn, to `CAR_SPEED`, or to either watch fails those suites rather than only on the street** if
they stop agreeing. Nothing checks it at boot.

**If anything else ever becomes lethal without being in the catalogue, it needs its own stated
contract in the same place.** A hard fail with no written contract is a bug waiting to be called a
difficulty setting. **The patrol car, the fire engine, the unmarked van and the army truck are in the catalogue and keep this
contract instead of a telegraph** (`VehicleSpec`, `EventCarDriving`): each strikes only on the
carriageway, only ahead of its nose, and warns anybody standing in its lane a horn
(`Tuning.car_horn_time()`) of its own travel before the strike, wherever it is created, so the fairness suite's traffic check is its
check too. Where an event car gives way (a zebra she waits at, a red light, never inside a junction
box) is the **events** skill's rule, in its `references/event-cars.md`, which an edit to the car's
code loads.

**A car gives way at a crosswalk to somebody who plainly wants to cross there, never to somebody near it**
(inbox #2566 in fluffy-koala): on its road, walking toward it, or standing at the curb for the first seconds
of every turn, and where a light decides not for standing there at all. `CrosswalkWish` is the one answer, followed by the
crowd once a tick and read by the crowd's cars and the events'. **It holds no car for good for somebody who stands on the
sidewalk, and always one for somebody on the road.** With her stroller turned to the road and out over the curb she is on it,
and the cars wait for as long as she stands (inbox #2601 in misty-hare).

**A car goes by somebody who stands at the curb's very edge, and touches her nowhere.** On its lane's line it would: its side
is under 9 px from the curb. So it keeps over toward the middle inside its own lane (`LaneBerth.beside()`, `CarStrategy._keep_over_for()`),
by what leaves her clear however she turns her stroller and no more than the lane has, steering there and back only while it
drives, so it begins before she is beside it (0.6 s, from where she then is) and not once it has slowed to a stand for her; a turn ends as far over. Where its way then leaves her clear and she does not step out, it goes past at its crawl
(`CarStrategy.CRAWLS_AT`), slow enough to stand if she does (`WayPastHer.of()`). It keeps over for her anywhere along the curb,
and for no walker of the crowd. That it passes her there at all, and keeps over away from crosswalks too, is the orchestrator's
pick, open to the player's overturn (the record golden-pelican-tiny-llama). **An event's car at its real size does the same**
(`EventCarBerth`, `EventCarDriving._berth_for_her()`), and comes to the crawl and back to its speed as the crowd's do, though it
stands at once from any speed; `tests/test_event_car_past_the_curb.gd` holds it to that and `tests/test_car_past_the_curb.gd` the
crowd's. **One wider than the crowd's cars** (the fire truck) nearly fills its lane, so it goes over the middle too, by what a car in
the other lane leaves of it (`LaneBerth.beside()`). One whose picture is not at its real size yet (the unmarked van) has one speed and no berth, so it waits
for good for her within about a px of the edge.

**A car longer than a road is wide (`LongTurn.is_for()`, the fire engine and the army truck) and the crowd's cars tell each other where they are**
(`WorldMap.road_share()`, a `RoadShare`, written by both once a tick). Several long ones at once stand behind each other the same way, and **of two that meet one waits, before they are in each other's way**: a box one has is no
other's until its tail is out, first come first served, but his who comes in behind it by the same street (`RoadShare.is_free_for()`); where one has to go over the
middle for her at the curb, **which of the two goes first is settled once and kept until they are past each other** (`RoadShare.settles_who_goes_first()`, `EventCarDriving._lets_another_by_first()`): asked anew each step, each can wait for the other for as long as she stands there. No step takes one into another, whatever it is about (`tests/test_long_cars_meet.gd`). It stands behind the crowd's car before it and at a box's line
while one is in its way there, and takes the box it comes to for itself, on both arms, until its tail is out of it: its turn swings
over every lane of the junction, and a car that waits at its ordinary line is clear of it (`tests/test_long_turn.gd`). **It takes no box
with a car of the crowd before it in its lane**, or that one stands at the line for good and the engine behind it. **Until then the crowd makes way** (`RoadShare.clears()`): only the cars before it in its lane may drive
into the boxes it comes to, so its queue clears; the other arms wait, no car is set down or turned into the road before it
(`is_clear_of_it()`), and nobody on foot sets out over that road (`comes_over()`). **One she stands still claims no junction**
(`EventCarDriving._asks_for_room()`): it takes no box, clears none and comes over nobody's road for as long as she is there, or the
crossing streets would stand on green. A red light, she, and somebody already on the road
stand above that, and the lights keep their times, since her crossing rests on them. The patrol car
and the unmarked van keep their course and drive through a crowd car they catch up with. `tests/test_long_car_in_traffic.gd` holds the
event's half and `tests/test_crowd_yields.gd` the crowd's.

**Two halves that know nothing of each other, and one question that joins them.** She has **ground she may go over**
(`HerCrossing`): each crosswalk near her, from when it is hers, kept until she is at a curb. A car has **a way**
(`DrivenWay`, laid by `CarStrategy.its_way()` and `EventRouteWalk.its_way()`): the places its whole body goes over from here
on. `WayPastHer` asks whether she could touch it at a place of its way before it could stand, and answers its pace, whether it
holds before the junction, how far it may go and whether it may set off. **A case that goes wrong is mended in that question,
never by a branch**: a rule that first decides which crosswalk counts (by the street, by the main road, by before or past the
junction, by turning or not) has a case beside every case it names (the record plush-lark). **What the question has to count**: every angle she can step off at; all of
her ground, the stroller turned to the road included (`HerGround`), and not her middle; the car's body until its tail is past
her; the ground beside the paint, since she cuts corners, from as she comes to it along the road and not once she is there; and that she runs faster than any car drives, so somebody behind
a car is not away from it for its driving on: it comes down before she is level with it, not once she is
(`WayPastHer._before_she_is_in_front()`).

**One car standing in a box for her locks the streets for blocks round it**, so a car whose way goes over ground she wants to
cross waits before the box. **The crowd asks every car that drives every tick** (`Crowd._tell_the_cars_of_her()`) **and the
standing ones in turns**, `Crowd.MOST_ASKED` in all: an ask is dear, and a car that stands one tick longer hurts nobody.

**Each number of the question is worked out once, by the class that owns it** (`HerGround`, `VehicleThere`, `DrivenWay`), and
`tests/test_way_past_her_unchanged.gd` compares it to the bit with its meaning written apart, where nothing is kept
(`tests/fixtures/way_past_her_reference.gd`). **So a mend of the rule is made in both**, and an answer that differs without one is a
number kept for the wrong place, never a suite to loosen.

`tests/test_way_past_her.gd` holds the question; `tests/test_crosswalk_step_out.gd`,
`tests/test_crosswalk_step_out_past_a_junction.gd` and `tests/test_event_car_step_out.gd` a part of the steps off a curb.
**Before a merge that touches any of these files, run `tests/probes/plush_lark_table.gd` on it and on `main`** (its header says
how, in parts): every arm, way, light and crosswalk of a junction. **Where she has the right no car strikes her, ever, in any
cell.** Elsewhere, where the cars have the light or the power is out, a cell may have more strikes than `main` only once every
case struck only on the branch has been played through tick by tick, and in each she walked in front of a car she could see
in time not to (the review of the crowd's real cars took it so, the record golden-pelican-tiny-llama).

**The main road replaces the courtesy with a clock, so the clock is the contract.** Traffic along the
spine does not give way at a zebra but on her green, which is its red, so the thing standing between her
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

**A place at a curb is the same kind of slot** (`CurbPlaces`, taken by `WaitAtTheCurb` while a car or the main road's red
light keeps somebody there, inbox #2693 in azure-sparrow), and so is being on a road (`PeopleOnTheRoad`): a walker left in it
holds every car that comes there for the rest of the day. Every way out but the day's end gives it back through
one function, `WaitAtTheCurb._give_back()`: setting out and stepping onto the road call it, and so does
`let_go()` for the green, a turn round the corner, a recycle and an opening shot's walker taken away. The day's end
(`Crowd.clear()`) gives all of them back by `CurbPlaces.empty()`. `tests/test_wait_at_the_curb.gd` holds the ways
out. Its places are laid so that she has room to go between who stands there, and between the lines the crossed street's
own sidewalk is walked on, so that nobody has to go round them; `tests/test_curb_places.gd` holds both.

## Of a car and a walker of the crowd only one ever waits for the other

**A walker at a curb looks at the cars, and a car looks at who is on the road, never at who stands at a curb**
(inbox #2752 in calm-gecko; the split is the builder's, the record leafy-magpie). With both waiting for the other each stood until a third thing
moved. So a car's courtesy is the walker's to use: he sets out before one that can still stop calmly
(`CarStrategy.CAR_ZEBRA_APPROACH_BRAKE`), and it stops because he is on the road.

- **What keeps either from standing for good is the car's turn** (`LaneStrategy.has_its_turn()`), and it counts only while
  nothing but people and crossing cars keeps the car there: people held back for a car that has red, or no room beyond the
  junction, stand for nothing.
- **A creeping queue is no reason to wait**: a car that can stop is one that stops, whatever speed it could reach.
- **Both sides reckon with one way** (`WalkOver`, `CarOverALine`). A second copy of either sum lets the two disagree, and
  then both go or both stand.
- **Whatever puts a car down asks who is on the road there** (`TrafficIndex.hold_box()`): nearly every meeting left after the
  rule was a car recycled into a junction with somebody on it.
- **She is nobody in it**: what a car owes her is `WayPastHer`'s alone.

`tests/probes/leafy_magpie_who_meets_whom.gd` counts who is driven through, by cause, and the longest waits of both.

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
