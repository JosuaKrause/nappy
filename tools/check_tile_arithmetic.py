#!/usr/bin/env python3
"""Fails a place turned into a tile, or a tile into a place, by arithmetic on the tile's size anywhere but the grid.

A tile's size is `Tuning.TILE_SIZE` (32 px) today and the grid, `TileGrid` (`src/tile_grid.gd`) with its two
`TileAxis` (`src/tile_axis.gd`), is the one object that owns where every tile lies: a street's tiles will
not all be as wide as a block's, so a reader that divides a place by 32 or multiplies a tile's number by it is
right only where every tile is 32. Everything asks the grid its map hands out (`WorldMap.grid()`,
`CityMap.world_to_tile()`, `tile_to_world()`, `tile_rect_to_world()`). This reads every `.gd` file under `src/` as
text and fails four kinds of line (`Tuning.TILE_SIZE` below is also `float(Tuning.TILE_SIZE)`):

- **divide**: a place divided by the size and floored, `floori(x / Tuning.TILE_SIZE)`,
  `(at / Tuning.TILE_SIZE).floor()`, `fposmod(x, Tuning.TILE_SIZE)` (a line with `floor`, `floori` or
  `.floor(` and a division by the size, or `fposmod` or `posmod` taking it);
- **multiply**: a tile's number multiplied by it, `Vector2(tile) * Tuning.TILE_SIZE`, `tiles * Tuning.TILE_SIZE`,
  `Tuning.TILE_SIZE * count` (a product of the size and anything but a number written out, which is a length
  such as half a tile);
- **even**: `TileGrid.even()` or `WorldMap.tile_of()`, the grid of a reader that names no map;
- **alias**: the size copied into a name of its own, `const TILE := float(Tuning.TILE_SIZE)`, which the check
  would not follow into the lines that read the name.

A line is passed in one of three tables, each entry a file and what it is for:

- `ALLOWED`: a file, the function or constant the line stands in and its kind, with the reason it may stand there. A
  length counted in tiles inside a block or a building, which no street runs through, stays 32.
- `LATER`: a site (as `ALLOWED`'s) right only while every tile is 32 px along it, with the step that converts it.
- `STILL_TO_DO`: a file the tile plan's later steps convert, with its step. **An entry that no longer holds a
  line fails too**, so neither table can outlive the code it describes and a step's pull request empties its own.

Comments and string literals are not read, and `src/autoload/tuning.gd`, where the size is declared, is not scanned.

A product with a number written out (`Tuning.TILE_SIZE * 0.5`, `2.0 * Tuning.TILE_SIZE`) is a length and passes, unless
the number is itself one factor of a longer product (`Tuning.TILE_SIZE * 2 * tile.x`). A snap or a remainder
(`fposmod`, `posmod`, `fmod`, `snappedf`, `snappedi`) with the size or a literal 32 among its arguments, however
nested, and a division by a literal `32` or `32.0` on a line that floors, are the divide kind. Another class's copy
of the size, named where the constant is declared (`Building.TILE`), counts as the size where it is read. And
**`TileGrid.even()` and `WorldMap.tile_of()` are the kind `even`**, listed like the others: a reader that asks the
even grid names no map, so it is right only where every tile is 32.

A remainder (`int(at.x) % Tuning.TILE_SIZE`), an integer division of a place cast with `int()`, a product assigned
with `*=`, a product with a `Vector2(Tuning.TILE_SIZE, ...)` and a call of `tile_of()` on any receiver are caught too.

What it cannot see:
- **Half a tile and a tile's far edge** (`Tuning.TILE_SIZE * 0.5`, `at + Tuning.TILE_SIZE`,
  `low + Tuning.TILE_SIZE - 1.0`, `LANE := 32.0`): a product with a number written out is a length, and the check
  cannot tell a length from the middle or the edge of a tile, which across a street are not 16 and 32 px. The item
  of the step that owns a file names the ones it holds (the tile plan, `docs/todo/`); a new one is the writer's to
  ask the grid.
- a place divided with `roundi()` or `ceili()` (a count of tiles that cover a reach is a length), or truncated with
  `Vector2i(at / Tuning.TILE_SIZE)` and no `floor`;
- the size held in a local name or read by the file that declares it (the aliases `ALLOWED` lists), a copy made by
  arithmetic (`var tile := Tuning.TILE_SIZE * 1.0`), a class that reads it by another name than the constant's, and
  the size read as `Tuning.get("TILE_SIZE")`;
- a literal `32` multiplied (`* 32.0`, which is as often a sprite's side as a tile's), a line break between the
  operands, and a division by `TileAxis`'s own numbers;
- anything outside `src/`, where a suite builds ground by hand.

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

NUMBER = r"\d+(?:\.\d+)?"
LITERAL_SIZE = r"32(?:\.0+)?(?![\w.])"
FLOORED = re.compile(r"\bfloori?\s*\(|\.\s*floor\s*\(")
SNAPPING = re.compile(r"\b(?:fposmod|posmod|fmod|wrapf|wrapi|snappedf|snappedi|snapped)\s*\(")
ALIAS_DECLARED = re.compile(
    r"^[ \t]*(?:const|var|static var)[ \t]+(\w+)[ \t]*(?::[ \t]*\w+[ \t]*)?:?=[ \t]*(?:float\([ \t]*)?"
    r"[A-Z]\w*\s*\.\s*(\w+)[ \t]*\)?[ \t]*$"
)
EVEN = re.compile(r"\bTileGrid\s*\.\s*even\s*\(|\.\s*tile_of\s*\(")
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
    ("src/world/world_map.gd", "tile_of", "divide"): (
        "the crowd's lane mover asks it every tick, about 700 times a step, and a call of the grid costs three times "
        "the division; W2 holds the lane mover's tile edges and deletes this"
    ),
    ("src/world/world_map.gd", "grid", "even"): "the grid of a map with no streets is the even one",
    ("src/city/building.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/building_facade.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/building_shadows.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/front_grid.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/roof_shadows.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/roof_silhouettes.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/shade_area.gd", "TILE", "alias"): INSIDE_A_BLOCK,
    ("src/city/shadow_drawer.gd", "TILE", "alias"): INSIDE_A_BLOCK,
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
    ("src/events/simulation/pending_warning.gd", "route_down_her_line", "multiply"): ALONG_A_STREET,
    ("src/events/simulation/walk_siting.gd", "_could_be_in_her_view", "multiply"): ALONG_A_STREET,
    ("src/events/simulation/way_on.gd", "SWERVE", "alias"): ALONG_A_STREET,
    ("src/player/hints/her_way.gd", "LOOK_PX", "multiply"): ALONG_A_STREET,
    ("src/resistance/resistance_director.gd", "task_guard_farthest", "multiply"): ALONG_A_STREET,
    ("src/resistance/resistance_director.gd", "TASK_HALF_EXTENT", "multiply"): ALONG_A_STREET,
    ("src/resistance/resistance_director.gd", "_draw_the_ground_along", "multiply"): ALONG_A_STREET,
    ("src/telemetry/telemetry_observer.gd", "TRAIL_SAMPLE_DISTANCE", "alias"): ALONG_A_STREET,
    ("src/world/navigator.gd", "_path_within", "divide"): (
        "a bound on the steps of a search, floor(length / 32): no tile is under 32 px, so no more tiles than that "
        "lie along a length"
    ),
}

# (file, function or constant, kind) -> the step of the tile plan that converts that site: a line that is right only
# while every tile is 32 px along it.
LATER: dict[tuple[str, str, str], str] = {
    ("src/events/simulation/pending_warning.gd", "_down_her_line", "multiply"): (
        "W3, a street's widths in px: it steps a tile sideways as many times as the widest street is wide"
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


def size_pattern(names: set[str]) -> re.Pattern[str]:
    """The size as one operand: `Tuning.TILE_SIZE`, `float(...)` of it, or another class's copy of it by name."""
    alternatives = "|".join(sorted(re.escape(name) for name in names | {"TILE_SIZE"}))
    qualified = r"[A-Z]\w*\s*\.\s*(?:" + alternatives + r")\b"
    return re.compile(r"float\(\s*" + qualified + r"\s*\)|" + qualified)


