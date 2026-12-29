# Placement, lanes and junction boxes

Read this before touching how a car or a walker is placed, recycled, queued, stopped by a body or a
barrier, or let through a junction: the keeper (`crowd/src/keeper.rs`), the body
(`crowd/src/walkers/body.rs`, which holds a walker's or a car's lane and steps), what makes it one or the
other (`LaneKind`: `crowd/src/cars/car.rs` and `crowd/src/walkers/walker.rs`), `TrafficIndex`,
`GroundShape`. A path below that begins with a crate's name is under `game/crates/`.

## A placement is not a separation

**And the separation must not be doing the placement's job.** Front-to-back resolution
**compounds**: the shortfall a car sees is its own overlap plus everything already moved ahead of
it, so a bunched queue shunts the rearmost car several lengths backwards in one frame. A car
choosing an arm of a junction has to look before it commits:

- **`TrafficIndex` is the look, and it is a tick stale on purpose.** A car covers a few pixels in a
  tick and the question is about a car's length.
- **Two placements in the same frame cannot see each other**, and that is not a rare case —
  recycling is what happens to every car that leaves the box, and they all aim at the same entry
  band. `TrafficIndex::claim()` is the smallest thing that closes it.
- **A placement looks at the box as well as the lane.** The morning's draw does not consult the cars
  already placed and a recycle lands where it rolls, so either can put a car inside a box (or within
  its braking distance of one) that a crossing car holds, and from there the commit rule drives the
  two through each other. `is_clear_of_crossing_traffic()` refuses such a roll and
  `hold_the_box_here()` records the one taken in `TrafficIndex` (the boxes `give_way_at_junctions()`
  counted this frame, plus the ones placed since), so the overlap count no longer depends on whether the
  morning's draw or a recycle happens to miss a city's junctions (the record round-plover has the
  measurement). A car the negotiation lets into a box is recorded there the same frame, since it can
  be past stopping before the next count. A recycle whose every roll is refused comes in where it can
  stop at the box's line (`join_the_back_of_the_queue()`), unless that is ground it cannot
  stand on, so an overlap can still get through. `box_held()` is the one answer to which box a car holds, asked by the
  negotiation and by a placement alike.
- **A place in a box is asked for room past it too** (`has_room_here()`): a car put into a box
  behind a queue stands there as long as one that drove in, and no brake can help it. It is the box rule's own
  sum, `crowd_numbers::has_room_past_a_box()`, never a second one.
- **What the ground answers is not rolled for again and again**: `walkers/places.rs` holds, for a lane and a kind, where one
  may be put down today, by the body's own rules (`may_be_set_down_on()`), and hands out a place between two
  bounds for one roll. What moves (the lane's next car, a junction's box) is asked at the moment. The opening shot's
  cars are drawn from it (`PanTimetable`); the morning, a recycle and a walker's seat roll and check still. **A
  refused place is never asked for again on the next tick**, or a tick's cost lasts as long as the refusal does.
- **A recycle is only ever moved back from its roll** (`go_back_to()`, `cars/car/entry.rs`). It is rolled at
  the field's edge, out of her view, and the last car of the lane can be ahead of that, on her screen.
- **A retry is not a guarantee.** Re-rolls into a busy lane still all miss now and then.
  `join_the_back_of_the_queue()` is the fallback, because behind the last car is the one
  place in a lane that is free by construction.

**The morning's resolve runs before the first frame is drawn.** `Keeper::start_day()` ends with the
same front-to-back resolve the first step would run, because a day starts from a picture with no step
behind it: the placement is drawn before the step that would correct it, so a correction left
to the first step is a car jumping a car's length on the street she is standing in. **And it fills
`TrafficIndex` from that resolve**, because the first frame's turns and recycles look before any
frame has rebuilt it: an empty index lets a turn book a landing a queued car is standing on, and the
shunt is paid whenever that turn lands, seconds later. **A separation that is refused rather than
made smaller is deferred, not avoided** — a nudge that meets blocked ground goes as far as the
ground allows, or the overlap is paid in one jump on a later frame nobody chooses.

