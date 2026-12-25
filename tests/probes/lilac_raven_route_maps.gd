extends RefCounted
## A map of one day's routes and curb tint, drawn from the models with no scene (lilac-raven, no route
## goes through an alley): streets gray, alleys brown, calm ground green, the route's yellow on the
## curbs, each branch's route in purple, a red box round an alley a route runs through, her door
## white. Env: `PIC` as `seed:day,seed:day,...`, `PIC_OUT` (a folder; empty prints only), `PIC_TAG`.
## Not a suite:
##
##     PIC=4400:3 PIC_OUT=/some/folder PIC_TAG=here tools/test.sh probes/lilac_raven_route_maps.gd

const SCALE := 5

static func _is_alley(map: CityMap, tile: Vector2i) -> bool:
	return map.alley_at(tile).has_area() and map.tile_at(tile) == GameEnums.TileType.ALLEY

static func _ground(type: GameEnums.TileType) -> Color:
	match type:
		GameEnums.TileType.ROAD, GameEnums.TileType.CROSSING:
			return Color(0.30, 0.30, 0.33)
		GameEnums.TileType.ALLEY:
			return Color(0.55, 0.36, 0.22)
		GameEnums.TileType.BUILDING:
			return Color(0.13, 0.13, 0.15)
	if Tile.is_calm(type):
		return Color(0.28, 0.48, 0.30)
	return Color(0.55, 0.55, 0.57)

static func _line(image: Image, a: Vector2, b: Vector2, colour: Color, width: int) -> void:
	var steps := int(a.distance_to(b)) + 1
	for i in steps + 1:
		var at := a.lerp(b, float(i) / steps)
		image.fill_rect(Rect2i(int(at.x) - width / 2, int(at.y) - width / 2, width, width), colour)

func run(t: TestRunner) -> void:
	var made := 0
	for pair in OS.get_environment("PIC").split(",", false):
		var seed_value := int(pair.get_slice(":", 0))
		var wanted := int(pair.get_slice(":", 1))
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var walks := TutorialWalks.on(map)
		var fenced := Vector2i(-1, -1)
		var fenced_act := 0
		for day in range(1, wanted + 1):
			var spec := DaySpec.for_day(day)
			var walked := walks.route_for(spec.tutorial_walk())
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.set_spent_calm([] as Array[Vector2i])
			map.set_fenced_park_state(fenced, fenced_act, Tuning.act_for_day(day))
			map.repaint(state)
			fenced = map.fenced_park_block()
			fenced_act = map.fenced_park_act()
			if day != wanted:
				continue
			var tree := RouteTree.for_day(map, day, walked)
			var size := map.size_in_tiles()
			var image := Image.create(size.x * SCALE, size.y * SCALE, false, Image.FORMAT_RGB8)
			for y in size.y:
				for x in size.x:
					var tile := Vector2i(x, y)
					var colour := _ground(map.tile_at(tile))
					if map.tile_at(tile) == GameEnums.TileType.SIDEWALK and tree.marks_the_kerb_at(tile):
						for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
							var next: GameEnums.TileType = map.tile_at(tile + step)
							if next == GameEnums.TileType.ROAD or next == GameEnums.TileType.CROSSING:
								colour = Color(1.0, 0.86, 0.1)
					image.fill_rect(Rect2i(x * SCALE, y * SCALE, SCALE, SCALE), colour)
			var alleys := {}
			var cells := map.route_cells()
			for branch in tree.branches():
				for route: Array in branch.routes:
					var last := Vector2.INF
					for cell: Vector2i in route:
						var rect := cells.rect_of(cell)
						var middle := (Vector2(rect.position) + Vector2(rect.size) / 2.0) * SCALE
						if last != Vector2.INF:
							_line(image, last, middle, Color(0.75, 0.3, 0.95), 2)
						last = middle
						if _is_alley(map, rect.position):
							alleys[map.alley_at(rect.position)] = true
			for rect: Rect2i in alleys:
				var box := Rect2i(rect.position * SCALE, rect.size * SCALE).grow(6)
				for edge: Array in [[box.position, Vector2i(box.end.x, box.position.y)],
						[Vector2i(box.position.x, box.end.y), box.end],
						[box.position, Vector2i(box.position.x, box.end.y)],
						[Vector2i(box.end.x, box.position.y), box.end]]:
					_line(image, Vector2(edge[0]), Vector2(edge[1]), Color(1.0, 0.1, 0.1), 3)
			var home := map.home_tile()
			image.fill_rect(Rect2i(home * SCALE, Vector2i(SCALE, SCALE)).grow(4), Color.WHITE)
			print("P|%d|%d|alleys on routes %d|%s|size %s" % [seed_value, day, alleys.size(),
					str(alleys.keys()), str(image.get_size())])
			var out := OS.get_environment("PIC_OUT")
			if out != "":
				image.save_png("%s/%d-day%d-%s.png" % [out, seed_value, day, OS.get_environment("PIC_TAG")])
			made += 1
	t.check(made > 0, "maps drawn (%d)" % made)
