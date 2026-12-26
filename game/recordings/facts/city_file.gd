extends RefCounted
## A made city as one line of JSON, in the form `CITY_FORM` of `game/crates/facts/src/record/forms.rs`.

const _LAID: Array[Fixture.Kind] = [Fixture.Kind.STREET_TREE, Fixture.Kind.STREET_LAMP, Fixture.Kind.SIDE_LAMP,
	Fixture.Kind.TRAFFIC_LIGHT, Fixture.Kind.WALK_LIGHT, Fixture.Kind.HYDRANT, Fixture.Kind.MAILBOX,
	Fixture.Kind.RELAY_BOX, Fixture.Kind.NEWS_BOXES, Fixture.Kind.BIKE_STAND, Fixture.Kind.BICYCLE, Fixture.Kind.BIN]


## What the city of an uneven seed asks of its sizes: streets whose tiles are of another size than its blocks'.
const UNEVEN := {"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"}


## The word for the sizes of the city of `seed_value`. Every third is uneven, by its seed, so that every script that makes a
## seed's city makes the same one.
func sizes_of(seed_value: int) -> String:
	return "uneven" if seed_value % 3 == 2 else "even"


func made(seed_value: int) -> CityMap:
	var sizes := CitySizes.read(UNEVEN if sizes_of(seed_value) == "uneven" else {})
	assert(sizes.refusal() == "", sizes.refusal())
	return CityGenerator.generate(seed_value, StreetLattice.new(sizes))


## Writes the city into `folder`, where the scripts of a set share its file. One that is there already has to say the same:
## another city ends the program with an error.
func keep(map: CityMap, seed_value: int, folder: String) -> void:
	var path := folder.path_join("city-%d.json" % seed_value)
	var text := written(map, seed_value)
	if FileAccess.file_exists(path):
		if FileAccess.get_file_as_string(path) != text:
			printerr("%s is of another city than the one made here" % path)
			OS.crash("two cities of one seed")
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## The whole file of `map`, the city `seed_value` was asked for.
func written(map: CityMap, seed_value: int) -> String:
	var fields: Array[String] = [
		_named("seed", str(map.city_seed())),
		_named("size", _cell(map.size_in_tiles())),
		_named("tiles", _text(map._tiles.hex_encode())),
		_named("main_road", str(map.main_road_corridor())),
		_named("home_block", _cell(map.home_block_coordinate())),
		_named("home_rect", _cells(map.home_tile_rect())),
		_named("power_station", _cells(map.power_station_blocks())),
		_named("power_station_door_street", _street(map._power_station_door_key) if map.has_power_station() else "null"),
		_named("power_station_door", _cells(map.power_station_door_tiles())),
		_named("block_plans", _pairs(map.plans_by_block(), _cell, _plan)),
		_named("block_layouts", _pairs(map._block_layouts, _cell, _layout)),
		_named("zones", _pairs(map._zone_rects, _cell, _cells)),
		_named("precincts", _list(map.precinct_stretches(), _four)),
		_named("absent_streets", _list(map._absent_segments.keys(), _street)),
		_named("built_over", _pairs(map.streets_built_over(), _street, _cells)),
		_named("big_buildings", _list(map.big_building_pairs(), _cells)),
		_named("building_lots", _list(map.building_lots(), _cells)),
		_named("front_yards", _list(map.front_yard_lots(), _cells)),
		_named("alleys", _list(map.alley_lots(), _cells)),
		_named("squares", _list(map.square_lots(), _cells)),
		_named("courtyards", _list(map.courtyard_lots(), _cells)),
		_named("region_of_junction", _list(Array(map._region_of_junction), _whole)),
		_named("region_has_calm", _list(Array(map.region_has_calm()), _yes)),
		_named("boundary_wall_at_a", _pairs(map._boundary_wall_at_a, _street, _yes)),
		_named("fixtures", _fixtures(map)),
		_named("posts", _list(map.post_tiles().keys(), _cell)),
		_named("diagnostics", _list(map.recipe_diagnostics(), _text)),
	]
	return "{\"form\":1,\"result\":\"city\",\"seed\":%d,\"day\":0,\"value\":{%s}}" % [seed_value, ",".join(fields)]