**That is not spacing the crowd in `start_day`, which stays refused**: spacing places cars at
the least gap of a queue (`VehicleFootprint::least_gap()`) and turns a random morning into tight platoons, and the balance tests
object. The resolve chooses no position — a car that was not inside another one does not move at
all. Keep the distinction in the docstring at the call site, because the two look identical from
the outside and only one of them is allowed.

**And a retry is not a guarantee one scale out either.** When re-rolling the small decision keeps
failing, re-take the big one — a car handed a corridor whose visible stretch is all precinct
re-rolls its position and finds bollards every time, so `roll_a_place()` chooses another street.

## A lane is a queue; a junction is a box

`give_way_at_junctions()` (`crowd/src/keeper.rs`) is the rule, and every clause of it is load-bearing:

- **Only crossing traffic conflicts.** Two cars meeting head-on are in different lanes and pass.
- **A car that cannot stop is counted as already in the box**, not asked to brake — the zebra's
  commit rule, because braking too late means stopping *in* the thing.
- **Nothing enters a box it cannot leave.** Without this one clause a single backed-up queue takes
  the streets either side of it with it. **A car that turns in the box is asked of the lane it leaves
  only**, so one that turns into a full street stands in the box. Asking it of the lane it joins empties
  the box and starves the turn: right before left gives every place that comes free there to the
  traffic going straight on, and the turning car holds its own street at the line meanwhile (the record
  pebbly-gecko has the measurement).
- **Of the cars nothing else keeps out, nearest first, then right before left.** Distance alone
  leaves a symmetric arrival undecided and right-before-left alone deadlocks four cars in a ring; in
  that order there is at most one winner per box per frame. A light overrides the whole negotiation
  where there is one. **Right of way given to a car that is then held for room beyond the box holds
  the crossing street at an empty box**, for as long as the queue beyond stands; so does right of way given to a
  car that waits for her at a crosswalk, on either side of the box (`holds_before_the_junction`, an answer of `WayPastHer`).
- **A car turning in a box holds the whole of it, on both axes, until it is out.** Its path crosses
  both arms and its tail is still in the way after its nose has left. It claims it from the moment
  the arc begins and not from the moment it commits: holding it for the length of an approach
  empties the crossing street for no reason.
- **The lane a turn joins makes room for it only once the turning car has the box**
  (`keep_room_for_the_turning()`). The landing is inside the box, so a crossing car that got
  there first and stopped behind the booking holds the box against the car it waits for, and both
  stand for good. A road three tiles wide shows it: the look-ahead is the wider street's, so a car
  going up or down books its turn with two tiles still to go.

The collision that gets through is deliberate and is **not** a catalogue row: it startles the cars
it happened to, which composes by addition like every other body. An event nobody meets in a run is
a silhouette and a fairness contract spent on decoration.

## A gap is a snapshot

**"Do not block the box" has to know the queue is moving.** `has_room_past_a_box()` credits the
way the leader still rolls — in one `CAR_HEADWAY_TIME`, the horizon the car-following rule trusts it for,
and no further than it rolls while it eases to a stand, since a leader coming up to a queue's end stops
sooner than a headway of its speed — but **only when the leader is already past the far side**. Crediting
it unconditionally lets a car follow its leader *into* the box.

**A gap runs from middle to middle, and a distance to a box from a nose.** `gap_ahead` is the
difference of two `queue_position()`s, so the road between two cars is the gap less a car's length, and a
sum that adds the one to the other without that length is a whole car too generous: the car stands wholly in the
box.

**Ask what the number you are crediting is a fact about**: a leader inside the box is the obstacle,
not evidence about the road beyond it.

## An approach arrives late, so the guarantee is positional

**A brake and a sidestep both aim at a point and get there a frame after they should.** So *"nothing
ever stands inside a solid body"* cannot be bought by tuning either of them —
`keep_out_of_a_body()` (`walkers/body.rs`) holds the proposed step inside the tile the body started the step
on, before the step is committed (`MoveProposal`), which is the same shape `nudge_back()` already
has for the backward direction.

