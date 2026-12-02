extends RefCounted
## `NeighborStarts`, the tiles day 10's neighbor is drawn from, over a street laid out by hand (a
## sidewalk two tiles wide and forty long, home at its west end, so a tile's walk from the door is
## known) with the rules a start is held to a stand-in (`_Siting`) that refuses the tiles it is
## told to and records which tiles it was asked the day's fixed half of the ground for.

## The walk asked for, and how far either side of it a start may be: tiles of walk from the door.
const WANTED := 20
const BAND := 3
## How far from her a start has to be.
const CLEAR := 160.0

## The rules a start is held to, asked of a tile: what each half of `CONTACT_GROUND` refuses is set
## by the case, and which tiles `LEGAL_GROUND` was asked of is kept in the order asked.
class _Siting:
	extends SpawnSiting
	var not_legal := {}
	var not_open := {}
	var legal_asked: Array[Vector2i] = []
	var open_asked: Array[Vector2i] = []

	func _init(map: CityMap) -> void:
		super(map, null)

	## Overrides SpawnSiting.allows.
	func allows(rule: Rule, _asked: Ask, at: Vector2) -> bool:
		var tile := map().world_to_tile(at)
		if rule == Rule.LEGAL_GROUND:
			legal_asked.append(tile)
			return not not_legal.has(tile)
		open_asked.append(tile)
		return not not_open.has(tile)

	## Overrides SpawnSiting.is_open_where_legal.
	func is_open_where_legal(_asked: Ask, tile: Vector2i) -> bool:
		open_asked.append(tile)
		return not not_open.has(tile)

	## Overrides SpawnSiting.open_where_legal.
	func open_where_legal(_asked: Ask, tiles: Array[Vector2i]) -> Array[Vector2i]:
		var open: Array[Vector2i] = []
		for tile in tiles:
			open_asked.append(tile)
			if not not_open.has(tile):
				open.append(tile)
		return open

## A map whose sidewalk list is the test's to make again, as a repaint makes the map's own again.
class _RepaintedMap:
	extends CityMap
	var _sidewalk: Array[Vector2i] = []
	var _centres_made := 0

	## How many tile centres the map has been asked for.
	func centres_made() -> int:
		return _centres_made

	## Overrides WorldMap.tile_to_world.
	func tile_to_world(tile: Vector2i) -> Vector2:
		_centres_made += 1
		return super(tile)

	func _init(size: Vector2i) -> void:
		super(size)

	## Makes the list again, row by row, as `CityMap.tiles_of_type()` lists a type.
	func list_the_sidewalk() -> void:
		var listed: Array[Vector2i] = []
		for y in size_in_tiles().y:
			for x in size_in_tiles().x:
				if tile_at(Vector2i(x, y)) == GameEnums.TileType.SIDEWALK:
					listed.append(Vector2i(x, y))
		_sidewalk = listed

	## Overrides CityMap.tiles_of_type.
	func tiles_of_type(type: GameEnums.TileType) -> Array[Vector2i]:
		return _sidewalk if type == GameEnums.TileType.SIDEWALK else super(type)

func run(t: TestRunner) -> void:
	_test_the_band_of_the_walk_is_offered_in_the_order_of_the_sidewalk(t)
	_test_a_tile_near_her_or_refused_by_either_half_of_the_ground_is_left_out(t)
	_test_is_offered_answers_as_offered_lists(t)
	_test_the_dawns_ask_is_the_ground_asked_once_and_the_answer_the_same(t)
	_test_what_the_day_shuts_after_the_dawn_is_still_asked(t)
	_test_forgetting_asks_the_ground_again(t)
	_test_a_day_record_written_after_the_dawn_asks_the_ground_again(t)
	_test_a_start_a_pixel_either_side_of_her_distance_is_decided_as_the_distance_asks(t)
	_test_a_sidewalk_made_after_an_offer_is_in_the_next(t)
	_test_the_dawns_prime_lists_the_sidewalk_so_the_tick_that_draws_the_start_does_not(t)

func _street() -> CityMap:
	return _laid_out(CityMap.new(Vector2i(40, 12)))

