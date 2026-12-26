class_name DrawnStreetMap
extends RefCounted
## **A full-size map of nothing but its streets, with the ground a case names drawn on it** (`StreetMap.full()`
## and what a case adds): the street trees on the tiles it lists (the authored-scene tree list,
## `CityMap.set_recipe_trees()`, which `StreetTrees` reads in place of the generator's runs when the
## map's fixtures are laid), the
## precincts it lists (`CityMap.add_precinct()`, the records the generator writes), the block she
## lives on and a swing park (a one-block park with a playground, planned and carved as the generator
## plans and carves one and painted by the map's own repaint). A suite that asks what a seal, a
## closure, a placement or a cordon does beside one pit, on one precinct, round one home or round one
## park draws the ground it needs, and no seed has to be found for a city that
## happens to lay it. The limits of `StreetMap` hold (writing-tests, "Which map a test uses"): no calm
## ground and no block plans.

## The day the swing park is the one the day's task sends her to (`BlockPlan.force_open_on()`), the
## swing's own.
const SWING_DAY := 12
## The side of the swing park's playground, in tiles.
const PLAYGROUND_SIDE := 3

## The streets of a full-size map with its main road on vertical corridor `main_road`, a street tree on
## each of `trees`, a precinct on each of `precincts` (`StreetMap.full()` says how a span reads) and,
## where `home_block` is no negative coordinate, her home on that block with its door notch on the
## block's south side, and, where `swing_park` is no negative coordinate, a park on that block that the
## day `SWING_DAY` sends her to: its whole block open ground, a playground of `PLAYGROUND_SIDE` tiles
## in its middle, and a park on each of `parks`: its whole block open ground, calm every day, and on each
## of `zones`, a park of more than one block (the blocks it covers), the streets between its blocks absorbed. The streets
## are `lattice`'s.
static func drawn(main_road: int, trees: Array[Vector2i] = [], precincts: Array[Vector4i] = [],
		home_block := Vector2i(-1, -1), swing_park := Vector2i(-1, -1),
		alleys: Array[Vector2i] = [], swing_blocks := Vector2i.ONE,
		parks: Array[Vector2i] = [], lattice := Lattices.game(), zones: Array[Rect2i] = []) -> CityMap:
	var map := StreetMap.full(main_road, precincts, lattice)
	map.set_recipe_trees(trees)
	var notch := Rect2i()
	if home_block.x >= 0:
		var rect := map.lattice().block_rect(home_block)
		notch = Rect2i(rect.position.x + rect.size.x / 2 - 1, rect.end.y - 2, 2, 2)
		map.record_home_block(home_block)
		map.lay_home(notch)
	for block in alleys:
		_lay_an_alley(map, block)
	for block in parks:
		_lay_a_park(map, Rect2i(block, Vector2i.ONE))
	for footprint in zones:
		_lay_a_park(map, footprint)
	if swing_park.x >= 0:
		_lay_the_swing_park(map, swing_park, swing_blocks)
	elif not (alleys.is_empty() and parks.is_empty() and zones.is_empty()):
		_paint(map)
	if notch.has_area():
		map.fill_rect(notch, GameEnums.TileType.HOME)
	map.keep_dawn_ground()
	map.lay_fixtures()
	return map

## `drawn()` streets with the power station recorded over the two blocks of `station`, one beside the other, the street
## between them built over, and its door on the middle two tiles of the first block's south street.
static func with_a_station(main_road: int, home_block: Vector2i, station: Rect2i) -> CityMap:
	var map := drawn(main_road, [], [], home_block)
	var between := map.street_network().beside_block(station.position, StreetNetwork.Side.EAST)
	map.mark_street_absent(between.key())
	map.fill_rect(between.tile_rect(), GameEnums.TileType.BUILDING)
	var lot := map.lattice().block_rect(station.position)
	var door := Rect2i(lot.position.x + (lot.size.x - CityMap.POWER_STATION_DOOR_TILES) / 2, lot.end.y,
			CityMap.POWER_STATION_DOOR_TILES, 1)
	map.record_power_station(station,
			map.street_network().beside_block(station.position, StreetNetwork.Side.SOUTH).key(), door)
	map.keep_dawn_ground()
	map.lay_fixtures()
	return map

