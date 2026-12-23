# spotted-moose — The lights for people on foot show when the walk over the main road is open · 2026-12-22

Step 6 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.2 and 2.3), from "I like the new additions (pedestrian traffic light for the main road, street lights, etc) we need to be careful about placing them" (inbox #2445 in plush-yak).

## What was built

- **`WalkLight`** (world), four at each crossing of the main road where the map's fixtures say, green while `TrafficSignals.walk_is_open()`, red otherwise, unlit with the power out. What it shares with `TrafficLight` (the post, the shadow of its own shape, drawing only on a change) is their base, `CrossingLight`.
- **The game lays both kinds of the main road's lights** (`FixtureKinds.laid()`), so the day keeps its rows off their tiles and its standing bodies off their feet, as it does for a lamp. Today's traffic lights were refused nothing before. The 8 px round every foot come for every kind with the step that owns the rule (7a).

## Red begins with the amber

Between the end of the walk's green and the cars' green lie 2.4 s in which nobody should set out and the cars still stand. The light is red there: green would send her out with no time left. Whoever set out in the last moment has the amber to get over, which takes 1.4 s on 128 px; `tests/test_traffic_signals.gd` holds it. A blinking figure would say it too, and is set aside: nothing on the street blinks but a danger.

## The crowd's walkers do not keep to it

The step was described as saying what the walkers of the game do. They read no light, by an earlier decision (`tools/decisions.sh jolly-penguin-tiny-trout`). In 180 s at the main road's crossings in two cities (`tests/probes/spotted_moose_walkers_at_the_lights.gd`), 1117 stepped onto the road: 240 on green, 149 in the amber and 728 while the cars may go, so four in five on red. The light is true for her and the cars. Nothing was changed in the crowd; the review item asks.

## Beside the open work on cars at crosswalks (#2597)

It gives her the right to the main road's crosswalk from the side street's green (`seconds_until_green()` of the arm that crosses, which is nothing exactly while that arm is green) and keeps it until she is off the road. That is the moment this light turns green, read from the same phase, and the two edits of `traffic_signals.gd` stand side by side.

## Measured

Six cities, days 1, 2, 3, 7, 11 and 14 (`placement_rows.gd`): 723, 691, 668, 777, 596 and 662 placements with only the trees and lamps laid. With the lights laid they are the same but day 14, one ice cream van fewer (661). With 8 px round every foot tried as well, day 11 has one construction site fewer too (595). The moments she is owed are equal on all six.

A light is drawn once and again only when its figure changes (`tests/test_walk_light.gd`). Its lit figure is 9 px of color, seen from the side, on a post, with no caret and no badge, so it is not taken for a mark.

## Evidence

`docs/evidence/spotted-moose-lights-for-people-on-foot-2026-12-22/`: a clip of her waiting and walking over, and the crossing by day, at dusk and in the blackout.
