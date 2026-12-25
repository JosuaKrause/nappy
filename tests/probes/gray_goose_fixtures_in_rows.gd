extends RefCounted
## Measurement probe for gray-goose (no traffic light stands inside a roadblock): **how many roadblock rows have one of the
## city's standing fixtures inside what is drawn**, over many cities and every day a roadblock stands. Not a suite: it prints
## rather than asserting, and runs only by name:
##
##     GG_FIRST=0 GG_CITIES=30 tools/test.sh probes/gray_goose_fixtures_in_rows.gd
##
## Thirty cities over the eight days take about a quarter of an hour, three about a minute and a half.
##
## Each day is planned as `placement_rows.gd` plans it (`PlacementProbeDay`), every unit drawn, so the rows are the region
## wall's bodies, day 13's roadblock phase and the units' own. **What is drawn** is the ground each picture of the kit covers
## (`COVERS`, from the model's render, `docs/evidence/curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24/pictures/
## things.json`; the signs are in it) under the pieces the row is laid out of (`RoadblockPieces`). A fixture is in a row where
## its foot or a street tree's pit meets one of those rects; a guard's post in a fixture is counted
## apart, and a light the day takes down (`RegionPlan.lights_taken_down()`) is not counted as standing. `GG_DAYS` names the days (all of 7 to 14 by default).
##
## Prints one `GG` line per row found in a fixture, and `GG_TOTAL` lines: rows, rows with each kind of fixture, by day
## and by what placed the row, with the closed streets counted beside them.
##
## **The walls across a street are also counted one by one** (`_count_the_walls()`): how many tiles in from the mouth each
## stands (`walls_tiles_in`); the bodies before a way in (`SealPlanner._shuts_a_way_in()`) as planned, with the planner
## handed no house's door (`asked_no_door`) and with every wall on its mouth (`on_the_mouth`); and the walls that take a
## light down although a tile the wall may stand on would keep it, at the price of a tree's pit
## (`light_down_for_a_pit`). The walls with a body in a tree's pit and those that take a light down are counted as
## planned and as they would be with no door asked (`walls_in_a_pit`, `walls_taking_a_light`), and so are the wall
## bodies with a guard's post in a fixture (`wall_guards_in_a_pit`).
##
## `GG_WALLS_ONLY=1` counts the walls alone, planned without the rest of the day, in a few minutes for thirty cities.

## The ground each piece covers round its ground point, in px on the screen: `force_piece_way -> Rect2`.
const COVERS: Dictionary[String, Rect2] = {
	"police_sidewalk_up": Rect2(-39.5, -6.9, 79.0, 13.8),
	"police_sidewalk_across": Rect2(-10.8, -35.7, 21.6, 71.4),
	"police_road_up": Rect2(-63.5, -16.7, 127.0, 23.6),
	"police_road_across": Rect2(-38.9, -47.7, 77.8, 95.4),
	"police_road_open_up": Rect2(-63.5, -6.9, 127.0, 13.8),
	"police_road_open_across": Rect2(-10.8, -47.7, 21.6, 95.4),
	"police_alley_up": Rect2(-31.5, -6.9, 63.0, 13.8),
	"police_alley_across": Rect2(-10.8, -31.7, 21.6, 63.4),
	"army_sidewalk_up": Rect2(-39.4, -21.6, 78.8, 43.1),
	"army_sidewalk_across": Rect2(-24.8, -35.6, 49.7, 71.2),
	"army_road_up": Rect2(-63.4, -21.7, 126.8, 43.4),
	"army_road_across": Rect2(-42.0, -47.6, 84.0, 95.2),
	"army_road_open_up": Rect2(-63.4, -21.7, 126.8, 43.4),
	"army_road_open_across": Rect2(-24.9, -47.6, 49.8, 95.2),
	"army_alley_up": Rect2(-31.4, -20.4, 62.8, 42.0),
	"army_alley_across": Rect2(-24.7, -31.6, 49.5, 63.2),
}

var _totals: Dictionary[String, int] = {}

func run(t: TestRunner) -> void:
	var first := int(_env("GG_FIRST", "0"))
	var cities := int(_env("GG_CITIES", "30"))
	var days: Array[int] = []
	for word in _env("GG_DAYS", "7,8,9,10,11,12,13,14").split(",", false):
		days.append(int(word))
	for i in range(first, first + cities):
		for day in days:
			if _env("GG_WALLS_ONLY", "").is_empty():
				_one_day(t, i, day)
			else:
				_walls_of_a_day(t, i, day)
	var keys := _totals.keys()
	keys.sort()
	for key: String in keys:
		print("GG_TOTAL %s %d" % [key, _totals[key]])
	t.check(true, "fixtures-in-rows probe ran")

