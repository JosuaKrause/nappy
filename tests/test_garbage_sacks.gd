extends RefCounted
## `GarbageSacks`: where a day's garbage stands along a wall, which picture it is on which day, and what it does where its
## place is taken. The map is one drawn street running across the screen with houses on either side and an alley, and what
## stands on it is a fake's (`FakeTakenGround`); what really takes ground is `tests/test_taken_ground.gd`'s. **One case takes
## the real `TakenGround` and the map's own chalk marks**, since what it holds spans the three: that no garbage is put out
## where its picture hides a mark.

const LAST := Tuning.RUN_LENGTH_DAYS

## The tile of the upper sidewalk against the houses, and its row.
var _row := 0

func run(t: TestRunner) -> void:
	_test_garbage_waits_for_the_curve_then_alleys_before_fronts(t)
	_test_it_leans_on_its_wall(t)
	_test_a_place_has_the_same_garbage_and_more_of_it(t)
	_test_it_stands_further_along_where_its_place_is_taken(t)
	_test_a_heap_never_reaches_past_its_wall(t)
	_test_two_of_them_never_share_ground(t)
	_test_it_makes_way(t)
	_test_no_picture_lies_over_a_chalk_mark(t)
	_test_only_the_large_heap_stops_her_and_she_fits_past_it(t)
	_test_a_large_heap_gives_way_to_who_needs_its_sidewalk(t)
	_test_two_large_heaps_leave_her_room_between_them(t)
	_test_the_walls_the_large_heaps_come_to_are_known(t)

## A street with a house along the whole of either side, and an alley up from the middle of the upper one, which `with_alley` says.
func _street(with_alley := false) -> CityMap:
	var lattice := Lattices.game()
	var map := CityMap.new(lattice)
	var size := map.size_in_tiles()
	var streets := lattice.across()
	var start := streets.start_of(1)
	for y in size.y:
		for x in size.x:
			var across := y - start
			var type := GameEnums.TileType.BUILDING
			if across >= 0 and across < streets.width():
				type = GameEnums.TileType.ROAD if across >= streets.road_start() and across < streets.road_end() \
						else GameEnums.TileType.SIDEWALK
			map.set_tile(Vector2i(x, y), type)
	_row = start
	if with_alley:
		for y in range(start - 6, start):
			map.set_tile(Vector2i(_middle(map).x, y), GameEnums.TileType.ALLEY)
			map.set_tile(Vector2i(_middle(map).x + 1, y), GameEnums.TileType.ALLEY)
	return map

## The upper sidewalk's tile against the houses in the middle of a block.
func _middle(map: CityMap) -> Vector2i:
	var up := map.lattice().up()
	return Vector2i(up.block_middle(1), _row)

func _site(map: CityMap, tile: Vector2i, pile: bool, roll := 0) -> GarbageSacks.Site:
	return GarbageSacks.Site.new(tile, GarbageSacks.site_at(map, map.tile_to_world(tile), true).wall(), pile, roll,
			map.tile_at(tile) == GameEnums.TileType.ALLEY)

func _only(placed: Array[GarbageSacks.Placed]) -> GarbageSacks.Placed:
	return placed[0] if placed.size() == 1 else null

func _put(map: CityMap, day: int, taken: TakenGround, sites: Array[GarbageSacks.Site]) -> Array[GarbageSacks.Placed]:
	return GarbageSacks.new(map, day, taken).put_out(sites)

