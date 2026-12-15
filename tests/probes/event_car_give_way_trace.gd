extends RefCounted
## Whether two revisions of the code drive an event car identically where it gives way: every
## tick's pose, heading, distance travelled, speed and whether it stands, over seeds, heat levels
## (the days' rows: a patrol car cold and at each heat, the fire truck) and four rigs — a zebra she
## waits at and then leaves, a red light that turns green, the far zebra behind a junction box at
## an ordinary junction and at the main road — each driven both ways along its lane, east-west and
## north-south (down and up the main road's own columns for a red light, down and up an ordinary
## street's column for a zebra and the far zebra). The vehicles are the rows with `vehicle` set:
## `police_patrol` and `fire_truck`; no van has one.
##
## Run in each revision's checkout and compare the `EVENT_CAR_TRACE_JSON` lines run for run:
## `tools/test.sh probes/event_car_give_way_trace.gd`. Reads only what both revisions have
## (`EventInstance.step()`, whether the step moved the car, `signals`, and where she and her
## pram are told, through `WhereSheIs.tell()`).
const STEP := 1.0 / 60.0
const SEEDS: Array[int] = [4242, 478156010]
const TICKS := 600
const LEAVES_AT := 300

func run(t: TestRunner) -> void:
	var defs: Array[EventDef] = []
	for def in CatalogueRows.every():
		for level in EventCatalogue.heat_levels():
			var hot := Shipped.rows().heated(def, level)
			if hot.drives() and hot.moves() and not defs.has(hot):
				defs.append(hot)
	var cases := 0
	for city_seed in SEEDS:
		var map: CityMap = CityGenerator.generate(city_seed, Lattices.game())
		for def in defs:
			for rig: Dictionary in _rigs(map):
				var report := _drive(t, map, def, rig)
				report["seed"] = city_seed
				report["def"] = def.id()
				report["speed"] = def.speed()
				report["rig"] = rig["name"]
				var route: PackedVector2Array = rig["route"]
				report["start"] = snappedf(route[0].x, 0.001) if rig["axis"] == "x" \
						else snappedf(route[0].y, 0.001)
				print("EVENT_CAR_TRACE_JSON " + JSON.stringify(report))
				cases += 1
	t.check(cases > 0, "ran %d cases" % cases)

## Each rig: a name, the route, where she waits, how the lights stand and when she leaves.
func _rigs(map: CityMap) -> Array[Dictionary]:
	var rigs: Array[Dictionary] = []
	var tile := float(Tuning.TILE_SIZE)
	var zebra := _a_zebra(map)
	if zebra != Vector2.INF:
		for direction: float in [1.0, -1.0]:
			var start: Vector2 = zebra - Vector2(160.0 * direction, 0.0)
			rigs.append({"name": "zebra_%d" % int(direction), "route": PackedVector2Array(
					[start, start + Vector2(560.0 * direction, 0.0)]), "her": zebra, "red": false})
	var lane_y := _lane_to_the_main_road(map)
	if lane_y < 0:
		rigs.append_array(_vertical_rigs(map))
		for rig: Dictionary in rigs:
			rig["axis"] = rig.get("axis", "x")
		return rigs
	var lane := float(lane_y) * tile + tile * 0.5
	var box_x := float(map.main_road_corridor() * Lattices.up().period()) * tile
	for direction: float in [1.0, -1.0]:
		var near: float = box_x if direction > 0.0 else box_x + float(Lattices.up().width()) * tile
		var start := Vector2(near - direction * 260.0, lane)
		rigs.append({"name": "red_%d" % int(direction), "route": PackedVector2Array(
				[start, start + Vector2(direction * 660.0, 0.0)]), "her": Vector2.INF,
				"red": true, "junction": Vector2i(map.main_road_corridor(), Lattices.across().index_at(lane_y))})
	var period := Lattices.up().period()
	var ordinary := -1
	for c in range(1, map.main_road_corridor()):
		if _zebras_either_side(map, lane_y, c):
			ordinary = c
			break
	for c: int in [ordinary, map.main_road_corridor()]:
		if c < 0 or not _zebras_either_side(map, lane_y, c):
			continue
		for direction: float in [1.0, -1.0]:
			var low: float = float(c * period) * tile
			var near: float = low if direction > 0.0 else low + float(Lattices.up().width()) * tile
			var first: int = c * period + (Lattices.up().width() - Lattices.game().sidewalk()
					if direction > 0.0 else 0)
			var start := Vector2(near - direction * 220.0, lane)
			for k in Lattices.game().sidewalk():
				for out: float in [0.0, 64.0]:
					rigs.append({"name": "far_%d_%d_%d_%d" % [c, int(direction), k, int(out)],
							"route": PackedVector2Array([start, start + Vector2(direction * 820.0, 0.0)]),
							"her": Vector2((float(first + k) + 0.5) * tile, lane - out),
							"red": false, "junction": Vector2i(map.main_road_corridor(), Lattices.across().index_at(lane_y)),
							"green": true})
	rigs.append_array(_vertical_rigs(map))
	for rig: Dictionary in rigs:
		rig["axis"] = rig.get("axis", "x")
	return rigs

