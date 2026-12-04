# merry-lark — Day 2's milestones and the run log's hint line: the picks the design left open · 2026-12-04

Part 5 of the entry's design (record sandy-hawk, section 12, "Day 2's milestones and the run log's lines"; section 10 is its
spec) is built: GoatCounter counts day 2's five milestones, `nappy-day-2-old-park-reached`,
`-old-park-entered`, `-dead-end`, `-park-reached` and `-asleep`, and the run log says as every city walk
starts how many shows each thought-bubble hint has left. **Every pick below was left open by the design,
is built as the design's pick, and is open to the player's overturn.** None has been put to the player.
The player's own words behind the milestones are "the goat measuring" for day 1 (curly-moose #819, its
eleventh point), which the design extends to day 2 as its own proposal (section 11, pick 11).

The roll line's sight spoiler (section 10's "the sight spoiler named and its tile") and the one `plan`
note of a refused crash at the named mouth belong to the entry's other parts and are not built here.

## Picks

- **A place is told by the day's own clock, on one `EventBus` signal.** The design says each milestone
  "is raised as day 1's are, from where the day already knows it; none is a per-frame check in
  `VisitCounter`". Day 1's two ground milestones are `DayController.tick()`'s own arrivals
  (`road_entered`, `calm_ground_entered`), so day 2's four places are too: `EventBus.tutorial_place_entered(place)`
  names a `TutorialRoute.Place`, emitted once per step into a place. The alternative, a place check in
  `VisitCounter` or an observer reading her position every frame, is what the design rules out.
- **The places are a question the route answers, `TutorialRoute.place_at(tile)`**, not a class of their own:
  the route already answers "is this tile in my park" and holds the remembered park, the street it leaves
  open and their boxes. `Place` is `NONE`, `REMEMBERED_PARK_JUNCTION`, `REMEMBERED_PARK`, `DEAD_END`, `PARK`.
  The first walk's route, which remembers no park, names its own park alone.
- **The dead end is the box at the far end of the remembered park's street, and the junction is the box
  at its near end** (the design: "she stands in the box at the spur's end", "she stands in the park junction's
  box"). A box is the junction's tile rect (`STREET_WIDTH` square), so a step into the crossing counts, not
  the street before it.
- **The old park's ground is the calm tiles of its rect**, as `has_in_its_park()` reads the route's own park,
  so the lawn, its playground and its edge count, the sidewalk beside it does not.
- **Day 2's `park-reached` is the second park alone.** The calm ground she steps onto on day 2 is no day-1
  `park-reached`, so `calm_ground_entered` counts only on day 1 and a courtyard or the first park on day 2
  counts nothing there. `VisitCounter._reach_a_milestone(day, suffix)` takes the day its milestone belongs to,
  so one table of handlers serves both days and each name is sent once per attempt, a retry counting again.
- **The four places count on a day 2 that walks the route.** A day 2 that is an ordinary day (she settled in
  the second park on day 1, so the dawn hands the day no route, record merry-lark-gray-owl) sends none of
  them. **Its `asleep` is sent all the same**, since the funnel from `began` to `asleep` holds for every
  day 2 and the sleep needs no route.
- **The clock is handed the route after the dawn dresses the city**, `DayController.use_the_route()`, from
  `DayDirector` beside the hints' start (`_the_walks_tutorial_route()`, which both now read), since the
  day's route is decided by the dress and `use_the_walk()` is called before it. `use_the_walk()` lets go of
  the last walk's route, so a walk with no route (the escape's) tells no place.
- **The hint line is written at every city walk's start, not day 2's alone**, as `plan`
  "hint shows left: turn_back 3, back_to_route every time, ..." from `HintWatch.begin_walk()`, the watchers'
  own order, a count from `HintLedger.shows_left()` for a hint the ledger limits and `every time` for the
  wrong-way hint. The design asks for it "at dawn" for day 2; one line a walk reads the same for every day
  and costs no branch on the day. The alternative, day 2's walk only, needs the watch to be told the day.
  The scripted run's baseline (`tests/fixtures/observed_run_log.txt`) gains one line at each of its seven
  city walks, re-recorded from `test_observers`' own printout.
- **`nappy-day-2-won` and the `lost-*` names are the existing ones**, as the design says ("Win rates are
  GoatCounter's"); nothing is added for them.

## What the run log still cannot show

A rate across players, which GoatCounter's `tools/goatcounter.sh` reads across the release.