## `map`, 40 tiles by 12, laid out as the street.
func _laid_out(map: CityMap) -> CityMap:
	map.fill_rect(Rect2i(0, 0, 40, 12), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(0, 5, 40, 2), GameEnums.TileType.SIDEWALK)
	map.lay_home(Rect2i(0, 5, 1, 1))
	return map

func _field(map: CityMap) -> PackedInt32Array:
	return map.walk_field(map.world_to_tile(map.doorstep_world_position()))

## The sidewalk's tiles whose walk from the door is `wanted` ± `BAND`, row by row, west to east.
func _band_of(map: CityMap, wanted := WANTED) -> Array[Vector2i]:
	var field := _field(map)
	var band: Array[Vector2i] = []
	for y: int in [5, 6]:
		for x in 40:
			var walk := map.distance_at(field, Vector2i(x, y))
			if walk >= 0 and absi(walk - wanted) <= BAND:
				band.append(Vector2i(x, y))
	return band

func _test_the_band_of_the_walk_is_offered_in_the_order_of_the_sidewalk(t: TestRunner) -> void:
	var map := _street()
	var starts := NeighborStarts.new(map, _Siting.new(map), BAND, CLEAR)
	var offered := starts.offered(_field(map), WANTED, SpawnSiting.Ask.new(), Vector2.INF)
	t.check(offered.size() == 2 * (2 * BAND + 1), "a street two tiles wide has a band of two rows (%d)"
			% offered.size())
	t.check(offered == _band_of(map),
			"the tiles of walk %d ± %d, north row first and west to east (%s)" % [WANTED, BAND, offered])

func _test_a_tile_near_her_or_refused_by_either_half_of_the_ground_is_left_out(t: TestRunner) -> void:
	var map := _street()
	var siting := _Siting.new(map)
	var starts := NeighborStarts.new(map, siting, BAND, CLEAR)
	var band := _band_of(map)
	siting.not_legal[band[1]] = true
	siting.not_open[band[2]] = true
	var her := map.tile_to_world(band[10])
	var offered := starts.offered(_field(map), WANTED, SpawnSiting.Ask.new(), her)
	t.check(not offered.has(band[1]), "a tile that is not legal ground is not offered")
	t.check(not offered.has(band[2]), "a tile something stands on is not offered")
	var near := 0
	for tile in band:
		if map.tile_to_world(tile).distance_to(her) < CLEAR:
			near += 1
			t.check(not offered.has(tile), "%s is within %.0fpx of her and is not offered" % [tile, CLEAR])
	t.check(near > 0, "some of the band was near her (%d)" % near)
	var wanted_offered := 0
	for tile in band:
		if map.tile_to_world(tile).distance_to(her) >= CLEAR and tile != band[1] and tile != band[2]:
			wanted_offered += 1
	t.check(offered.size() == wanted_offered,
			"every other tile of the band is (%d, wanted %d)" % [offered.size(), wanted_offered])

func _test_is_offered_answers_as_offered_lists(t: TestRunner) -> void:
	var map := _street()
	var siting := _Siting.new(map)
	var starts := NeighborStarts.new(map, siting, BAND, CLEAR)
	var band := _band_of(map)
	siting.not_legal[band[3]] = true
	siting.not_open[band[4]] = true
	var her := map.tile_to_world(band[8])
	var field := _field(map)
	var offered := starts.offered(field, WANTED, SpawnSiting.Ask.new(), her)
	var agree := true
	for tile: Vector2i in map.tiles_of_type(GameEnums.TileType.SIDEWALK):
		if starts.is_offered(field, WANTED, tile, SpawnSiting.Ask.new(), her) != offered.has(tile):
			agree = false
	t.check(agree, "a tile is offered exactly where the list has it, over every sidewalk tile")

