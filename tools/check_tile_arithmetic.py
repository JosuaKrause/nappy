#!/usr/bin/env python3
"""Fails a place turned into a tile, or a tile into a place, by arithmetic on the tile's size anywhere but the grid.

A tile's size is `Tuning.TILE_SIZE` (32 px) today and the grid, `TileGrid` (`src/tile_grid.gd`) with its two
`TileAxis` (`src/tile_axis.gd`), is the one object that owns where every tile lies: a street's tiles will
not all be as wide as a block's, so a reader that divides a place by 32 or multiplies a tile's number by it is
right only where every tile is 32. Everything asks the grid its map hands out (`WorldMap.grid()`,
`CityMap.world_to_tile()`, `tile_to_world()`, `tile_rect_to_world()`). This reads every `.gd` file under `src/` as
text and fails three kinds of line (`Tuning.TILE_SIZE` below is also `float(Tuning.TILE_SIZE)`):

- **divide**: a place divided by the size and floored, `floori(x / Tuning.TILE_SIZE)`,
  `(at / Tuning.TILE_SIZE).floor()`, `fposmod(x, Tuning.TILE_SIZE)` (a line with `floor`, `floori` or
  `.floor(` and a division by the size, or `fposmod` or `posmod` taking it);
- **multiply**: a tile's number multiplied by it, `Vector2(tile) * Tuning.TILE_SIZE`, `tiles * Tuning.TILE_SIZE`,
  `Tuning.TILE_SIZE * count` (a product of the size and anything but a number written out, which is a length
  such as half a tile);
- **alias**: the size copied into a name of its own, `const TILE := float(Tuning.TILE_SIZE)`, which the check
  would not follow into the lines that read the name.

A line is passed in one of two tables, each entry a file and what it is for:

- `ALLOWED`: a file, the function or constant the line stands in and its kind, with the reason it may stand there. A
  length counted in tiles inside a block or a building, which no street runs through, stays 32.
- `STILL_TO_DO`: a file the tile plan's later steps convert, with its step. **An entry that no longer holds a
  line fails too**, so neither table can outlive the code it describes and a step's pull request empties its own.

Comments and string literals are not read, and `src/autoload/tuning.gd`, where the size is declared, is not scanned.

What it cannot see: a place divided with `int()`, `roundi()` or `ceili()` (a count of tiles that cover a reach, or a
distance in tiles, is a length and not a tile), a size held in a name this does not follow (the aliases `ALLOWED`
lists), the size read as `Tuning.get("TILE_SIZE")`, a line break between the operands, a division by `TileAxis`'s
own numbers, and anything outside `src/`, where a suite builds ground by hand.

This runs under the host's own `python3` (tools/lint.sh calls it), so it stays 3.9-compatible.

  uv run python tools/check_tile_arithmetic.py
  uv run python tools/check_tile_arithmetic.py --root /path/to/a/copy
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_closure_writers import strip_code

ROOT = Path(__file__).resolve().parent.parent

GRID_FILES = ("src/tile_grid.gd", "src/tile_axis.gd")
TUNING = "src/autoload/tuning.gd"

SIZE = r"(?:float\(\s*)?Tuning\s*\.\s*TILE_SIZE(?:\s*\))?"
SIZE_RE = re.compile(SIZE)
DIVIDED = re.compile(r"/\s*" + SIZE)
FLOORED = re.compile(r"\bfloori?\s*\(|\.\s*floor\s*\(")
MODULO = re.compile(r"\b(?:fposmod|posmod)\s*\([^()]*,\s*" + SIZE)
NUMBER = r"\d+(?:\.\d+)?"
TIMES_A_NUMBER = re.compile(
    r"(?<![\w.])" + NUMBER + r"\s*\*\s*" + SIZE + r"(?!\s*\*\s*[\w(])|" + SIZE + r"\s*\*\s*" + NUMBER + r"(?![\w.(])"
)
TIMES = re.compile(r"\*\s*" + SIZE + r"|" + SIZE + r"\s*\*(?!=)")
ALIAS = re.compile(r"^[ \t]*(?:const|var|static var)[ \t]+\w+[ \t]*(?::[ \t]*\w+[ \t]*)?:?=[ \t]*" + SIZE + r"[ \t]*$")
FUNC = re.compile(r"^[ \t]*(?:@\w+(?:\([^)]*\))?[ \t]+)*(?:static[ \t]+)?func[ \t]+(\w+)")
CONST = re.compile(r"^(?:static[ \t]+)?(?:const|var)[ \t]+(\w+)")

KINDS = ("divide", "multiply", "alias")

# What a line is for, where it may stand: a length counted in tiles, which is 32 px wherever the line is asked.
INSIDE_A_BLOCK = (
    "a building's own picture or a block's inside, drawn and counted in 32 px tiles; no street runs through it"
)
OUTSIDE = "the sea, the quay or the land outside the city, in 32 px tiles; no street runs through it"
ALONG_A_STREET = (
    "a length along a street or a step of a search, in tiles of 32 px: every tile is 32 long along its street, "
    "and a step is a length however it is counted"
)

# (file under the root, function or constant the line stands in, kind) -> the reason it may stand there.
ALLOWED: dict[tuple[str, str, str], str] = {
    ("src/city/building.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/building_facade.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/building_shadows.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/front_grid.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/roof_shadows.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/roof_silhouettes.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/shade_area.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/interior/interior_scene.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/interior/interior_map_plan.gd", "blocker_outline", "multiply"): INSIDE_A_BLOCK,
    ("src/city/city.gd", "_height_for", "multiply"): "a building's height in rows of 32 px",
    ("src/city/city.gd", "_home_building_height", "multiply"): "a building's height in rows of 32 px",
    ("src/city/city.gd", "_draw_as_the_recipe_says", "multiply"): "a building's height in rows of 32 px",
    ("src/city/city.gd", "_fit_out_the_bulkhead", "alias"): OUTSIDE,
    ("src/city/city.gd", "camera_bounds", "multiply"): OUTSIDE,
    ("src/city/city_edge.gd", "_swallow_the_road", "multiply"): OUTSIDE,
    ("src/city/city_edge.gd", "_roof_the_tunnel", "alias"): OUTSIDE,
    ("src/day/escape_walk_in.gd", "_target_for", "multiply"): OUTSIDE,
    ("src/routes/seal_planner.gd", "ALLEY_MOUTH_BODY_REACH", "multiply"): "an alley's width, inside a block",
    ("src/routes/seal_planner.gd", "_widest_that_fits_a_mouth", "multiply"): "an alley's width, inside a block",
    ("src/dev/dev_rig.gd", "for_spawn_target", "multiply"): ALONG_A_STREET,
    ("src/dev/scene_recipe_runtime.gd", "PICTURE_REACH", "alias"): ALONG_A_STREET,
    ("src/events/model/way_confirmation.gd", "_clear_by", "multiply"): ALONG_A_STREET,
    ("src/events/simulation/event_director.gd", "_round_the_corner_toward", "multiply"): ALONG_A_STREET,
    ("src/events/simulation/event_director.gd", "_past_her_through_the_next_box", "multiply"): ALONG_A_STREET,
    ("src/events/simulation/pending_warning.gd", "_down_her_line", "multiply"): ALONG_A_STREET,
    ("src/events/simulation/pending_warning.gd", "route_down_her_line", "multiply"): ALONG_A_STREET,
    ("src/events/simulation/walk_siting.gd", "_could_be_in_her_view", "multiply"): ALONG_A_STREET,
    ("src/events/simulation/way_on.gd", "SWERVE", "alias"): ALONG_A_STREET,
    ("src/events/simulation/way_on.gd", "_on_foot", "multiply"): ALONG_A_STREET,
    ("src/player/hints/her_way.gd", "LOOK_PX", "multiply"): ALONG_A_STREET,
    ("src/resistance/park_cordon.gd", "_point_outside", "multiply"): ALONG_A_STREET,
    ("src/resistance/park_cordon.gd", "_spawn_out_of_sight", "multiply"): ALONG_A_STREET,
    ("src/resistance/resistance_director.gd", "task_guard_farthest", "multiply"): ALONG_A_STREET,
    ("src/resistance/resistance_director.gd", "TASK_HALF_EXTENT", "multiply"): ALONG_A_STREET,
    ("src/resistance/resistance_director.gd", "_draw_the_ground_along", "multiply"): ALONG_A_STREET,
    ("src/routes/tutorial_route.gd", "the_ground_his_way_may_be_searched_from", "multiply"): ALONG_A_STREET,
    ("src/telemetry/telemetry_observer.gd", "TRAIL_SAMPLE_DISTANCE", "alias"): ALONG_A_STREET,
    ("src/world/navigator.gd", "_path_within", "divide"): (
        "a bound on the steps of a search, floor(length / 32): no tile is under 32 px, so no more tiles than that "
        "lie along a length"
    ),
}

# file under the root -> the step of the tile plan that converts it.
STILL_TO_DO: dict[str, str] = {
    "src/crowd/car_free_start.gd": "W2, the crowd asks its street for a place",
    "src/crowd/car_strategy.gd": "W2, the crowd asks its street for a place",
    "src/crowd/car_turn.gd": "W2, the crowd asks its street for a place",
    "src/crowd/crowd.gd": "W2, the crowd asks its street for a place",
    "src/crowd/crowd_lanes.gd": "W2, the crowd asks its street for a place",
    "src/crowd/lane_mover.gd": "W2, the crowd asks its street for a place",
    "src/crowd/lane_strategy.gd": "W2, the crowd asks its street for a place",
    "src/crowd/walker_door_hold.gd": "W2, the crowd asks its street for a place",
    "src/crowd/walker_strategy.gd": "W2, the crowd asks its street for a place",
    "src/player/hints/far_sidewalk.gd": "W3, a street's widths in px: a lane is a tile across her sidewalk",
    "src/city/city_decals.gd": "W4, the ground laid into each tile's rectangle",
    "src/city/scenery_ground.gd": "W4, the ground laid into each tile's rectangle",
    "src/city/sea_wall_splash.gd": "W4, the ground laid into each tile's rectangle",
    "src/city/south_water_tile.gd": "W4, the ground laid into each tile's rectangle",
    "src/dev/debug_layers.gd": "W4, the ground laid into each tile's rectangle",
}


def kinds_of(code: str) -> set[str]:
    """The kinds of line `code`, one line stripped of comments and strings, is."""
    found: set[str] = set()
    if not SIZE_RE.search(code):
        return found
    if ALIAS.match(code):
        found.add("alias")
        return found
    if (DIVIDED.search(code) and FLOORED.search(code)) or MODULO.search(code):
        found.add("divide")
    stripped = TIMES_A_NUMBER.sub(" ", code)
    if TIMES.search(stripped):
        found.add("multiply")
    return found


def scan(root: Path) -> list[str]:
    """Every failure, as `path:line: message`, for the tree at `root`."""
    source = root / "src"
    if not (root / GRID_FILES[0]).is_file():
        # A checkout with no tile grid (a fixture of the doc lint) has no grid to go round.
        return []
    failures: list[str] = []
    seen_allowed: set[tuple[str, str, str]] = set()
    seen_todo: set[str] = set()
    for path in sorted(source.rglob("*.gd")):
        rel = path.relative_to(root).as_posix()
        if rel in GRID_FILES or rel == TUNING:
            continue
        inside = ""
        for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
            code = strip_code(raw)
            declared = FUNC.match(code) or (CONST.match(code) if not code[:1].isspace() else None)
            if declared:
                inside = declared.group(1)
            for kind in sorted(kinds_of(code)):
                site = (rel, inside, kind)
                if site in ALLOWED:
                    seen_allowed.add(site)
                elif rel in STILL_TO_DO:
                    seen_todo.add(rel)
                else:
                    failures.append(
                        f"{rel}:{number}: {kind} of a tile's size in {inside or 'the file'}; "
                        "ask the map's grid (tools/check_tile_arithmetic.py --help)"
                    )
    for site in sorted(set(ALLOWED) - seen_allowed):
        failures.append(
            f"{site[0]}: {site[1] or 'the file'} no longer holds a {site[2]} line; "
            "take it out of ALLOWED in tools/check_tile_arithmetic.py"
        )
    for rel in sorted(set(STILL_TO_DO) - seen_todo):
        failures.append(f"{rel}: no longer holds a line; take it out of STILL_TO_DO in tools/check_tile_arithmetic.py")
    return failures


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_tile_arithmetic.py",
        description="Fails a place divided by a tile's size and floored, a tile's number multiplied by it, or the "
        "size copied into a name, anywhere under src/ but in the tile grid (src/tile_grid.gd, src/tile_axis.gd), "
        "which everything else asks through the map; and fails a table entry that holds no such line any more.",
        epilog="example: uv run python tools/check_tile_arithmetic.py",
        allow_abbrev=False,
    )
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to read (default: this one)")
    args = parser.parse_args(argv)
    failures = scan(args.root.resolve())
    for failure in failures:
        print(failure)
    if failures:
        print(f"tools/check_tile_arithmetic.py: {len(failures)} failure(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