## Plans `anchor` as a park that stays one until the swing's day, is forced open on it and is taken once she
## reaches the swing (the arc `CityGenerator` ends the swing park's in), carves the lot of `blocks`
## blocks it anchors as open ground with a playground in its middle, and paints it for that day. A
## lot of more than one block is a zone: its blocks belong to the anchor and the streets between them
## are absent from the lattice, as `CityGenerator` records a calm zone.
static func _lay_the_swing_park(map: CityMap, anchor: Vector2i, blocks: Vector2i) -> void:
	var footprint := Rect2i(anchor, blocks)
	var lot := map.lattice().blocks_rect(footprint)
	var plan := BlockPlan.of(GameEnums.BlockPurpose.PARK)
	plan.force_open_on(SWING_DAY)
	plan.then(GameEnums.BlockPurpose.REQUISITIONED, SWING_DAY, GameEnums.BlockCause.TAKEN)
	map.plan_block(anchor, plan)
	_record_the_zone(map, footprint)
	var layout := BlockLayout.new()
	layout.carve_open_ground(lot)
	var middle := lot.position + (lot.size - Vector2i(PLAYGROUND_SIDE, PLAYGROUND_SIDE)) / 2
	layout.carve_playground(Rect2i(middle, Vector2i(PLAYGROUND_SIDE, PLAYGROUND_SIDE)))
	map.carve_block(anchor, layout)
	_paint(map)

## Records a lot of more than one block as `CityGenerator` records a calm zone: its blocks belong to the
## first of them and the streets between them are absent from the lattice. Nothing for one block.
static func _record_the_zone(map: CityMap, footprint: Rect2i) -> void:
	if footprint.size == Vector2i.ONE:
		return
	var anchor := footprint.position
	map.record_zone(anchor, footprint)
	for y in range(footprint.position.y, footprint.end.y):
		for x in range(footprint.position.x, footprint.end.x):
			map.record_zone_member(Vector2i(x, y), anchor)
	for y in range(footprint.position.y + 1, footprint.end.y):
		for x in range(footprint.position.x, footprint.end.x):
			map.mark_street_absent(Vector3i(x, y, 0))
	for x in range(footprint.position.x + 1, footprint.end.x):
		for y in range(footprint.position.y, footprint.end.y):
			map.mark_street_absent(Vector3i(x, y, 1))

## Plans the blocks `footprint` covers as one park that stays one, and carves its whole lot as open ground.
static func _lay_a_park(map: CityMap, footprint: Rect2i) -> void:
	var anchor := footprint.position
	map.plan_block(anchor, BlockPlan.of(GameEnums.BlockPurpose.PARK))
	_record_the_zone(map, footprint)
	var layout := BlockLayout.new()
	layout.carve_open_ground(map.lattice().blocks_rect(footprint))
	map.carve_block(anchor, layout)

## `drawn()` streets with a through-alley across `block`, two tiles deep from the block's tile row `row`, so that its mouths
## open onto the two streets that run up beside it.
static func with_an_alley_across(main_road: int, block: Vector2i, row: int) -> CityMap:
	var map := StreetMap.full(main_road)
	var rect := map.lattice().block_rect(block)
	_carve_an_alley(map, block, Rect2i(rect.position + Vector2i(0, row), Vector2i(rect.size.x, 2)))
	_paint(map)
	map.keep_dawn_ground()
	map.lay_fixtures()
	return map

## Paints the map's planned blocks as the day `SWING_DAY` has them (`CityMap.repaint()`): the alleys a case
## draws are alley ground only once painted, which the swing park's own laying does for itself.
static func _paint(map: CityMap) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), SWING_DAY)
	map.repaint(state)

## Plans `block` as a residential block with a through-alley down the middle of it, two tiles wide, as
## the generator carves one: a place for the resistance's chalk mark.
static func _lay_an_alley(map: CityMap, block: Vector2i) -> void:
	var rect := map.lattice().block_rect(block)
	_carve_an_alley(map, block, Rect2i(rect.position + Vector2i(rect.size.x / 2 - 1, 0), Vector2i(2, rect.size.y)))

## Plans `block` as a residential block and carves the through-alley `alley` out of it.
static func _carve_an_alley(map: CityMap, block: Vector2i, alley: Rect2i) -> void:
	map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.RESIDENTIAL))
	var layout := BlockLayout.new()
	layout.carve_alley(alley)
	map.add_alley(layout.alley_rect())
	map.carve_block(block, layout)
