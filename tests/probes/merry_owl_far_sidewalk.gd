extends RefCounted
## Measurement probe for merry-owl: how often a row that comes down her line is put on the sidewalk across the road.
## Not a suite: it prints rather than asserting, so it lives under `tests/probes/` and runs only by name:
##
##     MERRY_OWL_FROM=0 MERRY_OWL_CITIES=21 tools/test.sh probes/merry_owl_far_sidewalk.gd    (prints MOF lines)
##
## **What it measures**, on generated cities as the game stands them (`RunCity.build()`, the day started by the
## events' manager, every body on the map), days 1 to 14 in turn: from `ASKS` places a city on the sidewalks, the
## place each of the rows asks for down her line (`PendingWarning.down_her_line()`): the cyclist, the loose dog, the
## schoolchildren, the street chase and the dog walker sent ahead. The asks are the same for every row. Of each row:
## how often there is a place (`sited`), how often it is across the road from her (`far`), and of those how often her
## own sidewalk has open ground out of her sight further on, as far as the search reaches (`far, hers open`). That
## last is worked out here, from the siting's own rules and a straight line level with her, so that it reads the same
## on any tree the probe is run on.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const ASKS := 60

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("MERRY_OWL_FROM"))
	var cities := maxi(1, int(OS.get_environment("MERRY_OWL_CITIES")))
	var total := {}
	for i in range(from, from + cities):
		_one_city(t, absi(hash("merry-owl:rows:%d" % i)), 1 + i % Tuning.RUN_LENGTH_DAYS, total)
	for id: String in total:
		print("MOF TOTAL from %d, %d cities, %s: %s" % [from, cities, id, total[id]])
	t.check(true, "printed")

## The rows that come down her line, the dog walker as the director sends it.
static func _rows() -> Array[EventDef]:
	var rows: Array[EventDef] = []
	for id: String in ["cyclist", "loose_dog", "schoolchildren", "street_chase"]:
		rows.append(Shipped.rows().by_id(id))
	rows.append(Shipped.rows().by_id("dog_walker").as_sent_ahead())
	return rows

func _one_city(t: TestRunner, city_seed: int, day: int, total: Dictionary) -> void:
	var run_state := RunCity.started_run(city_seed)
	run_state.header().set_day(day)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, CityGenerator.generate(city_seed, Lattices.game()), RunCity.new_builder())
	var events := RunCity.events(city)
	events.set_physics_process(false)
	var spec := DaySpec.for_day(day)
	RigStreets.begin(city.streets(), city.map(), spec)
	var rng := RandomNumberGenerator.new()
	rng.seed = city_seed
	var consumed: Array[String] = []
	events.start_day(spec, rng, consumed, city.map().doorstep_world_position())
	var map := city.map()
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var navigator := Navigator.new(map)
	var rows := _rows()
	var places := RandomNumberGenerator.new()
	places.seed = hash("merry-owl:rows:asks:%d" % city_seed)
	var size := map.size_in_tiles()
	var asked := 0
	while asked < ASKS:
		var tile := Vector2i(places.randi_range(0, size.x - 1), places.randi_range(0, size.y - 1))
		if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or not map.passable(tile, walks):
			continue
		var ground := map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))
		var her := ground.position + Vector2(places.randf(), places.randf()) * ground.size
		var ways: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		var way := ways[places.randi_range(0, 3)]
		if not map.passable(tile + Vector2i(way) * 3, walks):
			continue
		asked += 1
		for row in rows:
			_one_ask(map, navigator, row, her, way, total)
	city.free()

func _one_ask(map: CityMap, navigator: Navigator, row: EventDef, her: Vector2, way: Vector2,
		total: Dictionary) -> void:
	var counts: Dictionary = total.get_or_add(row.id(), {"asked": 0, "sited": 0, "far": 0, "far, hers open": 0})
	counts["asked"] += 1
	var place := PendingWarning.down_her_line(map, row, her, way)
	if place == Vector2.INF:
		return
	counts["sited"] += 1
	var street := map.lattice().streets(absf(way.y) > absf(way.x))
	var hers := street.coordinate_at(her.x if street.runs_up() else her.y)
	if not _the_road_is_between(street, hers, street.coordinate_at(place.x if street.runs_up() else place.y)):
		return
	counts["far"] += 1
	counts["far, hers open"] += int(_hers_has_one(map, navigator, row, street, her, way))

## Whether a tile of her own sidewalk, further along her line than the edge of her view and no further than the
## search goes, is ground of `row`'s out of her sight with a straight open way down to level with her.
static func _hers_has_one(map: CityMap, navigator: Navigator, row: EventDef, street: StreetSection,
		her: Vector2, way: Vector2) -> bool:
	var siting := SpawnSiting.over(map, null)
	var mover := EventInstance.mover_for(row)
	var asked := siting.ask_in_sight(EventFootprints.footprint_of(row), mover, her)
	var ahead := SpawnSiting.just_out_of_sight(asked.view, asked.box, her, way)
	var own := map.world_to_tile(her)
	var coordinate := own.x if street.runs_up() else own.y
	var offset := street.offset_at(coordinate)
	var first := coordinate - street.into_sidewalk(offset)
	var along := Vector2i(way)
	var reach := map.lattice().widest_street() * 2
	for lane: int in [first, first + 1]:
		var start := map.world_to_tile(ahead)
		if street.runs_up():
			start.x = lane
		else:
			start.y = lane
		for on in reach + 1:
			var tile := start + along * on
			if not map.in_bounds(tile) or not row.stands_on(map.tile_at(tile)):
				continue
			var at := map.tile_to_world(tile)
			var level := Vector2(at.x, her.y) if absf(way.y) > absf(way.x) else Vector2(her.x, at.y)
			if siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at) and navigator.clear_line(at, level, mover):
				return true
	return false

## Whether `one` is on a sidewalk and the whole of its street's road lies between it and `other`, two coordinates
## across the streets.
static func _the_road_is_between(street: StreetSection, one: int, other: int) -> bool:
	var offset := street.offset_at(one)
	if offset < 0 or street.is_road(offset):
		return false
	var roads := 0
	for tile in range(mini(one, other) + 1, maxi(one, other)):
		roads += int(street.is_road(street.offset_at(tile)))
	return roads >= street.road()