**The sideways half is given up before the forward half, and the ordering is the whole of it.**
Refusing both at once wedges a walker crossing a sidewalk beside a body for good, because its
steering target does not move and the identical step is refused on every frame after. Undoing only
the cross step leaves it walking along the street beside the body and crossing once it is past.

**And an agent already standing somewhere it may not be is left alone**, or the guard turns a bad
placement into a permanent one.

**A look ahead is kept for a tile, and one held by a body looks again if a body has changed since**
(`look_ahead()`, `WorldMap::obstruction_version()`). Whoever has looked before a body stood in
the next tile is held at its edge by the guard above, comes to no other tile, and would stand there for as
long as the body does. Only the held one: everybody else meets the change in the next tile, and the whole
crowd looking again on one step is a hitch.

## A walker nobody sees goes on by a plan, and what happens to him has to end it

**`LanePlan` says for how many ticks no question of the whole step can get another answer**, and until then he is moved on
and asked almost nothing (`goes_on_quietly()`). So a change here can be right in the whole step and never
reach him: he walks on as if it had not happened, with no error, off the screen, and comes into view somewhere else.

- **A new write to him from outside his step calls `end_the_plan()`**: his place, line, lane, way, pace, a
  sidestep, what he saw ahead. The body's own setters do already; a field written past them does not. Ending is always
  safe, at any time and twice, so every doubt ends it.
- **A new question in the whole step has to be answered for the plan too**: counted when it is laid
  (`lay_a_plan()`: the edge of his tile, a figure on his way), asked on every planned tick, or told by whoever
  knows. The curb is asked by its own count (`WaitAtTheCurb::is_quiet_for()`), so **a new way for the curb to change his pace
  between two looks ends the plan**, as a car that stands before him does.
- **A placement ends the plan before it starts the picture or the curb afresh**, since ending tells both of the ticks gone.
- **A crowd with plans and one without are laid side by side on bare streets alone**
  (`nobody_seen_or_not_walks_another_way_for_it`, `crowd/src/walkers/tests.rs`), never on a real day, so a missing end of a
  plan for a car, a body or a hut shows nowhere by itself. **So each new writer gets a row in `whatever_is_written_to_somebody_on_a_plan_ends_it`**
  (`crowd/src/walkers/body/tests/on_a_street.rs`), seen red with its ender out. No player walks in that test, so what
  she does to a walker is held by such rows.
- **A test whose walker is not unseen lays no plan**, so no other test says anything about them.

## A lane decision is stated over the lane, not over where the body happens to be

A detour (`LaneNow::off_its_line`) has already carried a walker off its own lane, so a scan taken from the tile it
is **standing on** finds the clear lane it just moved into, lets the detour go, and steers it
straight back into the body it was avoiding — a two-frame oscillation that reads as a walker
standing in a café.

**`LaneNow::lane` is where the walker belongs and the detour is how far off it currently is.** State the
decision over the first and it is stable while the second is being acted on. Ties go to `lane`,
which is what makes *"and it steps back afterwards"* happen at all.

**A car's lookahead is the same rule.** `look_ahead()` walks tiles from the car's *lane centre*,
not from its body: a car still steering onto its lane straddles two rows, and the neighbouring row
is the other lane or the kerb. Asked from the body, the scan reports a wall that is not on this
car's road, and reports it *intermittently*, as the body crosses the row boundary and back. A
walker still asks from its body, because a walker acting on a detour really is on the ground it is
standing on.

**The same trap one level up: a turn has no runway.** A walker rounds a corner wherever its old
along coordinate left it, so the lane it lands on has to be **chosen at the turn**, and an arm whose
landing is taken with no room left to cross is an arm the walker does not turn into.

## A barrier is met at the distance the manoeuvre needs

