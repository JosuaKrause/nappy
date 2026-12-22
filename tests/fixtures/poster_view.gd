extends RefCounted
## What the posters look like from the routes she walks: read by `tests/probes/merry_elk_poster_density.gd` (the
## density measurement) and `tests/probes/cozy_raven_food_cart_density.gd`.
##
## Walks every route of every branch of the day's route tree cell by cell. The screen at a cell is
## the `Tuning.VIEW_HALF_EXTENT` box around it, and the sheets in view are the intact ones inside, both of a
## place pasted two high.
## A sheet is *underfoot* when its front tile (the sidewalk tile she must stand on to push it
## down) is one of the route's own tiles: the only sheets she can tear by accident.

## The front of a sheet no push reaches: no tile of any city.
const _OUT_OF_REACH := Vector2i(-1, -1)

## Whether the place before `tile` shows a second sheet over its first today. Asked of the walls' own rule, a private
## one: the game hands the answer to the fronts alone, and the state holds the lower sheets alone.
static func _is_two_high(walls: PosterWalls, tile: Vector2i) -> bool:
	if not walls._by_tile.has(tile):
		return false
	var at: Vector2i = walls._by_tile[tile]
	return walls._is_two_high(walls._walls[at.x], at.y)

## `{"cells", "with_sheet", "view_sum", "routes", "underfoot", "minutes"}`: route cells walked, those with a
## sheet in view, the sum of sheets in view over all cells, then per route the distinct sheets
## seen, the distinct sheets underfoot and the minutes its walk takes at `Tuning.WALK_SPEED`. `run` is the one the city stands in, whose posters
## are the sheets on the walls.
static func walk(city: City, run: RunState, map: CityMap) -> Dictionary:
	var fronts: Array[Vector2i] = []
	var sheets: Array[Vector2] = []
	var walls := RunCity.poster_walls(city)
	for tile: Vector2i in run.posters().cells():
		if run.posters().has_intact_sheet(tile):
			fronts.append(tile)
			sheets.append(map.tile_to_world(tile) + Vector2(0, -Tuning.TILE_SIZE * 0.5))
			if _is_two_high(walls, tile):
				fronts.append(_OUT_OF_REACH)
				sheets.append(sheets[-1])
	var found := {"cells": 0, "with_sheet": 0, "view_sum": 0, "routes": [], "underfoot": [],
			"minutes": []}
	var tree := city.streets().route_tree()
	if tree == null:
		return found
	for branch in tree.branches():
		for route in branch.routes:
			var seen := {}
			var under := {}
			var length := 0.0
			var last := Vector2.INF
			for cell: Vector2i in route:
				var ground := map.route_cells().rect_of(cell)
				var at := map.tile_to_world(ground.position + Vector2i.ONE)
				length += last.distance_to(at) if last.is_finite() else 0.0
				last = at
				var here := 0
				for i in sheets.size():
					var d := (sheets[i] - at).abs()
					if d.x <= Tuning.VIEW_HALF_EXTENT.x and d.y <= Tuning.VIEW_HALF_EXTENT.y:
						here += 1
						seen[i] = true
					if ground.has_point(fronts[i]):
						under[i] = true
				found["cells"] += 1
				found["with_sheet"] += 1 if here > 0 else 0
				found["view_sum"] += here
			(found["routes"] as Array).append(seen.size())
			(found["underfoot"] as Array).append(under.size())
			(found["minutes"] as Array).append(length / Tuning.WALK_SPEED / 60.0)
	return found
