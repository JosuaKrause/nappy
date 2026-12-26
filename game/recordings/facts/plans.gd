extends RefCounted
## What a plan of an event answers, for plans put down over generated cities: every row at every level of heat, on the
## middle of a tile or anywhere on it, standing or with a route, plain or as a door, a wall, a seal or a mast.
##
## A line is a plan: what it is made of, what the map says of the tiles its stance asks of, then the answers, each a name,
## `=` and its value. Numbers are written by their bits, 64 of a `float` and 32 of each part of a place, highest first. A
## plan is asked against the ones before it in its city, eight of them at most.

var _file: FileAccess
var _rng := RandomNumberGenerator.new()
var _line := PackedStringArray()


func record(folder: String, is_large: bool) -> void:
	var cities := 20 if is_large else 2
	var plans_in_each := 1500 if is_large else 30
	_file = FileAccess.open(folder.path_join("plans.answers"), FileAccess.WRITE)
	var lattice := StreetLattice.new(CitySizes.of_the_game())
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	_line = PackedStringArray(["marks", "near=" + _float(MarkReach.near(lattice))])
	for ring in MarkReach.rings(lattice):
		_say("ring", _float(ring))
	_end_line()
	for row in rows.all():
		_line = PackedStringArray(["row", row.id()])
		_say("grown", _float(PendingWarning.reach_with_the_growth(row)))
		_end_line()
	for city in cities:
		var map := CityGenerator.generate(4243 + city, lattice)
		_rng.seed = 7700 + city
		_line = PackedStringArray(["city", str(4243 + city)])
		_end_line()
		var before: Array[EventPlan] = []
		for index in plans_in_each:
			before.append(_ask_a_plan(map, rows, before))
	_file.close()


func _ask_a_plan(map: CityMap, rows: EventCatalogue, before: Array[EventPlan]) -> EventPlan:
	var all := rows.all()
	var row := all[_rng.randi_range(0, all.size() - 1)]
	var level := _rng.randi_range(0, EventCatalogue.heat_levels())
	var held := rows.heated(row, level) if level > 0 else row
	var at := _somewhere(map, before)
	var path := PackedVector2Array()
	if _rng.randi_range(0, 2) == 0:
		path.append(at)
		for turn in _rng.randi_range(1, 3):
			path.append(at + Vector2(_rng.randf_range(-300.0, 300.0), _rng.randf_range(-300.0, 300.0)))
	var facing: Vector2 = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN,
			Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))][_rng.randi_range(0, 4)]
	var role := _rng.randi_range(0, 3)
	var part := _rng.randi_range(0, 9)
	var plan := EventPlan.new(held, at, path)
	plan.face(facing)
	plan.give_role(role as GameEnums.BlockerRole)
	match part:
		1: plan.stand_as_a_door()
		2: plan.stand_in_the_wall()
		3: plan.stand_as_a_seal()
		4: plan.stand_as_a_mast("mast_1")
		5: plan.make_permanent()
	_line = PackedStringArray(["plan", row.id(), str(level), _place(at), _places(path), _place(facing), str(role), str(part)])
	var stance := BodyStance.of_plan(map, plan)
	_line.append(_tile(map, map.world_to_tile(at)))
	_line.append(_tile(map, map.world_to_tile(stance.center())))
	_ask_the_plan(plan)
	_ask_round_it(plan)
	_ask_the_stance(map, plan, stance)
	for back in range(1, mini(before.size(), 8) + 1):
		var other := before[before.size() - back]
		_say("gap", _float(plan.gap_to(other)))
		_say("shares", _yes(plan.shares_ground_with(other)))
	_say("room", _float(StreetInvalidation.room_around(plan, before.slice(-8))))
	_end_line()
	return plan


## A place on the map: on a tile where something is walked or driven, near the plan before it in one case of three.
func _somewhere(map: CityMap, before: Array[EventPlan]) -> Vector2:
	var size := map.size_in_tiles()
	for tries in 400:
		var tile := Vector2i(_rng.randi_range(0, size.x - 1), _rng.randi_range(0, size.y - 1))
		if not before.is_empty() and _rng.randi_range(0, 2) == 0:
			var near := map.world_to_tile(before[-1].placed_at())
			tile = near + Vector2i(_rng.randi_range(-4, 4), _rng.randi_range(-4, 4))
		if not map.in_bounds(tile) or not (map.is_walkable(tile) or map.is_carriageway(tile)):
			continue
		var middle := map.tile_to_world(tile)
		if _rng.randi_range(0, 2) > 0:
			return middle
		return middle + Vector2(_rng.randf_range(-15.0, 15.0), _rng.randf_range(-15.0, 15.0))
	return map.tile_to_world(size / 2)


## What the map says of a tile, all that a stance asks of it.
func _tile(map: CityMap, tile: Vector2i) -> String:
	var offsets := map.corridor_offsets(tile)
	var inward := map.pavement_inward(tile)
	var alley := map.alley_at(tile)
	return "%d,%d,%d,%d,%d,%d,%s,%d,%d,%d,%d,%s,%s" % [tile.x, tile.y, offsets.x, offsets.y, inward.x, inward.y,
			_yes(map.is_carriageway(tile)), alley.position.x, alley.position.y, alley.size.x, alley.size.y,
			_yes(map.street_kind_at(true, tile) == GameEnums.StreetKind.PEDESTRIAN),
			_yes(map.street_kind_at(false, tile) == GameEnums.StreetKind.PEDESTRIAN)]


