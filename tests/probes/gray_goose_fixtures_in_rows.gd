extends RefCounted
## Measurement probe for gray-goose (no traffic light stands inside a roadblock): **how many roadblock rows have one of the
## city's standing fixtures inside what is drawn**, over many cities and every day a roadblock stands. Not a suite: it prints
## rather than asserting, and runs only by name:
##
##     GG_FIRST=0 GG_CITIES=30 tools/test.sh probes/gray_goose_fixtures_in_rows.gd
##
## Each day is planned as `placement_rows.gd` plans it (`PlacementProbeDay`), every unit drawn, so the rows are the region
## wall's bodies, day 13's roadblock phase and the units' own. **What is drawn** is the ground each picture of the kit covers
## (`COVERS`, from the model's render, `docs/evidence/curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24/pictures/
## things.json`; the signs are in it) under the pieces the row is laid out of (`RoadblockPieces`). A fixture is in a row where
## its foot, a street tree's pit or a precinct post's tile meets one of those rects; a guard's post in a fixture is counted
## apart, and a light the day takes down (`RegionPlan.lights_taken_down()`) is not counted as standing. `GG_DAYS` names the days (all of 7 to 14 by default).
##
## Prints one `GG` line per row found in a fixture, and `GG_TOTAL` lines: rows, rows with each kind of fixture, by day
## and by what placed the row, with the closed streets counted beside them.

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
			_one_day(t, i, day)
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

func _one_day(t: TestRunner, i: int, day: int) -> void:
	var started := Time.get_ticks_msec()
	var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t)
	var map := the_day.map
	var plans := the_day.placements()
	# The region wall's bodies stand before the dawn places anything.
	plans.append_array(the_day.standing())
	_count("closed_streets day %02d" % day, the_day.closures().size())
	var down := RegionPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), the_day.tree()).lights_taken_down()
	_count("lights_down day %02d" % day, down.size())
	for plan in plans:
		if not plan.is_placed() or not plan.row_id() in ["roadblock", "closing_roadblock"]:
			continue
		var placed_by: String = "wall" if plan.is_in_the_wall() else str(plan.row_id())
		_count("rows day %02d %s" % [day, placed_by])
		var stance := BodyStance.of_plan(map, plan)
		var way := "across" if stance.lies_vertically() else "up"
		for kind: String in _fixtures_in(map, _guard_posts(plan, stance)):
			_count("guard_in %s day %02d" % [kind, day])
		if plan.is_in_the_wall():
			_count("wall_tiles_in %d" % _tiles_in(map, plan.placed_at()))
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

## How many tiles `at`, on a street, is in from the nearer end of its street; -1 off every street.
static func _tiles_in(map: CityMap, at: Vector2) -> int:
	var tile := map.world_to_tile(at)
	var segment := map.street_network().segment_containing(tile)
	if segment == null:
		return -1
	var rect := segment.tile_rect()
	var along := tile.x - rect.position.x if segment.horizontal else tile.y - rect.position.y
	var long := rect.size.x if segment.horizontal else rect.size.y
	return mini(along, long - 1 - along)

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
	var posts := map.post_tiles()
	for tile: Vector2i in posts:
		var ground := map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))
		if rects.any(func(rect: Rect2) -> bool: return rect.intersects(ground)):
			_add(found, "POST", ground.get_center())
	return found

static func _add(found: Dictionary, kind: String, at: Vector2) -> void:
	if not found.has(kind):
		var none: Array[Vector2] = []
		found[kind] = none
	var places: Array[Vector2] = found[kind]
	places.append(at)
