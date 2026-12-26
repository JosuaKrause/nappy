extends RefCounted
## What the rules that need a city come to, over three cities the old game makes: the plans near a piece of ground
## (`PlanBoxes`), a body over a fixture's foot or a tree's pit (`FixtureGroundRule`), a front's street too short for the
## engine (`RoadsToAFront`), and the roads a called vehicle comes by (`RoadToAStop`, `EventSpawner._roads_to()`).

const Bits := preload("res://game/recordings/ports/bits.gd")
const CityFile := preload("res://game/recordings/facts/city_file.gd")
const SEEDS := [4242, 4245, 4247]
const VEHICLES := [&"fire_truck", &"crowd_car"]

var _lines := PackedStringArray()
var _random := RandomNumberGenerator.new()
var _told := {}


func record() -> PackedStringArray:
	_random.seed = 4242
	for seed_value: int in SEEDS:
		var map: CityMap = CityFile.new().made(seed_value)
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), map.lattice())
		_lines.append("city %d" % seed_value)
		_told = {}
		_near(map, rows)
		_stands(map, rows)
		_short(map)
		_roads(map, rows)
	return _lines


func _place(within: float) -> Vector2:
	return Vector2(_random.randf_range(-within, within), _random.randf_range(-within, within))


func _somewhere(map: CityMap) -> Vector2:
	var size := map.world_size()
	return Vector2(_random.randf_range(0.0, size.x), _random.randf_range(0.0, size.y))


func _near(map: CityMap, rows: EventCatalogue) -> void:
	var all := rows.all()
	for i in 15:
		var middle := _somewhere(map)
		var plans: Array[EventPlan] = []
		var words: Array[String] = []
		for j in 16:
			var row: EventDef = all[_random.randi() % all.size()]
			var at := middle + _place(500.0) if _random.randi() % 8 != 0 else Vector2.INF
			plans.append(EventPlan.new(row, at))
			words.append("%s %s" % [row.id(), Bits.place(at)])
		var box := Rect2(middle + _place(100.0), Vector2(_random.randf_range(0.0, 200.0),
				_random.randf_range(0.0, 200.0)))
		var spacing := _random.randf_range(0.0, 300.0)
		var found: Array[String] = []
		for plan in PlanBoxes.new().near(box, spacing, plans):
			found.append(str(plans.find(plan)))
		_lines.append("near %s %s %s %s" % [Bits.rect(box), Bits.of(spacing), ",".join(words).replace(" ", ":"),
				",".join(found)])


## Places round the fixtures and the trees' pits, where an answer is not the same for every row.
func _feet(map: CityMap) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for kind: Fixture.Kind in Fixture.Kind.values():
		# A street tree has no foot, only its pit.
		if kind == Fixture.Kind.STREET_TREE:
			continue
		for fixture in map.fixtures().of_kind(kind):
			found.append(fixture.foot().get_center())
	return found


func _stands(map: CityMap, rows: EventCatalogue) -> void:
	var rule := FixtureGroundRule.new(map)
	var bodies: Array[EventDef] = []
	for row in rows.all():
		if row.has_a_body():
			bodies.append(row)
	var feet := _feet(map)
	var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
	var parked: Array[EventDef] = []
	for row in bodies:
		if row.body().keeps_off_tree_pits():
			parked.append(row)
	var trees: Array[Vector2] = []
	for tree in map.fixtures().of_kind(Fixture.Kind.STREET_TREE):
		trees.append(tree.place())
	# Half of them a row that keeps off the pits, round a street tree, of which the pits' answer is asked.
	for i in 260:
		var round_a_tree := i % 2 == 0
		var pool := parked if round_a_tree else bodies
		var places := trees if round_a_tree else feet
		var row: EventDef = pool[_random.randi() % pool.size()]
		var at := places[_random.randi() % places.size()] + _place(90.0)
		var facing: Vector2 = ways[_random.randi() % 4]
		_lines.append("stands %s %s %s %d %d" % [row.id(), Bits.place(at), Bits.place(facing),
				int(rule.stands_over_a_foot(row, at, facing)), int(rule.stands_in_a_pit(row, at, facing))])


## Every tile of every row of the city, a row a line.
func _short(map: CityMap) -> void:
	var front := RoadsToAFront.new(map)
	var size := map.size_in_tiles()
	for y in size.y:
		var said := ""
		for x in size.x:
			said += "1" if front.is_short_of_road(Vector2i(x, y)) else "0"
		if said.contains("1"):
			_lines.append("short %d %s" % [y, said])
		else:
			_lines.append("short %d -" % y)


func _room(map: CityMap, from: Vector2, heading: Vector2) -> float:
	var size := map.world_size()
	var room := INF
	if heading.x > 0.0:
		room = size.x - from.x
	elif heading.x < 0.0:
		room = from.x
	elif heading.y > 0.0:
		room = size.y - from.y
	elif heading.y < 0.0:
		room = from.y
	return room - Tuning.TILE_SIZE * 0.5


