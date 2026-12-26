extends RefCounted
## `DawnAmbient`'s park-lawn source (`EventDef.AmbientSource.PARK_LAWN`, the squirrels): where the
## dawn stands a group, and where it stands none. Run on a hand-drawn map, each park painted to the
## case, with the day's calm areas a stand-in (`FakeCalmAreas`) that answers each park's calm
## ground and whether she settled in it this act; the context is built as the game builds it, from
## the catalogue's rows, the day's spec and seed, and a walk that is no walk (`RouteSource`), since
## the phase reads only the map and the calm areas. Which calm areas a real city has, and which she
## has used, is `tests/test_calm_areas.gd`'s.
##
## A playground is not drawn as the generator records one (`CityMap.playground_rects()` stays
## empty), so the playground source stands nothing here and every plan read back is a group.
##
## **`SEED` is the dawn's stream seed, not a city**: the map is drawn, and no case's result depends on
## which seed is handed in. Each case asks where a group may stand and where it may not (the park's
## grass, the inset, a door's clear ground), or compares two runs of one seed; the one case that
## wants seeds to differ draws its own (`range(1, 9)`). Any other seed passes the whole suite.
##
## **One real collaborator besides the phase, the unused-calm rule** (`UnusedCalmRule`, built over
## the stand-in's unused ground): the guarantee a group's inset exists for spans the two, since the
## inset is only right if the ground round a group is ground the calm rule already refuses, and a
## fake rule would hold the answer the test is asking for.

## The squirrels row, the one row with this source.
const ROW := "squirrels"
const SEED := 4242
## A day the squirrels stand on.
const DAY := 3

## The parks of the hand map: a two-by-two park she has not used (`WIDE`), a one-block park she
## has used (`USED`), a one-block park whose calm ground has grass only inside the least inset
## (`SMALL`, a six-tile square, so its deeper tiles are none: it has a group on the days the opening
## shot plays when it is the park the shot shows, and none otherwise), a
## courtyard (`COURT`), a one-block park whose lawn is all playground but one tile (`PLAY`), and
## a four-tile-square park (`TINY`) that has no tile two in.
const WIDE := Vector2i(1, 1)
const USED := Vector2i(4, 1)
const SMALL := Vector2i(6, 1)
const TINY := Vector2i(8, 1)
const COURT := Vector2i(1, 4)
const PLAY := Vector2i(4, 4)
## The one tile of `PLAY`'s inset lawn left as grass: inside its calm ground by the inset.
const PLAY_GRASS := Vector2i(1, 0)

func run(t: TestRunner) -> void:
	_test_a_park_she_has_not_used_has_one_group_well_inside_on_grass(t)
	_test_where_a_group_stands_is_the_days_and_the_parks_alone(t)
	_test_no_other_placement_is_refused_for_a_group(t)
	_test_the_park_the_opening_shot_shows_reaches_deeper_and_no_other_group_moves(t)
	_test_a_group_stands_on_the_open_lawn_and_leaves_the_benches(t)
	_test_the_shown_parks_group_leaves_a_bench_in_a_small_park(t)
	_test_a_day_past_the_rows_days_has_none(t)
	_test_a_group_whose_field_reaches_a_doors_clear_ground_is_not_made(t)

## The hand map: every park and the courtyard painted on bare ground.
static func _map() -> CityMap:
	var map := CityMap.new(Lattices.game())
	map.fill_rect(Lattices.game().blocks_rect(Rect2i(WIDE, Vector2i(2, 2))), GameEnums.TileType.PARK)
	var one_block: Array[Vector2i] = [USED, SMALL, PLAY, TINY]
	for park in one_block:
		map.fill_rect(Lattices.game().block_rect(park), GameEnums.TileType.PARK)
	map.fill_rect(Lattices.game().block_rect(COURT), GameEnums.TileType.COURTYARD)
	var lawn := Lattices.game().block_rect(PLAY).grow(-DawnAmbient.SQUIRRELS_INSET_TILES)
	map.fill_rect(lawn, GameEnums.TileType.PLAYGROUND)
	map.set_tile(lawn.position + PLAY_GRASS, GameEnums.TileType.PARK)
	return map

