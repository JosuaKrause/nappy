extends RefCounted
## M185's fixing half — the home block has fixed visuals: every building on it draws the same on
## every seed (window style, which windows are lit, height, front and roof furniture), and her own
## building — the one lot the door's own world-space span stands in front of — always has the escape's
## three floors, the top one hers, where she lives and the escape begins (PLAYTEST-131), so it never depends on a height
## roll (PLAYTEST-134: "the home building shouldn't depend on the seed. I thought we fixed
## that?"). The neighbor's boarded window (`Building.neighbor_window_floor()`) boards that same
## floor, the top one, down the hall from her own door.
##
## The suite also holds what the city does with the resistance's story at her door: the street door
## drawn sealed on a boot whose scars carry the seal and drawn ordinary again once a lost day 10
## gives the scar back (`City._sync_home_door()`), and the neighbor's window unboarded until the
## fronts are asked to board it (`CityFronts.board_neighbor_window()`), boarded once on one cell,
## and on the same cell when asked again and on a fresh load. When the happenings ask for it is
## `tests/test_resistance_happenings.gd`'s.
##
## **The home block's own lot geometry is seed-independent** —
## `CityGenerator` carves it from the block's size, `CityGenerator.HOME_SIZE_TILES`, the city's least
## rows for a building and the fixed middle block alone, never from `map.city_seed()` — which is what
## makes `City._variant_for()` and `City._height_for()` cheap to fix: each takes an early return for a
## home-block rect to a fixed choice (a hash of the rect's own position alone, or one of two fixed
## wall-row counts) and otherwise runs exactly the code it always has, so a non-home building's own roll
## is untouched. The two pieces beside her doorstep are buildings where each holds the least rows and
## front yards, in no building lot, where it does not (`CityMap.front_yard_lots()`); the cases
## below that count the home block's buildings count its building lots.
##
## Roof furniture needed no code of its own: `Building._build_roof_furniture()` already refuses to
## place anything on a roof under three rows, so a home-block building whose roof is that
## shallow carries none, and the two seeds' furniture is the same wherever it carries any.

## The rows of wall her building has.
const BakedRegions := preload("res://tests/baked_regions.gd")
const HER_WALL_ROWS := City.HOME_BUILDING_FLOORS * FrontGrid.FLOOR_TILES
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const UI := preload("res://tests/ui_screens.gd")
## What a building's front shows, read off the pictures it was drawn with.
const FrontReads := preload("res://tests/front_reads.gd")
## Her street door and the building it stands in front of, read off the city's nodes.
const HomeDoorReads := preload("res://tests/home_door_reads.gd")
## The seed of the run's own state in the door cases.
const RUN_SEED := 2
## The seed PLAYTEST-134 found with only two wall rows on her own building, before this fix.
const SHORT_SEED := 4242
## A second seed with nothing else in common with the first, for the cross-seed comparisons.
const OTHER_SEED := 90210
## How many seeds the cheap, data-only sweeps check — wide enough to mean something without
## building a full `City` scene that many times over.
const WIDE_SWEEP_SEEDS := 60
## How many seeds the full-`City` sweep checks — the same order as `tests/test_ground_floor.gd`'s
## own real-city sweep, which is the expensive part of this suite.
const CITY_SWEEP_SEEDS := 6

func run(t: TestRunner) -> void:
	_test_the_home_block_lot_geometry_is_already_seed_independent(t)
	_test_the_home_block_is_her_building_and_the_pieces_beside_her_doorstep(t)
	await _test_her_building_has_its_floors_and_windows(t)
	await _test_every_home_block_building_is_the_same_across_two_seeds(t)
	_test_the_home_block_lot_is_deep_enough_for_her_wall_rows_on_a_spread_of_seeds(t)
	_test_her_building_has_her_wall_rows_on_a_spread_of_seeds(t)
	_test_non_home_buildings_still_roll_the_seed(t)
	_test_non_home_rolls_are_a_function_of_the_seed_and_the_lot(t)
	_test_the_neighbors_window_boards_once_and_stays_on_one_cell(t)
	_test_the_sealed_door_stands_after_a_reload(t)
	_test_a_lost_day_ten_restores_the_ordinary_door(t)
	_test_her_door_swings_open_and_shut_in_the_picture_it_stands_in(t)
	_test_her_door_goes_dark_with_the_city(t)

