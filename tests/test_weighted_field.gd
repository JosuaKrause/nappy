extends RefCounted
## `WeightedField` (`src/dev/weighted_field.gd`), the sweep `RouteRigPlanner` plans a walk over, on a
## hand-drawn grid of its own: the cost of a step onto each tile, a wall with a gap, blocked tiles
## and tiles that cost more (`extra`), so the cheapest way to a tile is not the shortest. No map and
## no city, since the sweep is handed its grid.

const WIDTH := 24
const HEIGHT := 16
## Above the dearest step this grid has: a road tile (9) with a door's reach on it (128).
const RING := 138
const NOWHERE := Vector2i(-1, -1)

func run(t: TestRunner) -> void:
	var field := _field()
	var blocked := _blocked()
	var extra := _extra()
	_test_every_cost_is_the_cheapest_way_there(t, field, blocked, extra)
	_test_stopping_at_a_target_settles_every_tile_up_to_it(t, field, blocked, extra)
	_test_a_sweep_that_starts_nowhere_reaches_nothing(t, field)

## The grid: every tile ground, a wall down column 10 but for a gap at its two last rows, and a road
## row (a step onto it costs 9) across the top.
func _field() -> WeightedField:
	var walkable := PackedByteArray()
	walkable.resize(WIDTH * HEIGHT)
	walkable.fill(1)
	var steps := PackedInt32Array()
	steps.resize(WIDTH * HEIGHT)
	steps.fill(1)
	for y in HEIGHT - 2:
		walkable[y * WIDTH + 10] = 0
	for x in WIDTH:
		steps[3 * WIDTH + x] = 9
	return WeightedField.new(WIDTH, HEIGHT, walkable, steps, RING)

func _blocked() -> Dictionary:
	return {Vector2i(2, 5): true, Vector2i(3, 5): true, Vector2i(4, 5): true,
			Vector2i(15, 8): true, Vector2i(15, 9): true}

## Tiles a step onto costs more: a body's clearance (64) and a door's reach (128), as the planner
## charges them, and one off the grid, which the sweep leaves alone.
func _extra() -> Dictionary:
	return {Vector2i(6, 6): 64, Vector2i(7, 6): 64, Vector2i(8, 6): 128, Vector2i(18, 4): 128,
			Vector2i(18, 5): 64, Vector2i(-3, 4): 64}

func _index(tile: Vector2i) -> int:
	return tile.y * WIDTH + tile.x

## A step onto a tile costs what the tile says, so the way to the other side of the wall goes round
## by its gap, and a tile that costs 128 to step onto is gone round where a way round is cheaper.
func _test_every_cost_is_the_cheapest_way_there(t: TestRunner, field: WeightedField,
		blocked: Dictionary, extra: Dictionary) -> void:
	var from := Vector2i(0, 8)
	var swept := field.sweep(from, blocked, extra, NOWHERE)
	t.check(swept[_index(from)] == 0 and swept[_index(Vector2i(4, 8))] == 4,
			"the start costs nothing and four plain steps cost four")
	t.check(swept[_index(Vector2i(2, 5))] == CityMap.BLOCKED,
			"a blocked tile is blocked")
	# From (0,8) to (12,8): across the wall's gap at row 14, 6 rows down and 6 back up, 12 across.
	t.check(swept[_index(Vector2i(12, 8))] == 12 + 2 * 6,
			"the far side of the wall costs the way round by its gap (%d)"
			% swept[_index(Vector2i(12, 8))])
	var door := Vector2i(8, 6)
	var nearest := INF
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		nearest = minf(nearest, swept[_index(door + step)])
	t.check(swept[_index(door)] == nearest + 1 + 128,
			"a tile whose step costs 128 more costs that on top of its cheapest neighbour (%d, %d)"
			% [swept[_index(door)], nearest])

## **Stopping at a target gives the whole sweep's answer where it counts**: the target's cost and
## every tile as near as it are what a full sweep says, so the walk back from the target reads the
## same tiles. Asked of every tile of the grid as the target, from two starts.
func _test_stopping_at_a_target_settles_every_tile_up_to_it(t: TestRunner, field: WeightedField,
		blocked: Dictionary, extra: Dictionary) -> void:
	var stopped_short := 0
	for from: Vector2i in [Vector2i(0, 8), Vector2i(22, 1)]:
		var full := field.sweep(from, blocked, extra, NOWHERE)
		var first_wrong := ""
		for y in HEIGHT:
			for x in WIDTH:
				var target := Vector2i(x, y)
				var early := field.sweep(from, blocked, extra, target)
				var reached := full[_index(target)]
				if reached < 0:
					if early != full:
						first_wrong = "unreached %s from %s" % [target, from]
					continue
				var unsettled := false
				for i in WIDTH * HEIGHT:
					if full[i] >= 0 and full[i] <= reached and early[i] != full[i]:
						unsettled = true
					if full[i] >= 0 and early[i] < 0:
						stopped_short += 1
				if unsettled and first_wrong == "":
					first_wrong = "%s from %s" % [target, from]
		t.check(first_wrong == "",
				("from %s, stopping at any tile gives the full sweep's cost to it and to every tile "
				+ "as near (first wrong: %s)") % [from, first_wrong])
	t.check(stopped_short > 0, "and the sweep does stop early, leaving tiles it was not asked for")

func _test_a_sweep_that_starts_nowhere_reaches_nothing(t: TestRunner, field: WeightedField) -> void:
	var off := field.sweep(Vector2i(-2, 3), {}, {}, NOWHERE)
	var wall := field.sweep(Vector2i(10, 0), {}, {}, NOWHERE)
	var reached := 0
	for i in WIDTH * HEIGHT:
		if off[i] >= 0 or wall[i] >= 0:
			reached += 1
	t.check(reached == 0, "a start off the grid or on ground that is not ground reaches nothing")
