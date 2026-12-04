extends RefCounted
## Measurement probe for a seal over the end cell of a route to a park (inbox #1950, part B): over
## generated cities and every day, the day's seals planned as the dawn plans them (`DayPlanner`:
## the closures, the region wall's boundary and doors, the holds, the tutorial route on the day she
## walks it and day 1's walk left open on the day after), and two counts of their bodies, each body
## with her own beside it (`EventPlan.blocking_radius()` plus `Tuning.PLAYER_BODY_RADIUS`, from
## the body to a tile's centre):
##
## - **covering the walk**: a body that covers a cell the tree carries (`RouteTree.carries_a_route()`);
##   Those standing on a street beside an end cell are counted apart as well;
## - **covering an end cell**: a body that covers a tile of the end cell of a route to a park
##   (`RouteTree.end_tiles()`, asked only where the tree answers it, so the probe runs on a tree
##   that has none and prints zero there).
##
## And per day, the streets off the walk holding a tile of an end cell (on the street or in the two
## tiles beyond either end of it) and how many of them carry no seal.
##
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/seal_end_cells.gd   (prints SEALS, PICTURES, CASE and TOTAL lines)
##
## The seeds are the 200 cities `20011 + 7907 i`, a sample no suite uses.

const CITIES := 200
const FIRST_SEED := 20011
const SEED_STEP := 7907

func run(t: TestRunner) -> void:
	var walk_by_day := {}
	var walk_beside_by_day := {}
	var ends_by_day := {}
	var precinct_by_day := {}
	var cells_by_day := {}
	var pictures := {}
	var end_streets_by_day := {}
	var unsealed_by_day := {}
	var routes := 0
	var bodies := 0
	for i in CITIES:
		var seed_value := FIRST_SEED + SEED_STEP * i
		var map := CityGenerator.generate(seed_value)
		var tutorial := TutorialRoute.on(map, map.tutorial_ground().first_walk())
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var spec := DaySpec.for_day(day)
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var walked: TutorialRoute = tutorial if spec.walks_the_tutorial() else null
			var left_open: TutorialRoute = tutorial if spec.leaves_the_tutorial_walk_open() else null
			var tree := RouteTree.for_day(map, day, walked)
			for branch in tree.branches():
				routes += branch.routes.size()
			var region := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, rng, tree, region,
					null, null)
			map.close_streets(closures)
			map.clear_day_holds()
			for closure in closures:
				map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
			var boundary := {}
			for segment in region.wall_segments():
				map.hold_segment(segment.key(), HeldStreets.Why.WALL)
				boundary[segment.key()] = true
			for segment in region.door_segments():
				map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
				boundary[segment.key()] = true
			for rect in region.walled_alleys():
				boundary[rect.position] = true
			for rect in region.door_alleys():
				boundary[rect.position] = true
			if spec.keeps_the_home_streets_clear():
				for segment in map.street_network().around_blocks(
						Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
					map.hold_segment(segment.key(), HeldStreets.Why.HOME)
			rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
			var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, boundary,
					map.held_streets(), walked, left_open, region.door_plans())
			var ends: Dictionary = tree.call("end_tiles") if tree.has_method("end_tiles") else {}
			var touched := {}
			for plan in seals:
				bodies += 1
				var reach := plan.blocking_radius() + Tuning.PLAYER_BODY_RADIUS
				var centre := plan.body_at()
				var around := int(ceil(reach / Tuning.TILE_SIZE))
				var at := map.world_to_tile(centre)
				var on_walk := false
				var on_ends: Array[Vector2i] = []
				for y in range(at.y - around, at.y + around + 1):
					for x in range(at.x - around, at.x + around + 1):
						var tile := Vector2i(x, y)
						if map.tile_to_world(tile).distance_to(centre) > reach:
							continue
						if tree.carries_a_route(tile):
							on_walk = true
						if ends.has(tile):
							on_ends.append(tile)
				var segment := map.street_network().segment_containing(map.world_to_tile(
						plan.placed_at()))
				if on_walk:
					walk_by_day[day] = int(walk_by_day.get(day, 0)) + 1
					if segment and _holds_an_end_tile(map, segment, ends):
						walk_beside_by_day[day] = int(walk_beside_by_day.get(day, 0)) + 1
				if on_ends.is_empty():
					continue
				var precinct := segment != null and TutorialRoute.is_a_precinct(map, segment)
				ends_by_day[day] = int(ends_by_day.get(day, 0)) + 1
				if precinct:
					precinct_by_day[day] = int(precinct_by_day.get(day, 0)) + 1
				var picture := "%s%s" % [plan.row_id(), " (precinct)" if precinct else ""]
				pictures[picture] = int(pictures.get(picture, 0)) + 1
				for tile in on_ends:
					touched[tile] = true
				print("CASE seed %d day %d street %s %s body at tile %s covers end tiles %s"
						% [seed_value, day, segment.key() if segment else Vector3i(-1, -1, -1),
						picture, at, on_ends])
			var sealed_streets := {}
			for plan in seals:
				var on := map.street_network().segment_containing(map.world_to_tile(plan.placed_at()))
				if on:
					sealed_streets[on.key()] = true
			for segment in map.street_network().segments():
				if not map.has_street(segment.key()) or tree.is_on_the_tree(segment.key()):
					continue
				if not _holds_an_end_tile(map, segment, ends):
					continue
				end_streets_by_day[day] = int(end_streets_by_day.get(day, 0)) + 1
				if not sealed_streets.has(segment.key()):
					unsealed_by_day[day] = int(unsealed_by_day.get(day, 0)) + 1
			var cells := {}
			for tile: Vector2i in touched:
				cells[tile / ReachabilityGrid.CELL] = true
			cells_by_day[day] = int(cells_by_day.get(day, 0)) + cells.size()
	var walk_total := 0
	var ends_total := 0
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		walk_total += int(walk_by_day.get(day, 0))
		ends_total += int(ends_by_day.get(day, 0))
		print("SEALS day %2d | bodies covering the walk %3d (on a street beside an end cell %3d) | covering an end cell %3d (on a precinct %3d) | end cells touched %3d | streets off the walk holding an end cell %4d, carrying no seal %4d"
				% [day, int(walk_by_day.get(day, 0)), int(walk_beside_by_day.get(day, 0)),
				int(ends_by_day.get(day, 0)),
				int(precinct_by_day.get(day, 0)), int(cells_by_day.get(day, 0)),
				int(end_streets_by_day.get(day, 0)), int(unsealed_by_day.get(day, 0))])
	print("PICTURES covering an end cell: %s" % pictures)
	print("TOTAL %d cities, %d routes, %d seal bodies | covering the walk %d | covering an end cell %d"
			% [CITIES, routes, bodies, walk_total, ends_total])
	t.check(bodies > 0, "there were seal bodies to ask (%d)" % bodies)

## Whether a tile of `ends` stands on `segment` or in the two tiles beyond either end of it, where the
## junction's box holds the cell beside it (`SealPlanner` asks the same of a street).
static func _holds_an_end_tile(map: CityMap, segment: StreetNetwork.Segment, ends: Dictionary) -> bool:
	for tile in map.rect_tiles(segment.tile_rect().grow(2)):
		if ends.has(tile):
			return true
	return false