# ------------------------------------------------------------------- fixtures ---

static func _city_for(t: TestRunner, seed_value: int, library: AtlasLibrary = null) -> City:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var run := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map, null, false, library)
	return city

## What each window of `building` shows, by its bay and floor, read off what the building was drawn with, so it has been
## handed a recording drawer (`FrontReads.watch()`) and drawn.
static func _window_pictures(building: Building) -> Dictionary[Vector2i, String]:
	return FrontReads.look(building).windows()

## Every home-block building rect, sorted so two independently-collected lists compare directly.
static func _home_block_rects(map: CityMap) -> Array[Rect2i]:
	var rects: Array[Rect2i] = []
	for rect in map.building_lots() + map.front_yard_lots():
		if map.is_on_home_block(rect.position):
			rects.append(rect)
	rects.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.position < b.position)
	return rects

## The deepest of the home block's own rects — the one the door notch's world span stands in front
## of, since a wider, shallower notch never outgrows it on any lot `CityGenerator` carves.
static func _deepest_home_block_rect(map: CityMap) -> Rect2i:
	var deepest := Rect2i()
	for rect in map.building_lots():
		if map.is_on_home_block(rect.position) and rect.size.y > deepest.size.y:
			deepest = rect
	return deepest

## Every home-block `Building`, keyed by its own lot.
static func _home_buildings_by_lot(city: City) -> Dictionary:
	var result := {}
	for building: Building in city.buildings():
		if building.is_on_home_block():
			result[building.lot_rect()] = building
	return result

## The roof units standing on `building`'s roof, each a child of the building at its feet:
## `[where, picture]`, `where` from the building's own origin, so the same roof on two cities compares
## directly, in the order they stand.
static func _roof_units_on(building: Building) -> Array:
	var units: Array = []
	for node in building.get_children():
		var unit := node as Building.RoofObject
		if unit != null:
			units.append([unit.position, unit.texture_key])
	return units

## Whether the helper above can see a roof unit at all: some building that is not the home block's
## carries one, and every unit in the city stands on exactly one lot.
func _check_the_units_are_seen(t: TestRunner, city: City, label: String) -> void:
	var with_units := 0
	for building: Building in city.buildings():
		var units := _roof_units_on(building)
		if not building.is_on_home_block() and not units.is_empty():
			with_units += 1
	t.check(with_units > 0, "%s: some building off the home block carries roof units (%d)" % [label, with_units])

# ------------------------------------------------------- the escape's own counts ---

## The windows of each part of the escape's building, as the plan paints them: the part's name
## (`InteriorMap.part_at()`) to how many wall tiles of it are windows.
static func _escape_windows_by_part() -> Dictionary:
	var plan := InteriorMap.build()
	var counts := {}
	for tile: Vector2i in plan.wall_tiles():
		if plan.wall_kind_at(tile) == InteriorTile.Kind.WINDOW:
			var part := InteriorMap.part_at(tile)
			counts[part] = int(counts.get(part, 0)) + 1
	return counts

