# merry-walrus — The poster crew's first siting builds its line rule's boxes at the day's start · 2026-12-01

The player's ask is that the game is very laggy (speckled-elk #1811); the item `name-the-events-spikes.md` of the
entry named the events' frames of 29 to 48 ms once a day at a fixed tick (a poster crew's first siting) and left
open what inside `WalkSiting.lay_ahead()` takes the time. This record names it and cuts the largest part.

## What took the time

Throwaway timing laps (never committed) one level down at a time, headless, day 8 seed 4242, `lay_ahead()` for
`poster_crew` 38.0 ms in all:

- `lay_ahead()` 38.0 ms: `_on_her_branch()` 2.7 ms and `_lay_on_the_first()` 35.3 ms, which is one `offer_on()` of 35.2 ms
  over three tiles of the first location.
- Inside it, the rules of the judge: `RouteLineRule.allows()` 26.9 ms, `OneSidewalkOpenRule` 4.0, `RouteSidewalkRule` 2.2,
  `room_around()` 1.7. Every other ask of a rule in the walk is 0.5 to 6 ms, asked among 7 to 15 plans (a unit's neighbours);
  this one is asked among the walk's 422 plans, since a beat is judged among the whole plan.
- Inside `RouteLineRule.allows()`: `_route_pieces()` 22.7 ms. The rule works out the junction box and the ground it
  floods round each of the day's 83 route junctions the first time it is asked, and keeps them for its life. **The siting's judge
  (`SitingMaker._assemble()`) has a `StreetInvalidation` of its own, so a rule of its own**, and that rule's first ask
  is the crew's siting, mid-walk. The dawn's rule did the same work at the day's start. Reading the 422 plans per touched
  piece is 2.8 ms, the flood (`_her_line_survives()`) 0.9 ms in all.

**`_her_line_survives()` is not what the crew's siting costs** (the item's line about it): 0.9 ms in all of the crew's two
touched pieces. The free ground and the plans' denial of it built once a unit is not built here.

## What was built

`WalkSiting.prepare()`, which `EventsAhead` already calls at a day's start for each row the walk sites (`SitedGround.prepare()`),
asks the judge to do ahead what its first ask would do (`LocationGround.prepare()`, no-op by default,
`RuledLocationGround` passes it to `StreetInvalidation.prepare()`, which asks each `StreetRule.prepare()`, no-op by default;
`RouteLineRule.prepare()` works out its pieces, as `allows()` does only where there is a corridor). **This moves the 22 ms to the tick the preparation runs on**: it does not remove it. `WalkSiting.prepare()` runs wherever `EventsAhead._siting_for()` is first asked for a row of her walk, which was the start's draw, before the clock, on all seven walks measured, and can be a tick of the walk (a unit drawn as she walks, the resistance's sends, day 13's swap, a mark's touch rigging her route); that tick pays once and the first ask does not. The rule's pieces are a function of the map's open tiles and the corridor, both fixed once the dawn has laid the day, so the answer to every ask
is meant to be the one it gave cold; `tests/test_route_line_rule.gd` holds a prepared rule equal to a cold one on the suite's cases, and the five walks below
hold the placements equal. Not proved for every day and city: that is what a later walk of other days would show.

## Placement is main's

Headless `--route mark,task,calm,home --invincible --no-title --no-save --frame-record`, five walks, main (`e9fda8720`) and the change
alternated, two rounds, the order swapped in the second, `tools/machine-quiet.py` before and after every run (the machine was
never quiet by its 0.25 line). **The run log's `ahead` lines of the poster crew's siting are equal in all 25 runs of the five walks**
(five of main's, the same crew placed at the same point each time). The other `ahead` lines (a dog or a patrol car "comes at her
from N px") differ by 1 px between two runs of main as well (her position at a tick differs by timing). `tests/probes/director_placement_fingerprint.gd`
prints 2359 `DP` lines on main and on the change, the same `cmp`.

## Frames

The largest events bucket of the walk (the crew's siting tick on every walk) and the frame it is in, ms, two rounds each:

| seed / day | main | change | load per core, all runs |
|---|---|---|---|
| 4242 / day 8 | 40.5 (frame 45.1) ; 42.2 (frame 47.2) | 17.7 (frame 22.2) ; 16.7 (frame 20.8) | 0.32 to 0.61 |
| 4242 / day 12 | 33.3 (frame 40.1) ; 34.2 (frame 41.2) | 12.3 (frame 19.0) ; 12.2 (frame 18.3) | 0.26 to 0.59 |
| 4242 / day 14 | 26.4 (frame 31.2) ; 26.4 (frame 33.6) | 13.3 (frame 18.1) ; 13.4 (frame 18.4) | 0.26 to 0.39 |
| 67 / day 8 | 34.9 (frame 39.2) ; 34.0 (frame 37.9) | 15.5 (frame 20.1) ; 15.4 (frame 19.2) | 0.33 to 0.53 |
| 1234 / day 8 | 35.9 (frame 40.8) ; 36.2 (frame 40.5) | 15.6 (frame 20.6) ; 15.5 (frame 20.4) | 0.32 to 0.51 |

The events' largest frame falls from 26 to 42 ms to 12 to 18 ms and the frame from 31 to 47 ms to 18 to 22 ms.
**The day's start costs about 20 ms more** (`[Main] day 8 started in` on day 8 seed 4242, four runs each, alternated, the load
as above: 1581 to 1595 ms on main, 1601 to 1700 on the change). The machine was busy for every run, which
changes a frame's figure and not the ticks they sit at.

## What is left of the crew's siting (12 to 18 ms)

The first ask of each rule among the walk's 422 plans, which each rule reads once and keeps: `RouteLineRule`'s reading of the
plans against the touched pieces 4.3 ms, `OneSidewalkOpenRule` 4.4 ms, `RouteSidewalkRule` 2.3 ms, `room_around()` over
the plans 1.8 ms, and `_on_her_branch()` 2.7 ms (`RouteTree.cells_ahead()`, asked of the tree on the look's first ask
of a branch). Not built: each is the first read of every plan of the day by a rule that keeps it per plan version, and warming
them at the day's start means reading plans of a walk not yet laid, which a unit's draw changes; the rules' own readings are
the answer's input, so a warmed reading has to be proved the same by every day's placement and not by these walks.

## Turned down

- **One set of pieces shared between the dawn's rule and the siting's.** It would remove the 22 ms and not only move it. Not built:
  the two rules are made in two places (`DawnContext.rules()` and `SitingMaker._assemble()`) that share no holder today, and the
  pieces would have to be shown equal at both moments for every day before one object serves both. It is the next cut if the
  day's start has to give the 22 ms back.
- **A cheaper search that places a crew elsewhere** (a gameplay change): none was built.

## Open to the player's overturn

That the cost moves to the day's start (about 20 ms of a start that takes 1.6 s) and the 12 to 18 ms are left is the builder's pick
(inbox #1831 in dotted-raven); nothing in the player's words names a bar for a frame of the events' tick.
