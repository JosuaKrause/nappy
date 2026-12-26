"""The layer map `tools/check_layers.py` holds the game's code to, as data.

The layers are designing-classes's "Code is designed by layer" (minty-quail's: data and configuration,
the domain model, the world, simulation, run flow, observers), with the screen's own view beside the
observers and the composition root at the top. A layer may name only what is on its own layer or
below, and the observers and the view, which stand at one level, name neither the other (the
player's, inbox #904 in freckled-moose);
the world and simulation layers are also handed what they read rather than fetching it through a
group, an autoload or a static holding state.

Every file under `src/` is in exactly one layer: its own entry in `FILES`, or else its folder's
in `FOLDERS` (the nearest folder that has one). A file in neither fails the check, so a new folder
is placed in a layer the day it appears.

`EXCEPTIONS` lists, by file and by what it names or fetches, every place that breaks the map on
`main` today. No break stands; one that has to is listed here with its reason and declared in
designing-classes with the same reason, in the pull request that adds it. A new break fails the
check, and so does a listed one that is gone, so the pull request that fixes one deletes its line.
"""

from __future__ import annotations

from dataclasses import dataclass

# Lowest first. Each names only its own layer and those before it (siblings aside, below).
LAYERS: tuple[str, ...] = ("data", "model", "world", "simulation", "flow", "observers", "view", "root")

# Layers at one level: both sit on top of the run flow and the simulation and read from below, and
# neither may name the other.
SIBLINGS: tuple[tuple[str, ...], ...] = (("observers", "view"),)

LAYER_TEXT: dict[str, str] = {
    "data": "data and configuration: the catalogue, the balance numbers, the run's configuration, the specs, the "
    "on-screen texts, the art's pages and the value types the rows are written in",
    "model": "the domain model: pure state and plans with no scene of their own -- the map and its interface "
    "(WorldMap and its records), its generation, the routes, the closures, the run's sub-states, the building's plan",
    "world": "the world: the navigator, passability, the draw layers, the screen cover, what the world can "
    "see and the box the camera draws, and the scene nodes that draw the world's own ground and furniture "
    "(the map interface and its records are the model's) and the rim a body draws round itself",
    "simulation": "simulation: everything that moves or happens -- her, the baby, the crowd, the events and "
    "their behaviours and looks, the resistance -- and the drawing of each, which it composes",
    "flow": "run flow: a day started and finished from its spec, the screens' order",
    "observers": "observers (a sibling of the view): the run log, GoatCounter, the save and the developer's "
    "readouts, which only listen",
    "view": "the view (a sibling of the observers): the screen's own furniture -- the HUD, the screens, the "
    "badges, the halo's lighting, the controls",
    "root": "the composition root and the rigs: main, which builds every layer and hands each what it needs, "
    "and the developer's rigs that drive the game from outside",
}

# The layers that are handed what they read: a group lookup, an autoload or a stateful static
# read there is a fetch.
HANDED: tuple[str, ...] = ("world", "simulation")

FOLDERS: dict[str, str] = {
    "src/autoload": "observers",
    "src/city": "world",
    "src/crowd": "simulation",
    "src/day": "flow",
    "src/dev": "root",
    # events: the rows and the specs they are written in are data, in their own folder.
    "src/events/data": "data",
    # events: the day's plans and everything that builds them -- the scheduler, the draws, the
    # locations, the grounds, the street rules, the plan -- are the model, in their own folder.
    "src/events/model": "model",
    # events: the live event and what runs it -- the manager, the spawner, streaming, the director,
    # the warnings, the behaviours and the looks -- are the simulation, in their own folder. A file put
    # directly in src/events is in no layer.
    "src/events/simulation": "simulation",
    "src/finale": "model",
    "src/interior": "world",
    "src/player": "simulation",
    "src/resistance": "simulation",
    "src/routes": "model",
    "src/run": "model",
    "src/telemetry": "observers",
    "src/ui": "view",
    "src/visuals": "data",
    "src/world": "world",
}