## Her own building, the one her street door stands in front of, looks like an ordinary house from
## outside: `City.HOME_BUILDING_FLOORS` floors, a window in every bay of every floor but the one her door stands in
## front of on the ground floor, and
## no picture of the escape's walls anywhere. The inside may differ in how many windows a floor has (the
## neighbor's boarded window, for one, is only outside): each hallway and the lobby just has windows
## along its wall, the lobby's off the plan and a hallway's off its picture. The escape walks as many floors as the front shows, the lobby and the two hallways over it.
func _test_her_building_has_its_floors_and_windows(t: TestRunner) -> void:
	var escape := _escape_windows_by_part()
	var floors: Array[String] = ["lobby", "hallway_first", "hallway_second"]
	var walked := 0
	var seen := {}
	for tile: Vector2i in InteriorMap.build().floor_tiles():
		var part := InteriorMap.part_at(tile)
		if not seen.has(part) and (part == "lobby" or part.begins_with("hallway_")):
			walked += 1
		seen[part] = true
	t.check(walked == City.HOME_BUILDING_FLOORS and walked == floors.size(),
			"her building's floors (%d) are the ones the escape walks above the ground (%d)"
			% [City.HOME_BUILDING_FLOORS, walked])
	t.check(int(escape.get("lobby", 0)) >= 8, "the escape's lobby has windows along its wall (%d)"
			% int(escape.get("lobby", 0)))
	_check_the_hallway_wall_pattern(t)
	for seed_value: int in [SHORT_SEED, OTHER_SEED]:
		var library := AtlasLibrary.new()
		var city := _city_for(t, seed_value, library)
		var building: Building = HomeDoorReads.building(city)
		t.check(building != null, "seed %d: her street door stands in front of a building" % seed_value)
		if building == null:
			city.free()
			continue
		FrontReads.watch(building, library)
		await UI.frames(t, 2)
		var front: FrontReads = FrontReads.look(building)
		var stories := building.wall_tiles() / FrontGrid.FLOOR_TILES
		t.check(stories == City.HOME_BUILDING_FLOORS,
				"seed %d: her building shows %d floors (%d)" % [seed_value, City.HOME_BUILDING_FLOORS, stories])
		for level in stories:
			var windows := front.windows().keys().filter(func(cell: Vector2i) -> bool: return cell.y == level).size()
			t.check(windows == building.bays() - int(level == 0),
					"seed %d: floor %d has a window in every bay but her door's (%d of %d bays)"
					% [seed_value, level, windows, building.bays()])
		for entry in front.painted():
			t.check(not String(entry.picture as StringName).begins_with("interior/"),
					"seed %d: no picture of the escape's walls on her front (%s)" % [seed_value, entry.picture])
		city.free()

## Each hallway's north wall is the player's pattern, window and wall lamp three times, a window, the
## lift, a window, wall lamp and window three times (inbox #1971 in merry-swan), fifteen tiles, read off the pictures the
## two hallways are drawn as: what a flash outside lights up on the wall is a window, and nothing else is.
func _check_the_hallway_wall_pattern(t: TestRunner) -> void:
	var library := AtlasLibrary.new()
	library.acquire(BuildingRooms.GROUP)
	var page := library.page_image(BuildingRooms.GROUP)
	for hallway: String in ["hallway_top", "hallway_lower"]:
		var dark := BakedRegions.picture(page, StringName("illustrated/escape-rooms/" + hallway))
		var lit := BakedRegions.picture(page, StringName("illustrated/escape-rooms/" + hallway + "_flash"))
		var row := ""
		for column in InteriorMap.HALLWAY_LENGTH:
			var glass := Rect2i(_HALLWAY_LEFT + column * Tuning.TILE_SIZE + 11, 26, 10, 26)
			row += "W" if _brightness(lit, glass) - _brightness(dark, glass) > _A_WINDOW_LIGHTS_UP_BY else "-"
		t.check(row == "W-W-W-W-W-W-W-W", "%s has its windows where the player put them (%s)" % [hallway, row])
	library.release(BuildingRooms.GROUP)

## Where a hallway's first tile begins on its picture, and how much brighter than in the dark, of 1, a flash makes a window.
const _HALLWAY_LEFT := 9
const _A_WINDOW_LIGHTS_UP_BY := 0.12

static func _brightness(picture: Image, area: Rect2i) -> float:
	var sum := 0.0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			sum += picture.get_pixel(x, y).v
	return sum / area.get_area()

# ------------------------------------------------------------- the lot geometry ---

