# tawny-plover — The wrong-way bubble: going the wrong way on day 1 shows the turn-around, off the route or walking it backwards · 2026-12-03 · not from an entry

Inbox #1951 in mossy-hare, said while playing day 1: the thought bubbles during the tutorial are confusing; going the wrong
way shows the zebra crossing instead of the turn-around, and no bubble tells her to change direction. The
design is the `wrong-way-bubble` design (the orchestrator's, local and never committed, written against main before
route-ends-at-park part A merged); this record is what was built against the tree after part A, what it
measured, and every pick, each open to the player's overturn in play.

## What was built

- **One bubble for both cases**, the hint `back_to_route` asked by `BackToRouteWatcher` (no rename: the id is in
  the saved ledger and the run log): the park tree beside the blue U-turn arrow, its head pointing the way
  to go. **Off the route**: `OFF_ROUTE_SECONDS` (0.6 s) off the route's ground, any ground, a carriageway and
  a corner's far side included; the arrow is `WayToRoute.toward()`. **Walking it backwards**: `BACK_TILES`
  (6) steps behind her furthest point along it; the arrow is `TutorialRoute.way_on()`.
- **`TutorialRoute` answers four new questions from one list of units** laid in the order she walks them
  (the doorstep's street, then box and street in turn, the last box, the end cell that part A made its
  last unit), the same list `runs_over()` reads now: `steps_along()` (a step a tile along a street's axis from
  the doorstep street's far end, flat across a street, a box and the end cell one step each), `way_on()`,
  `ground()` and `is_beside_its_park()` (the park's ground grown by `Tuning.STREET_WIDTH`, or ground that
  touches it, part A's `touches_its_park()` reused).
- **`WayToRoute`** (new, replaces `StraightWalk`, deleted with its suite) holds the field: one sweep of
  `CityMap.walk_field_from()` from every tile of `ground()`, `Mover.CLOSED | Mover.SOFT_SEALS` shut. On a
  street the arrow runs along the street whichever lane she stands in, so a carriageway and the far side
  of a corner are answered; in a box, an alley or open ground it is the step along which the distance falls
  longest, of two equal the one more against her heading; from a tile the sweep did not reach, the step to
  its nearest reached neighbor. One step the way it points always lands one nearer.
- **`CityMap.street_runs_along()`** is the reading `WayBack.runs_along()` already held, written once and
  returned by both.
- **The sign**: `HintSigns` gives `BACK_TO_ROUTE` `HintSign.TURN`; `HintSign.ARROW`, `art/ui/hint_sign_arrow.svg`
  and its membership line are deleted; the atlas has two arrows now.
- **The crosswalk's bubble stays down off the route before the park** (`UseZebraWatcher`, handed the walk's
  route): on day 1, while she is off the route's ground and has not stood in the park, it does not ask, so
  no crosswalk flashes during the 0.6 s wait, none follows the wrong-way bubble when it times out, and none
  is counted against the crosswalk lesson's shows. On the route's own roads, after the park and on every
  other day it asks as before.
- **Her front step is the route's first unit** (the notch between the doorstep and her door,
  `CityMap.home_tile_rect()`, at step nought like the doorstep street's first tile, its way on down onto
  the street): standing on it for 0.6 s at the start of day 1 is not off the route. The director's hold of
  her route bag reads the same ground, so it holds on her own step as it does on the street.
