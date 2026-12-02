# Cut the events' tick spikes that are left: the poster crew's siting and the cyclist's sending ask (up to 28 ms)

**Named.** The events' tick (`EventManager._tick_the_events()`, the frame record's `events` bucket) has a median of 1.3 to 1.6 ms on
days 8 to 14 and, in each run of a day and seed, a few frames of 17 to 28 ms that come back at the same tick every run
(`docs/evidence/merry-walrus-what-is-left-2026-12-01/`, `README.md`: windowed `--route` walks on seeds 4242, 67 and 1234, load 0.26 to 0.69 per
core, and headless laps of the same ticks, `rank.py --laps`). None of the 42 runs has a frame of the units' draw (`UnitDraw`, the `unit_draw` bucket)
over 4.6 ms after the day's first second, so what is left is two calls of the siting.

**Left:**
- **The ask that sends the cyclist: 11 to 17 ms, once a cyclist** (day 11 seed 67 tick 713, a windowed frame of 19.8 and 21.8 ms at 703). The `cyclist` row's
  badge check (`EventDirector._has_a_route_while_its_badge_is_up()`) asks a place down her line and a two-point route of each of the 88 to 97 spots she
  may stand on while the badge is up, about 0.1 ms a spot, and sends him only when every spot has both, so the ask that sends him asks them all. A refused ask after the first
  of a stretch costs 0.2 to about 1.6 ms (the doors first, then the spots one at a time, the spot that refused last asked first only where
  it is among this ask's spots: her tile moved by an even sum of tiles, the spot still in reach; its share is not separated
  from the doors-first order and the early stop). What is left is the price of a spot:
  `PendingWarning._down_her_line()` builds a view round her at each spot (`SpawnSiting.ask_in_sight()`). A cheaper spot that answers the same is a cut;
  a send spread over ticks changes when he arrives and goes back as a fork.
- **The first refusal by the badge's ground check after a stretch with none: 8.6 to 8.9 ms** (day 14 seed 4242, tick 1163, headless), a scan to the spot that
  refuses, which the next ask starts with.
- **The poster crew's first siting, `WalkSiting.lay_ahead()`: 6 to 11 ms headless, a windowed frame of 14 to 18 ms**, once a crew at a fixed tick
  (day 8 seeds 4242 and 1234 at ticks 736 and 706, day 10 seeds 4242 and 67 at 1121 and 1155, day 12 seeds 4242 and 1234 at 1169 and 2235, day 14
  seed 4242 at 967; day 8 seed 67's crew is sited at tick 990 headless and a frame of 20 and 21 ms at 773 in the windowed walks is not
  named). The judge's line rule builds its 83 junction boxes at the day's start (`WalkSiting.prepare()`) and every rule reads the walk's plans
  there too (`WalkSiting.read_the_walk_ahead()`, 8 to 13 ms of the dawn, a plan's reach asked of the few junction boxes and sidewalks its box can
  meet, `RectBuckets`); what is left is the search itself, as last lapped on day 8 seed 4242: `WalkSiting._on_her_branch()` 3.7 ms
  (`RouteTree.cells_ahead()` 1.0 to 1.5 of it), `RouteLineRule` about 3.5 (its standing read of the list 0.8 ms a piece it touches and its flood 0.6),
  `OneSidewalkOpenRule` 1.5, `RouteSidewalkRule` 1.2 and `StreetInvalidation.room_around()` 0.4. Each location offered announces its list to the rules
  again (`StreetRule.reads_among()` per offer), so the standing read is made again for each; a list kept across offers has to answer for a plan that moved between two.
  A cut leaves where each plan stands and which plans were moved as they were (the run log's "ahead" entries and
  `tests/probes/director_placement_fingerprint.gd`); a cheaper search that places a crew somewhere else is a gameplay change and goes back as a fork.
- **The mast's siting on day 11, `lay_ahead()` of the loudspeaker row: 4 to 8 ms** (seed 4242 ticks 924 and 1113, headless; no windowed frame over 16.7 ms).
- **The steady per-tick costs** (day 8 seed 777, as last lapped: `stream_around` 0.37 ms for 418 plans' distance questions and `_step_them`
  0.46 ms for 43 live instances' own steps; the events' tick as a whole is 1.0 to 1.6 ms at the median on days 8 to 14); a cut of either has to
  answer from a cache of where every plan or instance is.
- **What is left of the catch tick** (7.5 ms; a `--route` walk is invincible and has none, so it is not measured here): the dusk
  map's ground loop over 25 600 tiles (about 5 ms), its marks and the loss screen's first call.