## The premise the rest of this suite leans on: the home block's own lots — the door's own and the
## two flanking the notch — are the same rects on every seed, because `CityGenerator` derives them from
## `Tuning` constants, the city's least rows and the fixed middle block alone.
func _test_the_home_block_lot_geometry_is_already_seed_independent(t: TestRunner) -> void:
	var short := CityGenerator.generate(SHORT_SEED, Lattices.game())
	var other := CityGenerator.generate(OTHER_SEED, Lattices.game())
	var short_rects := _home_block_rects(short)
	var other_rects := _home_block_rects(other)
	t.check(short_rects == other_rects,
			"the home block's own lot rects are identical on every seed (seed %d: %s, seed %d: %s)"
			% [SHORT_SEED, short_rects, OTHER_SEED, other_rects])

## **The home block is her building and the two pieces beside her doorstep**, on the game's lattice and on the
## fixture of blocks of 10 whose least rows for a building are 4: the home block's building lots, its front
## yards and her doorstep's notch are the block's whole lot with nothing laid twice; each piece beside the
## doorstep is a building where it holds the least rows and a front yard where it does not; and her own
## building, the deepest, holds the wall rows her escape stands in and a roof over them.
func _test_the_home_block_is_her_building_and_the_pieces_beside_her_doorstep(t: TestRunner) -> void:
	for case: Array in [[Lattices.game(), Lattices.game().sizes().house_rows()],
			[Lattices.seven_up_six_across(10, 2), 4]]:
		var lattice: StreetLattice = case[0]
		var least: int = case[1]
		for seed_value: int in [SHORT_SEED, OTHER_SEED, 1000, 8919]:
			var map := CityGenerator.generate(seed_value, Lattices.housed(lattice, least))
			var block := lattice.block_rect(map.home_block_coordinate())
			var home := map.home_tile_rect()
			var covered := home.get_area()
			var rects: Array[Rect2i] = [home]
			var her_building := Rect2i()
			for lot in map.building_lots():
				if block.encloses(lot):
					covered += lot.get_area()
					rects.append(lot)
					her_building = lot if lot.size.y > her_building.size.y else her_building
					var beside := lot.position.y >= home.position.y and lot.end.y <= home.end.y
					t.check(not beside or lot.size.y >= least,
							"seed %d: the building %s beside her doorstep holds %d rows" % [seed_value, lot, least])
			for yard in map.front_yard_lots():
				covered += yard.get_area()
				rects.append(yard)
				t.check(yard.size.y < least and block.encloses(yard),
						"seed %d: the front yard %s is on her block and cannot hold %d rows" % [seed_value, yard, least])
			var overlap := false
			for i in rects.size():
				for j in range(i + 1, rects.size()):
					overlap = overlap or rects[i].intersects(rects[j])
			t.check(covered == block.get_area() and not overlap,
					"seed %d: her block is her building, the two pieces beside her doorstep and the notch, laid once (%d of %d)"
					% [seed_value, covered, block.get_area()])
			t.check(her_building.size.y - 1 >= HER_WALL_ROWS,
					"seed %d: her building (%s) holds %d wall rows and a roof" % [seed_value, her_building,
					HER_WALL_ROWS])

# --------------------------------------------------------------- fixed visuals ---