**The two kinds do not get the same warning, and the reason is what each can do about one.** A car's
answer to a wall is an arc that needs a junction box to fit in, and there is no reverse gear — so it
has to decide while the last junction is still in front of it, which is what `tiles_looked_ahead()` (`walkers/body.rs`) is
measured to reach. A walker's answer costs a stride and can be taken anywhere, so it acts only when
the barrier is the **next tile** (`acts_within_tiles()`).

**Deciding early is not free: a street a walker gives up from a junction away is a street with
nobody on it for its whole length.** A walker gives up only where it touches an impassable wall and
goes on into the section until it cannot continue (PLAYTEST-78). So a walker picking an arm asks
only whether the arm is street **at all** (`has_an_arm()`), never what is
standing down it; the record a walker is stopped by is the bodies themselves, while the
segment-wide hold is a car's warning and nobody else's.

**If you find yourself unifying the two, this is the entry.** The symmetric version is the one that
reads as correct and is the defect.

## A body's ground is the tiles whose middle it covers, and the lanes whose line it covers

**A walker goes down a lane a tile wide, eight pixels either side of its middle**, so a tile whose
middle a body leaves clear still has a line down it and a tile whose middle it covers has none. That
is the rule `GroundShape::tiles_under()` rasterises by, and what `obstructed_tiles()` holds.

**A walker does not go where she could not**, so a body also writes down the sidewalk lanes beside it
whose line lies in a strip it leaves free narrower than she is wide (`ShutLanes::walkers()`, from
`BodyStance::lanes_beside_it_she_cannot_pass()`, which asks the one `SidewalkStance`), and a walker of
the crowd asks one layer for both (`Mover::WALKER_GROUND`, the bodies' tiles and those lanes), at the
cost of the one lookup it made for the bodies alone. Nobody else asks it: a figure with a body of its
own is stopped by the strip itself. A walker she pushes is kept off it too (`PUSHED`, `walkers/body.rs`), and,
like a body's tile, it is ground a walker standing in may walk off (`Mover::LEFT_FROM_INSIDE`). A body
known only by its tiles (`obstruct_tiles()`) shuts no walker lane, since it has no stance to read the
strip from.

**A car's lane is half the road, whatever the road's width, so its line need not be a tile's
middle** (`StreetLane`): on a road of 128px, three tiles, each lane is 64px and its line 32 from its curb.
So a body also writes down the lanes it shuts (`ShutLanes`): the ones **whose line it covers, and the
one its own middle stands in**. A car asks one lookup, its own lane's tile on the layer of its
street's direction (`Mover::in_a_lane()`), and a body may reach some way into a lane without shutting
it. **The middle tile of three is nobody's lane**: read as a tile of both, a fire truck stopped in
its own lane would shut the oncoming one as well. A tile of a junction box is in a lane of each of
its two streets, so the two directions are kept apart.

**A car's swept body in a turn asks the tiles**, since an arc is in no lane.

**Counting every tile a body touches instead is not conservative, it is wrong at the kerb.** A
body that reaches a few pixels over the kerb would put a whole lane of carriageway in the record and
turn every car on that street for something standing on the sidewalk.

## Sampling a tile grid by stepping world points aliases

And it aliases where it matters. Probing `position + forward * step * TILE_SIZE` is correct almost
everywhere and wrong at exactly one place: a car stopped at the stop line is a few pixels from the
paint, so both neighbouring samples miss the zebra, the car decides there is nothing to give way to,
and pulls away with somebody standing on it.

**Walk the tiles** — `world_to_tile` once, then integer steps — whenever the question is about tile
types rather than about distance. **Start at step zero**, too: a car's own tile is the difference
between "not there yet" and "already across".

## A weighting applied inside a fixed split cannot cross it

Cars pick their **axis** by weight, not 50/50 before the corridor — otherwise no weight at all can
put more than half the traffic on one street. Walkers keep the even split on purpose, because a
sidewalk has no hierarchy for them to follow.

**Ask what the weight is competing inside of**: a number that looks like a global priority is a
local one if something upstream has already chosen the bracket.
