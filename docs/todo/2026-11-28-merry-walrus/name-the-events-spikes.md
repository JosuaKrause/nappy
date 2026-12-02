# Cut the events' tick spikes that are left: the cyclist's siting and the poster crew's (up to 28 ms)

**Named.** The events' tick (`EventManager._tick_the_events()`, the frame record's `events` bucket) has a median of 1.3 to 1.6 ms on
days 8 to 14 and, in each run of a day and seed, a few frames of 17 to 28 ms that come back at the same tick every run
(`docs/evidence/merry-walrus-what-is-left-2026-12-01/`, `README.md`: windowed `--route` walks on seeds 4242, 67 and 1234, load 0.26 to 0.69 per
core, and headless laps of the same ticks). None of the 42 runs has a frame of the units' draw (`UnitDraw`, the `unit_draw` bucket)
over 4.6 ms after the day's first second, so what is left is two calls of the siting.

**Left:**
- **The cyclist's siting, asked once a second and answered with no place: 4 to 19 ms an ask, a frame of 17 to 28 ms** (day 10 seeds 4242
  and 67, day 11 seed 67, day 14 seed 4242; day 12 seed 4242 late in the day, 3 to 10 ms). `EventDirector.due()` asks `_sited()` for a
  `cyclist` row that is sent ahead of her (`_toward_her()`), and a row with no room waits and is asked again after `SENT_RETRY` (one
  second); the run log of those walks names no cyclist, so each ask is the whole cost of a refusal. The two largest, day 10 seed 67 ticks 888 and
  968 (19 ms an ask, a frame of 27.7 and 25.0, 26.0 and 24.6 ms), are the largest events frames of the 42 runs. What inside `_sited()` takes
  the time is not lapped (`_toward_her()` and `clear_to_send()` are the two calls below it that a row on foot meets); a refusal that depends on
  where she stands and what the day has put down is asked again only when one of them has moved, a cut that keeps every placement the row had
  (the run log's `ahead` entries and `tests/probes/director_placement_fingerprint.gd`).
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
- **What is left of the catch tick** (7.5 ms, down from 40 to 45; a `--route` walk is invincible and has none, so it is not measured here): the dusk
  map's ground loop over 25 600 tiles (about 5 ms), its marks and the loss screen's first call.