def _multiplies(code: str, size: re.Pattern[str]) -> bool:
    """Whether the size is one factor of a product with anything but a number written out (a length)."""
    for found in size.finditer(code):
        before = code[: found.start()].rstrip()
        after = code[found.end() :].lstrip()
        if before.endswith("*=") or re.search(r"\*\s*Vector2i?\(\s*$", before):
            return True
        if before.endswith("*") and not before.endswith("**"):
            rest = before[:-1].rstrip()
            literal = re.search(r"(?<![\w.])(" + NUMBER + r")$", rest)
            if literal is None:
                return True
            if rest[: literal.start()].rstrip().endswith("*"):
                return True
        if after.startswith("*") and not after.startswith(("**", "*=")):
            rest = after[1:].lstrip()
            literal = re.match(r"(" + NUMBER + r")(?![\w.(])", rest)
            if literal is None:
                return True
            if rest[literal.end() :].lstrip().startswith("*"):
                return True
    return False


def _call_text(code: str, opening: int) -> str:
    """The text of the call whose `(` is at `opening`, to its matching `)` or the end of the line."""
    depth = 0
    for index in range(opening, len(code)):
        if code[index] == "(":
            depth += 1
        elif code[index] == ")":
            depth -= 1
            if depth == 0:
                return code[opening : index + 1]
    return code[opening:]


