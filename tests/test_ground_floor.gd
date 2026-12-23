extends RefCounted
## **What a front shows where another house stands before it, and how a roof runs on over the house behind.** A tile
## column of a front with a building right south of it, and no ground anybody walks on, has no ground floor
## (`Building.covered_ground_cols()`): nothing of the wall is drawn under that house's roof, the floors over it are
## drawn with their windows, and a door, a shop, a portico and a fire escape stand only in bays wholly in the open. The
## house in front draws its own roof up the wall instead (`Building.extend_roof_over()`), as far as it is high
## (`Building.rows_up_the_wall_of()`), and its roof furniture may stand on that part. Where an alley lies before a
## column (`Building.stand_at_an_alley()`) the wall is plain. And what a front has by its own
## rolls: a fire escape or two, its pots, and none on her block. A public building has the front it is handed
## (`Building.wear()`); what of stone each of them is, is `tests/test_public_front.gd`'s.
##
## What stands in each bay of a front in the open, its windows, its sheets and what burns on it are
## `tests/test_front_grid_readers.gd`'s, and in what order the parts are laid is `tests/test_house_front.gd`'s.
##
## **Every building here is set up by hand**, the way `City._spawn_buildings()` sets one up. What the
## real city hands its buildings (`is_on_home_block()`, the door span, `covered_ground_cols()` and
## the roof rows, off the generated map) is asked of generated cities in `tests/test_city_buildings.gd`.

const RoofReads := preload("res://tests/roof_reads.gd")
const UI := preload("res://tests/ui_screens.gd")
## What a building's front shows, read off the pictures it was drawn with (`tests/front_reads.gd`).
const FrontReads := preload("res://tests/front_reads.gd")

func run(t: TestRunner) -> void:
	await _test_a_fire_escape_hangs_on_houses_and_never_on_her_block(t)
	await _test_a_house_is_the_same_every_time_it_is_built(t)
	await _test_a_front_behind_houses_of_several_heights_shows_what_each_leaves(t)
	await _test_what_a_front_has_stands_only_in_the_open(t)
	await _test_a_fully_covered_front_has_nothing_on_it(t)
	await _test_a_covered_portico_gives_way_to_a_door(t)
	await _test_a_public_building_wears_the_look_it_is_handed(t)
	await _test_the_window_of_an_entrance_stands_and_burns_over_its_middle(t)
	_test_a_window_in_stone_keeps_to_its_opening(t)
	await _test_corner_stones_have_their_wall_to_themselves(t)
	_test_no_sheet_hangs_on_a_garland(t)
	_test_only_a_public_building_with_its_way_in_open_may_wear_stone(t)
	_test_only_a_roof_that_ends_in_one_line_may_have_the_notched_edge(t)
	await _test_a_notched_roof_leaves_no_ground_of_its_lot_bare(t)
	await _test_a_wall_is_plain_along_an_alley_and_a_front_beside_it(t)
	await _test_a_lot_laid_over_a_street_is_covered_edge_to_edge(t)
	await _test_a_courts_edge_has_its_lip_along_all_of_it(t)
	_test_a_roof_runs_up_a_wall_as_far_as_its_own_house_is_high(t)
	await _test_the_roof_is_as_tall_as_its_extension_per_column(t)
	await _test_roof_cell_edges_on_both_sides_of_a_seamless_seam_and_an_ordinary_one(t)
	_test_setting_an_extension_late_rebuilds_the_roof_furniture(t)
	await _test_a_shallow_roof_carries_furniture_on_its_extension(t)
	await _test_the_furniture_pool_is_exactly_the_lip_free_interior(t)

# ------------------------------------------------------------------- fixtures ---

## One `Building`, built the way `City._spawn_buildings()` builds one — its facts handed over through `stand_on()`, `stand_on_home_block()` and
## `mark_covered_ground_cols()`, as the city hands them, then `add_child()`, which is what fires `_ready()` and rolls `_build_windows()`/`_build_front()`.
## `covered` is `Building.covered_ground_cols()`, empty by default — the same "nothing in
## front of it" a real front with clear sidewalk south of it reads as.
static func _new_building(t: TestRunner, district: int, footprint: Vector2, height: float, is_home := false,
		position := Vector2.ZERO, covered: Array[bool] = []) -> Building:
	var building := FrontReads.new_building()
	building.stand_on(Rect2i(), footprint, 0, district as GameEnums.BlockPurpose, height)
	building.position = position
	building.stand_on_home_block(is_home)
	building.mark_covered_ground_cols(covered)
	t.add_child(building)
	return building

## The reads of `building`'s front once it has been drawn: two frames pass first.
func _see(t: TestRunner, building: Building) -> FrontReads:
	await UI.frames(t, 2)
	return FrontReads.look(building)

# ---------------------------------------------------------------- fire escapes ---