func _named(name: String, value: String) -> String:
	return "\"%s\":%s" % [name, value]


func _list(of: Array, each: Callable) -> String:
	var parts: Array[String] = []
	for one: Variant in of:
		parts.append(str(each.call(one)))
	return "[%s]" % ",".join(parts)


func _pairs(of: Dictionary, key: Callable, value: Callable) -> String:
	var parts: Array[String] = []
	for one: Variant in of:
		parts.append("[%s,%s]" % [key.call(one), value.call(of[one])])
	return "[%s]" % ",".join(parts)


func _text(value: String) -> String:
	return JSON.stringify(value)


func _whole(value: int) -> String:
	return str(value)


func _yes(value: Variant) -> String:
	return "true" if value else "false"


func _cell(value: Vector2i) -> String:
	return "[%d,%d]" % [value.x, value.y]


func _cells(value: Rect2i) -> String:
	return "[%d,%d,%d,%d]" % [value.position.x, value.position.y, value.size.x, value.size.y]


func _street(value: Vector3i) -> String:
	return "[%d,%d,%d]" % [value.x, value.y, value.z]


func _four(value: Vector4i) -> String:
	return "[%d,%d,%d,%d]" % [value.x, value.y, value.z, value.w]


## The sixteen digits of the 64-bit number, the highest first.
func _bits(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	bytes.reverse()
	return "\"%s\"" % bytes.hex_encode()


func _place(value: Vector2) -> String:
	return "[%s,%s]" % [_bits(value.x), _bits(value.y)]


func _area(value: Rect2) -> String:
	return "[%s,%s,%s,%s]" % [_bits(value.position.x), _bits(value.position.y), _bits(value.size.x),
		_bits(value.size.y)]


func _plan(plan: BlockPlan) -> String:
	return "{%s,%s}" % [_named("steps", _list(plan.steps_in_order(), _step)),
		_named("forced_open_on", str(plan.forced_open_day()))]


func _step(step: BlockPlan.Step) -> String:
	return "{%s,%s,%s}" % [_named("purpose", _text(str(GameEnums.BlockPurpose.keys()[step.becomes()]))),
		_named("from_day", str(step.earliest_day())),
		_named("cause", _text(str(GameEnums.BlockCause.keys()[step.needs()])))]


func _layout(layout: BlockLayout) -> String:
	return "{%s}" % ",".join([
		_named("open_ground", _cells(layout.open_ground())),
		_named("playground", _cells(layout.playground_rect())),
		_named("square", _cells(layout.square_rect())),
		_named("alley", _cells(layout.alley_rect())),
		_named("passages", _list(layout.passage_rects(), _cells)),
		_named("monument", _cells(layout.monument_rect())),
		_named("monument_kind", _text(str(BlockLayout.Monument.keys()[layout.monument()]))),
	])


func _fixtures(map: CityMap) -> String:
	var found: Array[Fixture] = []
	for kind in _LAID:
		found.append_array(map.fixtures().of_kind(kind))
	return _list(found, _fixture)


func _fixture(fixture: Fixture) -> String:
	return "{%s}" % ",".join([
		_named("kind", _text(str(Fixture.Kind.keys()[fixture.kind()]))),
		_named("place", _place(fixture._place)),
		_named("tile", _cell(fixture.tile())),
		_named("street", _street(fixture._street) if fixture.is_on_a_street() else "null"),
		_named("faces", _cell(fixture._faces)),
		_named("refused_extent", _place(fixture.refused_extent())),
		_named("foot", _area(fixture._foot)),
		_named("hides", _area(fixture._hides)),
		_named("has_a_body", _yes(fixture.body() != null)),
	])