## Her own building, end to end through `City.build()`, and the two flanking the door notch: the
## same floor count, colour variant, window style, lit-window pattern and roof furniture (see
## the class doc) on two seeds with nothing else in common, including the one
## PLAYTEST-134 found short. The buildings are matched up by lot, since the lots themselves are
## already identical across seeds.
func _test_every_home_block_building_is_the_same_across_two_seeds(t: TestRunner) -> void:
	var short_library := AtlasLibrary.new()
	var other_library := AtlasLibrary.new()
	var short := _city_for(t, SHORT_SEED, short_library)
	var other := _city_for(t, OTHER_SEED, other_library)
	var short_by_lot := _home_buildings_by_lot(short)
	var other_by_lot := _home_buildings_by_lot(other)
	for lot: Rect2i in short_by_lot:
		FrontReads.watch(short_by_lot[lot], short_library)
	for lot: Rect2i in other_by_lot:
		FrontReads.watch(other_by_lot[lot], other_library)
	await UI.frames(t, 2)
	var short_lots := _home_block_rects(CityGenerator.generate(SHORT_SEED, Lattices.game())).size()
	var other_lots := _home_block_rects(CityGenerator.generate(OTHER_SEED, Lattices.game())).size()
	t.check(short_by_lot.size() == short_lots and other_by_lot.size() == other_lots and short_lots > 0,
			"both seeds build a home-block building on each of the block's lots, the front yards too (%d of %d vs %d of %d)"
			% [short_by_lot.size(), short_lots, other_by_lot.size(), other_lots])
	for lot: Rect2i in short_by_lot:
		t.check(other_by_lot.has(lot), "lot %s exists on both seeds" % lot)
		if not other_by_lot.has(lot):
			continue
		var a: Building = short_by_lot[lot]
		var b: Building = other_by_lot[lot]
		t.check(a.wall_tiles() == b.wall_tiles(), "lot %s: floor count matches across seeds" % lot)
		t.check(a.look_variant() == b.look_variant(), "lot %s: colour variant matches across seeds" % lot)
		# A front yard is a low piece with no window.
		t.check(_window_pictures(a).is_empty() == a.is_a_front_yard() and _window_pictures(a) == _window_pictures(b),
				"lot %s: window style and lit-window pattern match across seeds" % lot)
		t.check(a.residence().is_resident() and b.residence().is_resident(),
				"lot %s: the scenery is built on both seeds, so the roof is drawn" % lot)
		# A roof under three rows carries no furniture (see the class doc), and wherever one does carry
		# any it is the same on both seeds.
		t.check(_roof_units_on(a) == _roof_units_on(b)
				and (a.roof_tiles() >= 3 or _roof_units_on(a).is_empty()),
				"lot %s: the same roof furniture on both seeds, none on a roof under three rows" % lot)
	_check_the_units_are_seen(t, short, "seed %d" % SHORT_SEED)
	_check_the_units_are_seen(t, other, "seed %d" % OTHER_SEED)
	short.free()
	other.free()

# --------------------------------------------------------------------- height ---

## `City._wall_of()` needs the door building's own lot at least
## `HER_WALL_ROWS + 1` tiles deep for them to leave a roof at all
## (`Building.wall_tiles()`'s own hard clamp to `rows() - 1`) — checked directly against
## `CityGenerator`'s own output, cheaply, across a wide spread of seeds, rather than building a
## full `City` scene sixty times over. Never found short: see
## `_test_the_home_block_lot_geometry_is_already_seed_independent` for why not — the door
## building's own lot does not move.
func _test_the_home_block_lot_is_deep_enough_for_her_wall_rows_on_a_spread_of_seeds(t: TestRunner) -> void:
	var checked := 0
	for i in WIDE_SWEEP_SEEDS:
		var seed_value := 1000 + i * 8191
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var door_rect := _deepest_home_block_rect(map)
		t.check(door_rect.size.y - 1 >= HER_WALL_ROWS,
				"seed %d: the door building's own lot (%s) is deep enough for %d wall rows and a roof"
				% [seed_value, door_rect, HER_WALL_ROWS])
		checked += 1
	t.check(checked == WIDE_SWEEP_SEEDS, "the sweep checked every seed it asked for (%d)" % checked)

## The same guarantee end to end through a real `City` and `Building.wall_tiles()`, on a smaller
## spread since this one pays for a full city build each time.
func _test_her_building_has_her_wall_rows_on_a_spread_of_seeds(t: TestRunner) -> void:
	var checked := 0
	for i in CITY_SWEEP_SEEDS:
		var seed_value := 500_000 + i * 104_729
		var city := _city_for(t, seed_value)
		var building: Building = HomeDoorReads.building(city)
		t.check(building != null,
				"seed %d: the door notch stands in front of a home-block building" % seed_value)
		if building:
			t.check(building.wall_tiles() == HER_WALL_ROWS,
					"seed %d: her own building has %d wall rows (%d)" % [seed_value, HER_WALL_ROWS, building.wall_tiles()])
			var level := building.neighbor_window_floor()
			t.check(building.has_window_at(level, 0) and not building.has_window_at(level + 1, 0),
					"seed %d: the neighbor's window is on the top floor, hers (floor %d)" % [seed_value, level])
			t.check(level == City.HOME_BUILDING_FLOORS - 1,
					"seed %d: and the escape's top floor (%d)" % [seed_value, level])
			checked += 1
		city.free()
	t.check(checked == CITY_SWEEP_SEEDS, "the sweep built every seed it asked for (%d)" % checked)