static func _env(named: String, otherwise: String) -> String:
	var found := OS.get_environment(named)
	return found if not found.is_empty() else otherwise

func _count(key: String, by: int = 1) -> void:
	_totals[key] = _totals.get(key, 0) + by

## The walls of `day` in city `i` alone (`GG_WALLS_ONLY`), planned on the day's route tree as the game plans them.
func _walls_of_a_day(t: TestRunner, i: int, day: int) -> void:
	var map := CityGenerator.generate(PlacementProbeDay.BASE + i * PlacementProbeDay.STEP, Lattices.game())
	var city := RunCity.new_city(PlacementProbeDay.CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(PlacementProbeDay.RUN_SEED), map)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var doors := city.fronts().house_doors()
	_count_the_walls(map, RegionPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day),
			RouteTree.for_day(map, day, null), doors), doors)
	city.free()

func _one_day(t: TestRunner, i: int, day: int) -> void:
	var started := Time.get_ticks_msec()
	var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t)
	var map := the_day.map
	var plans := the_day.placements()
	# The region wall's bodies stand before the dawn places anything.
	plans.append_array(the_day.standing())
	_count("closed_streets day %02d" % day, the_day.closures().size())
	var region := RegionPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), the_day.tree(),
			the_day.city.fronts().house_doors())
	var down := region.lights_taken_down()
	_count("lights_down day %02d" % day, down.size())
	_count_the_walls(map, region, the_day.city.fronts().house_doors())
	for plan in plans:
		if not plan.is_placed() or not plan.row_id() in ["roadblock", "closing_roadblock"]:
			continue
		var placed_by: String = "wall" if plan.is_in_the_wall() else str(plan.row_id())
		_count("rows day %02d %s" % [day, placed_by])
		var stance := BodyStance.of_plan(map, plan)
		var way := "across" if stance.lies_vertically() else "up"
		for kind: String in _fixtures_in(map, _guard_posts(plan, stance)):
			_count("guard_in %s day %02d" % [kind, day])
		var found := _fixtures_in(map, _drawn(stance, day))
		_without(found, "TRAFFIC_LIGHT", down)
		if found.is_empty():
			continue
		_count("rows_with_any day %02d %s" % [day, placed_by])
		for kind: String in found:
			_count("rows_with %s %s %s" % [kind, placed_by, way])
		print("GG city %d day %d | %s %s | at %s | %s" % [i, day, placed_by, way, stance.center(), found])
	the_day.city.free()
	_count("msec day %02d" % day, Time.get_ticks_msec() - started)

## The counts about the walls across streets the class doc names, over the day's `region`.
func _count_the_walls(map: CityMap, region: RegionPlan, doors: FrontPlaces) -> void:
	var rule := FixtureGroundRule.new(map)
	for segment: StreetNetwork.Segment in region.wall_segments():
		var default_at_a := map.region_of_node(StreetNetwork.node_of(segment.a)) \
				< map.region_of_node(StreetNetwork.node_of(segment.b))
		var at_a := map.wall_stands_at_a(segment.key(), default_at_a)
		var mouth := segment.mouth_rect(at_a)
		var inward := Vector2i.RIGHT if segment.horizontal else Vector2i.DOWN
		if not at_a:
			inward = -inward
		var street := map.tile_rect_to_world(segment.tile_rect())
		var wall: Array[EventPlan] = []
		for body in region.wall_plans():
			if street.has_point(body.placed_at()):
				wall.append(body)
		var off := map.world_to_tile(wall[StreetSpread.ROAD].placed_at()) - mouth.position
		var tiles_in := absi(off.x if segment.horizontal else off.y)
		_count("walls")
		_count("walls_tiles_in %d" % tiles_in)
		var mouths := SealPlanner._mouths_onto(map, segment)
		var unasked := SealPlanner.place_hard_on(Shipped.rows(), map, segment, "roadblock", at_a)
		for named: String in ["planned", "asked_no_door"]:
			var asked := wall if named == "planned" else unasked
			_count("walls_in_a_pit %s" % named, int(asked.any(func(body: EventPlan) -> bool:
					return rule.stands_in_a_pit(body.row(), body.placed_at(), body.faces()))))
			_count("walls_taking_a_light %s" % named,
					int(not SealPlanner.lights_in_a_wall(map, segment, asked).is_empty()))
			for body in asked:
				_count("wall_guards_in_a_pit %s" % named, int(_fixtures_in(map,
						_guard_posts(body, BodyStance.of_plan(map, body))).has("STREET_TREE")))
		_count("way_in_bodies planned", _before_a_way_in(map, segment, wall, doors, mouths))
		_count("way_in_bodies asked_no_door", _before_a_way_in(map, segment, unasked, doors, mouths))
		_count("way_in_bodies on_the_mouth", _before_a_way_in(map, segment, _moved(map, wall, inward, -tiles_in),
				doors, mouths))
		if SealPlanner.lights_in_a_wall(map, segment, wall).is_empty():
			continue
		for other in SealPlanner._farthest_in_of_a_wall(map, segment, at_a) + 1:
			var there := _moved(map, wall, inward, other - tiles_in)
			if SealPlanner.lights_in_a_wall(map, segment, there).is_empty() \
					and _before_a_way_in(map, segment, there, doors, mouths) == 0 \
					and there.any(func(body: EventPlan) -> bool:
						return rule.stands_in_a_pit(body.row(), body.placed_at(), body.faces())):
				_count("light_down_for_a_pit")
				break

