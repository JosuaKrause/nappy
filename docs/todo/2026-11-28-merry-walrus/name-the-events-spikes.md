# Cut the events' tick spikes that are left: the poster crew's siting and the cyclist's sending ask (up to 18 ms)

**Named.** The events' tick (`EventManager._tick_the_events()`, the frame record's `events` bucket) has a median of 1.3 to 1.6 ms on
days 8 to 14 and, in each run of a day and seed, a few frames of 17 to 28 ms that come back at the same tick every run
(`docs/evidence/merry-walrus-what-is-left-2026-12-01/`, `README.md`: windowed `--route` walks on seeds 4242, 67 and 1234, load 0.26 to 0.69 per
core, and headless laps of the same ticks, `rank.py --laps`). None of the 42 runs has a frame of the units' draw (`UnitDraw`, the `unit_draw` bucket)
over 4.6 ms after the day's first second, so what is left is the poster crew's siting and, smaller, the cyclist's sending ask.

**Left:**
- **What is left of the ask that sends the cyclist, once a second while he waits and once to send him.** The `cyclist` row's badge check
  (`EventDirector._has_a_route_while_its_badge_is_up()`) asks a place down her line that he can ride to her from of each of the spots she may stand on
  while the badge is up, and sends him only when every spot has one. Headless on a busy desktop a whole ask is 2.6 ms at the median and 14.8 at p95
  where he is refused, and 10.1 and 20.4 where he is sent (`tests/probes/merry_owl_badges_kept.gd`; the record merry-owl). No windowed frame of this
  search is taken, and the lap of its parts is to be taken again: the windowed walks whose ticks sent him are day 11 seed 67 tick 703 and day 14 seed
  4242 tick 1153 (`docs/evidence/merry-walrus-cyclist-send-2026-12-02/`). Its parts are the places' search (`PendingWarning._down_her_line()`'s
  candidate loop, and in it the way asked as far as her, `SpawnSiting.comes_to_her()`), the spots' enumeration and the view each spot builds
  (`SpawnSiting.ask_in_sight()`). Many spots ask the same sidewalk lane again, so one sweep of each lane could answer for all of them. A cheaper spot
  that answers the same is a cut; a send spread over ticks changes when he arrives and goes back as a fork.
- **The poster crew's first siting, `WalkSiting.lay_ahead()`: 6 to 11 ms headless, a windowed frame of 14 to 18 ms**, once a crew at a fixed tick
  (day 8 seeds 4242 and 1234 at ticks 736 and 706, day 10 seeds 4242 and 67 at 1121 and 1155, day 12 seeds 4242 and 1234 at 1169 and 2235, day 14
  seed 4242 at 967; day 8 seed 67's crew is sited at tick 990 headless and a frame of 20 and 21 ms at 773 in the windowed walks is not
  named). The judge's line rule builds its 83 junction boxes at the day's start (`WalkSiting.prepare()`) and every rule reads the walk's plans
  there too (`WalkSiting.read_the_walk_ahead()`, 8 to 13 ms of the dawn, a plan's reach asked of the few junction boxes and sidewalks its box can
  meet, `RectBuckets`); what is left is the search itself, as last lapped on day 8 seed 4242: `WalkSiting._on_her_branch()` 3.7 ms
  (`RouteTree.cells_ahead()` 1.0 to 1.5 of it), `RouteLineRule` about 3.5 (its standing read of the list 0.8 ms a piece it touches and its flood 0.6),
  `OneSidewalkOpenRule` 1.5, `RouteSidewalkRule` 1.2 and `StreetInvalidation.room_around()` 0.4.
  An ask that lays a crew makes one offer on the walks lapped, so a list kept across offers gains nothing, and a cheaper lookup in the judge's four scans
  over the plans gives less than the fifth asked of it (the record merry-walrus-mossy-tapir). What could cut the scans is an index of the plans by place kept
  across asks and cleared as a plan moves, which is state to keep right for one ask a crew.
  A cut leaves where each plan stands and which plans were moved as they were (the run log's "ahead" entries and
  `tests/probes/director_placement_fingerprint.gd`); a cheaper search that places a crew somewhere else is a gameplay change and goes back as a fork.
- **The mast's siting on day 11, `lay_ahead()` of the loudspeaker row: 4 to 8 ms** (seed 4242 ticks 924 and 1113, headless; no windowed frame over 16.7 ms).
- **The steady per-tick costs** (day 8 seed 777, as last lapped: `stream_around` 0.37 ms for 418 plans' distance questions and `_step_them`
  0.46 ms for 43 live instances' own steps; the events' tick as a whole is 1.0 to 1.6 ms at the median on days 8 to 14); a cut of either has to
  answer from a cache of where every plan or instance is.
- **What is left of the catch tick** (7.5 ms; a `--route` walk is invincible and has none, so it is not measured here): the dusk
  map's ground loop over 25 600 tiles (about 5 ms), its marks and the loss screen's first call.