## Each calm area's ground as the real `CalmAreas` answers it: the park's tiles in world space.
## `SMALL`'s is a six-tile square inside its block, which has tiles only inside the least inset;
## `TINY`'s is a four-tile square, which has none.
static func _calm(map: CityMap, used: Array[Vector2i]) -> FakeCalmAreas:
	var calm := FakeCalmAreas.new()
	var small := Rect2i(Lattices.game().block_rect(SMALL).position + Vector2i.ONE, Vector2i(6, 6))
	var tiny := Rect2i(Lattices.game().block_rect(TINY).position + Vector2i(2, 2), Vector2i(4, 4))
	var rects := {
		TINY: tiny,
		WIDE: Lattices.game().blocks_rect(Rect2i(WIDE, Vector2i(2, 2))),
		USED: Lattices.game().block_rect(USED),
		SMALL: small,
		COURT: Lattices.game().block_rect(COURT),
		PLAY: Lattices.game().block_rect(PLAY),
	}
	for block: Vector2i in rects:
		var rect: Rect2i = rects[block]
		calm.set_area(block, map.tile_rect_to_world(rect), used.has(block)).set_tiles(block, rect)
	return calm

## The groups the phase stands on `map` for `day` and `seed_value`, she having settled in
## `used` this act.
static func _groups(map: CityMap, used: Array[Vector2i], day := DAY,
		seed_value := SEED, doors := PackedVector2Array(), shown := Vector2i(-1, -1)) -> Array[EventPlan]:
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(day), seed_value, map,
			RouteSource.new(), _calm(map, used), null, Callable())
	context.use_the_run([], [], 0)
	if shown != Vector2i(-1, -1):
		context.use_the_tutorial_route(_Shown.new(shown))
	context.use_the_doors(doors)
	DawnAmbient.new().run(context)
	var groups: Array[EventPlan] = []
	for plan in context.events().placements():
		if plan.row_id() == ROW:
			groups.append(plan)
	return groups

## **A group is not made where its field would reach inside a door's clear ground**
## (`DoorClearanceRule.clear_of_the_doors()`): a door a little less than the gap from the wide park's
## group takes that one group and leaves the playground park's, which stands far from it.
func _test_a_group_whose_field_reaches_a_doors_clear_ground_is_not_made(t: TestRunner) -> void:
	var map := _map()
	var used: Array[Vector2i] = [USED]
	var calm := _calm(map, used)
	var open := _groups(map, used)
	var door := Vector2.ZERO
	for group in open:
		if _area_at(map, calm, group.placed_at()) == WIDE:
			door = group.placed_at() + Vector2(Tuning.CHECKPOINT_EVENT_GAP * 0.5, 0.0)
	t.check(door != Vector2.ZERO, "the case is real: the wide park has a group with no door near")
	var shut := _groups(map, used, DAY, SEED, PackedVector2Array([door]))
	var areas := {}
	for group in shut:
		areas[_area_at(map, calm, group.placed_at())] = true
	t.check(not areas.has(WIDE), "told a door inside the gap, the wide park has no group")
	t.check(areas.has(PLAY) and shut.size() == open.size() - 1,
			"and the playground park's group, far from the door, stands as before")

## The calm area whose ground holds `at`, or `CalmAreas.NONE`.
static func _area_at(map: CityMap, calm: FakeCalmAreas, at: Vector2) -> Vector2i:
	for block in calm.blocks():
		if calm.rect_of(block).has_point(map.world_to_tile(at)):
			return block
	return CalmAreas.NONE