# ----------------------------------------------------------- other blocks unchanged ---

## Proof that a non-home building still rolls with the seed: matched by lot across two seeds, at
## least one still differs in colour variant or floor count — if this ever reads zero, the fix
## has stopped being a home-block-only fix.
func _test_non_home_buildings_still_roll_the_seed(t: TestRunner) -> void:
	var short := _city_for(t, SHORT_SEED)
	var other := _city_for(t, OTHER_SEED)
	var short_by_lot := {}
	for building: Building in short.buildings():
		if not building.is_on_home_block():
			short_by_lot[building.lot_rect()] = building
	var compared := 0
	var differing := 0
	var variants_differing := 0
	var same_ground := 0
	var heights_differing := 0
	for building: Building in other.buildings():
		if building.is_on_home_block() or not short_by_lot.has(building.lot_rect()):
			continue
		compared += 1
		var partner: Building = short_by_lot[building.lot_rect()]
		if partner.look_variant() != building.look_variant():
			variants_differing += 1
		if partner.look_variant() != building.look_variant() or partner.wall_tiles() != building.wall_tiles():
			differing += 1
		# The height rolls within the range its block's purpose allows, so it is the lots whose
		# block has the same purpose on both seeds that show the roll itself.
		if partner.district() == building.district() and not building.is_power_station():
			same_ground += 1
			if not is_equal_approx(partner.height(), building.height()):
				heights_differing += 1
	t.check(compared > 20, "the sweep found enough shared non-home lots to compare (%d)" % compared)
	t.check(differing > 0,
			"at least one non-home building still rolls differently across seeds (%d of %d differ)"
			% [differing, compared])
	t.check(variants_differing > 0,
			"at least one non-home building's colour variant still rolls with the seed (%d of %d)"
			% [variants_differing, compared])
	t.check(heights_differing > 0,
			"at least one non-home building's height still rolls with the seed on a block of the "
			+ "same purpose (%d of %d)" % [heights_differing, same_ground])
	short.free()
	other.free()