def kinds_of(code: str, size: re.Pattern[str]) -> set[str]:
    """The kinds of line `code`, one line stripped of comments and strings, is."""
    found: set[str] = set()
    if EVEN.search(code):
        found.add("even")
    has_size = size.search(code) is not None
    if has_size and ALIAS_DECLARED.match(code):
        found.add("alias")
        return found
    divided = re.compile(r"/\s*\(?\s*(?:" + size.pattern + r"|" + LITERAL_SIZE + r")")
    if divided.search(code) and FLOORED.search(code):
        found.add("divide")
    if re.search(r"%\s*\(?\s*(?:" + size.pattern + r")", code):
        found.add("divide")
    if re.search(r"\bint\([^()]*\)\s*/\s*\(?\s*(?:" + size.pattern + r")", code):
        found.add("divide")
    for call in SNAPPING.finditer(code):
        arguments = _call_text(code, call.end() - 1)
        if size.search(arguments) or re.search(r",\s*" + LITERAL_SIZE, arguments):
            found.add("divide")
    if has_size and _multiplies(code, size):
        found.add("multiply")
    return found


def alias_names(source: Path) -> set[str]:
    """The names under `source` that hold a copy of the size (`const TILE := float(Tuning.TILE_SIZE)`), and the
    names of what copies those in turn (`const TILE := BuildingShadows.TILE`)."""
    declared: list[tuple[str, str]] = []
    for path in source.rglob("*.gd"):
        for raw in path.read_text(encoding="utf-8").splitlines():
            code = strip_code(raw)
            found = ALIAS_DECLARED.match(code) if not code[:1].isspace() else None
            if found:
                declared.append((found.group(1), found.group(2)))
    names = {"TILE_SIZE"}
    grown = True
    while grown:
        grown = False
        for name, of in declared:
            if of in names and name not in names:
                names.add(name)
                grown = True
    return names - {"TILE_SIZE"}


def scan(root: Path) -> list[str]:
    """Every failure, as `path:line: message`, for the tree at `root`."""
    source = root / "src"
    if not (root / GRID_FILES[0]).is_file():
        # A checkout with no tile grid (a fixture of the doc lint) has no grid to go round.
        return []
    size = size_pattern(alias_names(source))
    failures: list[str] = []
    seen_allowed: set[tuple[str, str, str]] = set()
    seen_later: set[tuple[str, str, str]] = set()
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
            for kind in sorted(kinds_of(code, size)):
                site = (rel, inside, kind)
                if site in ALLOWED:
                    seen_allowed.add(site)
                elif site in LATER:
                    seen_later.add(site)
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
    for site in sorted(set(LATER) - seen_later):
        failures.append(
            f"{site[0]}: {site[1] or 'the file'} no longer holds a {site[2]} line; "
            "take it out of LATER in tools/check_tile_arithmetic.py"
        )
    for rel in sorted(set(STILL_TO_DO) - seen_todo):
        failures.append(f"{rel}: no longer holds a line; take it out of STILL_TO_DO in tools/check_tile_arithmetic.py")
    return failures


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_tile_arithmetic.py",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        description=(__doc__ or "").replace("%", "%%"),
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