func _test_garbage_waits_for_the_curve_then_alleys_before_fronts(t: TestRunner) -> void:
	var map := _street(true)
	t.check(GarbageSacks.sites_on(map, Tuning.DEGRADATION_FIRST_DAY - 1).is_empty(), "none before the city falls apart")
	var fronts := 0
	for day in range(Tuning.DEGRADATION_FIRST_DAY, LAST + 1):
		for site in GarbageSacks.sites_on(map, day):
			var is_alley := map.tile_at(site.tile()) == GameEnums.TileType.ALLEY
			t.check(is_alley or day >= GarbageSacks.FRONT_DAY and site.wall() != Vector2i.ZERO,
					"in an alley, and from a later day before a house (day %d, %s)" % [day, site.tile()])
			fronts += int(not is_alley)
	t.check(fronts > 0, "some stand before a house by the end")
	var before := _before_houses(map, GarbageSacks.FRONT_DAY)
	var after := _before_houses(map, GarbageSacks.FRONT_DAY + 1)
	t.check(not before.is_empty() and before.size() * 2 < after.size(), "a few on the first day of it (%d, then %d)"
			% [before.size(), after.size()])
	t.check(before.all(func(tile: Vector2i) -> bool: return after.has(tile)), "and each is still there the next day")

func _before_houses(map: CityMap, day: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for site in GarbageSacks.sites_on(map, day):
		if map.tile_at(site.tile()) == GameEnums.TileType.SIDEWALK:
			found.append(site.tile())
	return found

func _test_it_leans_on_its_wall(t: TestRunner) -> void:
	var map := _street()
	var upper := _middle(map)
	var lower := Vector2i(upper.x, _row + map.lattice().across().width() - 1)
	for tile: Vector2i in [upper, lower]:
		var placed := _only(_put(map, LAST, FakeTakenGround.new(map), [_site(map, tile, false, 50)]))
		var wall := GarbageSacks.site_at(map, map.tile_to_world(tile), true).wall()
		var line := map.tile_to_world(tile).y + wall.y * map.grid().size_of(tile).y * 0.5
		t.check(placed != null and absf(absf(placed.at().y - line) - TrashKit.from_the_wall(placed.picture())) <= 1.0,
				"a sack leans on the house %s of it" % ["over" if wall.y < 0 else "under"])

func _test_a_place_has_the_same_garbage_and_more_of_it(t: TestRunner) -> void:
	var map := _street()
	var pile := _site(map, _middle(map), true, 0)
	var last_width := 0.0
	var last_at := Vector2.INF
	for day: int in [GarbageSacks.FRONT_DAY, GarbageSacks.HEAP_DAY, GarbageSacks.LARGE_DAY]:
		var placed := _only(_put(map, day, FakeTakenGround.new(map), [pile]))
		t.check(placed.ground().size.x > last_width, "the pile is larger on day %d (%s)" % [day, placed.picture()])
		t.check(last_at == Vector2.INF or absf(placed.at().x - last_at.x) <= Tuning.TILE_SIZE * 0.5, "and stands where it stood")
		last_width = placed.ground().size.x
		last_at = placed.at()
	map = _street(true)
	var in_alley := _only(_put(map, LAST, FakeTakenGround.new(map), [_site(map, _middle(map) + Vector2i(0, -3), true, 0)]))
	t.check(in_alley != null and not String(in_alley.picture()).begins_with(TrashKit.LARGE_HEAP), "an alley has no large heap")

func _test_it_stands_further_along_where_its_place_is_taken(t: TestRunner) -> void:
	var map := _street()
	var tile := _middle(map)
	var taken := FakeTakenGround.new(map)
	taken.take(map.grid().rect_of(Rect2i(tile, Vector2i.ONE)))
	var placed := _only(_put(map, LAST, taken, [_site(map, tile, false, 50)]))
	t.check(placed != null and map.world_to_tile(placed.at()).y == tile.y
			and absi(map.world_to_tile(placed.at()).x - tile.x) in [1, 2], "beside what stands there, along the same wall")
	taken = FakeTakenGround.new(map)
	taken.take(map.grid().rect_of(Rect2i(tile + Vector2i(1, 0), Vector2i.ONE)))
	taken.take(map.grid().rect_of(Rect2i(tile - Vector2i(5, 0), Vector2i(4, 1))))
	taken.take(map.grid().rect_of(Rect2i(tile + Vector2i(3, 0), Vector2i(5, 1))))
	placed = _only(_put(map, LAST, taken, [_site(map, tile, true, 0)]))
	t.check(placed != null and not String(placed.picture()).begins_with(TrashKit.LARGE_HEAP),
			"a large heap that finds no room is a smaller one")
	taken = FakeTakenGround.new(map)
	taken.take(map.grid().rect_of(Rect2i(tile - Vector2i(6, 0), Vector2i(13, 1))))
	t.check(_put(map, LAST, taken, [_site(map, tile, false, 50)]).is_empty(), "and what finds none at all is not put out")

func _test_a_heap_never_reaches_past_its_wall(t: TestRunner) -> void:
	var map := _street(true)
	var beside := _middle(map) + Vector2i(2, 0)
	var placed := _only(_put(map, LAST, FakeTakenGround.new(map), [_site(map, beside, true, 0)]))
	var mouth_ends := map.grid().rect_of(Rect2i(beside, Vector2i.ONE)).position.x
	var mouth := Rect2(mouth_ends - 2.0 * Tuning.TILE_SIZE, placed.ground().position.y, 2.0 * Tuning.TILE_SIZE, 1.0)
	t.check(not placed.ground().intersects(mouth), "a heap beside an alley leaves its mouth open (%s)" % placed.ground())

func _test_two_of_them_never_share_ground(t: TestRunner) -> void:
	var map := _street()
	var sites: Array[GarbageSacks.Site] = []
	for x in 9:
		sites.append(_site(map, _middle(map) + Vector2i(x - 4, 0), x % 3 == 1, x * 10))
	var placed := _put(map, LAST, FakeTakenGround.new(map), sites)
	t.check(placed.size() > 3, "several stand side by side (%d)" % placed.size())
	for a in placed.size():
		for b in a:
			t.check(not placed[a].ground().intersects(placed[b].ground()), "none stands in another")

func _test_it_makes_way(t: TestRunner) -> void:
	var map := _street()
	var taken := FakeTakenGround.new(map)
	var sacks := GarbageSacks.new(map, LAST, taken)
	var near := _middle(map)
	var out := sacks.put_out([_site(map, near, false, 50), _site(map, near + Vector2i(12, 0), false, 50)])
	var van := EventPlan.new(Shipped.rows().by_id("food_cart"), out[0].at())
	taken.take(van.body_ground().box())
	var moved := sacks.make_way_for(van)
	t.check(taken.told() == ([van] as Array[EventPlan]), "the ground is told what was put down")
	t.check(moved.size() == 1 and moved.has(out[0]), "what stands on its ground goes, and nothing else")
	var instead: GarbageSacks.Placed = moved.get(out[0])
	t.check(instead == null or not van.body_ground().overlaps(ShutGround.rect(instead.ground())), "and stands clear of it")
	t.check(sacks.make_way_for(van).is_empty(), "once")

## The two tiles a mark may stand on in the street's alley, one in from its mouth, against the picture of whatever is put
## out from any of the alley's tiles and from the sidewalk beside its mouth, on every day that has garbage.
func _test_no_picture_lies_over_a_chalk_mark(t: TestRunner) -> void:
	var map := _street(true)
	var mouth := _middle(map) + Vector2i(0, -1)
	var marks: Array[Rect2] = []
	for x in 2:
		marks.append(Rect2(map.tile_to_world(mouth + Vector2i(x, -1)) - Vector2(16.0, 16.0), Vector2(32.0, 32.0)))
	var tiles: Array[Vector2i] = []
	for y in 6:
		tiles.append_array([mouth + Vector2i(0, -y), mouth + Vector2i(1, -y)] as Array[Vector2i])
	tiles.append_array([mouth + Vector2i(-1, 1), mouth + Vector2i(2, 1)] as Array[Vector2i])
	var none: Array[EventPlan] = []
	var no_doors: Array[Rect2] = []
	var table := AtlasTable.baked()
	var hidden: Array[String] = []
	var out := 0
	for day in range(Tuning.DEGRADATION_FIRST_DAY, LAST + 1):
		for tile in tiles:
			for pile: bool in [true, false]:
				var placed := _only(_put(map, day, TakenGround.new(map, none, no_doors), [_site(map, tile, pile, 10)]))
				if placed == null:
					continue
				out += 1
				var picture := Rect2(placed.at() - TrashKit.ground_point(placed.picture()),
						table.native_size(TrashKit.picture(placed.picture())))
				for mark in marks:
					if picture.intersects(mark):
						hidden.append("%s from %s on day %d" % [placed.picture(), tile - mouth, day])
	t.check(hidden.is_empty(), "no picture lies over a chalk mark (%d of %d do: %s)" % [hidden.size(), out, hidden.slice(0, 3)])
	t.check(out == (LAST + 1 - Tuning.DEGRADATION_FIRST_DAY) * tiles.size() * 2, "and all of it still finds a place (%d)" % out)

## A street running up the screen with houses on either side.
func _street_up() -> CityMap:
	var map := CityMap.new(Lattices.game())
	var up := map.lattice().up()
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var across := x - up.start_of(1)
			var type := GameEnums.TileType.BUILDING
			if across >= 0 and across < up.width():
				type = GameEnums.TileType.ROAD if up.is_road(across) else GameEnums.TileType.SIDEWALK
			map.set_tile(Vector2i(x, y), type)
	return map

## On each of the four sidewalks: its body reaches the wall it leans on, she fits between it and the curb, and it takes the
## tiles of the houses' lane and leaves the whole of the curb's to the crowd's walkers.
func _test_only_the_large_heap_stops_her_and_she_fits_past_it(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var map := _street_up() if runs_up else _street()
		var street := map.lattice().streets(runs_up)
		var first := street.start_of(1)
		for offset: int in [0, street.width() - 1]:
			var tile := Vector2i(first + offset, map.lattice().across().block_middle(1)) if runs_up else Vector2i(_middle(map).x, first + offset)
			var heap := _only(_put(map, LAST, FakeTakenGround.new(map), [_site(map, tile, true, 0)]))
			t.check(heap != null and heap.stops_her(), "a large heap stands at %s" % tile)
			var low := INF
			var high := -INF
			for rect in heap.body():
				low = minf(low, rect.position.x if runs_up else rect.position.y)
				high = maxf(high, rect.end.x if runs_up else rect.end.y)
			var start := street.start_px(1)
			var free := start + street.sidewalk_px() - high if offset == 0 else low - (start + street.width_px() - street.sidewalk_px())
			var behind := low - start if offset == 0 else start + street.width_px() - high
			t.check(is_zero_approx(behind), "nothing is left between it and its wall (%.1f px)" % behind)
			t.check(free > SidewalkStance.HER_WIDTH, "she fits past it (%.1f px free)" % free)
			var tiles := heap.tiles_under(map.grid())
			t.check(tiles.size() in [1, 2] and tiles.all(func(taken: Vector2i) -> bool: return (taken.x if runs_up else taken.y) == first + offset),
					"it stands on the lane along the houses alone (%s)" % [tiles])
	var small := _only(_put(_street(), LAST, FakeTakenGround.new(_street()), [_site(_street(), _middle(_street()), true, 90)]))
	t.check(small != null and not small.stops_her() and small.body().is_empty(), "a small heap stops nobody")
	var closed := FakeTakenGround.new(_street())
	closed.keep_bodies_off()
	var instead := _only(_put(_street(), LAST, closed, [_site(_street(), _middle(_street()), true, 0)]))
	t.check(instead != null and not instead.stops_her(), "where nothing may stand that stops her a pile is a small heap")

func _test_a_large_heap_gives_way_to_who_needs_its_sidewalk(t: TestRunner) -> void:
	var map := _street()
	var tile := _middle(map)
	var along := map.tile_to_world(tile)
	var at_the_curb := map.tile_to_world(tile + Vector2i(0, 1))
	var over_the_road := map.tile_to_world(tile + Vector2i(0, map.lattice().across().width() - 2))
	var rows := Shipped.rows()
	var beat := func(y: float) -> PackedVector2Array: return PackedVector2Array([Vector2(along.x - 300.0, y), Vector2(along.x + 300.0, y)])
	for case: Array in [
			[EventPlan.new(rows.by_id("food_cart"), at_the_curb), true, "a cart at the curb beside it"],
			[EventPlan.new(rows.by_id("food_cart"), at_the_curb + Vector2(260.0, 0.0)), false, "a cart further along"],
			[EventPlan.new(rows.by_id("dog_walker"), Vector2(along.x - 300.0, along.y), beat.call(along.y)), true, "a beat through it"],
			[EventPlan.new(rows.by_id("dog_walker"), Vector2(along.x - 300.0, over_the_road.y), beat.call(over_the_road.y)), false,
					"a beat over the road"]]:
		var sacks := GarbageSacks.new(map, LAST, FakeTakenGround.new(map))
		var heap := _only(sacks.put_out([_site(map, tile, true, 0)]))
		var moved := sacks.make_way_for(case[0] as EventPlan)
		t.check(moved.has(heap) == case[1], "a large heap %s for %s" % ["makes way" if case[1] else "stays", case[2]])
		var instead: GarbageSacks.Placed = moved.get(heap)
		t.check(instead == null or not instead.stops_her(), "and nothing that stops her comes to stand while the day runs")

## Two large heaps along one wall leave more between them than she is wide, so that she sticks in no gap: two places that
## gather a pile, every few tiles apart, wherever both come to stand as large ones.
func _test_two_large_heaps_leave_her_room_between_them(t: TestRunner) -> void:
	var map := _street()
	var tile := _middle(map)
	var both := 0
	var narrowest := INF
	for apart in range(1, 7):
		var sites: Array[GarbageSacks.Site] = [_site(map, tile, true, 0), _site(map, tile + Vector2i(apart, 0), true, 0)]
		var placed := _put(map, LAST, FakeTakenGround.new(map), sites)
		if placed.size() != 2 or not placed[0].stops_her() or not placed[1].stops_her():
			continue
		both += 1
		var left := placed[0].ground()
		var right := placed[1].ground()
		narrowest = minf(narrowest, maxf(right.position.x - left.end.x, left.position.x - right.end.x))
	t.check(both > 0, "two large heaps come to stand on one wall (%d pairs)" % both)
	t.check(narrowest > SidewalkStance.HER_WIDTH, "and she fits between any two (%.0f px at the narrowest)" % narrowest)

## The walls the large heaps come to lean on (`before_a_large_heap()`): over their street alone, and on the last day one leans
## on each of them.
func _test_the_walls_the_large_heaps_come_to_are_known(t: TestRunner) -> void:
	var map := _street()
	var none: Array[EventPlan] = []
	var no_doors: Array[Rect2] = []
	var known := GarbageSacks.before_a_large_heap(map, TakenGround.new(map, none, no_doors))
	var row := map.lattice().across().start_of(1)
	t.check(not known.is_empty() and known.all(func(tile: Vector2i) -> bool: return tile.y == row), "they are over the street (%d)" % known.size())
	var stand := {}
	for placed in GarbageSacks.new(map, LAST, TakenGround.new(map, none, no_doors)).put_out(GarbageSacks.sites_on(map, LAST)):
		if placed.stops_her():
			for tile in placed.tiles_under(map.grid()):
				stand[tile] = true
	t.check(stand.has_all(known), "and a large heap leans on each of them on the last day")