## Over many fronts some carry an escape and some a second, the two never sharing a bay nor standing in bays beside
## each other; the pots differ from landing to landing of one escape; and her block, on the same lots, has none at all (the
## player, PLAYTEST-128: "the home building shouldn't have a fire escape").
func _test_a_fire_escape_hangs_on_houses_and_never_on_her_block(t: TestRunner) -> void:
	var houses: Array[Building] = []
	var hers: Array[Building] = []
	for i in 200:
		var footprint := Vector2(4 + i % 3 * 3, 8) * Building.TILE
		var at := Vector2(i * 71.0, i * 97.0)
		houses.append(_new_building(t, GameEnums.BlockPurpose.RESIDENTIAL, footprint, 6 * Building.TILE, false, at))
		hers.append(_new_building(t, GameEnums.BlockPurpose.RESIDENTIAL, footprint, 6 * Building.TILE, true, at))
	await UI.frames(t, 2)
	var with_one := 0
	var with_two := 0
	var mixed := 0
	var wrong: Array[String] = []
	for i in houses.size():
		var escapes := FrontReads.look(houses[i]).escapes()
		var bays: Array[int] = escapes.keys()
		bays.sort()
		with_one += int(bays.size() == 1)
		with_two += int(bays.size() == 2)
		if bays.size() > 2 or bays.size() == 2 and bays[1] - bays[0] < 3:
			wrong.append("house %d has escapes in bays %s" % [i, bays])
		for bay in bays:
			var pieces: Array = escapes[bay]
			var potted := pieces.filter(func(piece: String) -> bool: return piece.ends_with("_b")).size()
			mixed += int(potted > 0 and potted < pieces.size() - 1)
		if not FrontReads.look(hers[i]).escapes().is_empty():
			wrong.append("her block's house %d has an escape" % i)
		houses[i].free()
		hers[i].free()
	t.check(with_one > 20 and with_two > 0 and mixed > 0,
			"the sweep met escapes, pairs of them and pots that differ (%d, %d, %d)" % [with_one, with_two, mixed])
	t.check(wrong.is_empty(), "escapes hang apart, and none on her block (%s)" % [wrong.slice(0, 3)])

## **A house is what its place in the city makes it**: built again on the same lot, as every morning's load of a kept
## run does, it has the same windows, door, shops and escapes, and houses on other lots differ from it.
func _test_a_house_is_the_same_every_time_it_is_built(t: TestRunner) -> void:
	var looks := {}
	for i in 12:
		var twice: Array[Array] = []
		for again in 2:
			var district := GameEnums.BlockPurpose.COMMERCIAL if i % 3 == 0 else GameEnums.BlockPurpose.RESIDENTIAL
			var building := _new_building(t, district, Vector2(10, 8) * Building.TILE, 6 * Building.TILE, false,
					Vector2(i * 71.0, i * 97.0))
			var front: FrontReads = await _see(t, building)
			twice.append([front.windows(), front.doors(), front.shops(), front.escapes()])
			building.free()
		t.check(twice[0] == twice[1], "the house on lot %d is built again as it was" % i)
		looks[str(twice[0])] = true
	t.check(looks.size() > 8, "and houses on other lots differ from it (%d of 12)" % looks.size())

# ------------------------------------------------------------------------ covered columns ---

## **Each part of a front shows what the house before it leaves of its wall** (`Building.mark_covered_ground_cols()`):
## behind a house of one floor all but the first, behind one of two all but the first two, behind one as high as itself
## nothing. The ground floor is in the open bays alone, a bay with a tile covered in part has windows only over the roof
## that cuts it, and what burns on the front (`Building.facade()`) is told the same windows.
func _test_a_front_behind_houses_of_several_heights_shows_what_each_leaves(t: TestRunner) -> void:
	# Six bays: behind one floor, two, three, one cut in part up to two rows, and two in the open.
	var covered: Array[bool] = [true, true, true, true, true, true, false, false, false, false, false, false]
	var in_part: Dictionary[int, float] = {6: 20.0}
	var rows_up: Array[Vector2i] = []
	for up: Vector2i in [Vector2i(2, 2), Vector2i(2, 2), Vector2i(4, 4), Vector2i(4, 4), Vector2i(6, 6), Vector2i(6, 6),
			Vector2i(0, 2), Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]:
		rows_up.append(up)
	var first_floor: Array[int] = [1, 2, 3, 1, 0, 0]
	var doors := 0
	for variant in 12:
		var building := FrontReads.new_building()
		building.stand_on(Rect2i(), Vector2(12, 9) * Building.TILE, variant, GameEnums.BlockPurpose.RESIDENTIAL,
				6 * Building.TILE)
		building.mark_covered_ground_cols(covered, in_part, rows_up)
		t.add_child(building)
		var front: FrontReads = await _see(t, building)
		var windows := front.windows()
		var burns := building.facade().windows()
		var wrong: Array[Vector2i] = []
		for bay in 6:
			for level in 3:
				var cell := Vector2i(bay, level)
				# The open ground floor has a door as well as windows.
				if level == 0 and bay >= 4:
					continue
				if windows.has(cell) != (level >= first_floor[bay]) or burns.has(cell) != windows.has(cell):
					wrong.append(cell)
		t.check(wrong.is_empty(), "each bay has its windows on the floors that show whole (%s)" % [wrong])
		doors += front.doors().size()
		t.check(front.doors().keys().all(func(bay: int) -> bool: return bay >= 4)
				and front.escapes().keys().all(func(bay: int) -> bool: return bay >= 4),
				"a door and an escape are in bays no roof touches (%s, %s)" % [front.doors(), front.escapes().keys()])
		t.check(building.facade().open_wall() == ([Vector2(0.0, 4.0) * Building.TILE,
				Vector2(6.0, 12.0) * Building.TILE] as Array[Vector2]),
				"the wall shows up to its head but behind the house as high as itself (%s)"
				% [building.facade().open_wall()])
		building.free()
	t.check(doors > 0, "the fronts had doors to look at (%d)" % doors)

## With one bay left open the door is in it, and a shop, whose two bays must both be open, gives way to a door.
func _test_what_a_front_has_stands_only_in_the_open(t: TestRunner) -> void:
	for district: GameEnums.BlockPurpose in [GameEnums.BlockPurpose.INDUSTRIAL, GameEnums.BlockPurpose.COMMERCIAL]:
		for keep in 5:
			var covered: Array[bool] = []
			for col in 10:
				covered.append(col / 2 != keep)
			var building := _new_building(t, district, Vector2(10, 7) * Building.TILE, 4 * Building.TILE, false,
					Vector2(keep * 401.0, keep * 293.0), covered)
			var front: FrontReads = await _see(t, building)
			t.check(front.doors().keys() == [keep] and front.shops().is_empty(),
					"district %d: the door is in the one open bay, %d, and there is no shop (%s, %s)"
					% [district, keep, front.doors(), front.shops()])
			building.free()

