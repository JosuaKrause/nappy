extends RefCounted
## The city degrades: `Tuning.degradation_for()`, the cracked ground `GroundTiles` picks from it,
## the litter and garbage sacks it places, and the storefronts and windows a building shutters.
##
## None of this touches a walkable tile, a cost or a lane — it is presentation read off one curve
## — so what is checked here is the curve's own shape and that every downstream picker reads it
## the same way: deterministic per tile, non-decreasing with the day, and off entirely before the
## city has anything to show.

const UI := preload("res://tests/ui_screens.gd")
## What a building's front shows, read off the pictures it was drawn with.
const FrontReads := preload("res://tests/front_reads.gd")

const BASE_SEED := 40200
const SEEDS := 3

func run(t: TestRunner) -> void:
	_test_the_curve(t)
	_test_cracks_are_deterministic_and_grow(t)
	_test_pavement_cracks_before_road(t)
	_test_litter_stays_off_roads_and_calm_ground(t)
	_test_litter_grows_with_the_day(t)
	_test_sacks_wait_for_the_curve_then_alleys_before_fronts(t)
	await _test_a_boarded_house_has_nobody_behind_it(t)
	await _test_a_tall_window_burns_out_tall(t)
	await _test_ambient_shuttering_waits_for_the_curve(t)
	await _test_shops_beside_each_other_differ_and_stay_what_they_are(t)

# ---------------------------------------------------------------------- the curve ---

func _test_the_curve(t: TestRunner) -> void:
	t.check(Tuning.degradation_for(1) == 0.0, "day 1 is before the curve starts")
	t.check(Tuning.degradation_for(Tuning.DEGRADATION_FIRST_DAY - 1) == 0.0,
			"the day before DEGRADATION_FIRST_DAY is still zero")
	t.check(Tuning.degradation_for(Tuning.DEGRADATION_FIRST_DAY) > 0.0,
			"the curve's own first day already shows some decline, not the day after")
	t.check(Tuning.degradation_for(Tuning.RUN_LENGTH_DAYS) == 1.0,
			"the curve reaches its maximum on the run's last day")
	var last := -1.0
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var value := Tuning.degradation_for(day)
		t.check(value >= last, "the curve never drops from one day to the next (day %d)" % day)
		last = value

# ---------------------------------------------------------------------- cracks ---

## Every tile of `type` in the map, so the crack tests do not care which block purposes a seed
## happened to generate.
static func _tiles_of(map: CityMap, type: GameEnums.TileType) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.tile_at(tile) == type:
				found.append(tile)
	return found

static func _count_cracked(map: CityMap, tiles: Array[Vector2i], day: int) -> int:
	var count := 0
	for tile in tiles:
		if GroundTiles.source_for(map, tile, day) != GroundTiles.source_for(map, tile, 1):
			count += 1
	return count

func _test_cracks_are_deterministic_and_grow(t: TestRunner) -> void:
	for i in SEEDS:
		var map := CityGenerator.generate(BASE_SEED + i, Lattices.game())
		var sidewalks := _tiles_of(map, GameEnums.TileType.SIDEWALK)
		var baseline := {}
		for tile in sidewalks:
			baseline[tile] = GroundTiles.source_for(map, tile, 1)

		var last_count := -1
		for day: int in [1, Tuning.DEGRADATION_FIRST_DAY, 8, 11, Tuning.RUN_LENGTH_DAYS]:
			var count := 0
			for tile in sidewalks:
				var source := GroundTiles.source_for(map, tile, day)
				t.check(source == GroundTiles.source_for(map, tile, day),
						"the same tile on the same day always answers the same source")
				if source != baseline[tile]:
					count += 1
			if last_count >= 0:
				t.check(count >= last_count,
						"the share of cracked sidewalk tiles never drops from day to day (seed %d, day %d)"
						% [BASE_SEED + i, day])
			last_count = count
		t.check(_count_cracked(map, sidewalks, 1) == 0, "day 1 has no cracked sidewalk tiles")