## The north-south rigs: a red light on the main road's own column (the side street's green is the
## spine's red), a zebra she waits at on an ordinary street's column, and the far zebra behind a
## box on that column; each driven down (+1) and up (-1) the axis.
func _vertical_rigs(map: CityMap) -> Array[Dictionary]:
	var rigs: Array[Dictionary] = []
	var tile := float(Tuning.TILE_SIZE)
	var period := Lattices.up().period()
	var spine_x := _spine_lane(map)
	if spine_x >= 0:
		var lane := (float(spine_x) + 0.5) * tile
		for c in range(1, 4):
			var junction := Vector2i(map.main_road_corridor(), c)
			if not _signals_of(map).is_signalled(junction):
				continue
			for direction: float in [1.0, -1.0]:
				var low := float(c * period) * tile
				var near: float = low if direction > 0.0 else low + float(Lattices.across().width()) * tile
				var start := Vector2(lane, near - direction * 260.0)
				rigs.append({"name": "vred_%d_%d" % [c, int(direction)], "axis": "y",
						"route": PackedVector2Array([start, start + Vector2(0.0, direction * 660.0)]),
						"her": Vector2.INF, "red": true, "vertical": true, "junction": junction,
						"leave": Vector2.ZERO})
			break
	var column := _ordinary_column(map)
	if column < 0:
		return rigs
	var lane_x := (float(column) + 0.5) * tile
	var mid := 0
	for y in range(12, map.size_in_tiles().y - 16):
		if map.is_crossing(Vector2i(column, y)) and map.tile_at(Vector2i(column, y - 5)) \
				== GameEnums.TileType.ROAD:
			mid = y
			break
	if mid > 0:
		for direction: float in [1.0, -1.0]:
			var her := Vector2(lane_x, (float(mid) + 0.5) * tile)
			var start := her - Vector2(0.0, 160.0 * direction)
			rigs.append({"name": "vzebra_%d" % int(direction), "axis": "y", "route":
					PackedVector2Array([start, start + Vector2(0.0, 560.0 * direction)]),
					"her": her, "red": false, "leave": Vector2(160.0, 0.0)})
	for c in range(1, map.main_road_corridor()):
		if not _zebras_either_side_v(map, column, c):
			continue
		for direction: float in [1.0, -1.0]:
			var low := float(c * period) * tile
			var near: float = low if direction > 0.0 else low + float(Lattices.across().width()) * tile
			var first: int = c * period + (Lattices.across().width() - Lattices.game().sidewalk()
					if direction > 0.0 else 0)
			var start := Vector2(lane_x, near - direction * 220.0)
			for k in Lattices.game().sidewalk():
				for out: float in [0.0, 64.0]:
					rigs.append({"name": "vfar_%d_%d_%d_%d" % [c, int(direction), k, int(out)],
							"axis": "y", "route": PackedVector2Array(
									[start, start + Vector2(0.0, direction * 820.0)]),
							"her": Vector2(lane_x - out, (float(first + k) + 0.5) * tile),
							"red": false, "leave": Vector2(160.0, 0.0)})
		break
	return rigs

func _signals_of(map: CityMap) -> TrafficSignals:
	return TrafficSignals.new(map)

## A column of the main road a north-south lane runs down, or -1.
func _spine_lane(map: CityMap) -> int:
	for x in range(map.main_road_corridor() * Lattices.up().period(),
			map.main_road_corridor() * Lattices.up().period() + Lattices.up().width()):
		if Lattices.up().offset_at(x) == Lattices.game().sidewalk() \
				and map.tile_at(Vector2i(x, 4 * Lattices.across().period() - 4)) == GameEnums.TileType.ROAD:
			return x
	return -1

## A column off the main road with a lane in it, where a street's own zebras lie, or -1.
func _ordinary_column(map: CityMap) -> int:
	for x in range(Lattices.up().period(), map.main_road_corridor() * Lattices.up().period()):
		if Lattices.up().offset_at(x) == Lattices.game().sidewalk() \
				and map.street_kind_at(true, Vector2i(x, 20)) != GameEnums.StreetKind.MAIN \
				and map.tile_at(Vector2i(x, 20)) == GameEnums.TileType.ROAD:
			return x
	return -1