# Where a folder mixes layers, the files that are not its folder's.
FILES: dict[str, str] = {
    # src/ itself has no folder layer: each file is placed.
    "src/build_info.gd": "data",
    "src/drawn_frame.gd": "observers",  # the run log's screen and the rigs wait on it; it only listens
    "src/field.gd": "data",
    "src/frame_timing.gd": "data",
    "src/game_enums.gd": "data",
    "src/ground_shape.gd": "data",
    "src/her_ground.gd": "data",
    "src/tile_axis.gd": "data",
    "src/tile_grid.gd": "data",
    "src/main.gd": "root",
    "src/simulation_builder.gd": "root",
    "src/offscreen.gd": "data",
    "src/palette.gd": "data",
    "src/run_config.gd": "data",
    "src/run_trace.gd": "model",
    # an order drawn from names: a function of texts alone
    "src/seeded_order.gd": "data",
    "src/sprites.gd": "world",
    "src/ground_rule.gd": "data",
    "src/unshortened_ground.gd": "data",
    "src/vehicle_footprint.gd": "data",
    "src/vehicle_there.gd": "data",
    "src/vehicle_touch.gd": "data",
    "src/web_display.gd": "view",
    # autoload: the balance numbers are data, the signals are the model, and so is what a sitting
    # keeps across a scene reload, which the view and the observers are handed.
    "src/autoload/tuning.gd": "data",
    "src/autoload/event_bus.gd": "model",
    "src/autoload/sitting.gd": "model",
    # city: the map, its generation and its run-scoped state are the model; the scene and its
    # furniture (the folder's own layer) are the world; the ways out of the city are data, since
    # the texts and the day's spec are keyed on them. A tree's pictures and the ground its trunk
    # takes are data, which the street trees' planner and the prop that draws a tree both read. A
    # tag's look is a value the walls hand the fronts, data; the run's list of the tags' places and
    # the count that stands them are the model.
    "src/city/block_layout.gd": "model",
    "src/city/block_plan.gd": "model",
    "src/city/city_exit.gd": "data",
    # the city's fixtures, the street trees and the crossings' lamps, laid once from the finished map and held by it
    "src/city/city_fixtures.gd": "model",
    "src/city/city_generator.gd": "model",
    # which pictures the fire in each part of a front is and where they stand on it: names and sizes alone
    "src/city/kit_fire.gd": "data",
    # which picture each part of a front is and where it stands on the wall: names and sizes alone
    "src/city/city_kit.gd": "data",
    "src/city/wall_fall.gd": "data",
    "src/city/fall_places.gd": "model",
    "src/city/window_deal.gd": "model",
    # what moves in a house's room and when: the deal's own objects, with no scene
    "src/city/room_mover.gd": "model",
    "src/city/light_turns.gd": "model",
    "src/city/room_moves.gd": "data",  # what can move behind a window, picture by picture: names, turns and places
    "src/city/window_rooms.gd": "data",  # the kinds of room behind a window, each look two of the kit's pictures
    "src/city/city_map.gd": "model",
    "src/city/city_state.gd": "model",
    # how many windows have cooling machines, and which cages: shares over the parts' names
    "src/city/cooling_machines.gd": "data",
    "src/city/fixture.gd": "data",
    "src/city/fixture_kinds.gd": "data",
    "src/city/ground_kit.gd": "data",
    # how a front is divided into bays and floors is a value every reader of a front is handed, data
    "src/city/front_grid.gd": "data",
    # places along the fronts, windows or doors, handed by the fronts to the seals' planner: points and a question
    "src/city/front_places.gd": "data",
    "src/city/garbage_sacks.gd": "model",
    "src/city/taken_ground.gd": "model",
    "src/city/chalk_marks.gd": "model",  # where a chalk mark may stand, read off the map
    "src/city/trash_kit.gd": "data",
    "src/city/graffiti.gd": "model",
    "src/city/graffiti_look.gd": "data",
    "src/city/graffiti_places.gd": "model",
    "src/city/held_streets.gd": "model",
    "src/city/park_layout.gd": "model",
    # what stands in a park and where, held by the map beside the layout it is laid by
    "src/city/park_furniture.gd": "model",
    "src/city/playground.gd": "model",
    # the ground a bench takes, and which picture each thing of a park is: names and sizes alone
    "src/city/park_seat.gd": "data",
    "src/city/park_bin.gd": "data",
    "src/city/park_things.gd": "data",
    "src/city/park_paths.gd": "model",
    "src/city/ground_tiles.gd": "model",
    "src/city/litter.gd": "model",
    "src/city/marble_bag.gd": "model",
    "src/city/pelican_state.gd": "model",
    "src/city/poster_state.gd": "model",
    "src/city/tile.gd": "model",
    "src/city/tutorial_ground.gd": "model",
    "src/city/traffic_signals.gd": "model",
    "src/city/shut_lanes.gd": "data",
    "src/city/street_fixture_plan.gd": "model",
    # one sidewalk of one street between two crossings, in px: a value over the lattice
    "src/city/street_side.gd": "data",
    # which sides have a spot for the things with a body, and what each holds: a placer over the map
    "src/city/street_spots.gd": "model",
    "src/city/street_lane.gd": "data",
    "src/city/city_sizes.gd": "data",
    "src/city/street_lattice.gd": "data",
    "src/city/street_section.gd": "data",
    "src/city/street_trees.gd": "model",
    "src/city/street_layout.gd": "model",
    "src/city/through_roads.gd": "model",
    "src/city/tree_pictures.gd": "data",
    "src/city/blackout.gd": "simulation",
    "src/city/poster_walls.gd": "simulation",
    "src/city/recipe_city_builder.gd": "root",
    "src/city/recipe_city_context.gd": "root",
    # crowd: the lanes' geometry is a function of the map and the lane numbers, so the generation and
    # the street trees that plan on it name it from the model.
    "src/crowd/crowd_lanes.gd": "model",
    # day: the spec is data, the loss rules are the model, the controller (the folder's) is flow.
    "src/day/day_spec.gd": "data",
    "src/day/loss_cause.gd": "model",
    # dev: the flag parser is configuration; the readouts observe; the rest are rigs.
    "src/dev/dev_flags.gd": "data",
    "src/dev/debug_layers.gd": "observers",
    "src/dev/debug_mode_note.gd": "observers",
    "src/dev/debug_readout.gd": "observers",
    "src/dev/event_route_lines.gd": "observers",
    "src/dev/route_lines.gd": "observers",
    # interior: the plan and its tiles are the model; the tileset and the scene are the world.
    "src/interior/interior_map.gd": "model",
    "src/interior/interior_map_plan.gd": "model",
    "src/interior/interior_tile.gd": "model",
    # resistance: the calendar is data.
    "src/resistance/resistance_steps.gd": "data",
    # routes: the barrier and fence panels are the world's furniture.
    "src/routes/closure_marker.gd": "world",
    "src/routes/park_fence_marker.gd": "world",
    # world: the map's interface, who asks it, and the records it keeps (what stands on its ground,
    # every mover's move) are what the domain's maps implement and hold -- CityMap and the
    # building's plan extend WorldMap -- so they sit with the maps in the model. The map's separation
    # pass is the geometry over its list of moves, which the map holds and which reads only that list.
    "src/world/blocked_layer.gd": "model",
    "src/world/driven_way.gd": "model",
    "src/world/move_proposal.gd": "model",
    "src/world/mover.gd": "model",
    "src/world/proposed_moves.gd": "model",
    "src/world/road_share.gd": "model",
    "src/world/separation_pass.gd": "model",
    "src/world/world_map.gd": "model",
    # run: the day's director, the screens' flow and an authored scene's ask are flow.
    "src/run/authored_scene.gd": "flow",
    "src/run/day_director.gd": "flow",
    "src/run/run_flow.gd": "flow",
    # visuals: the art's pages are data; the ground's picture builder names the model's tile choice and is
    # called only by the scene nodes that draw the world's ground, so it stands with them.
    "src/visuals/ground_layers.gd": "world",
    # ui: the texts are data; the frame graph is a developer's readout; the halo's rim is the drawing
    # a body composes of itself, so it stands in the world beside the excitement source that holds it;
    # the badges up at the screen edge, as the run log reads them without naming the view, are state
    # with no scene, below the observers and the view both, and the badge model extends them.
    "src/ui/edge_badges.gd": "model",
    "src/ui/entity_halo.gd": "world",
    "src/ui/source_rim.gd": "world",
    "src/ui/texts.gd": "data",
    "src/ui/frame_graph.gd": "observers",
}

