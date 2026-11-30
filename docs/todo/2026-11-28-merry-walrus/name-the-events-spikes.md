# Cut what is left of the events' unit draw frames (up to 47 ms)

**Named.** The events' tick spikes are `EventsAhead.draw_what_comes_near()`: the day's units drawn as she comes near them (`UnitDraw`, `MarbleDraw`), charged to the frame record's `unit_draw` bucket. A unit's draw is the judge's offers of a row at a location (`RuledLocationGround.offer()`), most of it `RouteLineRule` floods (0.15 to 0.35 ms an ask, tens of asks to a unit) and, in a park, one first ask per (row, location) pair (about 60 µs, 794 of them in a 36-location park). `RowGround` answers the tiles of a location alone, and `RouteSidewalkRule` and `RouteLineRule` read a plan once and keep an answer asked again.

**Left:**
- The largest frames of the events' tick, headless `--route` walks, load 0.3 per core: 47 to 48 ms (day 8 seed 777), 45 to 49 ms (day 1 seed 4242), 31 ms (day 12 seed 777), 35 ms (day 8 seed 12345). Each is one unit; every one of 5 ms or more is drawn by the one-unit-a-tick drain beyond the stream radius, so a wider draw-ahead band moves no frame off its budget. Only spreading one draw over ticks (`spread-a-units-draw-over-frames.md`) or drawing the units round her door before the clock runs (a unit drawn earlier is a location no beat her walk lays can take, inbox #1521 in breezy-magpie: a design choice) takes these off a frame.
- A cheaper `RouteLineRule._her_line_survives()`: it builds the free ground of every piece it is asked about for each candidate and floods it; the ground and the plans' denial of it are the same for every candidate of a unit.
- `EventsAhead._take_what_was_drawn()` took 61 ms once (day 8 seed 777).
- The tick that catches her and ends the day (`check_hard_fails()`) takes 37 to 47 ms.
- The steady per-tick costs, per tick on day 8 seed 777 against v0.29.2: `stream_around` 0.31 ms against 0.12, `summon` 0.12 against 0.04, the set-off watch 0.10 (new), the doors 0.09 against 0.035, `step_them` 0.34 (v0.29.2 charged it elsewhere).