## **The pavement cracks before the road**: a tile's severity is drawn from its own place and the
## city's seed, whatever ground it is, so the same place laid as road and laid as sidewalk is the same
## draw read against two thresholds, and everything the road shows cracked on a day the sidewalk shows
## cracked too, with some of the sidewalk cracked where the road still is not. Two hand-made yards of
## one ground each stand in for the city, so the answer is exact and no seed is asked
## (**writing-tests**: a share over generated cities is a measurement, not a test).
func _test_pavement_cracks_before_road(t: TestRunner) -> void:
	var size := Vector2i(40, 40)
	var pavement := CityMap.new(Lattices.game(), size)
	pavement.fill_rect(Rect2i(Vector2i.ZERO, size), GameEnums.TileType.SIDEWALK)
	var road := CityMap.new(Lattices.game(), size)
	road.fill_rect(Rect2i(Vector2i.ZERO, size), GameEnums.TileType.ROAD)
	# Only the places where both grounds are plain asphalt and plain paving, the ones that crack: a
	# kerb or a lane line is drawn as it is on every day.
	var tiles: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y)
			if GroundTiles.source_for(pavement, tile, 1) == GroundTiles.SIDEWALK \
					and GroundTiles.source_for(road, tile, 1) == GroundTiles.ROAD:
				tiles.append(tile)
	t.check(tiles.size() > 400, "there are plain places to ask (%d)" % tiles.size())
	var sidewalk_only := 0
	for day: int in [Tuning.DEGRADATION_FIRST_DAY, 8, 11, Tuning.RUN_LENGTH_DAYS]:
		var road_only := 0
		for tile in tiles:
			var road_cracked := GroundTiles.source_for(road, tile, day) != GroundTiles.source_for(road, tile, 1)
			var pavement_cracked := GroundTiles.source_for(pavement, tile, day) \
					!= GroundTiles.source_for(pavement, tile, 1)
			if road_cracked and not pavement_cracked:
				road_only += 1
			if pavement_cracked and not road_cracked:
				sidewalk_only += 1
		t.check(road_only == 0,
				"on day %d no place shows a cracked road and an uncracked sidewalk (%d do)" % [day, road_only])
	t.check(sidewalk_only > 0,
			"and some sidewalk is cracked where the road is not (%d places)" % sidewalk_only)

# ---------------------------------------------------------------------- litter ---

func _test_litter_stays_off_roads_and_calm_ground(t: TestRunner) -> void:
	for i in SEEDS:
		var map := CityGenerator.generate(BASE_SEED + i, Lattices.game())
		var placed := Litter.placed(map, Tuning.RUN_LENGTH_DAYS)
		t.check(not placed.is_empty(), "the last day places at least some litter (seed %d)" % [BASE_SEED + i])
		for entry in placed:
			var tile := map.world_to_tile(entry.position)
			var type := map.tile_at(tile)
			t.check(type != GameEnums.TileType.ROAD and type != GameEnums.TileType.CROSSING,
					"no litter decal lands on the road's own lanes")
			t.check(not Tile.is_calm(type), "no litter decal lands inside a calm area")

func _test_litter_grows_with_the_day(t: TestRunner) -> void:
	var map := CityGenerator.generate(BASE_SEED, Lattices.game())
	t.check(Litter.placed(map, 1).is_empty(), "day 1 places no litter")
	var last := 0
	for day: int in [Tuning.DEGRADATION_FIRST_DAY, 8, 11, Tuning.RUN_LENGTH_DAYS]:
		var count := Litter.placed(map, day).size()
		t.check(count >= last, "litter count never drops from day to day")
		last = count

# ---------------------------------------------------------------------- sacks ---

func _test_sacks_wait_for_the_curve_then_alleys_before_fronts(t: TestRunner) -> void:
	var map := CityGenerator.generate(BASE_SEED, Lattices.game())
	t.check(GarbageSacks.placed(map, Tuning.DEGRADATION_FIRST_DAY - 1).is_empty(),
			"no sack stands before the curve starts")
	var at_onset := GarbageSacks.placed(map, Tuning.DEGRADATION_FIRST_DAY)
	for entry in at_onset:
		var tile := map.world_to_tile(entry.position)
		t.check(map.tile_at(tile) == GameEnums.TileType.ALLEY,
				"on the curve's own first day, every sack stands in an alley")
	if GarbageSacks.FRONT_DAY <= Tuning.RUN_LENGTH_DAYS:
		var at_front_day := GarbageSacks.placed(map, GarbageSacks.FRONT_DAY)
		for entry in at_front_day:
			var tile := map.world_to_tile(entry.position)
			var type := map.tile_at(tile)
			t.check(type == GameEnums.TileType.ALLEY or type == GameEnums.TileType.SIDEWALK,
					"a sack only ever stands in an alley or on a sidewalk")

# ---------------------------------------------------------------------- buildings ---

## `count` houses of three floors and five bays in `district`, in the tree, each with rolls of its own. What a burnt
## one is drawn with is `tests/test_front_grid_readers.gd`'s.
func _houses(t: TestRunner, count: int, district: GameEnums.BlockPurpose) -> Array[Building]:
	var houses: Array[Building] = []
	for i in count:
		var building := FrontReads.new_building()
		building.stand_on(Rect2i(i * 11, 0, 10, 9), Vector2(10, 9) * Building.TILE, i, district, 6 * Building.TILE)
		building.position = Vector2(i * 200.0, i * 137.0)
		t.add_child(building)
		houses.append(building)
	return houses