## **A park she has not settled in this act has one group, at least the inset inside its calm ground,
## on park grass; a used park, a courtyard and a park too small for the inset have none.**
## *(minty-hedgehog 13.)* The playground park's lawn is all playground but one tile, so its group
## standing anywhere but that tile is a group on a playground.
func _test_a_park_she_has_not_used_has_one_group_well_inside_on_grass(t: TestRunner) -> void:
	var map := _map()
	var used: Array[Vector2i] = [USED]
	var calm := _calm(map, used)
	var groups := _groups(map, used)
	var by_area := {}
	for group in groups:
		var area := _area_at(map, calm, group.placed_at())
		by_area[area] = int(by_area.get(area, 0)) + 1
	t.check(groups.size() == 2, "two parks she has not used have room on grass, so two groups (%d)"
			% groups.size())
	t.check(by_area.get(WIDE, 0) == 1 and by_area.get(PLAY, 0) == 1,
			"one group in the wide park and the playground park (%s)" % [by_area])
	t.check(not by_area.has(SMALL), "none in the small park, whose grass is all inside the inset")
	t.check(not by_area.has(USED), "none in the park she settled in this act")
	t.check(not by_area.has(TINY), "none in a park too small for even the least inset")
	t.check(not by_area.has(COURT), "none in a courtyard")
	for group in groups:
		var tile := map.world_to_tile(group.placed_at())
		var area := _area_at(map, calm, group.placed_at())
		var inset := calm.rect_of(area).grow(-DawnAmbient.SQUIRRELS_INSET_TILES)
		t.check(inset.has_point(tile),
				"the group in %s stands at least its inset inside its calm ground (%s in %s)"
				% [area, tile, inset])
		t.check(map.tile_at(tile) == GameEnums.TileType.PARK,
				"and on park grass, never a playground (%s)" % tile)
		t.check(group.placed_at() == map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE)).get_center(),
				"at the middle of its tile")
	var grass := Lattices.game().block_rect(PLAY).grow(-DawnAmbient.SQUIRRELS_INSET_TILES).position \
			+ PLAY_GRASS
	for group in groups:
		if _area_at(map, calm, group.placed_at()) == PLAY:
			t.check(map.world_to_tile(group.placed_at()) == grass,
					"the playground park's group stands on its one tile of grass")

## **The same day and seed stand the same group on the same tile, whichever other parks she has
## used, and another seed may stand it elsewhere.** The phase draws once for every calm area in
## order, used or not, so settling in one park moves no other park's group. Over several seeds the
## wide park's group stands on more than one tile, or the draw would be no draw.
func _test_where_a_group_stands_is_the_days_and_the_parks_alone(t: TestRunner) -> void:
	var map := _map()
	var none: Array[Vector2i] = []
	var used: Array[Vector2i] = [USED]
	var first := _wide_tile(map, none, SEED)
	t.check(first != CalmAreas.NONE, "the wide park has a group to place")
	t.check(_wide_tile(map, none, SEED) == first, "the same day and seed stand it on the same tile")
	t.check(_wide_tile(map, used, SEED) == first,
			"and settling in another park moves it nowhere (%s)" % first)
	var tiles := {}
	for seed_value in range(1, 9):
		tiles[_wide_tile(map, none, seed_value)] = true
	t.check(tiles.size() > 1, "other seeds stand it on other tiles (%d tiles over 8 seeds)"
			% tiles.size())

## A tutorial route that shows the park of block `block`: all the phase asks of one.
class _Shown extends TutorialRoute:
	var _block := Vector2i.ZERO

	func _init(block: Vector2i) -> void:
		super(null, null, [] as Array[StreetNetwork.Segment], [] as Array[Vector2i],
				block, Rect2i())
		_block = block