## `wall`'s bodies moved `tiles` tiles further `inward`.
static func _moved(map: CityMap, wall: Array[EventPlan], inward: Vector2i, tiles: int) -> Array[EventPlan]:
	var found: Array[EventPlan] = []
	for body in wall:
		var tile := map.world_to_tile(body.placed_at())
		found.append(EventPlan.new(body.row(), body.placed_at() + map.tile_to_world(tile + inward * tiles)
				- map.tile_to_world(tile)))
	return found

## How many bodies of `wall` stand before a way in.
static func _before_a_way_in(map: CityMap, segment: StreetNetwork.Segment, wall: Array[EventPlan], doors: FrontPlaces,
		mouths: Array[Array]) -> int:
	var count := 0
	for body in wall:
		count += int(SealPlanner._shuts_a_way_in(map, segment, body, doors, mouths))
	return count

## Takes the places of `taken` out of `found`'s list of `kind`, and the list with it once it is empty.
static func _without(found: Dictionary, kind: String, taken: Array[Vector2]) -> void:
	if not found.has(kind):
		return
	var places: Array[Vector2] = found[kind]
	for place in taken:
		places.erase(place)
	if places.is_empty():
		found.erase(kind)

static func _drawn(stance: BodyStance, day: int) -> Array[Rect2]:
	var force := "army" if BarrierKit.force_on(day) == BarrierKit.Force.ARMY else "police"
	var way := "across" if stance.lies_vertically() else "up"
	var found: Array[Rect2] = []
	for piece in RoadblockPieces.on(stance):
		var part := "road"
		match piece.piece():
			BarrierKit.Piece.SIDEWALK, BarrierKit.Piece.SIDEWALK_BEYOND:
				part = "sidewalk"
			BarrierKit.Piece.ALLEY:
				part = "alley"
			BarrierKit.Piece.ROAD_OPEN:
				part = "road_open"
		var covers: Rect2 = COVERS["%s_%s_%s" % [force, part, way]]
		var offset := Vector2(0.0, piece.along()) if stance.lies_vertically() else Vector2(piece.along(), 0.0)
		found.append(Rect2(stance.center() + offset + covers.position, covers.size))
	return found

## A 6px square at each guard's post.
static func _guard_posts(plan: EventPlan, stance: BodyStance) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for side in plan.row().look().guard_sides():
		var at := stance.center() + EventFootprints.guard_post_offset(stance.lies_vertically(), side)
		found.append(Rect2(at - Vector2(3.0, 3.0), Vector2(6.0, 6.0)))
	return found

## `kind -> the places` of every standing fixture one of `rects` meets.
static func _fixtures_in(map: CityMap, rects: Array[Rect2]) -> Dictionary:
	var found := {}
	for kind: Fixture.Kind in [Fixture.Kind.TRAFFIC_LIGHT, Fixture.Kind.WALK_LIGHT, Fixture.Kind.STREET_LAMP,
			Fixture.Kind.STREET_TREE]:
		for fixture in map.fixtures().of_kind(kind):
			var ground := fixture.foot() if kind != Fixture.Kind.STREET_TREE \
					else Rect2(fixture.place(), Vector2.ZERO).grow(CityFixtures.PIT_REACH)
			if rects.any(func(rect: Rect2) -> bool: return rect.intersects(ground)):
				_add(found, str(Fixture.Kind.keys()[kind]), fixture.place())
	return found

static func _add(found: Dictionary, kind: String, at: Vector2) -> void:
	if not found.has(kind):
		var none: Array[Vector2] = []
		found[kind] = none
	var places: Array[Vector2] = found[kind]
	places.append(at)
