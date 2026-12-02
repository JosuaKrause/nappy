# Cut the events' tick spikes that are left: the cyclist's siting and the poster crew's (up to 28 ms)

**Named.** The events' tick (`EventManager._tick_the_events()`, the frame record's `events` bucket) has a median of 1.3 to 1.6 ms on
days 8 to 14 and, in each run of a day and seed, a few frames of 17 to 28 ms that come back at the same tick every run
(`docs/evidence/merry-walrus-what-is-left-2026-12-01/`, `README.md`: windowed `--route` walks on seeds 4242, 67 and 1234, load 0.26 to 0.69 per
core, and headless laps of the same ticks, `rank.py --laps`). None of the 42 runs has a frame of the units' draw (`UnitDraw`, the `unit_draw` bucket)
over 4.6 ms after the day's first second, so what is left is two calls of the siting.

**Left:**
- **The cyclist's siting, refused and asked again once a second: 4 to 19 ms an ask, a frame of 17 to 28 ms** (day 10 seeds 4242
  and 67, day 11 seed 67, day 14 seed 4242; day 12 seed 4242 late in the day, 3 to 10 ms). The `cyclist` row is a `TOWARD_PLAYER` row and is
  not sent ahead (`is_sent_ahead()` is false), so it is not the `_sent_waiting` path (`_send_what_waited()`): `EventDirector.due()` peeks the
  row at the head of the route bag, `_sited()` (`_toward_her()` then `clear_to_send()`) finds no path, and `due()` takes its "Nowhere to put it"
  branch (`_next_in = 1.0`, no `_hand_out()`). The row stays at the head of the bag, is asked again a second later (laps 31 to 41 ticks apart),
  and nothing else of the bag is sent until it fits. The two largest, day 10 seed 67 ticks 888 and 968 (19 ms an ask, frames of 27.7 and 25.0,
  26.0 and 24.6 ms), are the largest events frames of the 42 runs. What inside `_sited()` takes the time is not lapped. A cut keeps a refusal
  until something that can change it has changed, which has to be said as a state: `due()` runs only while she walks, so "she moved" is always
  true; the candidates are the tile she stands on, a plan placed or freed near her way, and the visible view. A cut that changes when the
  cyclist arrives is a gameplay change and goes back as a fork; one that keeps every placement is shown by the run log's `ahead` entries and
  `tests/probes/director_placement_fingerprint.gd` before and after. The next lap is inside `_sited()`.
- **The poster crew's first siting, `WalkSiting.lay_ahead()`: 10 to 18 ms headless, a frame of 18.5 to 25 ms**, once a crew at a fixed tick
  (day 8 seeds 4242 and 1234 at ticks 736 and 706, day 10 seeds 4242 and 67 at 1121 and 1155, day 12 seeds 4242 and 1234 at 1169 and 2235, day 14
  seed 4242 at 967; day 8 seed 67's crew is sited at tick 990 headless and a frame of 20 and 21 ms at 773 in the windowed walks is not
  named). The judge's own line rule builds its 83 junction boxes at the day's start (`WalkSiting.prepare()`); what is left is every rule's first
  reading of the walk's plans, kept afterwards, as last lapped: `RouteLineRule` 4.3 ms, `OneSidewalkOpenRule` 4.4, `RouteSidewalkRule` 2.3,
  `StreetInvalidation.room_around()` 0.4 (asked of the plans near the candidate) and `WalkSiting._on_her_branch()`'s `RouteTree.cells_ahead()` 2.7.
  A build leaves where each plan stands and which plans were moved as they were (the run log's "ahead" entries and
  `tests/probes/director_placement_fingerprint.gd`); a cheaper search that places a crew somewhere else is a gameplay change and goes back as a fork.
- **The mast's siting on day 11, `lay_ahead()` of the loudspeaker row: 4 to 8 ms** (seed 4242 ticks 924 and 1113, headless; no windowed frame over 16.7 ms).
- **The steady per-tick costs** (day 8 seed 777, as last lapped: `stream_around` 0.37 ms for 418 plans' distance questions and `_step_them`
  0.46 ms for 43 live instances' own steps; the events' tick as a whole is 1.0 to 1.6 ms at the median on days 8 to 14); a cut of either has to
  answer from a cache of where every plan or instance is.
- **What is left of the catch tick** (7.5 ms; a `--route` walk is invincible and has none, so it is not measured here): the dusk
  map's ground loop over 25 600 tiles (about 5 ms), its marks and the loss screen's first call.
