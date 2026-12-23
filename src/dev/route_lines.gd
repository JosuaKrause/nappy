class_name RouteLines
extends Node2D
## The day's planned routes, drawn as one purple polyline per route from its first cell to its calm
## area — the fifth debug layer, key `5` and `--layers 5`/`?layers=5`. See docs/TELEMETRY.md, "The
## debug view", and `RouteTree`'s own class doc for what a route is.
##
## **A sibling of `DebugLayers`, not a fourth case inside it.** `DebugReadout.show_the_world()` gates
## that class on the readout's gate and this one is gated the same way by `draw_routes()` —
## the two answer independent questions (the live geometry state a frame is actually drawing, in
## `DebugLayers`' case, against the day's own fixed plan here), so nothing beyond the on/off
## pattern is shared.
##
## **Takes a `CityMap` and a `RouteTree` rather than a whole `City`.** `DebugLayers` needs the
## live `City` because it queries entities that move every frame; this class only ever needs the
## two things `Corridor` and `TelemetryMap` already ask for, so it depends on those and nothing
## else — which is also what lets a test build one without a running city's worth of nodes.
##
## **Redrawn only when the day's tree changes, never every frame.** There is no `_process()`
## here: `DebugReadout.use_the_plan()`, which hears `RunFlow.day_planned`, calls
## `refresh(_city.streets().route_tree())` once `City.start_day()` has grown today's tree, and
## that is the only time the picture can have changed — a route tree is fixed for the whole day
## and nothing about it depends on where she is standing or what the crowd is doing.
##
## **What "the centre of a route's tile" means against a tree grown on cells.**
## `RouteTree.Branch.routes` is `Array[Array]` of `Vector2i` **cell** coordinates, not tile
## coordinates — see docs/DECISIONS.md, M69: a step on the tree is a `ReachabilityGrid` node, one
## per 4-connected component of a cell (`RouteCells`), and the grid keeps no public record of which
## specific tile of a multi-tile cell a route actually crossed (only `any_tile_of()`, one
## representative tile per node, kept for street lookups that do not care which tile answers).
## So every interior point of a drawn route here is a **cell** centre
## (`RouteTree.cell_centre()`), honouring the day's plan at the grain it is actually stored
## in rather than inventing a tile-level path the tree never committed to.
##
## **A polyline starts where the tree starts, and the doorstep is not on the tree.** "A door is
## not a route" holds at both ends (see `RouteTree`'s own class doc on the home side): a route's
## first cell is the node where it joins the home street's frontage, which can be anywhere along
## it and on either pavement. The picture used to prepend the doorstep tile and draw a connector
## to that cell — first as a straight hop, then as two axis-aligned legs — and both crossed the
## carriageway between crossings whenever the tree joined the far pavement, which read as a route
## crossing mid-block where no route cell was *(2026-09-14, the player, of exactly that picture:
## "how is this path possible? the rule is to only allow crossing at crossings never across the
## street")*. So the first point is the first cell's own centre and nothing is invented before it:
## every segment of a drawn route is either a cell-to-cell step of the tree or the calm connector.
##
## **The last point is a real tile, because it is a single, unambiguous one**: the tile of the calm
## area she steps onto from the route's own last cell, which is the cell just outside it. The area's
## edge says which (`CalmEdge.tile_inside_from()`).

## The same purple `TelemetryMap` already draws the day's corridor in on the dusk map, so the live
## overlay and the dusk picture agree on what "the corridor" looks like rather than inventing a
## second colour for the same fact.
const ROUTE_COLOUR := TelemetryMap.CORRIDOR_MARK
## `DebugLayers.LINE_WIDTH`'s own weight, so a purple route line reads at the same weight as the
## other four geometry layers when several are on together.
const LINE_WIDTH := 1.5

var _map: CityMap
var _routes: Array[PackedVector2Array] = []

func setup(map: CityMap) -> void:
	_map = map

## Sets whether the layer starts on — `5 in indices`, from `DevFlags.layers_override()`. See
## `DebugLayers.apply_initial_state()` for the same split against `1`-`3`.
func apply_initial_state(indices: Array[int]) -> void:
	visible = 5 in indices

## Rebuilds every route's own polyline from `tree` and redraws. `tree` is `null` for the whole
## escape sequence — `DayStreets.route_tree()`'s own contract, since the finale plants no tree at
## all — which this answers with an empty picture rather than an error.
func refresh(tree: RouteTree) -> void:
	_routes = _build_routes(tree)
	queue_redraw()

## Every route built by the last `refresh()`, for a test to inspect directly rather than
## re-deriving the same picture a second way.
func routes() -> Array[PackedVector2Array]:
	return _routes

func _draw() -> void:
	for route in _routes:
		if route.size() >= 2:
			draw_polyline(route, ROUTE_COLOUR, LINE_WIDTH, true)

## One polyline per route, home end first. `RouteTree.Branch.routes` runs calm-to-home (see its
## own class doc), so each is reversed and the calm tile appended — see the class doc above for
## why that is the only point not read out of the tree.
func _build_routes(tree: RouteTree) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	if not tree or not _map:
		return found
	for branch in tree.branches():
		var edge := _map.calm_edge(branch.area)
		for route: Array in branch.routes:
			if route.is_empty():
				continue
			var points := PackedVector2Array()
			var ordered := route.duplicate()
			ordered.reverse()
			for cell: Vector2i in ordered:
				points.append(tree.cell_centre(cell))
			var inside := edge.tile_inside_from(ordered[ordered.size() - 1])
			if inside.x >= 0:
				points.append(_map.tile_to_world(inside))
			found.append(points)
	return found
