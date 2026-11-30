# Cut what is left of the events' unit draw frames (up to 22 ms)

**Named.** The events' tick spikes are `EventsAhead.draw_what_comes_near()`: the day's units drawn as she comes near them (`UnitDraw`, `MarbleDraw`), charged to the frame record's `unit_draw` bucket. A unit's draw is the judge's offers of a row at a location (`RuledLocationGround.offer()`), most of it `RouteLineRule` floods (0.15 to 0.35 ms an ask, tens of asks to a unit) and, in a park, one first ask per (row, location) pair (about 60 µs, 794 of them in a 36-location park). `RowGround` answers the tiles of a location alone, and `RouteSidewalkRule` and `RouteLineRule` read a plan once and keep an answer asked again.

**Left:**
- The largest frames of the unit draw, headless `--route` walks, load 0.3 per core, with the units round her door drawn before the clock runs: 21 to 22 ms (day 1 seed 4242, a draw beyond that ground), under 5 ms on day 8 seed 777, day 3 seed 12345 and day 12 seed 4242. Each is one unit drawn by the one-unit-a-tick drain beyond the start's ground; only spreading one draw over ticks (`spread-a-units-draw-over-frames.md`) takes these off a frame.
- Frames of the events' tick of 31 to 39 ms with no unit drawn in them: the first siting of a poster crew the walk lays (day 8 seed 777, 38 ms at 38 s, `events` 38 ms and `unit_draw` 3 µs) and one at 38.7 s of day 12 seed 4242 (37 ms) that main has as well. Not yet named.
- A cheaper `RouteLineRule._her_line_survives()`: it builds the free ground of every piece it is asked about for each candidate and floods it; the ground and the plans' denial of it are the same for every candidate of a unit.
- `EventsAhead._take_what_was_drawn()` took 61 ms once (day 8 seed 777).
- The tick that catches her and ends the day (`check_hard_fails()`) takes 37 to 47 ms.
- The steady per-tick costs, per tick on day 8 seed 777 against v0.29.2: `stream_around` 0.31 ms against 0.12, `summon` 0.12 against 0.04, the set-off watch 0.10 (new), the doors 0.09 against 0.035, `step_them` 0.34 (v0.29.2 charged it elsewhere).
