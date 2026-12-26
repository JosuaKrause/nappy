"""Sorts every read of `Tuning.TILE_SIZE` under `src/` by what it asks.

    python3 -I sort_reads.py tile_size_reads.txt [--list KIND]

`tile_size_reads.txt` is `rg -n 'TILE_SIZE' src` of main. The rules below are patterns on the line; a line no
pattern knows is a plain length. Prints the count of each kind and of its files, or the lines of one kind.
"""

import re
import sys
from collections import Counter, defaultdict

RULES = [
    ("comment", r"^\s*#"),
    ("tuning", r"^const (TILE_SIZE|WALL_SHIELD_DEPTH|THIN_WALL_SHIELD_DEPTH|BUMP_STEP_ASIDE)"),
    # a tile's index from a place, or a place from a tile's index, worked out by hand
    ("index", r"floori\(.*/ (float\()?Tuning\.TILE_SIZE"),
    ("index", r"float\((band|tile) \* Tuning\.TILE_SIZE"),
    ("index", r"/ (float\()?Tuning\.TILE_SIZE\)*\)?\.floor\(\)"),
    ("index", r"\+ 0\.5\) \* (float\()?Tuning\.TILE_SIZE"),
    ("index", r"(position|size|end|\.x|\.y)\)* \* (float\()?Tuning\.TILE_SIZE"),
    ("index", r"(get_center\(\)|box_middle\([^)]*\)|size_in_tiles\(\)\.[xy]|Vector2\(_size\)|Vector2\(tile\)|float\(tile\.[xy][^)]*\)|cell|\(tile \*|band \*|tile \*|strip\.[a-z.]+\)) \* (float\()?(Tuning\.)?(TILE_SIZE|tile)"),
    ("index", r"fposmod\(coordinate"),
    ("index", r"- into\) \* Tuning\.TILE_SIZE"),
    # how many tiles cover a reach
    ("span", r"ceili?\(.*/ (float\()?Tuning\.TILE_SIZE"),
    ("span", r"roundi\(.*/ (float\()?Tuning\.TILE_SIZE"),
    ("span", r"int\(\(.*/ Tuning\.TILE_SIZE\)"),
]
BY_FILE = {
    "src/city/street_section.gd": "street",
    "src/city/street_lattice.gd": "street",
    "src/interior/interior_tileset.gd": "interior",
    "src/interior/interior_scene.gd": "interior",
    "src/interior/interior_map_plan.gd": "interior",
    "src/visuals/ground_layers.gd": "picture",
    "src/city/building.gd": "picture",
    "src/city/building_facade.gd": "picture",
    "src/city/building_shadows.gd": "picture",
    "src/city/roof_shadows.gd": "picture",
    "src/city/roof_silhouettes.gd": "picture",
    "src/city/shade_area.gd": "picture",
    "src/city/sea_wall_splash.gd": "picture",
    "src/city/south_water_tile.gd": "picture",
    "src/city/scenery_water.gd": "picture",
    "src/city/scenery_ground.gd": "picture",
    "src/city/quay_rail.gd": "picture",
    "src/city/city_fronts.gd": "picture",
    "src/city/city_decals.gd": "picture",
}
# Read one by one: (file, line) to kind.
BY_HAND = {
    ("src/world/navigator.gd", 200): "span",
    ("src/world/world_map.gd", 93): "index", ("src/world/world_map.gd", 94): "index",
    ("src/world/world_map.gd", 98): "index", ("src/world/world_map.gd", 108): "index",
    ("src/world/world_map.gd", 109): "index", ("src/world/world_map.gd", 243): "index",
    ("src/world/world_map.gd", 324): "index", ("src/world/world_map.gd", 371): "index",
    ("src/ground_shape.gd", 139): "index", ("src/world/give_way.gd", 92): "span",
    ("src/world/give_way.gd", 128): "span", ("src/city/city.gd", 746): "span",
    ("src/city/city_map.gd", 1273): "index", ("src/routes/park_closure.gd", 103): "index",
    ("src/events/simulation/way_on.gd", 408): "index", ("src/dev/debug_layers.gd", 385): "index",
    ("src/city/city_edge.gd", 158): "along", ("src/city/city_edge.gd", 180): "along",
    ("src/city/city_edge.gd", 182): "along", ("src/city/city.gd", 1121): "along",
    ("src/city/city.gd", 1144): "along", ("src/city/city.gd", 1735): "along",
    ("src/city/city.gd", 1815): "picture", ("src/day/escape_walk_in.gd", 38): "along",
    ("src/day/escape_walk_in.gd", 41): "along", ("src/crowd/car_strategy.gd", 1053): "along",
    ("src/crowd/car_strategy.gd", 1072): "along", ("src/crowd/car_strategy.gd", 1043): "along",
    ("src/crowd/car_free_start.gd", 51): "along", ("src/events/model/mark_reach.gd", 34): "along",
    ("src/routes/seal_planner.gd", 1385): "along", ("src/routes/seal_planner.gd", 1457): "along",
    ("src/resistance/resistance_director.gd", 2111): "along",
    ("src/dev/dev_rig.gd", 168): "along", ("src/city/city_map.gd", 1462): "across",
    ("src/city/city_map.gd", 1625): "along", ("src/routes/route_cells.gd", 94): "index",
    ("src/player/hints/far_sidewalk.gd", 13): "across", ("src/events/model/event_scheduler.gd", 324): "across",
    ("src/events/model/event_scheduler.gd", 521): "across", ("src/events/model/event_scheduler.gd", 523): "across",
    ("src/events/data/event_def.gd", 2084): "across", ("src/events/simulation/walk_siting.gd", 115): "across",
    ("src/events/simulation/event_spawner.gd", 429): "across", ("src/routes/tutorial_route.gd", 395): "across",
    ("src/routes/tutorial_route.gd", 396): "across", ("src/city/traffic_light.gd", 115): "across",
    ("src/city/traffic_light.gd", 119): "index", ("src/crowd/lane_mover.gd", 43): "span",
    ("src/crowd/lane_mover.gd", 966): "index", ("src/crowd/lane_mover.gd", 1147): "index",
    ("src/crowd/car_strategy.gd", 988): "index", ("src/crowd/car_strategy.gd", 1016): "across",
    ("src/crowd/lane_strategy.gd", 279): "across", ("src/crowd/walker_strategy.gd", 703): "across",
    ("src/crowd/walker_strategy.gd", 729): "across", ("src/events/simulation/way_on.gd", 47): "across",
    ("src/events/simulation/way_on.gd", 386): "across", ("src/crowd/car_turn.gd", 242): "index",
    ("src/city/street_trees.gd", 297): "span", ("src/events/model/walk_ground.gd", 137): "index",
    ("src/events/model/walk_ground.gd", 138): "index", ("src/resistance/happenings.gd", 571): "index",
    ("src/resistance/station_way.gd", 94): "index", ("src/resistance/happenings.gd", 657): "span",
    ("src/resistance/resistance_director.gd", 2675): "span", ("src/resistance/resistance_director.gd", 1166): "span",
    ("src/resistance/resistance_director.gd", 1220): "span", ("src/events/simulation/pending_warning.gd", 307): "along",
    ("src/events/simulation/way_on.gd", 507): "along", ("src/events/simulation/way_on.gd", 508): "along",
    ("src/events/simulation/event_director.gd", 2119): "along", ("src/player/hints/her_way.gd", 16): "along",
    ("src/routes/tutorial_route.gd", 417): "along", ("src/resistance/resistance_director.gd", 1207): "along",
    ("src/resistance/resistance_director.gd", 2740): "along", ("src/events/model/way_confirmation.gd", 48): "along",
    ("src/ui/danger_edge.gd", 266): "length", ("src/ui/home_arrow.gd", 131): "length",
    ("src/dev/scene_recipe_draft.gd", 106): "picture", ("src/routes/region_planner.gd", 711): "length",
}
MEANS = {
    "comment": "in a comment",
    "tuning": "the number and three lengths set from it",
    "street": "the lattice's and the section's own answers in px",
    "index": "a tile from a place or a place from a tile, worked out by hand",
    "across": "a width or a place across a street, said in tiles",
    "along": "so many tiles along a block or outside the city, as a length",
    "span": "how many tiles cover a reach",
    "length": "a plain length of 32 px or a part of it",
    "picture": "the size of a picture or of a cell that is drawn",
    "interior": "the building's own grid",
}


def kind_of(path, number, code):
    if code.lstrip().startswith("#") or re.search(r"^\s*##", code):
        return "comment"
    if (path, number) in BY_HAND:
        return BY_HAND[(path, number)]
    if path in BY_FILE:
        return BY_FILE[path]
    if path == "src/autoload/tuning.gd":
        return "tuning"
    for kind, pattern in RULES:
        if re.search(pattern, code):
            return kind
    return "length"


def main():
    wanted = sys.argv[sys.argv.index("--list") + 1] if "--list" in sys.argv else None
    counts, files = Counter(), defaultdict(set)
    for line in open(sys.argv[1], encoding="utf-8"):
        path, number, code = line.rstrip("\n").split(":", 2)
        kind = kind_of(path, int(number), code)
        counts[kind] += 1
        files[kind].add(path)
        if kind == wanted:
            print(f"{path}:{number}:{code.strip()[:150]}")
    if wanted is None:
        for kind in MEANS:
            print(f"{kind:9} {counts[kind]:4} reads in {len(files[kind]):3} files: {MEANS[kind]}")
        print(f"{'all':9} {sum(counts.values()):4}")


main()