func _test_a_fully_covered_front_has_nothing_on_it(t: TestRunner) -> void:
	var covered: Array[bool] = []
	covered.resize(8)
	covered.fill(true)
	for i in 20:
		var building := _new_building(t, GameEnums.BlockPurpose.RESIDENTIAL, Vector2(8, 7) * Building.TILE,
				4 * Building.TILE, false, Vector2(i * 61.0, i * 83.0), covered)
		var front: FrontReads = await _see(t, building)
		t.check(front.parts().size() == front.parts_named(["cornice"]).size() and building.sheet_places().is_empty(),
				"house %d draws no part but the ledge its roof ends on, and has no place for a sheet (%d)"
				% [i, front.parts().size()])
		building.free()

## A portico is one picture over two bays, so a house before one of them takes all of it, and the front has a door in
## another bay instead.
func _test_a_covered_portico_gives_way_to_a_door(t: TestRunner) -> void:
	var size := Vector2(6, 7) * Building.TILE
	var civic := _new_building(t, GameEnums.BlockPurpose.CIVIC, size, 4 * Building.TILE)
	var at: Array[int] = (await _see(t, civic)).porticos().keys()
	t.check(at.size() == 1, "a public building's front has a portico (%s)" % [at])
	civic.free()
	var covered: Array[bool] = []
	for col in 6:
		covered.append(col / 2 == at[0])
	var behind := _new_building(t, GameEnums.BlockPurpose.CIVIC, size, 4 * Building.TILE, false, Vector2.ZERO, covered)
	var front: FrontReads = await _see(t, behind)
	t.check(front.porticos().is_empty() and front.doors().size() == 1 and not front.doors().has(at[0]),
			"with a bay of it covered there is a door in another (%s, %s)" % [front.porticos(), front.doors()])
	behind.free()

## A public building `cols` tiles wide with `floors` floors that wears `look`, its rolls by `at` and by its lot there.
static func _new_public_building(t: TestRunner, look: PublicFront.Look, floors: int, at: Vector2, cols := 10) -> Building:
	var size := Vector2i(cols, 9)
	var building := _new_building(t, GameEnums.BlockPurpose.CIVIC, size * Building.TILE, floors * CityKit.FLOOR, false, at)
	building.stand_on(Rect2i(Vector2i(at), size), size * Building.TILE, 0, GameEnums.BlockPurpose.CIVIC, floors * CityKit.FLOOR)
	building.wear(look)
	return building

## The way in that is drawn is the one its look has, whole and burnt, and the same one is told to the fire.
func _test_a_public_building_wears_the_look_it_is_handed(t: TestRunner) -> void:
	var ways_in: Dictionary[PublicFront.Look, String] = {PublicFront.Look.VASE: "entrance_vase",
			PublicFront.Look.FRAMED: "entrance_framed", PublicFront.Look.FACE: "entrance_face"}
	for look: PublicFront.Look in PublicFront.Look.values():
		var building := _new_public_building(t, look, 3, Vector2.ZERO)
		var wanted: String = ways_in.get(look, "portico")
		for burnt: bool in [false, true]:
			if burnt:
				building.show_condition(Building.Condition.BURNT)
			var name := wanted + ("_burnt" if burnt else "")
			var front: FrontReads = await _see(t, building)
			var drawn := front.parts_named([wanted]).map(func(part: Dictionary) -> String: return part.name)
			t.check(drawn == [name], "look %d has one %s (%s)" % [look, name, drawn])
		building.show_condition(Building.Condition.LIVED_IN)
		var told := building.facade()
		t.check((told.stone_entrance() != Vector2.INF) == ways_in.has(look)
				and (told.portico() != Vector2.INF) != ways_in.has(look), "the fire is told of look %d's way in" % look)
		building.free()

## In heavy stone, over an entrance and beside a corner's stones there is a window with nothing that stands out of its
## opening, on any day and in the dark: no flowers, machine, balcony or boards, which are wider than it.
func _test_a_window_in_stone_keeps_to_its_opening(t: TestRunner) -> void:
	var looked_at := 0
	for look: PublicFront.Look in [PublicFront.Look.VASE, PublicFront.Look.FRAMED, PublicFront.Look.FACE]:
		for i in 25:
			var building := _new_public_building(t, look, 2 + i % 2, Vector2(i * 401.0, i * 293.0))
			for day: int in [1, 13]:
				building.show_day(day)
				building.switch_power(day == 1 or i % 3 > 0)
				var stone := building.facade()
				var plain := _pictures_of_plain_windows()
				for laid in building.front().laid():
					var name := String(laid.part().picture()).get_file()
					var cell := Vector2i(roundi(laid.at().x / CityKit.BAY - 0.25), roundi(-laid.at().y / CityKit.FLOOR))
					if name.begins_with("window") and stone.has_a_window_in_stone(cell):
						looked_at += 1
						t.check(name in plain, "%s in stone at %s on day %d keeps to its opening" % [name, cell, day])
			building.free()
	t.check(looked_at > 300, "there were windows in stone to look at (%d)" % looked_at)

static func _pictures_of_plain_windows() -> Array[String]:
	var names: Array[String] = []
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		if CityKit.stands_in_a_surround(look):
			for on_the_ground: bool in [false, true]:
				if not on_the_ground or CityKit.has_bars(look):
					names.append(String(CityKit.window(look, on_the_ground).picture()).get_file())
	return names