## What the game hands out for a non-home building is a pure function of the seed and the lot, and
## still a roll: built twice on one seed every non-home building has the same colour variant and
## height; the height is a whole number of tiles, at least one, and leaves a roof of three rows, or of two on
## a lot of four, which keeps its one floor, so a house is as deep as a room and a hallway; and the heights
## of a city are not all one value, so the roll is not a constant.
## Which stream the roll comes from is the game's own business, so it is not copied here.
func _test_non_home_rolls_are_a_function_of_the_seed_and_the_lot(t: TestRunner) -> void:
	for seed_value: int in [SHORT_SEED, OTHER_SEED]:
		var city := _city_for(t, seed_value)
		var again := _city_for(t, seed_value)
		var twin := {}
		for building: Building in again.buildings():
			twin[building.lot_rect()] = building
		var checked := 0
		var heights := {}
		for building: Building in city.buildings():
			if building.is_on_home_block() or building.is_power_station():
				continue
			var rect := building.lot_rect()
			var partner: Building = twin.get(rect)
			t.check(partner != null and partner.look_variant() == building.look_variant(),
					"seed %d, lot %s: a non-home building's colour variant is the same on a rebuilt city"
					% [seed_value, rect])
			t.check(partner != null and is_equal_approx(partner.height(), building.height()),
					"seed %d, lot %s: and so is its height" % [seed_value, rect])
			var tiles := building.height() / float(Tuning.TILE_SIZE)
			var cap := rect.size.y - (3 if rect.size.y > 4 else 2)
			t.check(is_equal_approx(tiles, roundf(tiles)) and tiles >= 1.0 and tiles <= cap,
					"seed %d, lot %s: its height (%.2f tiles) is whole, at least one and at most %d"
					% [seed_value, rect, tiles, cap])
			heights[roundi(tiles)] = true
			checked += 1
		t.check(checked > 0, "seed %d: the rebuild found a non-home building to check" % seed_value)
		# Within one block the lots roll separately: among those of one block (and one depth, whose
		# cap would otherwise tell them apart) there are at least two heights, in at least one group
		# in eight; and among those of one block at least two variants, in at least half the blocks.
		var by_block := {}
		var by_block_and_depth := {}
		for building: Building in city.buildings():
			if building.is_on_home_block() or building.is_power_station():
				continue
			var block := Lattices.game().block_of(building.lot_rect().position)
			by_block[block] = by_block.get(block, []) + [building]
			var key := [block, building.lot_rect().size.y]
			by_block_and_depth[key] = by_block_and_depth.get(key, []) + [building]
		var varied_heights := 0
		var height_groups := 0
		for group: Array in by_block_and_depth.values():
			if group.size() < 2:
				continue
			height_groups += 1
			var seen := {}
			for building: Building in group:
				seen[roundi(building.height())] = true
			if seen.size() >= 2:
				varied_heights += 1
		var varied_variants := 0
		var variant_groups := 0
		for group: Array in by_block.values():
			if group.size() < 2:
				continue
			variant_groups += 1
			var seen := {}
			for building: Building in group:
				seen[building.look_variant()] = true
			if seen.size() >= 2:
				varied_variants += 1
		t.check(height_groups > 0 and varied_heights * 8 >= height_groups,
				"seed %d: at least one block in eight rolls different heights for lots of one depth (%d of %d)"
				% [seed_value, varied_heights, height_groups])
		t.check(variant_groups > 0 and varied_variants * 2 >= variant_groups,
				"seed %d: at least half the blocks roll different colour variants for their lots (%d of %d)"
				% [seed_value, varied_variants, variant_groups])
		t.check(heights.size() >= 2, "seed %d: the non-home heights take more than one value (%s)"
				% [seed_value, heights.keys()])
		city.free()
		again.free()

# ---------------------------------------------------------- the window and the door ---

## The neighbor's boarded window: absent until the city's fronts are asked to board it
## (`CityFronts.board_neighbor_window()`, which the resistance's happenings ask from day 11), then
## set on the one home-block building the door notch stands in front of, and the same cell when
## asked again and on a fresh load of the same seed. Its row, the top floor, is held above.
func _test_the_neighbors_window_boards_once_and_stays_on_one_cell(t: TestRunner) -> void:
	var city := _city_for(t, SHORT_SEED)
	var building := HomeDoorReads.building(city)
	t.check(building != null, "the door notch stands in front of exactly one home-block building")
	if building == null:
		city.free()
		return
	t.check(building.neighbor_window_bay() == -1, "unboarded until the fronts are asked")
	city.fronts().board_neighbor_window()
	var col := building.neighbor_window_bay()
	t.check(col >= 0, "boarded once asked")
	t.check(building.has_window_at(building.neighbor_window_floor(), col),
			"the boarded cell is one of her building's windows")
	city.fronts().board_neighbor_window()
	t.check(building.neighbor_window_bay() == col, "the same cell when asked again")
	var reloaded := _city_for(t, SHORT_SEED)
	reloaded.fronts().board_neighbor_window()
	t.check(HomeDoorReads.building(reloaded).neighbor_window_bay() == col,
			"and the same cell on a fresh load")
	reloaded.free()
	city.free()

