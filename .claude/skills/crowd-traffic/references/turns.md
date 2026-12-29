# Turns and the heading

Read this before touching `CarTurn`, how a car turns, turns round or gives up on a turn, or anything
that reads a car's heading. A car is `game/crates/crowd/src/cars/car.rs` in a body of
`game/crates/crowd/src/walkers/body.rs`; a path below that begins with a crate's name is under `game/crates/`.

## A turn is a path, and the radius is the lattice's rather than yours

A car plans one arc — `CarTurn` — before it starts turning, and follows it. **It is a circle on the
ground, and the screen shows its image** (`UnshortenedGround`): the camera sees ground running up the
screen at 0.643 of its length, so the arc is built, advanced and measured before that shortening, and
a place and a heading are what is seen of it. A car therefore slows on the screen as it swings up it,
its wheels keeping their pace, and turns a little flatter than a circle drawn on the screen.

**The free parameter in an arc tangent to two lanes is fixed by where the arc may lie, not by a
constant**: no sooner than the near edge of the road the car comes to, and no further than the edge
of the road it leaves on the side it turns toward. The radius is the lesser of the two lengths of
ground that gives, and what is left over of the other is driven straight. So the near-side arm takes
the tightest circle its streets have, `StreetLattice::tightest_turn()`: the nearer of the two
directions' lanes to its own curb, measured on the ground: 32px on the game's streets, on the 128px road
running up (the 24px drawn on the 96px road running across are 37px of ground, since the camera shortens it). An about-face in a junction is half the ground between the two lanes; one in the street is the widest circle that keeps the car
between the two curbs, with a wider one before and after it that takes the car from its lane's line over to it and out again. **If you
find yourself adding a turn-radius dial, that is the thing this entry exists to stop** — the number
would have to agree with the lane geometry to land on a lane, so it is the geometry.

**An event car that turns a corner takes an arc of the same kind** (`an-event/src/that_drive_or_leave/way_on.rs`,
through `ports::Turns`, which `Lays::into_an_arm()` in `crowd/src/cars/turn.rs` answers),
driven as a few straight pieces. **The arc is laid for the vehicle it is handed**, since the turn over the far lane waits until
its tail is off the curb: a crowd car hands its own ground, an event's the size all of them turn at until each has its real
one (`vehicle_footprint::EVENTS_VEHICLE_TURNING`), so the two circles there differ, 51.75px of ground and 70. **One longer than a road is
wide takes no such arc** (`LongTurn`, the fire engine): it goes on further, swings over the far lane and comes round with its back
inside its front, on circles its back wheels roll and that a search found for the game's streets. They are found and not worked out, so a
street of another width needs the search again (the script is
`docs/evidence/golden-pelican-the-fire-truck-at-real-size-2026-12-24/long_turns.py`). It faces from its back wheels to its middle
(`that_drive_or_leave/trailing_back.rs`), never along the piece of its way it is on, and after a turn over the far lane it is straight only some way past
the box, which is why its stop may lie further on than the fire (`round_the_next_crossing()`, `ports/src/warnings.rs`). It points along the piece it is on, so fewer pieces swing its nose
further out than the arc does, over the far curb.

**An arc may begin and end off its lanes' lines**, by what the car keeps over toward the middle for her at the curb
(`berth_beside()`): it ends there from the start (`CarTurn::land_off_its_line()`), decided before the arc begins and only where the
run-up allows it and it sweeps nothing but road. A car on its arc is never moved sideways, and one that has landed steers back to
its lane's line as it drives. So never take a turning car's landing place from the lane's line; ask the turn (`lands_at()`).

The shape of it is easy to get wrong:

- **A body swings to the outside of its turn.** A car has under nine pixels of slack each side in its lane, so a few
  degrees of rotation drags its tail over the kerb. The arm that turns *away* from its own kerb
  therefore cannot begin at the carriageway's edge; it waits until the tail is inside the junction.
  **Its nose does the same at the other end**: straightening into the far lane it swings over the kerb
  past the box, so that arm is done turning half a car short of the box's far side.
- **A half turn from lane to lane is not contained by their own street.** The body's corners
  reach further from the arc's centre than the kerb is. So an about-face is taken in a junction box,
  where the crossing street's carriageway is the room it needs, and the last resort before a barrier, in the street, is three
  arcs (`CarTurn`'s `lay_it_between_the_curbs()`): over on a wide circle, round the middle of the road on a tight one, out on a wide
  one. **No turn is let over a curb, so give none an exemption, and none may need the car to have done something first**: a turn
  that needs road to come over in before it leaves a car that stopped at a barrier standing there for good.
- **How much road the turn takes is asked in four places, and they must agree** (`Lays::about_face_reach()`): where a car stops
  before what shuts the road, whether a street it turns into has room to come back out of, whether the lane back has, and where
  a car may be put down (`can_go_on_from_here()`). **No car stands there for good, wherever in the block the road
  is shut**; `crowd/src/cars/tests/driving.rs` holds that one before a shut road turns off or round and comes away.
- **A half turn in the street asks where she stands before it begins** (`would_turn_into_her()`), and on every
  tick of its arc: no crosswalk is near, so `WayPastHer` has no ground of hers to ask about there. A body between two
  straight headings is asked by its own outline (`VehicleTouch::gap_in_a_turn()`), since the rectangle `VehicleThere::gap()` takes
  misses its corners by up to 7px. `crowd/src/cars/car/tests.rs` holds it.
- **Refusing outright is not available.** Cars that cannot turn round stop, one nose-to-wall car
  holds the junction it is standing in, and the street behind it queues. Whatever replaces a
  manoeuvre has to keep the road moving.
- **The last resort is stated over *why* an arc was refused, never over how much room is left.**
  Reversing a heading where the car stands is the one manoeuvre with no path in it, so it may only
  be reached from a state that waiting cannot mend. "Stopped with less than a nose's length of
  room" is every car that has braked to its own aim point, so that test spins cars round on the
  ordinary case. Split the refusals: **a lane occupied at the landing empties by itself; the
  ground, the geometry and the map do not.** Wait on the first, and bound the wait, because waiting
  on a car that is itself stopped is a deadlock.
- **A reversal that lands in the same state is the flicker, not the escape.** It swaps the lane a
  car belongs to without moving it, and the cross-steer then slides the body to the other lane's
  centre under every jump threshold — a car shaking its head. So a car with less than a half turn's
  road *both* ways stands still instead, and leaves the way a pocketed body leaves, once nobody can
  see it go. **Ask what the manoeuvre changes about the state that caused it**; if the answer is
  nothing, it is not a manoeuvre.

**And a car that lands from a turn has to be able to leave.** The arm probe is a single point seven
tiles out and looks straight past a two-tile plug. The exit is checked for a turnaround's worth of
road, which is the same *nothing enters a junction it cannot leave* rule read one street further on.

## The heading is the datum, and it is continuous

A car's `heading()` is a unit vector along its actual line of travel — cardinal in a lane,
the **tangent of its own arc** mid-turn — and its `velocity()` is that times the speed it is really
doing. Everything downstream reads it: the lethal strike box and the horn, right of way at a box,
the checkpoint gate's along/across projection, the shadow, and the picture. **A turn that changes
the axis without changing this points every one of them at a car that is not there.**

`travels_up()` follows the heading mid-turn for the same reason: a car that has swung
past the diagonal is across the traffic it used to be queueing with.