func _zebras_either_side_v(map: CityMap, column: int, c: int) -> bool:
	var period := Lattices.across().period()
	for y: int in [c * period, c * period + 1, c * period + Lattices.across().width() - 2,
			c * period + Lattices.across().width() - 1]:
		if map.tile_at(Vector2i(column, y)) != GameEnums.TileType.CROSSING:
			return false
	return map.tile_at(Vector2i(column, c * period - 4)) == GameEnums.TileType.ROAD \
			and map.tile_at(Vector2i(column, c * period + Lattices.across().width() + 4)) \
					== GameEnums.TileType.ROAD

func _drive(t: TestRunner, map: CityMap, def: EventDef, rig: Dictionary) -> Dictionary:
	var route: PackedVector2Array = rig["route"]
	var signals := TrafficSignals.new(map)
	if rig.has("junction"):
		signals.restart_cycle()
		var junction: Vector2i = rig["junction"]
		var vertical: bool = rig.get("vertical", false)
		if rig["red"]:
			# The arm she drives along is red: the main road's green is the side street's red, and
			# the side street's green the spine's.
			while not signals.green_for(junction, not vertical):
				signals.advance(0.25)
		else:
			while not signals.green_for(junction, rig.get("vertical", false)):
				signals.advance(0.25)
	var car_where := WhereSheIs.nowhere()
	var car := EventInstance.new()
	car.setup(def, route[0], route, (route[1] - route[0]).normalized(),
			EventSurroundings.new().reading(Shipped.rows()).on(map) \
			.hearing(car_where) \
				.stopping_at(signals if rig.has("junction") else null))
	t.add_child(car)
	car.set_process(false)
	var her: Vector2 = rig["her"]
	var chain := PackedByteArray()
	chain.resize(32)
	var held := 0
	var flips := 0
	var was_standing := true
	for tick in TICKS:
		if her != Vector2.INF:
			var at: Vector2 = her if tick < LEAVES_AT else her + rig.get("leave", Vector2(0.0, -160.0))
			car_where.tell(at, at + Vector2.UP * Tuning.PLAYER_BODY_RADIUS)
		if rig["red"] and tick == LEAVES_AT:
			var junction: Vector2i = rig["junction"]
			while not signals.green_for(junction, rig.get("vertical", false)):
				signals.advance(0.25)
		var was_at := car.position
		car.step(STEP)
		# Standing is what a car held for her shows: the step left it where it was.
		var standing: bool = car.position.is_equal_approx(was_at)
		held += 1 if standing else 0
		flips += 1 if standing != was_standing else 0
		was_standing = standing
		var state := PackedFloat32Array([car.position.x, car.position.y, car.facing_now().x,
				car.facing_now().y, car.path_travelled(), 1.0 if standing else 0.0,
				1.0 if car.has_parked() else 0.0, 1.0 if car.is_on_its_way_out() else 0.0,
				1.0 if car.is_gone() else 0.0])
		var context := HashingContext.new()
		context.start(HashingContext.HASH_SHA256)
		context.update(chain)
		context.update(state.to_byte_array())
		chain = context.finish()
	var report := {"chain": chain.hex_encode(), "held": held, "flips": flips,
			"finished": car.is_gone(), "parked": car.has_parked(),
			"x": snappedf(car.position.x, 0.001), "y": snappedf(car.position.y, 0.001)}
	car.free()
	return report

func _lane_to_the_main_road(map: CityMap) -> int:
	for y in range(1, map.size_in_tiles().y - 1):
		if Lattices.across().offset_at(y) == Lattices.game().sidewalk() \
				and map.tile_at(Vector2i(map.main_road_corridor() * Lattices.up().period() - 4, y)) \
						== GameEnums.TileType.ROAD:
			return y
	return -1

func _zebras_either_side(map: CityMap, lane_y: int, c: int) -> bool:
	var period := Lattices.up().period()
	for x: int in [c * period, c * period + 1, c * period + Lattices.up().width() - 2,
			c * period + Lattices.up().width() - 1]:
		if map.tile_at(Vector2i(x, lane_y)) != GameEnums.TileType.CROSSING:
			return false
	return map.tile_at(Vector2i(c * period - 4, lane_y)) == GameEnums.TileType.ROAD \
			and map.tile_at(Vector2i(c * period + Lattices.up().width() + 4, lane_y)) \
					== GameEnums.TileType.ROAD

func _a_zebra(map: CityMap) -> Vector2:
	for y in range(1, map.size_in_tiles().y - 1):
		if Lattices.across().offset_at(y) < 0 or not Lattices.across().is_road(Lattices.across().offset_at(y)):
			continue
		for x in range(12, map.size_in_tiles().x - 16):
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.CROSSING:
				continue
			if map.tile_at(tile - Vector2i(5, 0)) != GameEnums.TileType.ROAD:
				continue
			if map.is_main_road(true, Lattices.up().index_at(x + 2)):
				continue
			return map.tile_to_world(tile)
	return Vector2.INF
