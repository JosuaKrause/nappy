# Handover: the army truck at real size (second builder, 2026-12-26)
Branch art-the-army-truck-at-real-size, no pull request yet. The end of the brief lifts the search for 288 trucks against 257. Main merged at 96ca4feb2; main is at cce8274bc or later: merge again.
Work folder /home/krause/.cache/nappy-tmp/work/army-truck (nothing on /mnt/d): army_run.sh LOG suites, army_probe.sh WORKTREE LOG PROBE,
army_col.sh 0|1 (1 = with the traffic), army_movie.sh NAME FRAMES flags (records from army-truck-main), rec/ (scenes, cut.py, sheet.py).
## Done
Merge (four conflicts: main.gd, event_pictures.gd, event_car_driving.gd, road_share.gd; the ground lives on DrivenWay now, RoadShare's
long cars take no ground argument). Record golden-pelican-silky-goose with every number; curly-egret closed. Two clips in the evidence folder.
Escape: counts stay as they are (the player), observers' log recorded again. Walked 12 seeds, both ways: no truck ended a walk.
## Suites
Green after the merge: test_road_share, test_long_car_in_traffic, test_way_past_her_unchanged, test_crowd_yields, test_event_departure,
test_modelled_vehicle, test_event_views, test_atlas_events, test_event_vehicle_wheels; check.sh; lint.sh.
Green too: test_observers (its log has the escape's seven more trucks in lines 101 and 102), test_resistance_happenings, test_no_pop_in,
test_hint_pictures; check_test_only_members, check_field_reads, check_layers.
NOT run after the merge: test_event_director, test_event_route_walk, test_events_catalogue,
test_events_solid, test_events_placement, test_danger*, test_scene_recipe_*, test_finale_*, tools/cost-table.sh --check.
## Open
1. Among the traffic, she at the curb: in 8 of 24 columns, all northward, trucks stand in her view for about 9 truck-seconds, NOT at a
   junction's line, up to 718 points land. Cause unknown; do not write "red light" without showing it. The record has the word OPEN there.
2. Pictures: a street across, and dusk. A recipe's event needs a tile the row takes; the tiles are not 32 px, ask the lattice for a middle.
   `--walk` did nothing on day 13 from the doorstep, `--route calm` walks. Dusk: `fraction = 0.12` first line of City.set_daylight().
3. The item docs/todo/2026-12-23-curly-walrus/the-army-truck.md is NOT deleted and its README still links it: deleting it needs the brief's
   `Items:` line to name the record instead, and that edit was denied to me by the permission check. The orchestrator changes that line.
4. Not measured: she at the very edge of the curb and at the corner of its turns, a repair van's cones, two trucks meeting in the escape.
5. Pull request with `## Architecture questions` and `## What the player asked of it` (the record's last section has the sentences).
6. Remove HANDOVER.md, the checkout army-truck-main (holds only the hiding patch in four files) and the work folder.
