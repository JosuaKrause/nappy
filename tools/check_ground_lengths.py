#!/usr/bin/env python3
"""Fails a length measured between two places on the screen's own px, where the run's ground rule should be asked.

A px up the screen need not count as a px across it: a run has a share for what movers cover and one for how far
reaches go (`GroundRule`, `src/ground_rule.gd`), and a way's length by either is asked of the object the map hands
out (`WorldMap.ground_rule()`, `UnshortenedGround.length()`). A vector's own length is the same number while both
shares are 1, so a reader left on it is wrong at every other share and nothing shows it. This reads every `.gd` file
under `src/` as text and fails each line that measures a way by itself: `distance_to(`, `distance_squared_to(`,
`direction_to(`, and `length()` or `length_squared()` with nothing between the parentheses.

A line passes where one of three tables holds it:

- `STILL_TO_DO`: a file whose lengths wait for a later step of the signed plan
  (`docs/todo/2026-12-21-snowy-ferret/plan.md`), with the step (2 to 5). **An entry that no longer holds a line
  fails**, so a step's pull request takes its own files out, and nothing but 1 and 1 ships before the table is empty.
- `SEEN`: a file and the function the line stands in, right in the screen's px whatever the shares are, with the
  reason. An entry that no longer holds a line fails too.
- `SEEN_FOLDERS`: a folder where no length is one of the world's, with the reason.

**A file waits or is sorted, never both**: one under `STILL_TO_DO` that `SEEN` or `SEEN_FOLDERS` names as well fails.
So a file taken off `STILL_TO_DO` with a line left in it always fails, until each of its lines asks the rule or its
function stands in `SEEN` with a reason. The step that converts a file sorts what stays.

The two classes the shares live in are not read, nor are comments and string literals. **Either of them missing beside
a script under `src/` fails**, since the check would otherwise have no rule to send a reader to: one that is renamed or
moved is renamed here (`GROUND_FILES`).

What it cannot see:
- a length along a lane written as a difference of two coordinates, and a product of a speed and a time: the suites
  that run a case under rules whose shares differ hold those (`tests/ground_rules.gd`);
- which of the two shares a line asks, once it asks the rule;
- a file under `STILL_TO_DO` whose new line belongs to no step: the step that converts the file sorts it;
- a file a step converts that measures nothing this way (the lead of `src/offscreen.gd`): the plan's list has it;
- a way's length worked out by hand (`sqrt(dx * dx + dy * dy)`), or a line break inside the call;
- anything outside `src/`.

And it reads names, not types: a string's `length()` and a car's turn's own are listed like the others.

This runs under the host's own `python3` (tools/lint.sh calls it), so it stays 3.9-compatible.

  uv run python tools/check_ground_lengths.py
  uv run python tools/check_ground_lengths.py --root /path/to/a/copy
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_closure_writers import strip_code

ROOT = Path(__file__).resolve().parent.parent

GROUND_FILES = ("src/ground_rule.gd", "src/unshortened_ground.gd")

MEASURED = re.compile(
    r"\.\s*(?:distance_to|distance_squared_to|direction_to)\s*\(|\.\s*(?:length|length_squared)\s*\(\s*\)"
)
FUNC = re.compile(r"^[ \t]*(?:@\w+(?:\([^)]*\))?[ \t]+)*(?:static[ \t]+)?func[ \t]+(\w+)")

BODY = "a body, a contact or a tolerance beside one: it is what its picture covers on the screen"
HOLD = "measured round a solid body or a door, which is the screen's px whole"
SCREEN = "about what the screen shows: the view, its edge, the camera or a press on it"
FAR = "asks whether something is far enough, and a length by any share is never shorter than its seen length"
DAWN = "a rule of the dawn, which stays as seen, so a seed is the same day at every pair of shares"
STREAM = "held to the radius the events stream in at, which is about the screen"
PICTURE = "a place or a size within a picture"
DRAWN_GROUND = "measured on the ground the vehicles' pictures show already (`GroundRule.drawn()`)"
ORDER = "it only orders places, says whether two are one or counts tiles"
HEADING = "whether there is a heading, or how long a held one is"
NO_LENGTH = "not a length of the world: a string's, an array's, or a turn's or a walked line's own answer"
RIG = "a developer's rig or readout, which walks her and measures her on the screen"

# folder under the root -> why no length in it is one of the world's.
SEEN_FOLDERS: dict[str, str] = {
    "src/ui/": SCREEN,
    "src/events/simulation/views/": PICTURE,
}

# (file under the root, function the line stands in) -> why it is right in the screen's px.
SEEN: dict[tuple[str, str], str] = {
    ("src/crowd/car_over_a_line.gd", "_until_it_touches"): NO_LENGTH,
    ("src/crowd/car_over_a_line.gd", "_turns_round_over_it"): NO_LENGTH,
    ("src/city/blackout.gd", "_distance_from_station"): FAR,
    ("src/city/building.gd", "door_reach"): BODY,
    ("src/events/data/parts/body_piece.gd", "_reach_on"): BODY,
    ("src/city/park_trees.gd", "planted"): PICTURE,
    ("src/city/park_trees.gd", "_too_close_to_a_tree"): PICTURE,
    ("src/city/park_layout.gd", "_places"): ORDER,
    ("src/city/park_layout.gd", "clear_round"): PICTURE,
    ("src/city/park_furniture.gd", "is_on_the_open_lawn"): PICTURE,
    ("src/city/park_furniture.gd", "_first_between"): ORDER,
    ("src/city/park_furniture.gd", "_stand_the_nearest_lamp"): ORDER,
    ("src/city/park_furniture.gd", "_may_be_lit"): PICTURE,
    ("src/city/park_furniture.gd", "_round_the_corners"): ORDER,
    ("src/city/park_furniture.gd", "_plant_the_trees"): PICTURE,
    ("src/city/city_fixtures.gd", "nearest_first"): ORDER,
    ("src/city/city_map.gd", "block_at"): ORDER,
    ("src/city/park_people.gd", "_dealt"): PICTURE,
    ("src/city/park_people.gd", "_nearest_to"): ORDER,
    ("src/city/recipe_city_builder.gd", "_move_street_trees"): PICTURE,
    ("src/city/scenery_residency.gd", "_process"): SCREEN,
    ("src/city/scenery_residency.gd", "update"): SCREEN,
    ("src/city/shade_area.gd", "_tidied"): PICTURE,
    ("src/crowd/crowd_view.gd", "beyond_every_view"): SCREEN,
    ("src/crowd/walker_door_hold.gd", "in_front_of"): BODY,
    ("src/day/loss_hold.gd", "_zoom_for"): SCREEN,
    ("src/day/opening_shot.gd", "_rounded"): SCREEN,
    ("src/day/opening_shot.gd", "begin"): SCREEN,
    ("src/day/opening_shot.gd", "lets_a_car_drive"): SCREEN,
    ("src/dev/auto_screenshot.gd", "parse_script"): NO_LENGTH,
    ("src/dev/building_walker.gd", "_has_reached"): RIG,
    ("src/dev/building_walker.gd", "_physics_process"): RIG,
    ("src/dev/debug_readout.gd", "_nearest_event_text"): RIG,
    ("src/dev/dev_rig.gd", "_hold_beside"): RIG,
    ("src/dev/dev_rig.gd", "_nearest_walkable"): RIG,
    ("src/dev/route_rig.gd", "_arrive"): RIG,
    ("src/dev/route_rig.gd", "_count_the_door"): RIG,
    ("src/dev/route_rig.gd", "_follow"): RIG,
    ("src/dev/route_rig.gd", "_is_still_after_her"): RIG,
    ("src/dev/route_rig.gd", "_maybe_replan"): RIG,
    ("src/dev/route_rig.gd", "_pace"): RIG,
    ("src/dev/route_rig.gd", "_retarget_if_moved"): RIG,
    ("src/dev/route_rig.gd", "_steer_the_walk"): RIG,
    ("src/dev/route_rig.gd", "_unstick"): RIG,
    ("src/dev/route_rig_planner.gd", "_add_door_reach"): RIG,
    ("src/dev/route_rig_planner.gd", "_add_pieces_near"): RIG,
    ("src/dev/route_rig_planner.gd", "_body_pieces_near"): RIG,
    ("src/dev/route_rig_planner.gd", "_gate_ground"): RIG,
    ("src/dev/route_rig_planner.gd", "_into_a_door"): RIG,
    ("src/dev/route_rig_planner.gd", "_line_of_sight"): RIG,
    ("src/dev/route_rig_planner.gd", "_nearest_live_instance"): RIG,
    ("src/dev/route_rig_planner.gd", "_ring_nearest_first"): RIG,
    ("src/dev/route_rig_planner.gd", "_standable_near"): RIG,
    ("src/dev/route_rig_planner.gd", "_tile_nearest_distance"): RIG,
    ("src/dev/route_rig_planner.gd", "_tiles_near_point"): RIG,
    ("src/dev/route_rig_planner.gd", "door_tiles"): RIG,
    ("src/dev/route_rig_planner.gd", "is_within_any"): RIG,
    ("src/dev/route_rig_planner.gd", "latch_the_doors_round_her"): RIG,
    ("src/dev/route_rig_planner.gd", "standing_tile"): RIG,
    ("src/dev/scene_recipe_draft.gd", "_is_small"): NO_LENGTH,
    ("src/dev/scene_recipe_runtime.gd", "_bind_task_names"): RIG,
    ("src/dev/scene_recipe_runtime.gd", "_observe"): RIG,
    ("src/dev/scene_recipe_runtime.gd", "_watch_the_crowd"): RIG,
    ("src/dev/still_watch.gd", "_feed"): RIG,
    ("src/dev/still_watch.gd", "_nearest"): RIG,
    ("src/dev/still_watch.gd", "_nearest_visible_signalled_junction"): RIG,
    ("src/dev/walk_plan.gd", "_plan_turns"): RIG,
    ("src/dev/walk_plan.gd", "_pressed_for"): HEADING,
    ("src/dev/walk_plan.gd", "_settled"): RIG,
    ("src/dev/walking_slice.gd", "_place_on_the_way"): "a trial's camera, its way in the screen's px",
    ("src/events/model/shut_ground.gd", "is_within"): DAWN,
    ("src/events/model/shut_ground.gd", "overlaps"): DAWN,
    ("src/events/model/shut_ground.gd", "_reaches_into"): DAWN,
    ("src/events/model/walk_events.gd", "is_clear_at"): HOLD,
    ("src/events/model/dawn_phases/dawn_masts.gd", "_plans"): DAWN,
    ("src/events/model/dawn_phases/dawn_masts.gd", "_was_silenced"): DAWN,
    ("src/events/model/dawn_phases/dawn_tutorial.gd", "_tiles_for"): DAWN,
    ("src/events/model/dawn_phases/ruled_roadblock_ground.gd", "_is_inside_her_clearance"): DAWN,
    ("src/events/model/dawn_phases/ruled_roadblock_ground.gd", "offer"): DAWN,
    ("src/events/model/day_reach.gd", "path_reaches_within"): DAWN,
    ("src/events/model/day_reach.gd", "paths_over"): DAWN,
    ("src/events/model/day_units.gd", "_gap_between"): ORDER,
    ("src/events/model/event_plan.gd", "_is_within"): DAWN,
    ("src/events/model/event_plan.gd", "denies"): DAWN,
    ("src/events/model/event_plan.gd", "distance_from"): DAWN,
    ("src/events/model/event_plan.gd", "is_loud_on"): DAWN,
    ("src/events/model/event_plan.gd", "streaming_distance_from"): DAWN,
    ("src/events/model/event_scheduler.gd", "across_the_section"): DAWN,
    ("src/events/model/event_scheduler.gd", "street_ground"): DAWN,
    ("src/events/model/location_fit.gd", "tiles"): DAWN,
    ("src/events/model/mast_sites.gd", "_circle_touches_rect"): DAWN,
    ("src/events/model/mast_sites.gd", "_reaches_a_possible_door"): DAWN,
    ("src/events/model/mast_sites.gd", "_too_close_to_home"): DAWN,
    ("src/events/model/mast_sites.gd", "compute"): DAWN,
    ("src/events/model/placement_unit.gd", "distance_from"): DAWN,
    ("src/events/model/roadblock_phase.gd", "_draw"): DAWN,
    ("src/events/model/roadblock_phase.gd", "place"): DAWN,
    ("src/events/model/street_rules/door_clearance_rule.gd", "_distance_to_route"): DAWN,
    ("src/events/model/street_rules/one_notice_rule.gd", "_keeps_its_notice_to_itself"): DAWN,
    ("src/events/model/walk_ground.gd", "discs"): BODY,
    ("src/events/model/walk_ground.gd", "stops_her_at"): BODY,
    ("src/events/model/way_confirmation.gd", "_her_own_way_stands"): DAWN,
    ("src/events/simulation/behaviours/event_door_queue.gd", "_leave_the_hut_behind"): HOLD,
    ("src/events/simulation/behaviours/event_flock.gd", "_fly"): PICTURE,
    ("src/events/simulation/behaviours/event_flock.gd", "_run"): PICTURE,
    ("src/events/simulation/event_body.gd", "come_down_clear_of_her"): BODY,
    ("src/events/simulation/event_manager.gd", "_draw_the_ground_over"): ORDER,
    ("src/events/simulation/event_manager.gd", "is_chased"): SCREEN,
    ("src/events/simulation/event_streaming.gd", "_could_be_watched"): SCREEN,
    ("src/events/simulation/event_streaming.gd", "keep_live"): ORDER,
    ("src/events/simulation/plans_within_reach.gd", "around"): STREAM,
    ("src/events/simulation/shot_events.gd", "_is_left_behind"): STREAM,
    ("src/events/simulation/shot_events.gd", "_undrawn_along"): SCREEN,
    ("src/events/simulation/walk_siting.gd", "_just_ahead_on_her_path"): STREAM,
    ("src/events/simulation/walk_siting.gd", "_on_her_branch"): FAR,
    ("src/events/simulation/walk_siting.gd", "lay_off_her_path"): FAR,
    ("src/her_ground.gd", "_init"): BODY,
    ("src/her_ground.gd", "is_within"): BODY,
    ("src/interior/interior_map.gd", "_build_stairwell"): NO_LENGTH,
    ("src/interior/building_rooms.gd", "firelight_on"): PICTURE,
    ("src/main.gd", "_stands_at_her_door"): ORDER,
    ("src/player/camera_tick_place.gd", "_hold_now"): SCREEN,
    ("src/player/hints/cross_street_watcher.gd", "_shut_ahead_and_open_across"): NO_LENGTH,
    ("src/player/hints/use_zebra_watcher.gd", "_heads_for_the_stripes"): HEADING,
    ("src/player/hints/way_to_park_watcher.gd", "_is_off_the_doorstep"): ORDER,
    ("src/player/lead_growth.gd", "offset"): NO_LENGTH,
    ("src/player/stroller.gd", "_redirect_along_a_flight"): HEADING,
    ("src/player/stroller.gd", "_update_camera"): HEADING,
    ("src/player/stroller.gd", "shove"): BODY,
    ("src/resistance/contact_point.gd", "overlaps_the_ellipse"): BODY,
    ("src/resistance/contact_point.gd", "would_complete_at"): BODY,
    ("src/resistance/cordon_officer.gd", "_quarter"): HEADING,
    ("src/resistance/cordon_stringer.gd", "at"): ORDER,
    ("src/resistance/cordon_stringer.gd", "away"): BODY,
    ("src/resistance/cordon_stringer.gd", "plant"): BODY,
    ("src/resistance/happenings.gd", "_distance_to_rect"): SCREEN,
    ("src/resistance/happenings.gd", "_maybe_raid"): SCREEN,
    ("src/resistance/neighbor_starts.gd", "_is_clear_of"): FAR,
    ("src/routes/seal_planner.gd", "_alley_mouth_body_rect"): DAWN,
    ("src/routes/tutorial_route.gd", "way_toward_her_along"): ORDER,
    ("src/run/attempt_spend_state.gd", "record_scar"): ORDER,
    ("src/run_trace.gd", "compass"): HEADING,
    ("src/sprites.gd", "_inset_triangle"): PICTURE,
    ("src/vehicle_footprint.gd", "distance_to"): BODY,
    ("src/vehicle_footprint.gd", "reach"): BODY,
    ("src/vehicle_there.gd", "_gap_to"): BODY,
    ("src/vehicle_there.gd", "seconds_until_touched"): BODY,
    ("src/vehicle_there.gd", "seconds_until_in_front"): BODY,
    ("src/vehicle_there.gd", "where_she_walks"): HEADING,
    ("src/vehicle_touch.gd", "gap_in_a_turn"): BODY,
    ("src/events/simulation/behaviours/trailing_back.gd", "_off_after"): DRAWN_GROUND,
    ("src/events/simulation/behaviours/trailing_back.gd", "_work_out"): DRAWN_GROUND,
    ("src/world/driven_way.gd", "pieces_near"): BODY,
    ("src/world/driven_way.gd", "touches"): BODY,
    ("src/world/lane_berth.gd", "lay"): BODY,
    ("src/world/her_on_the_street.gd", "comes_to"): BODY,
    ("src/world/way_past_her.gd", "_ask"): BODY,
    ("src/world/way_past_her.gd", "_is_on_it_in"): BODY,
    ("src/world/way_past_her.gd", "_meets_her"): BODY,
    ("src/world/way_past_her.gd", "of"): BODY,
    ("src/world/way_past_her.gd", "_is_too_far_off"): BODY,
    ("src/visuals/atlas_library.gd", "region_name_for"): NO_LENGTH,
    ("src/visuals/eight_direction.gd", "update"): HEADING,
    ("src/world/modelled_figure.gd", "ground_seen"): PICTURE,
    ("src/world/release_latch.gd", "update"): HOLD,
    ("src/world/road_share.gd", "room_along"): BODY,
    ("src/world/road_share.gd", "_reaches"): BODY,
    ("src/world/road_share.gd", "_drives_into"): BODY,
    ("src/world/separation_pass.gd", "clear_along"): BODY,
    ("src/world/separation_pass.gd", "clear_of_the_keepers"): BODY,
    ("src/world/separation_pass.gd", "has_a_changed_one_near"): FAR,
    ("src/world/separation_pass.gd", "look"): BODY,
    ("src/world/separation_pass.gd", "overlaps_one_standing"): BODY,
    ("src/world/separation_pass.gd", "room_ahead"): BODY,
    ("src/world/separation_pass.gd", "steps_before_a_touch"): BODY,
    ("src/world/separation_pass.gd", "touches_one_of"): BODY,
}

NOISE = "step 2, a noise and what ends the day inside it, by the share of distances"
CROWD = "step 3, the crowd and its traffic, by the share of speeds"
EVENTS = "step 4, whoever walks or comes after her: his step by the share of speeds, his ranges by the other"
NEAREST = "step 5, the nearest place is the nearest to walk"
NOISE_AND_EVENTS = f"{NOISE}; and {EVENTS}"
CROWD_AND_EVENTS = f"{CROWD}; and {EVENTS}"
EVENTS_AND_NEAREST = f"{EVENTS}; and {NEAREST}"

# file under the root -> the step of the plan that converts it.
STILL_TO_DO: dict[str, str] = {
    "src/crowd/car_look.gd": CROWD,
    "src/crowd/car_strategy.gd": CROWD,
    "src/crowd/car_turn.gd": CROWD,
    "src/crowd/crowd.gd": CROWD,
    "src/world/bump.gd": CROWD,
    "src/events/simulation/behaviours/event_bump.gd": CROWD,
    "src/crowd/crowd_excitement.gd": NOISE,
    "src/crowd/crowd_sources.gd": NOISE,
    "src/crowd/lane_mover.gd": CROWD,
    "src/crowd/walker_look.gd": CROWD,
    "src/crowd/walker_strategy.gd": CROWD_AND_EVENTS,
    "src/dev/debug_layers.gd": NOISE,
    "src/events/data/event_def.gd": NOISE_AND_EVENTS,
    "src/events/model/dawn_phases/dawn_spoilers.gd": NOISE,
    "src/events/simulation/behaviours/event_car_driving.gd": CROWD,
    "src/events/simulation/behaviours/event_departure.gd": EVENTS,
    "src/events/simulation/behaviours/event_grab.gd": EVENTS,
    "src/events/simulation/behaviours/event_investigation.gd": EVENTS,
    "src/events/simulation/behaviours/event_notice_run.gd": EVENTS,
    "src/events/simulation/behaviours/event_officer.gd": EVENTS,
    "src/events/simulation/behaviours/event_pursuit.gd": EVENTS,
    "src/events/simulation/behaviours/event_route_walk.gd": EVENTS,
    "src/events/simulation/behaviours/event_trail.gd": EVENTS,
    "src/events/simulation/behaviours/event_unreachable.gd": EVENTS,
    "src/events/simulation/behaviours/roadblock_far_guard.gd": EVENTS,
    "src/events/simulation/checkpoint_controller.gd": EVENTS,
    "src/events/simulation/event_director.gd": EVENTS,
    "src/events/simulation/event_excitement.gd": NOISE_AND_EVENTS,
    "src/events/simulation/event_instance.gd": NOISE_AND_EVENTS,
    "src/events/simulation/events_ahead.gd": EVENTS,
    "src/events/simulation/asked_again.gd": EVENTS,
    "src/events/simulation/pending_warning.gd": EVENTS,
    "src/events/simulation/road_to_a_stop.gd": EVENTS,
    "src/events/simulation/set_off_watch.gd": EVENTS,
    "src/events/simulation/warning_board.gd": NOISE_AND_EVENTS,
    "src/events/simulation/way_on.gd": CROWD,
    "src/ground_shape.gd": NOISE,
    "src/player/hints/far_sidewalk.gd": NOISE,
    "src/player/hints/her_way.gd": EVENTS,
    "src/player/hints/seen_things.gd": NOISE,
    "src/player/hints/turn_back_watcher.gd": EVENTS,
    "src/resistance/cordon_trail.gd": EVENTS,
    "src/resistance/park_cordon.gd": EVENTS,
    "src/resistance/resistance_director.gd": EVENTS_AND_NEAREST,
    "src/routes/route_tree.gd": EVENTS,
    "src/telemetry/telemetry_observer.gd": EVENTS,
    "src/world/chase_way.gd": EVENTS_AND_NEAREST,
    "src/world/excitement_source.gd": NOISE,
    "src/world/navigator.gd": EVENTS,
    "src/world/spawn_siting.gd": EVENTS,
    "src/world/walk_field.gd": NEAREST,
}


def scan(root: Path) -> list[str]:
    """Every failure, as `path:line: message`, for the tree at `root`."""
    scripts = sorted((root / "src").rglob("*.gd"))
    if not scripts:
        # A checkout with no game in it (a fixture of the doc lint) has no length to ask about.
        return []
    failures = [
        f"{name}: not there; a renamed or moved class of the shares is renamed in GROUND_FILES "
        "in tools/check_ground_lengths.py"
        for name in GROUND_FILES
        if not (root / name).is_file()
    ]
    seen_sites: set[tuple[str, str]] = set()
    seen_folders: set[str] = set()
    seen_todo: set[str] = set()
    for path in scripts:
        rel = path.relative_to(root).as_posix()
        if rel in GROUND_FILES:
            continue
        inside = ""
        for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
            code = strip_code(raw)
            declared = FUNC.match(code)
            if declared:
                inside = declared.group(1)
            if not MEASURED.search(code):
                continue
            folder = next((name for name in SEEN_FOLDERS if rel.startswith(name)), None)
            if rel in STILL_TO_DO:
                seen_todo.add(rel)
            elif (rel, inside) in SEEN:
                seen_sites.add((rel, inside))
            elif folder is not None:
                seen_folders.add(folder)
            else:
                failures.append(
                    f"{rel}:{number}: a way measured in the screen's px in {inside or 'the file'}; "
                    "ask the map's ground rule (tools/check_ground_lengths.py --help)"
                )
    for name in sorted(STILL_TO_DO):
        tables = ["SEEN"] if any(file == name for file, _function in SEEN) else []
        tables += ["SEEN_FOLDERS"] if any(name.startswith(folder) for folder in SEEN_FOLDERS) else []
        failures += [f"{name}: waits in STILL_TO_DO and stands in {table} too; take it out of one" for table in tables]
    stale = [(name, "STILL_TO_DO") for name in sorted(set(STILL_TO_DO) - seen_todo)]
    stale += [(f"{file}: {function}", "SEEN") for file, function in sorted(set(SEEN) - seen_sites)]
    stale += [(name, "SEEN_FOLDERS") for name in sorted(set(SEEN_FOLDERS) - seen_folders)]
    for name, table in stale:
        failures.append(f"{name}: no longer holds a line; take it out of {table} in tools/check_ground_lengths.py")
    return failures


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_ground_lengths.py",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        description=__doc__,
        epilog="example: uv run python tools/check_ground_lengths.py",
        allow_abbrev=False,
    )
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to read (default: this one)")
    args = parser.parse_args(argv)
    failures = scan(args.root.resolve())
    for failure in failures:
        print(failure)
    if failures:
        print(f"tools/check_ground_lengths.py: {len(failures)} failure(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