## **The park the opening shot shows reaches down to the least inset on the shot's day, and nothing
## else moves.** The small park is that park on day 1: it has its group, at least the least inset
## inside its calm ground, on grass. On day 3, which plays no shot, the same route leaves it with
## none, and on day 1 every other park's group stands on the tile it stood on without the route.
func _test_the_park_the_opening_shot_shows_reaches_deeper_and_no_other_group_moves(
		t: TestRunner) -> void:
	var map := _map()
	var calm := _calm(map, [USED])
	var used: Array[Vector2i] = [USED]
	var shown := _groups(map, used, 1, SEED, PackedVector2Array(), SMALL)
	var plain := _groups(map, used, 1, SEED)
	var in_small: Array[EventPlan] = []
	var elsewhere_shown := {}
	var elsewhere_plain := {}
	for group in shown:
		if _area_at(map, calm, group.placed_at()) == SMALL:
			in_small.append(group)
		else:
			elsewhere_shown[_area_at(map, calm, group.placed_at())] = group.placed_at()
	for group in plain:
		elsewhere_plain[_area_at(map, calm, group.placed_at())] = group.placed_at()
	t.check(in_small.size() == 1, "on day 1 the park the shot shows has its group (%d)" % in_small.size())
	if in_small.size() == 1:
		var tile := map.world_to_tile(in_small[0].placed_at())
		t.check(calm.rect_of(SMALL).grow(-DawnAmbient.SQUIRRELS_LEAST_INSET_TILES).has_point(tile)
				and map.tile_at(tile) == GameEnums.TileType.PARK,
				"at least the least inset inside, on grass (%s)" % tile)
	t.check(elsewhere_shown == elsewhere_plain,
			"and every other park's group stands where it stood with no shot (%s)" % [elsewhere_shown])
	var no_shot_day := _groups(map, used, DAY, SEED, PackedVector2Array(), SMALL)
	var none_there := true
	for group in no_shot_day:
		none_there = none_there and _area_at(map, calm, group.placed_at()) != SMALL
	t.check(none_there, "on a day that plays no shot the small park has none, route or not")

## The tile of the wide park's group on `map`, she having used `used`; `CalmAreas.NONE` for none.
static func _wide_tile(map: CityMap, used: Array[Vector2i], seed_value: int) -> Vector2i:
	var calm := _calm(map, used)
	for group in _groups(map, used, DAY, seed_value):
		if _area_at(map, calm, group.placed_at()) == WIDE:
			return map.world_to_tile(group.placed_at())
	return CalmAreas.NONE

## **No placement of another row is refused because a group stands there**, which is what the
## inset holds. The day's ground refuses a candidate within `EventScheduler.EVENT_SPACING_ANY` of a
## plan it is judged among, so every tile that close to a group:
##
## - **lies inside the unused calm ground itself**, so the unused-calm rule refuses a candidate
##   there by its point alone (`EventPlan.reaches()` counts the point at a reach of 0), whatever
##   field its row has; a group standing nearer the edge of its calm ground than the spacing fails
##   this;
## - **and is refused to every one-shot and recurring row of the day** by that rule alone
##   (`UnusedCalmRule`, judged with no plan at all): the ground was closed before the group stood
##   on it. Every such row reaches into a park from at least 64px outside it, so this half holds
##   for today's rows at any inset, and the first half is the one a smaller inset breaks.
func _test_no_other_placement_is_refused_for_a_group(t: TestRunner) -> void:
	var map := _map()
	var used: Array[Vector2i] = [USED]
	var calm := _calm(map, used)
	var rule := UnusedCalmRule.new(calm.unused_ground())
	var nothing: Array[EventPlan] = []
	var rows: Array[EventDef] = []
	var kinds: Array[GameEnums.EventKind] = [GameEnums.EventKind.ONE_SHOT,
			GameEnums.EventKind.RECURRING]
	for kind in kinds:
		for def in Shipped.rows().of_kind(kind, DAY, 0):
			rows.append(def)
	t.check(not rows.is_empty(), "the day has rows to offer (%d)" % rows.size())
	var unused := calm.unused_ground()
	var outside: Array[String] = []
	var asked := 0
	var allowed: Array[String] = []
	var reach := EventScheduler.EVENT_SPACING_ANY
	for group in _groups(map, used):
		var middle := map.world_to_tile(group.placed_at())
		var span := int(ceil(reach / Tuning.TILE_SIZE))
		for dy in range(-span, span + 1):
			for dx in range(-span, span + 1):
				var tile := middle + Vector2i(dx, dy)
				var at := map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE)).get_center()
				if at.distance_to(group.placed_at()) > reach:
					continue
				if not unused.any(func(ground: Rect2) -> bool: return ground.has_point(at)):
					outside.append("%s" % tile)
				for def in rows:
					asked += 1
					if rule.allows(EventPlan.new(def, at), tile, nothing, nothing):
						allowed.append("%s at %s" % [def.id(), tile])
	t.check(asked > 0, "there were candidates to offer near the groups (%d)" % asked)
	t.check(outside.is_empty(),
			"every tile within %.0fpx of a group lies inside unused calm ground (outside: %s)"
			% [reach, outside.slice(0, 5)])
	t.check(allowed.is_empty(),
			"every candidate within %.0fpx of a group is refused by the calm rule alone (allowed: %s)"
			% [reach, allowed.slice(0, 5)])