func _test_a_boarded_house_has_nobody_behind_it(t: TestRunner) -> void:
	for district: GameEnums.BlockPurpose in [GameEnums.BlockPurpose.COMMERCIAL, GameEnums.BlockPurpose.RESIDENTIAL]:
		for building in _houses(t, 3, district):
			building.show_condition(Building.Condition.BOARDED)
			building.show_day(Tuning.RUN_LENGTH_DAYS)
			await UI.frames(t, 2)
			var front := FrontReads.look(building)
			t.check(not front.windows().is_empty() and front.windows().values().all(
					func(look: String) -> bool: return look in ["boarded", "broken"]),
					"a boarded house's windows are boards and broken panes (%s)" % [front.windows().values()])
			t.check(front.shops().is_empty() == (district != GameEnums.BlockPurpose.COMMERCIAL) and front.shops().values().all(
					func(shop: String) -> bool: return shop.ends_with("_boarded")),
					"and its shops are boarded up (%s)" % [front.shops().values()])
			building.free()

## **A burnt window has the size of the one that burned**: a front is drawn lived in and then burnt, and
## the windows that were tall are the ones drawn burnt tall.
func _test_a_tall_window_burns_out_tall(t: TestRunner) -> void:
	var houses := _houses(t, 12, GameEnums.BlockPurpose.RESIDENTIAL)
	await UI.frames(t, 2)
	var before: Array[Array] = []
	for building in houses:
		before.append(_tall_windows(building))
		building.show_condition(Building.Condition.BURNT)
	await UI.frames(t, 2)
	var with_some := 0
	for i in houses.size():
		with_some += int(not before[i].is_empty())
		t.check(_tall_windows(houses[i]) == before[i],
				"house %d's tall windows burn out tall (%s, %s)" % [i, before[i], _tall_windows(houses[i])])
		houses[i].free()
	t.check(with_some > 0 and with_some < houses.size(), "houses with and without tall ones burnt (%d)" % with_some)

static func _tall_windows(building: Building) -> Array:
	var windows := FrontReads.look(building).windows()
	var tall := windows.keys().filter(func(cell: Vector2i) -> bool: return windows[cell].begins_with("tall_"))
	tall.sort()
	return tall

func _test_ambient_shuttering_waits_for_the_curve(t: TestRunner) -> void:
	var houses := _houses(t, 24, GameEnums.BlockPurpose.COMMERCIAL)
	await UI.frames(t, 2)
	var early := 0
	var late := 0
	for building in houses:
		early += _shut_shops(building)
		building.show_day(Tuning.RUN_LENGTH_DAYS)
	await UI.frames(t, 2)
	for building in houses:
		late += _shut_shops(building)
		building.free()
	t.check(early == 0, "a lived-in block shows no shut shop on day 1 (%d)" % early)
	t.check(late > 0, "by the last day some shops have shut ahead of any block turning (%d)" % late)

static func _shut_shops(building: Building) -> int:
	return FrontReads.look(building).shops().values().filter(
			func(shop: String) -> bool: return shop.ends_with("_shut")).size()

## What the shops of `building` sell, by their first bay.
static func _goods_of(building: Building) -> Dictionary[int, String]:
	var goods: Dictionary[int, String] = {}
	var shops := FrontReads.look(building).shops()
	for first in shops:
		goods[first] = shops[first].get_slice("_", 1)
	return goods

func _test_shops_beside_each_other_differ_and_stay_what_they_are(t: TestRunner) -> void:
	var houses := _houses(t, 16, GameEnums.BlockPurpose.COMMERCIAL)
	await UI.frames(t, 2)
	var before: Array[Dictionary] = []
	var sold := {}
	for building in houses:
		var goods := _goods_of(building)
		before.append(goods)
		for first in goods:
			sold[goods[first]] = true
		t.check(goods.size() == 2 and goods[0] != goods[2], "two shops beside each other sell different things (%s)" % [goods])
		building.show_day(Tuning.RUN_LENGTH_DAYS)
		building.show_condition(Building.Condition.BOARDED)
	await UI.frames(t, 2)
	for i in houses.size():
		t.check(_goods_of(houses[i]) == before[i], "house %d's shops stay what they are when it is boarded up" % i)
		houses[i].free()
	t.check(sold.size() == CityKit.Goods.size(), "and every kind of shop is somewhere (%s)" % [sold.keys()])