- **Ends**: every time (not counted against the lesson's shows); stands `HintWatch.SHOW_SECONDS`; down early
  when she has walked `WALKED_BACK_PIXELS` (8) the arrow's way from the point furthest against it, when its
  direction is no longer the one it went up with or is none, and beside the park; armed again by one step the
  right way on the route. It does not ask on a tick her heading lies along the arrow (`ALONG_COSINE`).
- **Docs**: the cues skill (two arrows, the tie, the wrong-way bubble's ends), `docs/EVENTS.md`'s thought
  bubble row, `docs/CITY.md`, `docs/ARCHITECTURE.md`, `docs/GRAPHICS.md`, and the review item that listed the
  straight arrow's capture.

## Reconciled with route-ends-at-park part A

The design's questions came from main before part A; the tree after it differs in one way that matters and
the code is the fact. **The route now ends at an end cell that touches the park**, so the design's point that
every tile she walks between the route's last tile and the park is beside the park holds because the route
reaches the park, not only because of the ring. `is_beside_its_park()` stays: she may walk the park street and
the park's other streets, and the ring (with part A's `touches_its_park()`) keeps the bubble off them. The end
cell is a unit of its own, one step after the last box. No design error to report;
`tests/test_wrong_way_on_the_walk.gd` walks the rig's real route on two seeds that mirror each other and fails
if the route's end and the park come apart.

## Measured

- **`tests/probes/wrong_way_bubble.gd`**, 26 seeds (the 23 of the turn-back probe and 4242, 16, 4400), day 1
  dawned as the planner does it: doorstep and front step off the route 0; the correct path asks 0 times; 1612 pairs of a route
  tile and an open tile beside it, every one answered with a direction at 0.6 s (996 sidewalk, 512
  carriageway, 104 box; none walled in); 86381 tiles within two blocks of the route, every arrow followed to
  the route in as many steps as the field says and never onto a closed or soft-sealed tile; 1040 walks
  backwards, each answered at exactly six steps behind, the arrow toward the park. Also printed: 1125 first
  steps from a sidewalk outside a box onto a carriageway (1051 within three tiles of a soft seal, the way
  round it), 501 first steps onto a tile a dawn body stands on that is neither closed nor soft-sealed (pick
  11's cost).
- **The sweep** (the first question of a walk, on its first tick): 6.8 to 8.2 ms over the 26 seeds, median
  7.5 ms (7.7 to 9.0 ms, median 7.9 ms, a second run on the tree with main merged; 6.5 to 7.0 ms, median 6.6 ms, a third after the review's changes); in the game, measured with a temporary print, 8.6 ms on physics frame 13, inside the day's own start
  (about 1.5 to 2 s), before she has moved. It does not show, so **the design's capped fallback is not built**.
- **The walk suite** adds about 4 s (two walks of the rig at walking speed).
- **Stills** on seeds 4242, 16 and 4400 under `docs/evidence/wrong-way-bubble-2026-12-03/`: in the road and round
  a corner the run log has `way_to_park` then `back_to_route` and no `use_zebra`; the correct walks have no
  `back_to_route` cue; standing on her front step for five seconds has none either; the U-turn arrow is
  shown up and down at five times bubble size.

## Picks, each built and open to the player's overturn

The design's fourteen, each built as written but the eighth, each with the alternative it names:

1. The picture is the park tree with the U-turn arrow beside it (alternative: the arrow alone, or the straight arrow kept for a sideways step).
2. One bubble for off the route and for walking it backwards (two hints with two pictures).
3. Backwards is six steps behind her furthest point, a junction box counting as one (three steps behind the last junction; a block; a time walked).
4. One bubble per time she goes wrong, armed again by one step the right way (again at every junction passed going back).
5. It stands its four seconds and goes, down early when she walks the arrow's way or its direction changes (held while wrong).
6. It does not go up while she already walks the arrow's way (goes up regardless).
7. On a carriageway the arrow points along the road back to the route (no bubble there; the step to the nearer sidewalk first).
8. The crosswalk bubble stays down while she is off the route before the park (the design's pick was that it may show once the wrong-way bubble is down, if she is still in the road). The player's words ask for the turn-around instead of the crosswalk (inbox #1951 in mossy-hare), so the design's own alternative is built; the cost is that off the route no bubble is about a car, and a car closing on her raises the exclamation mark, which takes every bubble down.
9. Day 1 only (later days against the day's tree).
10. Nothing asks beside the park, its ground and one street's width round it (only the park's own ground).
11. The walk back knows the day's closures and soft seals, not its other bodies (every standing body shut, swept again as bodies are drawn).
12. Off the route it waits 0.6 s (sooner, or a distance).
13. The straight arrow sign is retired with its picture (kept in the atlas unused).
14. The hint keeps its id and the watcher its name (renamed with the ledger's key and every doc).

**Choices where the design was silent**, open to overturn: off the route her position along the route is the last
route tile's steps less the field's distance (so a step off the start is lower than the start, and one bubble
covers a walk back that leaves the route's start); a tick on ground beside the park resets the time off the
route; `steps_from()` is asked on every tick, on the route too, so the one sweep falls on the first tick of
play; the end cell counts as one step after the last box; her front step counts as step nought, the route's first unit.

## Rejected

- The capped sweep (two blocks out): not needed at 7.5 ms.
- A straight arrow kept for a sideways step off the route: one arrow less, the vocabulary the player named.
- Reading her heading for the arrow's direction: an arrow is read from the world; the heading only says whether to speak.