## **A day past the row's last day stands no group**: the phase stands the rows the catalogue
## hands the day (`DawnContext.catalogue_rows()`) and no other.
func _test_a_day_past_the_rows_days_has_none(t: TestRunner) -> void:
	var map := _map()
	var none: Array[Vector2i] = []
	t.check(not _groups(map, none).is_empty(), "day %d has groups" % DAY)
	t.check(_groups(map, none, 12).is_empty(), "day 12 has none")

## **In a park that is laid out the group stands on its open lawn**, so on none of its paths, trees and benches, and somebody can
## sit in the park the opening shot shows: on every seed one bench at the least is out of the ground the animals keep.
func _test_a_group_stands_on_the_open_lawn_and_leaves_the_benches(t: TestRunner) -> void:
	var map := _map()
	var used: Array[Vector2i] = [USED]
	var calm := _calm(map, used)
	var layout := BlockLayout.new()
	layout.carve_open_ground(calm.rect_of(WIDE))
	map.carve_block(WIDE, layout)
	var park := map.park_furniture(WIDE)
	var asked := 0
	var elsewhere: Array[Vector2] = []
	for number in range(1, 40):
		for plan in _groups(map, used, DAY, number):
			var at := plan.placed_at()
			if not calm.ground_of(WIDE).has_point(at):
				continue
			asked += 1
			var free := park.benches().filter(func(bench: ParkFurniture.Bench) -> bool:
				return not bench.drawn().intersects(plan.flock_ground(EventPlan.AMBIENT_ROOM)))
			if not park.is_on_the_open_lawn(Rect2(at, Vector2.ZERO)) or not park.is_free(Rect2(at, Vector2.ZERO)) or free.is_empty():
				elsewhere.append(at)
	t.check(asked > 0 and elsewhere.is_empty(), "each of %d groups stands on the open lawn and leaves a bench (not %s)" % [asked, elsewhere])

## **The animals of the opening shot's park leave a bench, however small the park**: in parks of one block, each laid out from its
## own number with its playground, the group of the park the shot shows stands on none of the benches' ground but one at the most.
func _test_the_shown_parks_group_leaves_a_bench_in_a_small_park(t: TestRunner) -> void:
	var asked := 0
	var without: Array[Vector2i] = []
	var room := Lattices.game().block_size()
	for column in range(0, Tuning.CITY_BLOCKS.x):
		for row in range(0, Tuning.CITY_BLOCKS.y):
			var block := Vector2i(column, row)
			var map := CityMap.new(Lattices.game())
			var lot := Rect2i(Lattices.game().block_rect(block).position, room)
			map.fill_rect(lot, GameEnums.TileType.PARK)
			var layout := BlockLayout.new()
			layout.carve_open_ground(lot)
			map.carve_block(block, layout)
			layout.carve_playground(map.park_layout(block).playground())
			map.fill_rect(layout.playground_rect(), GameEnums.TileType.PLAYGROUND)
			var calm := FakeCalmAreas.new()
			calm.set_area(block, map.tile_rect_to_world(lot), false).set_tiles(block, lot)
			var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), SEED, map, RouteSource.new(), calm, null, Callable())
			context.use_the_run([], [], 0)
			context.use_the_tutorial_route(_Shown.new(block))
			context.use_the_doors(PackedVector2Array())
			DawnAmbient.new().run(context)
			for plan in context.events().placements():
				if plan.row_id() != ROW:
					continue
				asked += 1
				var animals := plan.flock_ground(EventPlan.AMBIENT_ROOM).grow(ParkPeople.ROOM)
				var benches := map.park_furniture(block).benches()
				if benches.all(func(bench: ParkFurniture.Bench) -> bool: return bench.drawn().intersects(animals)):
					without.append(block)
	t.check(asked > 50 and without.is_empty(), "each of %d groups leaves a bench of its park free (not in %s)" % [asked, without])