## Her street door is sealed on a boot whose scars already carry the seal: `City.build()` reads the
## run's scars once, at boot, which is what a resumed or reloaded run's own boot does (see
## `main.gd`'s two `City.build()` call sites, both after the run has already loaded).
func _test_the_sealed_door_stands_after_a_reload(t: TestRunner) -> void:
	var run := RunState.new()
	run.start_run(RUN_SEED)
	GivenRun.scars(run, [{"id": City.SEALED_DOOR_SCAR, "position": Vector2.ZERO, "since_day": 10}])
	var city: City = CITY_SCENE.instantiate()
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(SHORT_SEED, Lattices.game()))
	t.check(HomeDoorReads.is_sealed(city),
			"a boot whose scars already carry the seal starts the door sealed")
	city.free()

## A lost day 10 gives the scar back (the run's `run_parts.give_back()`) and the next dawn's own
## `_sync_home_door()` puts the ordinary door back, exactly the restore every other scar already
## gets: the door of a city built sealed shows the ordinary one once `start_day()` finds no scar.
func _test_a_lost_day_ten_restores_the_ordinary_door(t: TestRunner) -> void:
	var run := RunState.new()
	run.start_run(RUN_SEED)
	GivenRun.scars(run, [{"id": City.SEALED_DOOR_SCAR, "position": Vector2.ZERO, "since_day": 10}])
	var city: City = CITY_SCENE.instantiate()
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(SHORT_SEED, Lattices.game()))
	t.check(HomeDoorReads.is_sealed(city), "the door starts sealed, or this test checks nothing")
	GivenRun.scars(run, [])
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), ResistanceSteps.NEIGHBOR_DAY)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	city.start_day(state, ResistanceSteps.NEIGHBOR_DAY, rng)
	t.check(not HomeDoorReads.is_sealed(city), "a lost day 10 restores the ordinary door")
	city.free()

## **Her door swings open for her to step out and shut behind her** (every day's start asks it,
## `DoorOpening`), on the city's own door: the open picture, then the ordinary one. **A sealed door
## opens and shuts in its own pictures**: from the raid on, the open door is still the sealed one's,
## with the seal strips cut, and it shuts back to the sealed picture, never to the ordinary door.
func _test_her_door_swings_open_and_shut_in_the_picture_it_stands_in(t: TestRunner) -> void:
	for sealed: bool in [false, true]:
		var run := RunState.new()
		run.start_run(RUN_SEED)
		if sealed:
			GivenRun.scars(run, [{"id": City.SEALED_DOOR_SCAR, "position": Vector2.ZERO,
					"since_day": 10}])
		var city: City = CITY_SCENE.instantiate()
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(SHORT_SEED, Lattices.game()))
		city.home_door().swing_open()
		var opened: Variant = HomeDoorReads.door(city).get("picture")
		city.home_door().swing_shut()
		var shut: Variant = HomeDoorReads.door(city).get("picture")
		if sealed:
			t.check(opened == City.SEALED_OPEN_DOOR_TEXTURE and shut == City.SEALED_DOOR_TEXTURE,
					"a sealed door stands open as the sealed door and shuts to it (%s, %s)" % [opened, shut])
		else:
			t.check(opened == City.OPEN_DOOR_TEXTURE, "her door stands open (%s)" % opened)
			t.check(shut == City.DOOR_TEXTURE, "and shuts to the ordinary door (%s)" % shut)
		city.free()

## Her street door is a picture of its own beside her building, so the city's fronts darken it with the houses
## (`CityFronts.switch_power()`), and light it again with a retried day's power.
func _test_her_door_goes_dark_with_the_city(t: TestRunner) -> void:
	var library := AtlasLibrary.new()
	var city := _city_for(t, SHORT_SEED, library)
	city.home_door().residence().set_resident(true)
	var region := func(dark: bool) -> Texture2D: return library.region(CityKit.her_door(false, false, dark).picture())
	t.check(city.home_door().texture == region.call(false), "her door is lit while the city has power")
	city.fronts().switch_power(false)
	t.check(city.home_door().texture == region.call(true), "and dark with it out")
	city.fronts().switch_power(true)
	t.check(city.home_door().texture == region.call(false), "and lit again when it is back")
	city.free()