func _test_the_dawns_ask_is_the_ground_asked_once_and_the_answer_the_same(t: TestRunner) -> void:
	var map := _street()
	var siting := _Siting.new(map)
	var starts := NeighborStarts.new(map, siting, BAND, CLEAR)
	var band := _band_of(map)
	siting.not_legal[band[5]] = true
	var field := _field(map)
	var ask := SpawnSiting.Ask.new()
	var fresh := starts.offered(field, WANTED, ask, Vector2.INF)
	siting.legal_asked.clear()
	starts.prime(field, WANTED, ask)
	t.check(siting.legal_asked.size() == band.size(),
			"the dawn asks the legal ground of each tile of the band once (%d of %d)"
			% [siting.legal_asked.size(), band.size()])
	siting.legal_asked.clear()
	var primed := starts.offered(field, WANTED, ask, Vector2.INF)
	t.check(siting.legal_asked.is_empty(),
			"the tick that draws the start asks it of none (%d asked)" % siting.legal_asked.size())
	t.check(primed == fresh, "and offers what it offered unprimed")
	t.check(siting.open_asked.size() == 2 * (band.size() - 1),
			"what stands on a tile is asked of each tile of the band every time, but the one not legal (%d)"
			% siting.open_asked.size())

func _test_what_the_day_shuts_after_the_dawn_is_still_asked(t: TestRunner) -> void:
	var map := _street()
	var siting := _Siting.new(map)
	var starts := NeighborStarts.new(map, siting, BAND, CLEAR)
	var band := _band_of(map)
	var field := _field(map)
	var ask := SpawnSiting.Ask.new()
	starts.prime(field, WANTED, ask)
	siting.not_open[band[6]] = true
	t.check(not starts.offered(field, WANTED, ask, Vector2.INF).has(band[6]),
			"a body drawn after the dawn takes its tile out of the offer")
	# A tile the dawn's band left out is asked when the day's walk moves it in.
	var moved := _band_of(map, WANTED + 2)
	siting.legal_asked.clear()
	var offered := starts.offered(field, WANTED + 2, ask, Vector2.INF)
	var still_open := moved.size() - (1 if moved.has(band[6]) else 0)
	t.check(offered.size() == still_open,
			"the band of a longer walk is offered but for the tile a body stands on (%d, wanted %d)"
			% [offered.size(), still_open])
	var new_tiles := 0
	for tile in moved:
		if not band.has(tile):
			new_tiles += 1
	t.check(new_tiles > 0 and siting.legal_asked.size() == new_tiles,
			"and only the tiles the dawn's band did not hold are asked the legal ground (%d of %d)"
			% [siting.legal_asked.size(), new_tiles])

## **A closure or a seal written after the dawn's ask is seen**: the kept answers are the day record's
## as the dawn read it (`CityMap.day_record_version()`), so a write to the record (a soft seal stood
## mid-walk, a street closed) has the next offer ask the legal ground of every tile afresh.
func _test_a_day_record_written_after_the_dawn_asks_the_ground_again(t: TestRunner) -> void:
	var map := _street()
	var siting := _Siting.new(map)
	var starts := NeighborStarts.new(map, siting, BAND, CLEAR)
	var band := _band_of(map)
	var field := _field(map)
	var ask := SpawnSiting.Ask.new()
	starts.prime(field, WANTED, ask)
	siting.not_legal[band[4]] = true
	siting.legal_asked.clear()
	t.check(starts.offered(field, WANTED, ask, Vector2.INF).has(band[4]) and siting.legal_asked.is_empty(),
			"with the record as the dawn left it, the kept answer stands and nothing is asked")
	map.seal_soft_tile(Vector2i(30, 5))
	var offered := starts.offered(field, WANTED, ask, Vector2.INF)
	t.check(not offered.has(band[4]) and siting.legal_asked.size() == band.size(),
			"after the record is written to, the legal ground is asked of the band again (%d of %d)"
			% [siting.legal_asked.size(), band.size()])
	siting.legal_asked.clear()
	starts.offered(field, WANTED, ask, Vector2.INF)
	t.check(siting.legal_asked.is_empty(), "and the answers are kept again under the record as it now stands")

