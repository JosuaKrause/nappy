# A car that drives is a body that moves, and its strike is not the body

Read this before touching `VehicleSpec`, `EventCarDriving`, `EventInvestigation`, the patrol
car (`police_patrol` and every copy of it), the fire engine (`fire_truck`), the army truck (`military_convoy`) or the
unmarked van (`abduction` and `escape_van()`).

`VehicleSpec` makes the only bodies that move, and it answers the pin the mobile exemption is
for by **never moving into her**: every event's step is proposed, checked and then committed
(`EventInstance.step()`), and a car's check is its own (`EventCarDriving.check()`): a step or turn
that would bring the body into her or her pram is taken back, with whatever the step decided on that
pose (the end of its route reached there), so the car stands for her until she is out of its way.
Its `obstructs_within()` stays zero — it closes no ground — and its lethality is **a strike area ahead
of its nose, only while it drives its route, only with her on the carriageway**, reaching
`EventCarDriving.PATROL_STRIKE_LEAD` past the touch so a car driving its nose into her strikes
rather than stands.

## It gives way where the crowd's cars do

This file owns the event car's give-way rule; the **crowd-traffic** skill points here. An event car asks what the crowd's
cars ask (`WayPastHer`), of the way its route takes it (`EventRouteWalk.its_way()`, its corners included and straight on past
its last known point), against the same ground of hers (`WhereSheIs.crossings()`), **once a step, at the pose before it**, and
its warning and its strike read that answer after the step. It stands at once from any speed
(`WayPastHer.StandsAtOnce`), so its pace is all or nothing, **but past somebody at the curb's very edge**, where a car at its
real size keeps over inside its lane and goes by at the crowd's crawl (`EventCarBerth`), as **crowd-traffic** has it. What walks its
route is beside the route by that much, so whatever asks where on its route it is takes it off first
(`EventRouteWalk._on_its_route()`). It holds at a red light, and **never inside a junction box** for
somebody it can wait for before it: it holds at the box's entry line, since a car standing there holds up the crossing street
(the crowd's cars stop short of a standing event car in their lane, `CarStrategy.road_before_a_figure()`). **The long car** (the fire
engine, the army truck) waits at that line for the crowd's cars too, and behind them in its lane, while everybody not before it there makes way (`RoadShare`, **crowd-traffic**). One already in the
box drives on past somebody who only stands at the curb, and stands where it is for one who steps out in front of it. **No
branch by street, corner or distance belongs here**: a car asked about every crosswalk of its street stands blocks away for
her, and one asked about the first corner alone stands in the box of the second. One that is leaving (`EventDeparture`) asks nothing: it
cannot end the day.

## Eight traps

- **A strike stated over the touch alone never fires**, because the body stops her first — the
  same switched-off kill as a lethal radius inside a body. The lead past the touch is what keeps it
  live.
- **A car that has stood must not pull away into her.** It goes on standing while she is in its
  lane within its warning, so every strike comes after a whole horn (`Tuning.car_horn_time()`) of warning or from
  her stepping into a moving car's path — the crowd car's contract, the carriageway and the horn,
  which is the one it keeps instead of a telegraph (**crowd-traffic**, "The traffic fairness
  contract").
- **A car created in her lane must not drive off at her.** Just out of sight on any street is
  nearer her than a fast car's warning reaches her — the fire engine's warning, in seconds of
  its travel past a touch that counts its body and hers, reaches further than the view's half
  height up a north-south street and its half width across an east-west one — so one driving from
  its first frame strikes her inside the time it takes to walk off the road. A car that drives is made standing
  (`EventCarDriving`), so it waits until she is out of its way, as a car that has stood does. **That is asked as far
  as its warning reaches** (`EventCarDriving._asks_its_way()`), some 570 px past the engine's nose, further than the way a give-way needs.
- **A car that parks where it arrives must not reach past where it parks.** Its warning, strike,
  doubled caret and standing for her are stated in seconds of its travel, and the fire engine's
  route ends at its kerb, so they end at the touch it would make parked
  (`EventCarDriving.route_left()`), with no strike lead past it. Left uncut, they warn her past the
  kerb of a strike the car cannot make, end the day as it parks short of her, and stand it off
  screen for her there.
- **A heading change that newly brings her inside its warning's reach is refused like a step into
  her.** A turn moves nothing, so the body check passes it — and the raid's pacing car reversing at
  the end of its beat turns her from behind a car driving away into the front of one, struck with
  next to no warning. The car stands instead. **A sent patrol turns corners**: its route worked out
  as it goes turns at a junction box where the street on is no through road (`WayOn`), and the same
  check stands it at the corner while she is on the street round it within its warning, so it
  stands in that box until she is off it, which is rare and short, and the crowd gives way to it.
- **A car that stopped for her must not turn round on the spot, nor vanish beside her.** She is
  nearly always ahead of the investigating car, so "leave the way that does not run at her" is a
  180° turn in one frame in her view; once its man is back in it drives on along its route the way
  it was going instead, a car that has stood, so it waits while she is in its way. Any car leaving
  is gone only once she could not be watching, and a sent car leaves on through roads from box to
  box (`EventDeparture`, `WayOn.leg_to_leave_by()`); it turns round only where a body put down on its
  road since its leg was built leaves it no leg, and falls to the way out every event has; one longer than a road is wide stands there instead.
- **A long car is sent only where the whole of it fits.** It is taken round no hole (`WayOn.driven()`): it would swing over the sidewalk to change its
  lane beside one. So whatever opens a hole in the road waits while a car has yet to drive over the place, and counts as there from its
  badge on (`SetOffWatch`).
- **A car that stops where it noticed her stops in junction boxes**, standing in the crossing
  traffic's way for a whole chase. One that notices her with any of its body on a junction drives on
  until it is clear of the box (`EventInvestigation._stands_in_a_junction()`). A test on a hand-made
  straight route away from junctions cannot see this; the case is one interaction, so **writing-tests**
  asks for a mocked city that holds a junction box. `tests/test_pursuer_on_foot.gd` runs it on
  drawn lanes through junctions (`_test_an_investigating_car_never_stops_in_a_junction_box`).
