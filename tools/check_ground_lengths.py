#!/usr/bin/env python3
"""Fails a length measured between two places on the screen's own px, where the run's ground rule should be asked.

A px up the screen need not count as a px across it: a run has a share for what movers cover and one for how far
reaches go (`GroundRule`, `src/ground_rule.gd`), and a way's length by either is asked of the object the map hands
out (`WorldMap.ground_rule()`, `UnshortenedGround.length()`). A vector's own length is the same number while both
shares are 1, so a reader left on it is wrong at every other share and nothing shows it. This reads every `.gd` file
under `src/` as text and fails each line that measures a way by itself: `distance_to(`, `distance_squared_to(`,
`direction_to(`, and `length()` or `length_squared()` with nothing between the parentheses.

A line passes where one of three tables holds it:

- `STILL_TO_DO`: a file whose lengths wait for a later step of the plan, with the step (V2 to V8). **An entry that
  no longer holds a line fails**, so a step's pull request takes its own files out.
- `SEEN`: a file and the function the line stands in, right in the screen's px whatever the shares are, with the
  reason. An entry that no longer holds a line fails too.
- `SEEN_FOLDERS`: a folder where no length is one of the world's, with the reason.

The two classes the shares live in are not read, nor are comments and string literals.

What it cannot see:
- a length along a lane written as a difference of two coordinates, and a product of a speed and a time: the suites
  that run a case under rules whose shares differ hold those (`tests/ground_rules.gd`);
- which of the two shares a line asks, once it asks the rule;
- a file under `STILL_TO_DO` whose new line belongs to no step: the step that converts the file sorts it;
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
SCREEN = "about what the screen shows: the view, its edge, the camera or a press on it"
PICTURE = "a place or a size within a picture"
ORDER = "it only orders places, says whether two are one or searches tiles"
HEADING = "whether there is a heading, or how long a held one is"
NO_LENGTH = "not a length of the world: a string's, an array's or a turn's own"

# folder under the root -> why no length in it is one of the world's.
SEEN_FOLDERS: dict[str, str] = {
    "src/dev/": "the developer's rigs and readouts, which walk her and measure her on the screen",
    "src/ui/": SCREEN,
    "src/events/simulation/views/": PICTURE,
}

# (file under the root, function the line stands in) -> why it is right in the screen's px.
SEEN: dict[tuple[str, str], str] = {
    ("src/city/building.gd", "door_reach"): BODY,
    ("src/city/city.gd", "_dress_block"): PICTURE,
    ("src/city/city.gd", "_too_close_to_a_planted_tree"): PICTURE,
    ("src/city/city_fixtures.gd", "nearest_first"): ORDER,
    ("src/city/city_map.gd", "block_at"): ORDER,
    ("src/city/city_map.gd", "main_road_covered_by"): BODY,
    ("src/city/park_people.gd", "_dealt"): PICTURE,
    ("src/city/park_people.gd", "_nearest_to"): ORDER,
    ("src/city/recipe_city_builder.gd", "_move_street_trees"): PICTURE,
    ("src/city/scenery_residency.gd", "_process"): SCREEN,
    ("src/city/scenery_residency.gd", "update"): SCREEN,
    ("src/city/shade_area.gd", "_tidied"): PICTURE,
    ("src/crowd/crowd_view.gd", "beyond_every_view"): SCREEN,
    ("src/crowd/walker_door_hold.gd", "in_front_of"): BODY,
    ("src/day/loss_hold.gd", "_zoom_for"): SCREEN,
    ("src/day/opening_shot.gd", "begin"): SCREEN,
    ("src/day/opening_shot.gd", "suits_a_car"): SCREEN,
    ("src/events/model/day_units.gd", "_gap_between"): ORDER,
    ("src/events/model/walk_ground.gd", "discs"): BODY,
    ("src/events/model/walk_ground.gd", "stops_her_at"): BODY,
    ("src/events/simulation/behaviours/event_flock.gd", "_fly"): PICTURE,
    ("src/events/simulation/behaviours/event_flock.gd", "_run"): PICTURE,
    ("src/events/simulation/event_body.gd", "come_down_clear_of_her"): BODY,
    ("src/events/simulation/event_manager.gd", "_draw_the_ground_over"): ORDER,
    ("src/events/simulation/event_streaming.gd", "_could_be_watched"): SCREEN,
    ("src/events/simulation/event_streaming.gd", "keep_live"): ORDER,
    ("src/interior/interior_map.gd", "_build_stairwell"): NO_LENGTH,
    ("src/main.gd", "_stands_at_her_door"): ORDER,
    ("src/player/camera_tick_place.gd", "_hold_now"): SCREEN,
    ("src/player/hints/use_zebra_watcher.gd", "_heads_for_the_stripes"): HEADING,
    ("src/player/hints/way_to_park_watcher.gd", "_is_off_the_doorstep"): ORDER,
    ("src/player/stroller.gd", "_redirect_along_a_flight"): HEADING,
    ("src/player/stroller.gd", "shove"): BODY,
    ("src/routes/tutorial_route.gd", "the_ground_his_way_may_be_searched_from"): HEADING,
    ("src/routes/tutorial_route.gd", "way_toward_her_along"): ORDER,
    ("src/run/attempt_spend_state.gd", "record_scar"): ORDER,
    ("src/run_trace.gd", "compass"): HEADING,
    ("src/sprites.gd", "_inset_triangle"): PICTURE,
    ("src/visuals/atlas_library.gd", "region_name_for"): NO_LENGTH,
    ("src/visuals/eight_direction.gd", "update"): HEADING,
    ("src/world/separation_pass.gd", "clear_along"): BODY,
    ("src/world/separation_pass.gd", "clear_of_the_keepers"): BODY,
    ("src/world/separation_pass.gd", "look"): BODY,
    ("src/world/separation_pass.gd", "overlaps_one_standing"): BODY,
    ("src/world/separation_pass.gd", "touches_one_of"): BODY,
    ("src/world/walk_field.gd", "_begin"): ORDER,
    ("src/world/walk_field.gd", "_seed_around"): ORDER,
}

LANE = "V2, a lane mover covers its lane by the share of speeds"
TRAFFIC = "V3, the traffic's contract reads what is walked and driven"
WALK = "V4, whatever walks a way covers it by the share of speeds"
WALK_AND_CHASE = "V4, its step by the share of speeds, and V6, its ranges by the share of distances"
FIELD = "V5, a field is measured by the share of distances"
FIELD_AND_CHASE = "V4, a figure's step; V5, its field; and V6, its ranges"
CHASE = "V6, a chase's and a set-off's ranges are measured by the share of distances"
CONTRACT = "V7, the contracts, the leads and the screen's edge as it is walked"
DAWN = "V8, the dawn reads a reach by the share of distances"

# file under the root -> the step of the plan that converts it.
STILL_TO_DO: dict[str, str] = {
    "src/city/blackout.gd": CHASE,
    "src/crowd/car_look.gd": LANE,
    "src/crowd/car_strategy.gd": LANE,
    "src/crowd/car_turn.gd": LANE,
    "src/crowd/crowd.gd": LANE,
    "src/crowd/crowd_excitement.gd": FIELD,
    "src/crowd/crowd_sources.gd": FIELD,
    "src/crowd/lane_mover.gd": LANE,
    "src/crowd/walker_look.gd": LANE,
    "src/crowd/walker_strategy.gd": LANE,
    "src/dev/debug_layers.gd": FIELD,
    "src/dev/route_rig_planner.gd": CHASE,
    "src/events/data/event_def.gd": FIELD,
    "src/events/model/dawn_phases/dawn_masts.gd": DAWN,
    "src/events/model/dawn_phases/dawn_spoilers.gd": DAWN,
    "src/events/model/dawn_phases/dawn_tutorial.gd": DAWN,
    "src/events/model/dawn_phases/ruled_roadblock_ground.gd": DAWN,
    "src/events/model/day_reach.gd": DAWN,
    "src/events/model/event_plan.gd": DAWN,
    "src/events/model/event_scheduler.gd": DAWN,
    "src/events/model/location_fit.gd": DAWN,
    "src/events/model/mast_sites.gd": DAWN,
    "src/events/model/placement_unit.gd": DAWN,
    "src/events/model/roadblock_phase.gd": DAWN,
    "src/events/model/street_rules/door_clearance_rule.gd": DAWN,
    "src/events/model/street_rules/one_notice_rule.gd": DAWN,
    "src/events/model/street_rules/route_sidewalk_rule.gd": DAWN,
    "src/events/model/walk_events.gd": DAWN,
    "src/events/model/way_confirmation.gd": DAWN,
    "src/events/simulation/behaviours/event_car_driving.gd": TRAFFIC,
    "src/events/simulation/behaviours/event_departure.gd": WALK,
    "src/events/simulation/behaviours/event_door_queue.gd": WALK,
    "src/events/simulation/behaviours/event_grab.gd": WALK_AND_CHASE,
    "src/events/simulation/behaviours/event_investigation.gd": CHASE,
    "src/events/simulation/behaviours/event_notice_run.gd": CHASE,
    "src/events/simulation/behaviours/event_officer.gd": WALK_AND_CHASE,
    "src/events/simulation/behaviours/event_pursuit.gd": WALK_AND_CHASE,
    "src/events/simulation/behaviours/event_route_walk.gd": WALK,
    "src/events/simulation/behaviours/event_trail.gd": WALK,
    "src/events/simulation/behaviours/event_unreachable.gd": CHASE,
    "src/events/simulation/behaviours/roadblock_far_guard.gd": WALK,
    "src/events/simulation/checkpoint_controller.gd": CHASE,
    "src/events/simulation/event_director.gd": CONTRACT,
    "src/events/simulation/event_excitement.gd": FIELD,
    "src/events/simulation/event_instance.gd": FIELD_AND_CHASE,
    "src/events/simulation/events_ahead.gd": CONTRACT,
    "src/events/simulation/pending_warning.gd": CONTRACT,
    "src/events/simulation/set_off_watch.gd": CHASE,
    "src/events/simulation/walk_siting.gd": CONTRACT,
    "src/events/simulation/warning_board.gd": CHASE,
    "src/events/simulation/way_on.gd": TRAFFIC,
    "src/ground_shape.gd": FIELD,
    "src/player/hints/cross_street_watcher.gd": WALK,
    "src/player/hints/far_sidewalk.gd": FIELD,
    "src/player/hints/her_way.gd": WALK,
    "src/player/hints/route_line.gd": WALK,
    "src/player/hints/seen_things.gd": FIELD,
    "src/player/hints/turn_back_watcher.gd": CONTRACT,
    "src/resistance/contact_point.gd": CHASE,
    "src/resistance/happenings.gd": CHASE,
    "src/resistance/neighbor_starts.gd": CONTRACT,
    "src/resistance/park_cordon.gd": WALK,
    "src/resistance/resistance_director.gd": CHASE,
    "src/routes/route_tree.gd": CONTRACT,
    "src/routes/seal_planner.gd": DAWN,
    "src/telemetry/telemetry_observer.gd": CONTRACT,
    "src/world/chase_way.gd": WALK,
    "src/world/excitement_source.gd": FIELD,
    "src/world/navigator.gd": WALK,
    "src/world/release_latch.gd": CHASE,
    "src/world/spawn_siting.gd": CONTRACT,
}


def scan(root: Path) -> list[str]:
    """Every failure, as `path:line: message`, for the tree at `root`."""
    source = root / "src"
    if not (root / GROUND_FILES[0]).is_file():
        # A checkout with no ground rule (a fixture of the doc lint) has none to ask.
        return []
    failures: list[str] = []
    seen_sites: set[tuple[str, str]] = set()
    seen_folders: set[str] = set()
    seen_todo: set[str] = set()
    for path in sorted(source.rglob("*.gd")):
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