func _ask_the_plan(plan: EventPlan) -> void:
	_say("body_at", _place(plan.body_at()))
	_say("version", str(plan.line_version()))
	_say("obstructs", _yes(plan.obstructs()))
	_say("stands_on_its_ground", _yes(plan.stands_on_its_ground()))
	_say("shuts_a_rectangle", _yes(plan.shuts_a_rectangle()))
	_say("fixed_part", _yes(plan.is_a_fixed_part()))
	_say("counts_against_the_line", _yes(plan.counts_against_the_line()))
	_say("walks_a_beat", _yes(plan.walks_a_beat()))
	_say("keeps_its_field_clear", _yes(plan.keeps_its_field_clear()))
	_say("keeps_ground_clear", _yes(plan.keeps_ground_clear_of_it()))
	_say("clearance", _float(plan.clearance(10.0)))
	_say("blocking_radius", _float(plan.blocking_radius()))
	_say("rests_for", _float(plan.rests_for()))
	_say("bounds", _rect(plan.bounds()))
	_say("reach_box", _rect(plan.reach_box(40.0)))
	_say("flock_ground", _rect(plan.flock_ground(EventPlan.AMBIENT_ROOM)))
	_say("shut_ground", _ground(plan.shut_ground()))
	_say("body_ground", _ground(plan.body_ground()))
	_say("standing_ground", _ground(plan.standing_ground()))


## Asks it of twelve places and rects round it. They stand in the line, since they are drawn.
func _ask_round_it(plan: EventPlan) -> void:
	for index in 12:
		var wide := 40.0 if index % 2 == 0 else 400.0
		var at := plan.placed_at() + Vector2(_rng.randf_range(-wide, wide), _rng.randf_range(-wide, wide))
		var rect := Rect2(at, Vector2(_rng.randf_range(1.0, 200.0), _rng.randf_range(1.0, 200.0)))
		_line.append("round=" + _rect(rect))
		_say("distance_from", _float(plan.distance_from(at)))
		_say("streaming_distance", _float(plan.streaming_distance_from(at)))
		_say("says", _yes(plan.keeps_her_off(at)) + _yes(plan.denies(at, 60.0)) + _yes(plan.reaches(rect))
				+ _yes(plan.spoils(rect)) + _yes(plan.reach_touches(rect, 30.0)) + _yes(plan.goes_over(rect))
				+ _yes(plan.is_loud_on(rect)))


func _ask_the_stance(map: CityMap, plan: EventPlan, stance: BodyStance) -> void:
	_say("center", _place(stance.center()))
	_say("lies", _yes(stance.lies_vertically()) + _yes(stance.runs_up()))
	_say("sidewalk_place", str(stance.sidewalk_place()))
	_say("parked_ground", _rect(stance.parked_ground()))
	_say("footprint", _rect(stance.footprint()))
	_say("backs_in_over", _rect(stance.backs_in_over()))
	_say("row_on_the_road", _rect(stance.row_on_the_road()))
	_say("covers", _ground(stance.ground_it_covers()))
	_say("spine", _place(stance.spine_along(plan.faces())))
	_say("filling", stance.filling_picture().picture() if stance.filling_picture() != null else "-")
	_say("loop", stance.street_loop().shadow() if stance.street_loop() != null else "-")
	for piece in stance.pieces():
		var shape := piece.ground_shape()
		_say("piece", _place(piece.center()) + _place(piece.axis()) + _yes(shape.is_rect()) + _float(shape.reach()))
	for piece in stance.round_the_origin():
		_say("round_the_origin", _place(piece.center()) + _place(piece.axis()))
	var lanes := ""
	for lane in stance.lanes_beside_it_she_cannot_pass():
		lanes += "%d,%d;" % [lane.x, lane.y]
	_say("lanes", lanes)
	_say("ground_of", _ground(EventScheduler.ground_of(map, plan, plan.body_at(), plan.blocking_radius())))
	_say("unplanned_heading", _place(PlanBuilder.unplanned_heading(map, plan.row(), plan.placed_at())))
	_say("corners", _yes(RowGround.ends_at_its_corners(map, plan.row().body(), plan.placed_at())))


func _say(name: String, value: String) -> void:
	_line.append(name + "=" + value)


func _end_line() -> void:
	_file.store_line(" ".join(_line))


func _yes(value: bool) -> String:
	return "1" if value else "0"


func _float(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return "%08x%08x" % [bytes.decode_u32(4), bytes.decode_u32(0)]


func _place(value: Vector2) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_float(0, value.x)
	bytes.encode_float(4, value.y)
	return "%08x%08x" % [bytes.decode_u32(0), bytes.decode_u32(4)]


func _places(values: PackedVector2Array) -> String:
	var text := "p"
	for value in values:
		text += _place(value)
	return text


func _rect(value: Rect2) -> String:
	return _place(value.position) + _place(value.size)


func _ground(ground: ShutGround) -> String:
	var text := ""
	for disc in ground.as_discs():
		text += "d" + _place(Vector2(disc.x, disc.y)) + _place(Vector2(disc.z, 0.0))
	for rect: Rect2 in ground.get("_rects"):
		text += "r" + _rect(rect)
	return text