func _roads(map: CityMap, rows: EventCatalogue) -> void:
	var front := RoadsToAFront.new(map)
	var fronts: Array[Vector2i] = []
	var short: Array[Vector2i] = []
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.pavement_inward(tile) == Vector2i.ZERO:
				continue
			fronts.append(tile)
			if front.is_short_of_road(tile):
				short.append(tile)
	var asked: Array[Vector2i] = []
	for i in 6:
		asked.append(fronts[_random.randi() % fronts.size()])
	for i in mini(4, short.size()):
		asked.append(short[_random.randi() % short.size()])
	var within := rows.by_id("fire_truck").heard_within()
	for tile in asked:
		var at := map.tile_to_world(tile)
		for stop in front.stops_for(at, within):
			for name: StringName in VEHICLES:
				_roads_to(map, stop, name, _random.randi() % 2 == 0)


func _stop_words(stop: RoadsToAFront.Stop, headings: Array[Vector2]) -> String:
	var words: Array[String] = []
	for heading in headings:
		words.append("%s:%s:%s" % [Bits.place(heading), Bits.place(stop.at(heading)),
				Bits.place(stop.furthest_on(heading))])
	return ",".join(words)


## `EventSpawner._roads_to()`, whose own words these are but for the two it takes from its world.
func _roads_to(map: CityMap, stop: RoadsToAFront.Stop, name: StringName, the_other_way: bool) -> void:
	var vehicle := VehicleFootprint.of(name)
	var headings := stop.ways_out()
	var told := _stop_words(stop, headings)
	if the_other_way:
		headings.reverse()
	var roads: Array[RoadToAStop] = []
	for heading in headings:
		roads.append(RoadToAStop.straight(stop.at(heading), -heading, _room(map, stop.at(heading), heading)))
	for heading in headings:
		for along_it: Vector2 in [heading.orthogonal(), -heading.orthogonal()]:
			_turn(map, stop.at(heading), -heading, along_it, name, vehicle)
			var round_the_corner := RoadToAStop.round_the_next_crossing(map, stop.at(heading), -heading, along_it,
					vehicle, stop.furthest_on(heading))
			if round_the_corner:
				roads.append(round_the_corner)
	var words: Array[String] = []
	for road in roads:
		var kept := road.short_of_paving(map, vehicle.half_length(false))
		if kept:
			var points: Array[String] = []
			for point in kept._points:
				points.append(Bits.place(point))
			words.append(",".join(points))
	_lines.append("roads %s %d %s %s" % [name, int(the_other_way), told, " ".join(words)])


## The turn the old game lays at the corner such a road comes round, which the new game is handed by the crowd: what
## `WayOn.through()` asks of `CarTurn` and of `LongTurn`, written before the roads that need it.
func _turn(map: CityMap, stop: Vector2, travel: Vector2, along_it: Vector2, name: StringName,
		vehicle: VehicleFootprint) -> void:
	var lattice := map.lattice()
	var stops_vertical := travel.y != 0.0
	var street := lattice.streets(stops_vertical)
	var crossing := lattice.cross_streets(stops_vertical)
	var up := GiveWay.box_index(crossing, stop.y if stops_vertical else stop.x, -(travel.x + travel.y))
	var corridor := CrowdLanes.corridor_at(street, stop.x if stops_vertical else stop.y)
	var size := map.world_size()
	if corridor < 0 or up < 0 or crossing.end_px(up) > (size.y if stops_vertical else size.x) + 1.0:
		return
	var line := CrowdLanes.lane_centre(crossing, up, CrowdLanes.road_lane(crossing, along_it.x + along_it.y))
	var edge := Tuning.TILE_SIZE * 0.5
	var at := Vector2(edge if along_it.x > 0.0 else size.x - edge, line) if stops_vertical \
			else Vector2(line, edge if along_it.y > 0.0 else size.y - edge)
	var way := Vector2i(along_it)
	var out := Vector2i(travel)
	var box := Vector2i(corridor, up) if stops_vertical else Vector2i(up, corridor)
	var vertical := way.y != 0
	var out_vertical := out.y != 0
	var out_street := lattice.streets(out_vertical)
	var turning := float(out.x + out.y)
	var joins := CrowdLanes.road_lane(out_street, turning)
	var direction := float(way.x + way.y)
	var head := "%s %d %d %s %s %s" % [name, box.x, box.y, Bits.place(Vector2(way)), Bits.place(Vector2(out)),
			Bits.place(at)]
	# A corner that was written once stands for every road that comes round it.
	if _told.has(head):
		return
	_told[head] = true
	if LongTurn.is_for(vehicle):
		var own := lattice.streets(vertical)
		var over := turning != own.lane(CrowdLanes.road_lane(own, direction)).curb_side()
		var lane := CrowdLanes.lane_centre(out_street, box.x if out_vertical else box.y, joins)
		var points := LongTurn.new(lattice.ground_rule().drawn(), vertical, direction, at.x if vertical else at.y,
				lane, turning, over).points()
		var words: Array[String] = []
		for point in points:
			words.append(Bits.place(point))
		_lines.append("long %s %d %s" % [head, int((points[0] - at).dot(Vector2(way)) < 0.0), ",".join(words)])
		return
	var turn := CarTurn.into_an_arm(lattice, vertical, direction, box.x if vertical else box.y,
			at.x if vertical else at.y, box.y if vertical else box.x, joins, turning, box, vehicle)
	var begins := turn.entry_point_along()
	var places: Array[String] = []
	for i in range(1, 5):
		places.append(Bits.place(turn.point_at(turn.length() * float(i) / 4.0)))
	_lines.append("turn %s %d %s %s %s" % [head, int((begins - (at.y if vertical else at.x)) * direction < 0.0),
			Bits.of(begins), Bits.of(turn.length()), ",".join(places)])