# An autoload read as constants is data, not a fetch.
CONSTANT_AUTOLOADS: dict[str, str] = {
    "Tuning": "the shared balance numbers, read as constants and pure functions of them",
}

# A `static var` that holds no state: a table or a cache that depends on nothing a caller did.
# Every other `static var` is state, and reading it from the world or simulation layers is a fetch.
STATIC_CACHES: dict[str, str] = {
    "CityMap._WALKABLE": "a lookup table built from Tile's constants",
    "CityMap._CALM": "a lookup table built from Tile's constants",
    "Mover._shared": "interned movers, each a pure function of its layers and width",
    "LaneStrategy._closed_today": "a constant mover",
    "WalkerStrategy._walker_today": "a constant mover",
    "WalkerStrategy._soft_sealed_today": "a constant mover",
    "WalkerStrategy._bodies_today": "a constant mover",
    "WalkerFigure._bodies": "picture names made from constants, never written",
    "WalkerFigure._trims": "picture names made from constants, never written",
    "WalkerFigure._shadows": "picture names made from constants, never written",
    "ResistanceSteps._all": "the calendar, built once from constants",
    "VehicleFootprint._made": "the footprints of a table of constants, each made once and never written",
    "VehicleKit._every": "the vehicles rendered from a model, a table of constants, each made once and never written",
    "VehicleKit._by_name": "the same rows by name",
    "VehicleKit._by_look_of_a_driving_one": "the same rows by the look of an event that drives",
    "BarrierKit._pieces": "a roadblock's pictures, a table of constants, each made once and never written",
    "BarrierKit._booths": "a checkpoint's booths, a table of constants, each made once and never written",
    "BarrierKit._booths_open": "the same booths with the door open",
    "BarrierKit._booms": "a boom's pictures, a table of constants, each made once and never written",
    "SidewalkFilling._every": "what fills a sidewalk, a table of constants, each made once and never written",
    "StreetFilling._every": "what shuts a whole street, a table of constants, each made once and never written",
    "StreetLoop._every": "what shuts a street and moves, a table of constants, made once and never written",
    "CraneLoad._tank": "what hangs from a crane, made once from constants and never written",
    "CraneLoad._shade": "what the same shades of the street",
    "SiteCrew._across": "the two who work at a site, made once from constants and never written",
    "SiteCrew._up": "the same two on a street running up the screen",
    "CarCrash._up": "the car crash on a street running up the screen, made once from constants and never written",
    "CarCrash._across": "the same on a street running across it",
    "EntityHalo._shared_material": "one shader material every halo shares",
    "LampShine._laid": "one material every lit lamp's glass shares",
    "LampShine._added": "one material every lit lamp's light on the ground shares",
    "EventInstance._NO_BIRDS": "an empty list, never written",
    "EventExcitement._NO_WALLS": "open ground, never written",
    "AtlasTable._baked": "the baked region table, read once from the bake's file and never written",
}


@dataclass(frozen=True)
class Exception_:
    """Breaks of the map standing on `main`, one reason for the files listed."""

    rule: str  # "names" (a higher layer's class), "group", "autoload" or "static"
    name: str  # the class, group, autoload or `Class.member` named
    reason: str
    files: tuple[str, ...]
    # Files with more than one use of the name, and how many: a file's count is one unless it is here.
    more: tuple[tuple[str, int], ...] = ()


EXCEPTIONS: tuple[Exception_, ...] = ()
