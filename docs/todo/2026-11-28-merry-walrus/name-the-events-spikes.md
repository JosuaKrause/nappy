# Cut what is left of the events' unit draw frames (up to 60 ms)

**Named.** The events' tick spikes are `EventsAhead.draw_what_comes_near()`: the day's units drawn as she comes near them (`UnitDraw`, `MarbleDraw`), charged to the frame record's `unit_draw` bucket. Inside a unit's draw the judge's offers of a row at a location take about 55 percent and the bag's weight of every row about 30. Where the ground is not calm the plan-reading rules dominate the offers: `RouteLineRule` 25 to 50 ms a walk, `RouteSidewalkRule` 6 to 28 ms, candidate building 4 to 36 ms.

**Left:**
- The largest frames of the events' tick on this head, measured headless on `--route` walks (the day-ending frame left out), are 60 ms (day 8 seed 777), 48 ms (day 1 seed 4242) and 30 ms (day 12 seed 777), and 13.6 ms on day 8 seed 12345; each is one unit whose layout asks the plan-reading rules for many candidates; `RouteLineRule` is most of it. A refused row stays in the bag and is asked again at every later marble of the unit among one plan more. Skipping those asks is exact only if a refusal among some plans holds among more; prove it per rule before building it.
- `EventsAhead._take_what_was_drawn()` took 61 ms once (day 8 seed 777).
- The tick that catches her and ends the day (`check_hard_fails()`) takes 37 to 47 ms.
- The steady per-tick costs, per tick on day 8 seed 777 against v0.29.2: `stream_around` 0.31 ms against 0.12, `summon` 0.12 against 0.04, the set-off watch 0.10 (new), the doors 0.09 against 0.035, `step_them` 0.34 (v0.29.2 charged it elsewhere).