## The window that belongs to an entrance is drawn over the middle of its two bays, and each window's fire is told where
## the window is drawn.
func _test_the_window_of_an_entrance_stands_and_burns_over_its_middle(t: TestRunner) -> void:
	for look: PublicFront.Look in [PublicFront.Look.VASE, PublicFront.Look.FRAMED, PublicFront.Look.FACE]:
		var building := _new_public_building(t, look, 3, Vector2.ZERO)
		var front: FrontReads = await _see(t, building)
		var drawn := front.parts_named(["window_"]).map(func(part: Dictionary) -> Vector2: return part.at)
		var below: Vector2 = front.parts_named(["entrance_"])[0].at
		t.check(below + Vector2(CityKit.HALF_BAY, -CityKit.FLOOR) in drawn,
				"look %d has a window over the middle of its way in at %s (%s)" % [look, below, drawn])
		var told: Array = building.facade().windows().values()
		t.check(told.size() == drawn.size() and told.all(func(at: Vector2) -> bool: return at in drawn),
				"and look %d's windows burn where they stand (%s, %s)" % [look, told, drawn])
		building.free()

## Where a corner has its stones no rain pipe runs down it and no sheet hangs on them, on a front that ends in half a bay
## of blank wall too; where it has none a front has both.
func _test_corner_stones_have_their_wall_to_themselves(t: TestRunner) -> void:
	var met := {}
	for i in 60:
		var building := _new_public_building(t, PublicFront.Look.VASE, 3, Vector2(i * 401.0, i * 293.0), 9 + i % 2)
		var front: FrontReads = await _see(t, building)
		var corners := not front.parts_named(["quoins_"]).is_empty()
		var pipes := front.parts_named(["pipe"]).size()
		met["corners" if corners else "pipes"] = met.get("corners" if corners else "pipes", 0) + (1 if corners else pipes)
		t.check(not corners or pipes == 0, "front %d has corner stones and no pipe (%d)" % [i, pipes])
		for place in building.sheet_places():
			var off := minf(place.at().x, building.columns() * Building.TILE - place.at().x) - CityKit.WALL_FOR_A_SHEET * 0.5
			met["at the end"] = met.get("at the end", 0) + int(corners and off < CityKit.HALF_BAY)
			t.check(not corners or off >= 15.0, "front %d: a sheet hangs %.0f px off its corner" % [i, off])
		building.free()
	for kind: String in ["corners", "pipes", "at the end"]:
		t.check(met.get(kind, 0) > 0, "some fronts had %s (%s)" % [kind, met])

## A garland is wider than the window under it, and a sheet beside it hangs clear of it.
func _test_no_sheet_hangs_on_a_garland(t: TestRunner) -> void:
	var garlands := 0
	var sheets := 0
	for i in 60:
		var building := _new_public_building(t, PublicFront.Look.VASE, 3, Vector2(i * 401.0, i * 293.0))
		for laid in building.front().laid():
			if not String(laid.part().picture()).get_file().begins_with("surround_garland"):
				continue
			garlands += 1
			var carved := Vector2(laid.at().x + laid.part().bare_west(), laid.at().x + CityKit.BAY - laid.part().bare_east())
			for place in building.sheet_places():
				sheets += 1
				var half := CityKit.WALL_FOR_A_SHEET * 0.5
				t.check(place.at().x + half <= carved.x or place.at().x - half >= carved.y,
						"front %d: a sheet at %.0f is clear of the garland from %.0f to %.0f" % [i, place.at().x, carved.x, carved.y])
		building.free()
	t.check(garlands > 0 and sheets > 0, "there were garlands and sheets (%d, %d)" % [garlands, sheets])