func _test_forgetting_asks_the_ground_again(t: TestRunner) -> void:
	var map := _street()
	var siting := _Siting.new(map)
	var starts := NeighborStarts.new(map, siting, BAND, CLEAR)
	var field := _field(map)
	var ask := SpawnSiting.Ask.new()
	starts.prime(field, WANTED, ask)
	starts.forget()
	siting.legal_asked.clear()
	starts.offered(field, WANTED, ask, Vector2.INF)
	t.check(siting.legal_asked.size() == _band_of(map).size(),
			"the next day's ground is asked afresh (%d)" % siting.legal_asked.size())

## **A start whose centre lies a fraction of a pixel either side of `CLEAR` from her is decided by
## the distance itself**: `offered()` sorts the tiles far inside or outside by squares and asks the
## ones near the distance as `is_offered()` does, so a tile 160.4px from her is offered and one
## 159.6px from her is not, whichever way the squares round.
func _test_a_start_a_pixel_either_side_of_her_distance_is_decided_as_the_distance_asks(t: TestRunner) -> void:
	var map := _street()
	var starts := NeighborStarts.new(map, _Siting.new(map), BAND, CLEAR)
	var field := _field(map)
	var ask := SpawnSiting.Ask.new()
	var tile := _band_of(map)[3]
	var agree := true
	for beyond: float in [0.4, -0.4]:
		var her := map.tile_to_world(tile) + Vector2(CLEAR + beyond, 0.0)
		var offered := starts.offered(field, WANTED, ask, her)
		t.check(offered.has(tile) == (beyond > 0.0),
				"%.1fpx past %.0fpx from her, %s is %soffered" % [beyond, CLEAR, tile,
				"" if beyond > 0.0 else "not "])
		for other: Vector2i in map.tiles_of_type(GameEnums.TileType.SIDEWALK):
			if starts.is_offered(field, WANTED, other, ask, her) != offered.has(other):
				agree = false
	t.check(agree, "and every tile is offered exactly where is_offered() says, at both")

## **The sidewalk's tiles are listed again once the map's own list is made again** (`repaint()` at a
## day's dawn makes it again over the same map): a tile in a new list is in the offer after it, in the
## new list's order, and a list kept from before would miss it.
func _test_a_sidewalk_made_after_an_offer_is_in_the_next(t: TestRunner) -> void:
	var map := _RepaintedMap.new(Vector2i(40, 12))
	_laid_out(map)
	map.list_the_sidewalk()
	var starts := NeighborStarts.new(map, _Siting.new(map), BAND, CLEAR)
	starts.offered(_field(map), WANTED, SpawnSiting.Ask.new(), Vector2.INF)
	var added := Vector2i(WANTED, 4)
	map.set_tile(added, GameEnums.TileType.SIDEWALK)
	map.list_the_sidewalk()
	var offered := starts.offered(_field(map), WANTED, SpawnSiting.Ask.new(), Vector2.INF)
	t.check(offered.has(added) and offered.size() == 2 * (2 * BAND + 1) + 1,
			"a sidewalk tile laid in the band when the list was made again is offered (%d tiles)"
			% offered.size())
	t.check(not offered.is_empty() and offered[0] == added,
			"and first, being on the row above the street, as the new list has it")

## **The sidewalk is listed at the dawn** (`prime()`), with the centre of each tile, so the tick that
## draws the start makes no tile's centre of the thousands the map holds: it reads the list.
func _test_the_dawns_prime_lists_the_sidewalk_so_the_tick_that_draws_the_start_does_not(t: TestRunner) -> void:
	var map := _RepaintedMap.new(Vector2i(40, 12))
	_laid_out(map)
	map.list_the_sidewalk()
	var starts := NeighborStarts.new(map, _Siting.new(map), BAND, CLEAR)
	var field := _field(map)
	var ask := SpawnSiting.Ask.new()
	var before_prime := map.centres_made()
	starts.prime(field, WANTED, ask)
	t.check(map.centres_made() - before_prime >= 2 * 40,
			"the dawn makes the centre of each of the street's 80 tiles (%d made)"
			% (map.centres_made() - before_prime))
	var before := map.centres_made()
	starts.offered(field, WANTED, ask, Vector2.INF)
	t.check(map.centres_made() == before,
			"the tick that draws the start makes none (%d made)" % (map.centres_made() - before))