## The notched edge goes round a roof whole, so it is offered to none that ends farther up the screen at one column than at
## another, over a sidewalk or over the house behind it.
func _test_only_a_roof_that_ends_in_one_line_may_have_the_notched_edge(t: TestRunner) -> void:
	var even := _new_public_building(t, PublicFront.Look.PORTICO_OX, 3, Vector2.ZERO)
	var over_half_a_sidewalk := _new_public_building(t, PublicFront.Look.PORTICO_OX, 3, Vector2.ZERO)
	over_half_a_sidewalk.reach_over_the_sidewalk([16.0, 16.0, 16.0, 16.0, 16.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var over_a_house := _new_public_building(t, PublicFront.Look.PORTICO_OX, 3, Vector2.ZERO)
	over_a_house.extend_roof_over([0, 0, 0, 0, 0, 0, 0, 0, 2, 2])
	t.check(PublicFront.Look.EAGLE in even.looks_it_may_wear(), "an even roof may have the notched edge")
	for uneven: Building in [over_half_a_sidewalk, over_a_house]:
		var may := uneven.looks_it_may_wear()
		t.check(PublicFront.Look.EAGLE not in may and may.size() == PublicFront.Look.size() - 1, "another all the rest (%s)" % [may])
	for building: Building in [even, over_half_a_sidewalk, over_a_house]:
		building.free()

## Between two teeth at the back one sees the ground behind the house, and none is drawn under a building: so the roof goes to
## the lot's end or past it, whatever lies there, with the teeth on its last row. Over a sidewalk the teeth end where another
## roof does.
func _test_a_notched_roof_leaves_no_ground_of_its_lot_bare(t: TestRunner) -> void:
	for reach: float in [0.0, 4.0, 16.0]:
		for burnt: bool in [false, true]:
			var building := _new_public_building(t, PublicFront.Look.EAGLE, 1, Vector2.ZERO)
			var reaches: Array[float] = []
			reaches.resize(building.columns())
			reaches.fill(reach)
			building.reach_over_the_sidewalk(reaches)
			if burnt:
				building.show_condition(Building.Condition.BURNT)
			var front: FrontReads = await _see(t, building)
			var lots_end := -9.0 * Building.TILE
			var ends := {}
			for col in building.columns():
				t.check(front.roof_rows_at(col) == building.roof_tiles(), "column %d has its whole roof" % col)
				ends[lots_end - front.roof_reach_at(col)] = true
			for part in front.parts_named(["notched_back", "notched_corner"]):
				ends[(part.at as Vector2).y] = true
			t.check(not front.parts_named(["notched_back"]).is_empty() and not front.parts_named(["notched_side"]).is_empty(),
					"the edge goes round the roof")
			t.check(ends.size() == 1, "the roof ends in one line and the teeth stand on it (%s)" % [ends.keys()])
			var end: float = ends.keys()[0]
			t.check(end <= lots_end and end - CityKit.NOTCHES_OVER_THE_ROOF >= lots_end - maxf(reach, CityKit.NOTCHES_OVER_THE_ROOF),
					"a reach of %.0f: the roof ends at %.0f, its lot at %.0f" % [reach, end, lots_end])
			building.free()

## A house has no stone to choose from, nor has a public building whose way in stands behind another house.
func _test_only_a_public_building_with_its_way_in_open_may_wear_stone(t: TestRunner) -> void:
	var size := Vector2(10, 9) * Building.TILE
	var covered: Array[bool] = []
	covered.resize(10)
	covered.fill(true)
	var open := _new_building(t, GameEnums.BlockPurpose.CIVIC, size, 3 * CityKit.FLOOR)
	var house := _new_building(t, GameEnums.BlockPurpose.RESIDENTIAL, size, 3 * CityKit.FLOOR)
	var behind := _new_building(t, GameEnums.BlockPurpose.CIVIC, size, 3 * CityKit.FLOOR, false, Vector2.ZERO, covered)
	t.check(open.looks_it_may_wear().size() == PublicFront.Look.size(), "one in the open may wear all of them")
	t.check(house.looks_it_may_wear().is_empty() and behind.looks_it_may_wear().is_empty(), "the two others none")
	for building: Building in [open, house, behind]:
		building.free()

## **A wall is plain along an alley, bay by bay** (inbox #2699: "alleyways wouldn't have doors... or windows?"): in a
## bay with an alley before any of its columns the ground floor has nothing, no sheet either, and the floors over it
## have windows with no flowers and no balcony. The bays beside it have what a front has, its way in among them, and a
## wall wholly at an alley has none. What burns on the front (`Building.facade()`) is told the same.
func _test_a_wall_is_plain_along_an_alley_and_a_front_beside_it(t: TestRunner) -> void:
	const COLUMNS := 14
	var over_it := {}
	for columns_at_it: int in [5, COLUMNS]:
		# The alley ends inside the third bay, which is plain with it.
		var plain := ceili(columns_at_it / 2.0)
		var alley: Array[bool] = []
		for col in COLUMNS:
			alley.append(col < columns_at_it)
		for i in 24:
			var district: GameEnums.BlockPurpose = [GameEnums.BlockPurpose.RESIDENTIAL, GameEnums.BlockPurpose.COMMERCIAL,
					GameEnums.BlockPurpose.CIVIC][i % 3]
			var building := FrontReads.new_building()
			building.stand_on(Rect2i(i * 7, i * 5, COLUMNS, 9), Vector2(COLUMNS, 9) * Building.TILE, i, district, 6 * Building.TILE)
			building.position = Vector2(i * 71.0, i * 97.0)
			building.stand_at_an_alley(alley)
			t.add_child(building)
			var front: FrontReads = await _see(t, building)
			var wrong: Array[String] = []
			var ways_in: Array[int] = front.doors().keys() + front.shops().keys() + front.porticos().keys()
			for bay in ways_in:
				if bay < plain:
					wrong.append("a way in in bay %d" % bay)
			if ways_in.is_empty() != (plain == building.bays()):
				wrong.append("%d ways in" % ways_in.size())
			for bay in building.bays():
				if bay < plain and front.windows().has(Vector2i(bay, 0)):
					wrong.append("a window on the ground floor in bay %d" % bay)
				for level: int in [1, 2]:
					var window: String = front.windows().get(Vector2i(bay, level), "")
					if bay < plain:
						over_it[window] = true
						if window == "" or not _stands_over_an_alley(FrontReads.look_of(window)):
							wrong.append("'%s' on floor %d of bay %d" % [window, level, bay])
			for bay in front.escapes():
				if bay < plain:
					over_it["an escape"] = true
			for place in building.sheet_places():
				if place.column() < plain * 2:
					wrong.append("a sheet in column %d" % place.column())
			if building.sheet_places().is_empty() != (plain == building.bays()):
				wrong.append("%d places for sheets" % building.sheet_places().size())
			var told := building.facade()
			if told.windows().size() != front.windows().size() or (told.entrance() == Vector2.INF) != front.doors().is_empty():
				wrong.append("a fire is told of other openings")
			t.check(wrong.is_empty(), "house %d with an alley before %d of its columns is plain along it (%s)" % [i, columns_at_it, wrong])
			building.free()
	t.check(over_it.size() > 5 and over_it.has("an escape"),
			"windows of several kinds and an escape hang over an alley (%s)" % [over_it.keys()])

## Whether a window may hang over an alley: with nothing that stands out before it but a cooling machine.
static func _stands_over_an_alley(look: CityKit.WindowLook) -> bool:
	return CityKit.stands_behind_an_escape(look) or CityKit.has_a_machine(look)

# ---------------------------------------------------------------------- the roof ---

## **A lot laid over a street is covered to its edges and no further**: the street's tiles are not 32 px,
## so the lot is no whole number of a front's cells. The roof runs without a gap from edge to
## edge both ways, and a roof carried on over the building behind begins at the lot's own north edge. The
## sizes are ones the city lays (13 tiles by 12 and 14 by 10 of a courtyard's lot, and a cul-de-sac's wall).
func _test_a_lot_laid_over_a_street_is_covered_edge_to_edge(t: TestRunner) -> void:
	const EXTENDED := 2
	for size: Vector2 in [Vector2(444.0, 428.0), Vector2(484.0, 320.0), Vector2(64.0, 240.0)]:
		var building := FrontReads.new_building()
		building.stand_on(Rect2i(), size, 0, GameEnums.BlockPurpose.RESIDENTIAL, 64.0)
		var extension: Array[int] = []
		extension.resize(building.columns())
		extension.fill(EXTENDED)
		building.extend_roof_over(extension)
		t.add_child(building)
		await UI.frames(t, 2)
		var xs: Array[float] = []
		var ys: Array[float] = []
		for entry in FrontReads.look(building).painted():
			if entry.picture == Building.ROOF:
				var at: Vector2 = entry.at
				if not xs.has(at.x):
					xs.append(at.x)
				if not ys.has(at.y):
					ys.append(at.y)
		xs.sort()
		ys.sort()
		t.check(xs[0] == -size.x * 0.5 and xs[-1] + Building.TILE == size.x * 0.5,
				"a front %d px wide is drawn from edge to edge (%.0f to %.0f)"
				% [int(size.x), xs[0], xs[-1] + Building.TILE])
		t.check(ys[-1] + Building.TILE == -building.height() and ys[0] == -size.y - EXTENDED * Building.TILE
				and ys.has(-size.y),
				"a lot %d px deep is drawn to its north edge, and what is carried on from there (%.0f)"
				% [int(size.y), ys[0]])
		var gaps := 0
		for line: Array[float] in [xs, ys]:
			for i in range(1, line.size()):
				gaps += 1 if line[i] - line[i - 1] > Building.TILE else 0
		t.check(gaps == 0, "with no gap in it (%d gaps)" % gaps)
		var told := building.facade().open_wall()
		t.check(told == ([Vector2(0.0, size.x)] as Array[Vector2]),
				"and what stands on the front, a fire's smoke, is told that it ends there (%s of %d)" % [told, int(size.x)])
		building.free()

## **The roof's lip runs along the whole of a court's edge, once.** A court laid over a street ends inside a
## column of the front south of it and of the one north of it, 4 to 28 px in. South of the court the roof runs on
## north over the wings from its two ends, each run drawn back to its wing; north of it the wings' roofs cover the
## ends of the front. Either way the lip reaches from wing to wing with no gap, lies over neither wing and is
## nowhere drawn twice, and no roof unit stands on it.
func _test_a_courts_edge_has_its_lip_along_all_of_it(t: TestRunner) -> void:
	const COLS := 8
	const ROWS := 6
	for into: Vector2 in [Vector2(4.0, 28.0), Vector2(28.0, 4.0), Vector2(16.0, 16.0)]:
		# The west wing ends `into.x` px inside column 2, and the east one begins `into.y` px inside column 5.
		var court := Vector2(2 * Building.TILE + into.x, 5 * Building.TILE + into.y)
		var south := FrontReads.new_building()
		south.stand_on(Rect2i(), Vector2(COLS, ROWS) * Building.TILE, 0, GameEnums.BlockPurpose.INDUSTRIAL, 64.0)
		var shifts: Dictionary[int, float] = {2: into.x - Building.TILE, 5: into.y}
		south.extend_roof_over([2, 2, 2, 0, 0, 2, 2, 2], shifts)
		t.add_child(south)
		var north := FrontReads.new_building()
		north.stand_on(Rect2i(), Vector2(COLS, ROWS) * Building.TILE, 0, GameEnums.BlockPurpose.INDUSTRIAL, 64.0)
		var covered: Array[bool] = [true, true, false, false, false, false, true, true]
		var in_part: Dictionary[int, float] = {2: into.x, 5: into.y - Building.TILE}
		north.mark_covered_ground_cols(covered, in_part)
		north.mark_courtyard_seams([true, true, true, false, false, true, true, true])
		t.add_child(north)
		await UI.frames(t, 2)
		_check_one_line(t, FrontReads.look(south).lips_along(south.roof_tiles() - 1, Building.ROOF_EDGE_N), court,
				"the lip south of a court")
		_check_one_line(t, FrontReads.look(north).ledge(), court,
				"the lip north of a court")
		var on_the_lip := 0
		var stood := 0
		for variant in 60:
			south.draw_as(south.district(), variant, south.height())
			for unit: Dictionary in RoofReads.units_of(south, [2, 2, 2, 0, 0, 2, 2, 2]):
				for cell: Vector2i in unit["cells"]:
					stood += 1
					on_the_lip += int(cell.y == south.roof_tiles() - 1 and shifts.has(cell.x))
		t.check(stood > 0 and on_the_lip == 0, "no roof unit stands on it (%d of %d cells)" % [on_the_lip, stood])
		south.free()
		north.free()

## Checks that `lips`, from the west, make one line from `line.x` to `line.y`, each beginning where the one
## before it ends.
static func _check_one_line(t: TestRunner, lips: Array[Vector2], line: Vector2, said: String) -> void:
	var at := line.x
	var broken := 0
	for lip in lips:
		broken += 0 if is_equal_approx(lip.x, at) else 1
		at = lip.y
	t.check(broken == 0 and is_equal_approx(at, line.y), "%s runs from %d to %d with no gap and none of it twice (%s)"
			% [said, int(line.x), int(line.y), lips])

## **A roof runs up the wall behind it a floor for each floor of its own house**, whatever a floor's height
## in rows: to the floor line of a higher one, over all of the wall of one as high or lower, over the ground
## floor at the least, and over all of the wall of a piece of its own building.
func _test_a_roof_runs_up_a_wall_as_far_as_its_own_house_is_high(t: TestRunner) -> void:
	for floor_rows: int in [1, 2]:
		var houses: Array[Building] = []
		for floors: int in [1, 2, 3]:
			var house := Building.new(FrontGrid.new(1, floor_rows))
			var wall := floors * floor_rows * Building.TILE
			house.stand_on(Rect2i(), Vector2(96.0, wall + 64.0), 0, GameEnums.BlockPurpose.RESIDENTIAL, wall)
			houses.append(house)
		for i in houses.size():
			for k in houses.size():
				var up := houses[i].rows_up_the_wall_of(houses[k], false)
				t.check(up == (mini(i, k) + 1) * floor_rows,
						"a house of %d floors before one of %d covers %d floors of %d rows (%d rows)"
						% [i + 1, k + 1, mini(i, k) + 1, floor_rows, up])
				t.check(houses[i].rows_up_the_wall_of(houses[k], true) == houses[k].wall_tiles(),
						"and all of the wall where the two are one building")
		for house in houses:
			house.free()

## The roof extension is a geometry fact the city hands each building, per column: a column's
## roof is drawn that many rows taller than the building's own, and a building nobody told about one
## draws only its own roof.
func _test_the_roof_is_as_tall_as_its_extension_per_column(t: TestRunner) -> void:
	var building := _new_building(t, GameEnums.BlockPurpose.RESIDENTIAL, Vector2(4 * Building.TILE, 96.0), 64.0)
	var plain: FrontReads = await _see(t, building)
	for col in building.columns():
		t.check(plain.roof_rows_at(col) == building.roof_tiles(),
				"column %d: a building nobody told about an extension draws only its own roof" % col)
	var extension: Array[int] = [0, 3, 0, 5]
	building.extend_roof_over(extension)
	var extended: FrontReads = await _see(t, building)
	for col in building.columns():
		t.check(extended.roof_rows_at(col) == building.roof_tiles() + extension[col],
				"column %d: the roof is drawn as many rows taller as its extension says" % col)
	building.free()


## The lips a roof cell is drawn with, read off the pictures. A front
## five rows deep with two wall rows has three roof rows of its own; columns 1 and 2 extend two rows
## further north, and end in no lip there, since a house stands behind them. The covered piece's first roof
## row is asked on both kinds of seam: where its own courtyard's roof carries on into it, and before a
## separate house, where its front lip is the one line between the two roofs.
func _test_roof_cell_edges_on_both_sides_of_a_seamless_seam_and_an_ordinary_one(t: TestRunner) -> void:
	var front_building := _new_building(t, GameEnums.BlockPurpose.RESIDENTIAL,
			Vector2(4 * Building.TILE, 5 * Building.TILE), 64.0)
	t.check(front_building.roof_tiles() == 3, "the fixture front has three roof rows of its own")
	front_building.extend_roof_over([0, 2, 2, 0])
	var covered: Array[bool] = [true, true]
	var back_building := _new_building(t, GameEnums.BlockPurpose.RESIDENTIAL,
			Vector2(2 * Building.TILE, 4 * Building.TILE), 64.0, false, Vector2.ZERO, covered)
	var covered_seams: Array[bool] = [true, false]
	back_building.mark_courtyard_seams(covered_seams)
	await UI.frames(t, 2)
	var front: FrontReads = FrontReads.look(front_building)
	var back: FrontReads = FrontReads.look(back_building)
	var roof := front_building.roof_tiles()
	var top := roof + 2 - 1
	var n := Building.ROOF_EDGE_BIT_N
	var w := Building.ROOF_EDGE_BIT_W
	var e := Building.ROOF_EDGE_BIT_E
	for col: int in [1, 2]:
		t.check(front.roof_cell_drawn(col, top) and (front.roof_edges_at(col, top) & n) == 0,
				"column %d: a roof that runs up a wall has no raised edge where it ends" % col)
	t.check((front.roof_edges_at(0, roof - 1) & n) != 0,
			"an unextended column still caps its own roof")
	t.check((front.roof_edges_at(1, roof) & w) != 0,
			"an extended column steps down beside a shorter neighbour with a side lip")
	t.check((front.roof_edges_at(1, roof) & e) == 0,
			"two equally extended columns side by side draw no lip between them")
	t.check((front.roof_edges_at(2, roof) & e) != 0,
			"the other end of the extension steps down too")
	for col in front_building.columns():
		t.check(front.has_a_ledge_over(col),
				"column %d: a front covering something keeps its own ledge" % col)
	t.check(not front.roof_cell_drawn(0, roof), "no roof is drawn past a column's roof")
	t.check(not back.has_a_ledge_over(0),
			"the covered side of a seamless seam draws no ledge: its roof carries on south")
	t.check(back.has_a_ledge_over(1),
			"the covered side of an ordinary seam keeps its ledge over the roof in front")
	front_building.free()
	back_building.free()

## The roof furniture reads the roof extension, so one handed after the building is in the tree
## rolls the same roof as one handed before it — `extend_roof_over()` rebuilds rather than only
## redrawing.
func _test_setting_an_extension_late_rebuilds_the_roof_furniture(t: TestRunner) -> void:
	var footprint := Vector2(6 * Building.TILE, 7 * Building.TILE)
	var at := Vector2(4321.0, 8765.0)
	var extension: Array[int] = [0, 4, 4, 4, 4, 0]
	var early := Building.new(FrontGrid.new())
	early.stand_on(Rect2i(), footprint, 0, GameEnums.BlockPurpose.INDUSTRIAL, 64.0)
	early.position = at
	early.extend_roof_over(extension)
	t.add_child(early)
	var late := _new_building(t, GameEnums.BlockPurpose.INDUSTRIAL, footprint, 64.0, false, at)
	late.extend_roof_over(extension)
	var early_units := RoofReads.units_of(early, extension)
	t.check(not early_units.is_empty() and RoofReads.units_of(late, extension) == early_units,
			"an extension set after entering the tree rolls the same furniture as one set before")
	var on_extension := 0
	for unit: Dictionary in early_units:
		if (unit["cell"] as Vector2i).y >= early.roof_tiles():
			on_extension += 1
	t.check(on_extension > 0, "the fixture's furniture reaches onto the extension (%d)" % on_extension)
	early.free()
	late.free()

## A roof too shallow for an interior cell of its own carries units once its extension gives it
## one: the furniture gate reads the tallest column, extension included, rather than the
## building's own roof depth. The same building with nothing to cover stays bare.
func _test_a_shallow_roof_carries_furniture_on_its_extension(t: TestRunner) -> void:
	var footprint := Vector2(6 * Building.TILE, 4 * Building.TILE)
	var at := Vector2(2468.0, 1357.0)
	var bare := _new_building(t, GameEnums.BlockPurpose.RESIDENTIAL, footprint, 64.0, false, at)
	t.check(bare.roof_tiles() < 3,
			"the fixture's own roof is too shallow for an interior cell (%d rows)" % bare.roof_tiles())
	var none: Array[int] = []
	t.check(RoofReads.units_of(bare, none).is_empty(),
			"with nothing to cover, the shallow roof has no pool and carries nothing")
	var covering := _new_building(t, GameEnums.BlockPurpose.RESIDENTIAL, footprint, 64.0, false, at)
	var extension: Array[int] = [0, 2, 4, 4, 2, 0]
	covering.extend_roof_over(extension)
	var front: FrontReads = await _see(t, covering)
	var units := RoofReads.units_of(covering, extension)
	t.check(RoofReads.tallest_of(covering, extension) >= 3,
			"the extended shallow roof is deep enough, at its tallest column, for interior cells")
	t.check(not units.is_empty(),
			"the extended shallow roof carries at least one unit (%d)" % units.size())
	for unit: Dictionary in units:
		var cell: Vector2i = unit["cell"]
		t.check(front.roof_edges_at(cell.x, cell.y) == 0,
				"a unit on the extended shallow roof sits on a cell with no lip (%s)" % cell)
	bare.free()
	covering.free()

## The furniture pool is exactly the lip-free interior, row by row: every cell from row 1 up to one
## short of its column's own top, on every column but the two ends, whose drawn lips are none
## (the fixture's tallest extension is 4 rows). Asked
## of a stepped extension on a shallow roof and a deep one, so each has step cells beside a
## shorter column to leave out, and every unit rolled lands inside the pool.
func _test_the_furniture_pool_is_exactly_the_lip_free_interior(t: TestRunner) -> void:
	var extension: Array[int] = [0, 2, 4, 4, 2, 0]
	var found_units := 0
	for lot_rows: int in [4, 5, 6]:
		var building := _new_building(t, GameEnums.BlockPurpose.INDUSTRIAL,
				Vector2(6 * Building.TILE, lot_rows * Building.TILE), 64.0, false,
				Vector2(1111.0 * lot_rows, 2222.0))
		building.extend_roof_over(extension)
		var front: FrontReads = await _see(t, building)
		var expected: Array[Vector2i] = []
		var lipped := 0
		for row in range(1, building.roof_tiles() + 4 - 1):
			for col in range(1, building.columns() - 1):
				if row >= building.roof_tiles() + RoofReads.extension_of(extension, col) - 1:
					continue
				if front.roof_edges_at(col, row) == 0:
					expected.append(Vector2i(col, row))
				else:
					lipped += 1
		var roof := building.roof_tiles()
		t.check(lipped > 0, "roof of %d rows: there were step cells to leave out (%d)" % [roof, lipped])
		# The pool is read off where units stand: across many seeds, none stands outside the
		# lip-free interior and every cell of it is stood on by some seed.
		var reached := {}
		for variant in 120:
			building.draw_as(building.district(), variant, building.height())
			for unit: Dictionary in RoofReads.units_of(building, extension):
				for cell: Vector2i in unit["cells"]:
					reached[cell] = true
		t.check(expected.all(func(cell: Vector2i) -> bool: return reached.has(cell))
				and reached.keys().all(func(cell: Vector2i) -> bool: return expected.has(cell)),
				"roof of %d rows: the pool is exactly the lip-free interior" % roof)
		var drawn := 0
		for child in building.get_children():
			drawn += 1 if child is Building.RoofObject else 0
		var standing := RoofReads.units_of(building, extension)
		t.check(standing.size() == drawn,
				"roof of %d rows: every roof object the building stands is read back as a unit" % roof)
		found_units += drawn
		for unit: Dictionary in standing:
			var cell: Vector2i = unit["cell"]
			for step in int(unit["span"]):
				t.check(expected.has(cell + Vector2i(step, 0)),
						"roof of %d rows: a unit at %s stands inside the pool" % [roof, cell])
		building.free()
	t.check(found_units > 0, "the sweep met roof units to check (%d)" % found_units)
