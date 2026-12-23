extends RefCounted
## `PendingWarning.down_her_line()`: the place a row that comes down her own line is created at, on a map with a
## strip of sidewalk and nothing else to stand on, a body put in his way where a case needs one; and the route he
## is created on from there (`route_down_her_line()`); and the fire engine's place up its road (`on_its_route()`), where
## what is asked is its way to its kerb.

func run(t: TestRunner) -> void:
	_test_it_is_moved_to_the_far_lane_of_the_widest_street(t)
	_test_it_is_moved_down_her_line_tile_by_tile(t)
	_test_it_is_not_just_behind_a_body(t)
	_test_no_dog_is_sent_from_behind_a_barrier(t)
	_test_no_engine_is_sent_from_behind_a_barrier(t)
	_test_the_dog_has_no_place_where_its_line_ends_just_behind_it(t)
	_test_the_dog_keeps_the_line_its_badge_chose(t)
	_test_a_body_anywhere_on_the_way_to_her_shuts_a_lane(t)
	_test_it_crosses_the_road_only_where_her_side_has_no_ground(t)
	_test_it_passes_a_side_street_on_her_side(t)
	_test_it_does_not_ride_the_road_to_her_where_her_side_is_shut(t)
	_test_it_is_moved_over_a_square_laid_on_the_street(t)
	_test_it_comes_down_the_sidewalk_she_left_where_the_other_is_shut(t)
	_test_it_is_not_on_a_line_beside_her_view(t)
	_test_the_route_runs_past_her_at_the_side_of_the_map(t)
	_test_the_route_reaches_her_at_the_end_of_the_map(t)

## **The place is moved sideways tile by tile, as far as the widest street is wide**, so from the lane against the
## buildings on one side it reaches the one on the other: with that column alone to stand on, the second street up of
## each lattice. She walks down the middle of its first tile, and the place is the middle of its last: from 464 px to
## 624 on square tiles of 32 px, and from 628 to 876 on the game's streets, whose first tile is at 608 and 40 px wide
## and last one at 856.
func _test_it_is_moved_to_the_far_lane_of_the_widest_street(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("cyclist")
	for pair: Array in [[Lattices.square_tiles(), 464.0, 624.0], [Lattices.game(), 628.0, 876.0]]:
		var lattice: StreetLattice = pair[0]
		var map := _map_with(lattice, Rect2i(lattice.up().end_of(1) - 1, 0, 1, lattice.box_rect(Vector2i(2, 2)).end.y))
		var her := Vector2(float(pair[1]), 400.0)
		var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
		t.check(place.x == float(pair[2]) and place.y > her.y,
				"from %s the cyclist is created in the far lane, at %.0f px (%s)" % [her, float(pair[2]), place])

## **The place is moved down her line tile by tile too, however deep each of them is**: on the game's streets,
## with one tile of sidewalk to stand on and road from there to her, the first row of road of the second street across, a place just out of her sight
## in the middle of the last row of the block before it (528 to 560 px) is moved three rows on to the middle of that
## one, 656 px, over two rows of 36 and into one of 48.
func _test_it_is_moved_down_her_line_tile_by_tile(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	var column := lattice.up().start_of(1)
	var her := Vector2(628.0, 100.0)
	var lone := _map_with(lattice, Rect2i(column, 0, 1, lattice.box_rect(Vector2i(2, 2)).end.y))
	her.y += 544.0 - PendingWarning.down_her_line(lone, row, her, Vector2.DOWN).y
	var map := _map_with(lattice, Rect2i(column, lattice.across().start_of(1) + 2, 1, 1))
	map.fill_rect(Rect2i(column, 0, 1, lattice.across().start_of(1) + 2), GameEnums.TileType.ROAD)
	var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	t.check(place == Vector2(628.0, 656.0), "the cyclist is created in the middle of that tile, at 628, 656 (%s)" % place)

## **The place is never one he cannot ride to her from** (inbox #2481 in cozy-puffin): with a body on the tile between
## the place in her lane and the edge of her view, he is created level with it in the lane beside; with a body in
## both lanes there is none, however far down her line there is sidewalk behind them. She walks down the first
## of two lanes of sidewalk.
func _test_it_is_not_just_behind_a_body(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	var column := lattice.up().start_of(1)
	var map := _map_with(lattice, Rect2i(column, 0, 2, lattice.box_rect(Vector2i(2, 2)).end.y))
	var her := Vector2(map.tile_to_world(Vector2i(column, 0)).x, 100.0)
	var plain := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	var before := map.world_to_tile(plain) + Vector2i.UP
	map.obstruct_tiles(1, [before])
	var moved := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	t.check(plain.x == her.x and moved == Vector2(map.tile_to_world(before + Vector2i.RIGHT).x, plain.y),
			"with a body in his way the cyclist is created in the lane beside (%s, not %s)" % [moved, plain])
	map.obstruct_tiles(2, [before + Vector2i.RIGHT])
	t.check(PendingWarning.down_her_line(map, row, her, Vector2.DOWN) == Vector2.INF,
			"and with one in each lane there is no place for him")

## The dogs sent at her have no place behind a body across the street: the loose dog, whose line it is, nor the charging
## dog, whose run at her is as straight. With the body past the place, both have the one they had.
func _test_no_dog_is_sent_from_behind_a_barrier(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var column := lattice.up().start_of(1)
	var map := _map_with(lattice, Rect2i(column, 0, 2, lattice.box_rect(Vector2i(2, 2)).end.y))
	var her := Vector2(map.tile_to_world(Vector2i(column, 0)).x, 100.0)
	var loose := Shipped.rows().by_id("loose_dog")
	var charging := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY)
	var places := [PendingWarning.down_her_line(map, loose, her, Vector2.DOWN),
			_dog_place(map, charging, her)]
	var nearest := mini(map.world_to_tile(places[0]).y, map.world_to_tile(places[1]).y)
	# Past the ground the charging dog's line is asked to run on open over, beyond its place.
	var past := maxi(map.world_to_tile(places[0]).y, map.world_to_tile(places[1]).y) \
			+ ceili(PendingWarning.reach_during_the_badge(charging) / Tuning.TILE_SIZE) + 3
	map.obstruct_tiles(1, [Vector2i(column, past), Vector2i(column + 1, past)])
	t.check(places[0] != Vector2.INF and PendingWarning.down_her_line(map, loose, her, Vector2.DOWN) == places[0]
			and _dog_place(map, charging, her) == places[1],
			"a barrier past them takes no place from either")
	map.obstruct_tiles(2, [Vector2i(column, nearest - 1), Vector2i(column + 1, nearest - 1)])
	t.check(PendingWarning.down_her_line(map, loose, her, Vector2.DOWN) == Vector2.INF, "the loose dog has none behind it")
	t.check(_dog_place(map, charging, her) == Vector2.INF,
			"nor has the charging dog")

## The fire engine, coming down its road to a kerb in her view: a body on the road between it and the kerb leaves it no
## place, one past its place or past the kerb takes nothing from it.
func _test_no_engine_is_sent_from_behind_a_barrier(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var column := lattice.up().start_of(1) + lattice.up().road_start()
	var map := _map_with(lattice, Rect2i(0, 0, 0, 0))
	map.fill_rect(Rect2i(column, 0, 2, map.size_in_tiles().y), GameEnums.TileType.ROAD)
	var engine := Shipped.rows().by_id("fire_truck")
	var row := map.size_in_tiles().y - 4
	var kerb := map.tile_to_world(Vector2i(column, row))
	var her := kerb + Vector2(-60.0, 0.0)
	var place := PendingWarning.on_its_route(map, engine, her, RoadToAStop.straight(kerb, Vector2.DOWN, 1200.0))
	t.check(place != Vector2.INF and place.y < kerb.y, "the engine has a place up its road (%s)" % place)
	var at := map.world_to_tile(place)
	map.obstruct_tiles(1, [at + Vector2i.UP * 2, Vector2i(column, row + 2)])
	t.check(PendingWarning.on_its_route(map, engine, her, RoadToAStop.straight(kerb, Vector2.DOWN, 1200.0)) == place,
			"a barrier behind it or past its kerb takes no place from it")
	for between: int in [1, row - at.y - 1]:
		map.obstruct_tiles(2, [at + Vector2i.DOWN * between])
		t.check(PendingWarning.on_its_route(map, engine, her, RoadToAStop.straight(kerb, Vector2.DOWN, 1200.0)) == Vector2.INF,
				"one %d tiles down its road leaves it none" % between)
		map.release_obstruction(2)

## Where the dog sent down her heading, going down the map, is warned of from: the first answer of its warning's
## `_where`, no camera's view.
func _dog_place(map: CityMap, row: EventDef, her: Vector2) -> Vector2:
	var no_camera := func() -> VisibleView: return null
	return PendingWarning.kept_down_her_heading(map, row, Vector2.DOWN, no_camera).call(her)

## The line the charging dog is warned down runs on open past its place for as far as her view can come while the badge
## is up: a body just beyond the place takes it.
func _test_the_dog_has_no_place_where_its_line_ends_just_behind_it(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var column := lattice.up().start_of(1)
	var map := _map_with(lattice, Rect2i(column, 0, 2, lattice.box_rect(Vector2i(2, 2)).end.y))
	var her := map.tile_to_world(Vector2i(column, 3))
	var row := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY)
	var place := _dog_place(map, row, her)
	var beyond := map.world_to_tile(place).y + 3
	map.obstruct_tiles(1, [Vector2i(column, beyond), Vector2i(column + 1, beyond)])
	t.check(place != Vector2.INF and _dog_place(map, row, her) == Vector2.INF,
			"a body three tiles behind its place, where she could walk it into sight, takes it")

## **The sidewalk the charging dog's badge chose is kept**, and only how far along it is found when the badge ends:
## however she has gone meanwhile, it is created on that line, out of her sight from where she then stands.
func _test_the_dog_keeps_the_line_its_badge_chose(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var column := lattice.up().start_of(1)
	var map := _map_with(lattice, Rect2i(column, 0, 2, lattice.box_rect(Vector2i(2, 2)).end.y))
	var her := map.tile_to_world(Vector2i(column, 12))
	var row := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY)
	var box := EventFootprints.footprint_of(row)
	var reach := PendingWarning.reach_during_the_badge(row)
	var no_camera := func() -> VisibleView: return null
	for moved: Vector2 in [Vector2.ZERO, Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var where := PendingWarning.kept_down_her_heading(map, row, Vector2.DOWN, no_camera)
		var chosen: Vector2 = where.call(her)
		var now := her + moved * reach
		var at: Vector2 = where.call(now)
		t.check(chosen != Vector2.INF and at != Vector2.INF and at.x == chosen.x
				and SpawnSiting.is_out_of_sight(VisibleView.around(now, null), box, now, at),
				"gone %s under the badge, the dog comes down the line it chose, out of sight (%s, chosen %s)"
				% [moved, at, chosen])
		t.check(moved.y == 0.0 or signf(at.y - chosen.y) == moved.y,
				"and only as far along it as her going %s asks" % moved)


## **Wherever between them the body stands**, from the edge of her view to the tile before hers, he comes down the
## lane beside; one on the tile behind her leaves him in her own.
func _test_a_body_anywhere_on_the_way_to_her_shuts_a_lane(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	var column := lattice.up().start_of(1)
	var map := _map_with(lattice, Rect2i(column, 0, 2, lattice.box_rect(Vector2i(2, 2)).end.y))
	var here := Vector2i(column, 5)
	var her := map.tile_to_world(here)
	var place := map.world_to_tile(PendingWarning.down_her_line(map, row, her, Vector2.DOWN))
	var moved := 0
	for on in range(here.y + 1, place.y):
		map.obstruct_tiles(1, [Vector2i(column, on)])
		moved += int(map.world_to_tile(PendingWarning.down_her_line(map, row, her, Vector2.DOWN)) == place + Vector2i.RIGHT)
	t.check(place.x == column and place.y > here.y + 1 and moved == place.y - here.y - 1,
			"a body on any of the %d tiles between them moves him to the lane beside (%d)" % [place.y - here.y - 1, moved])
	map.obstruct_tiles(1, [here + Vector2i.UP])
	t.check(map.world_to_tile(PendingWarning.down_her_line(map, row, her, Vector2.DOWN)) == place,
			"and one behind her does not")

## **He is on her side of the road** (PLAYTEST-34 4), the street up the screen and the one across it alike, from the
## sidewalk on either side: with a body in each lane of her sidewalk, in his way or on the very place, there is no place
## for him, although the sidewalk over the road is open; with no sidewalk on her side at all he comes down that one.
func _test_it_crosses_the_road_only_where_her_side_has_no_ground(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	for vertical: bool in [true, false]:
		var street := lattice.streets(vertical)
		var way := Vector2.DOWN if vertical else Vector2.RIGHT
		for lanes: Array in [[0, 1], [street.width() - 1, street.width() - 2]]:
			var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
			map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
			Lattices.lay_a_street(map, Vector2i(street.start_of(1), 0) if vertical else Vector2i(0, street.start_of(1)),
					map.size_in_tiles().y if vertical else map.size_in_tiles().x, vertical)
			var on := func(lane: int, along: int) -> Vector2i:
				return Vector2i(street.start_of(1) + lane, along) if vertical else Vector2i(along, street.start_of(1) + lane)
			var here: Vector2i = on.call(lanes[0], 3)
			var her := map.tile_to_world(here)
			var plain := map.world_to_tile(PendingWarning.down_her_line(map, row, her, way))
			var along := plain.y if vertical else plain.x
			t.check(plain == on.call(lanes[0], along), "he comes down her own lane (%s)" % plain)
			for short: int in [0, 2]:
				map.obstruct_tiles(1, [on.call(lanes[0], along - short), on.call(lanes[1], along - short)])
				t.check(PendingWarning.down_her_line(map, row, her, way) == Vector2.INF,
						"her sidewalk shut %d tiles before the place, he does not come down the other one" % short)
				map.release_obstruction(1)
			for lane: int in lanes:
				for tile in range(4, (map.size_in_tiles().y if vertical else map.size_in_tiles().x)):
					map.set_tile(on.call(lane, tile), GameEnums.TileType.BUILDING)
			var over := map.world_to_tile(PendingWarning.down_her_line(map, row, her, way))
			var there := over.x if vertical else over.y
			t.check(not street.is_on_the_sidewalk_of(here.x if vertical else here.y, there)
					and not street.is_road(street.offset_at(there)),
					"with no sidewalk ahead on her side he comes down the one over the road (%s)" % over)

## **A side street on her side alone does not put him over the road**: her sidewalk is road for two tiles at the place,
## and the one over the road is open level with them, but he comes down hers past them; with a body in each of its lanes
## there, he waits.
func _test_it_passes_a_side_street_on_her_side(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	for vertical: bool in [true, false]:
		var street := lattice.streets(vertical)
		var way := Vector2.DOWN if vertical else Vector2.RIGHT
		for lanes: Array in [[0, 1], [street.width() - 1, street.width() - 2]]:
			var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
			map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
			Lattices.lay_a_street(map, Vector2i(street.start_of(1), 0) if vertical else Vector2i(0, street.start_of(1)),
					map.size_in_tiles().y if vertical else map.size_in_tiles().x, vertical)
			var on := func(lane: int, along: int) -> Vector2i:
				return Vector2i(street.start_of(1) + lane, along) if vertical else Vector2i(along, street.start_of(1) + lane)
			var her := map.tile_to_world(on.call(lanes[0], 3))
			var plain := map.world_to_tile(PendingWarning.down_her_line(map, row, her, way))
			var along := plain.y if vertical else plain.x
			for lane: int in lanes:
				for tile in range(along, along + 2):
					map.set_tile(on.call(lane, tile), GameEnums.TileType.ROAD)
			var past := map.world_to_tile(PendingWarning.down_her_line(map, row, her, way))
			t.check(past == on.call(lanes[0], along + 2),
					"past a side street on her side alone he comes down her own lane (%s, not %s)" % [past, on.call(lanes[0], along + 2)])
			map.obstruct_tiles(1, [on.call(lanes[0], along + 2), on.call(lanes[1], along + 2)])
			t.check(PendingWarning.down_her_line(map, row, her, way) == Vector2.INF,
					"and with her sidewalk shut past it he does not come down the other one")

## **Nor does he come down the carriageway**: with a body in each lane of her sidewalk and the sidewalk of a cross street
## lying across the road further on, which he could ride down from to her, he waits.
func _test_it_does_not_ride_the_road_to_her_where_her_side_is_shut(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	for vertical: bool in [true, false]:
		var street := lattice.streets(vertical)
		var way := Vector2.DOWN if vertical else Vector2.RIGHT
		for lanes: Array in [[0, 1], [street.width() - 1, street.width() - 2]]:
			var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
			map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
			Lattices.lay_a_street(map, Vector2i(street.start_of(1), 0) if vertical else Vector2i(0, street.start_of(1)),
					map.size_in_tiles().y if vertical else map.size_in_tiles().x, vertical)
			var on := func(lane: int, along: int) -> Vector2i:
				return Vector2i(street.start_of(1) + lane, along) if vertical else Vector2i(along, street.start_of(1) + lane)
			var her := map.tile_to_world(on.call(lanes[0], 3))
			var plain := map.world_to_tile(PendingWarning.down_her_line(map, row, her, way))
			var along := plain.y if vertical else plain.x
			for offset in range(street.road_start(), street.road_end()):
				map.set_tile(on.call(offset, along + 3), GameEnums.TileType.SIDEWALK)
			map.obstruct_tiles(1, [on.call(lanes[0], along), on.call(lanes[1], along)])
			var place := PendingWarning.down_her_line(map, row, her, way)
			t.check(place == Vector2.INF, "her sidewalk shut, he does not come down the road to her (%s)"
					% ("none" if place == Vector2.INF else str(map.world_to_tile(place))))

## **A square laid over the street is no carriageway**: with her two lanes shut and the road beside them paved, from
## her on, he comes down the paving.
func _test_it_is_moved_over_a_square_laid_on_the_street(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	var street := lattice.up()
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	Lattices.lay_a_street(map, Vector2i(street.start_of(1), 0), map.size_in_tiles().y, true)
	var her := map.tile_to_world(Vector2i(street.start_of(1), 3))
	var plain := map.world_to_tile(PendingWarning.down_her_line(map, row, her, Vector2.DOWN))
	map.obstruct_tiles(1, [plain, plain + Vector2i.RIGHT])
	map.fill_rect(Rect2i(street.start_of(1) + street.road_start(), 0, street.road(), plain.y + 1),
			GameEnums.TileType.SQUARE)
	var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	t.check(place != Vector2.INF and map.world_to_tile(place) == Vector2i(street.start_of(1) + street.road_start(), plain.y),
			"he comes down the paving beside her lanes (%s)" % ("none" if place == Vector2.INF
			else str(map.world_to_tile(place))))

## **Her side is the one she was on when the badge went up**: having crossed the road under it, she sees him come down
## the sidewalk she crossed to where that is open, and where it is shut down the one she left; with the one she left
## shut too, there is no place; still on the carriageway, he comes down the one she left. Asked at once and spot by spot
## alike.
func _test_it_comes_down_the_sidewalk_she_left_where_the_other_is_shut(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	var street := lattice.up()
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	Lattices.lay_a_street(map, Vector2i(street.start_of(1), 0), map.size_in_tiles().y, true)
	var left := map.tile_to_world(Vector2i(street.start_of(1), 3))
	var over := map.tile_to_world(Vector2i(street.end_of(1) - 1, 3))
	var from_there := PendingWarning.down_her_line_from_each_spot(map, row, Vector2.DOWN, left)
	var where := func() -> Vector2:
		var place := PendingWarning.down_her_line(map, row, over, Vector2.DOWN, null, left)
		var again: Vector2 = from_there.call(over)
		t.check(place == again, "the check's place is the arrival's (%s, %s)" % [place, again])
		return place
	t.check((where.call() as Vector2).x == over.x, "the sidewalk she crossed to is open and he comes down it")
	var in_the_road := map.tile_to_world(Vector2i(street.start_of(1) + street.road_end() - 1, 3))
	var from_the_road := PendingWarning.down_her_line(map, row, in_the_road, Vector2.DOWN, null, left)
	t.check(from_the_road.x < in_the_road.x and from_the_road != Vector2.INF,
			"still on the carriageway she is on the side she left, and he comes down it (%s)" % from_the_road)
	map.obstruct_tiles(1, [Vector2i(street.end_of(1) - 1, 6), Vector2i(street.end_of(1) - 2, 6)])
	var place: Vector2 = where.call()
	t.check(place != Vector2.INF and street.is_on_the_sidewalk_of(map.world_to_tile(left).x, map.world_to_tile(place).x),
			"it is shut and he comes down the one she left (%s)" % place)
	t.check(PendingWarning.down_her_line(map, row, over, Vector2.DOWN) == Vector2.INF,
			"warned of over there, he has no place")
	map.obstruct_tiles(2, [Vector2i(street.start_of(1), 6), Vector2i(street.start_of(1) + 1, 6)])
	t.check((where.call() as Vector2) == Vector2.INF, "both are shut and there is none")

## **Nor one on a line that passes her view by**: walking across, with the one strip of sidewalk seven tiles above
## her, further than her view reaches up, he would ride past where she cannot see him; three tiles above, he is
## created on it.
func _test_it_is_not_on_a_line_beside_her_view(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	for above: int in [3, 7]:
		var map := _map_with(lattice, Rect2i(0, 2, lattice.box_rect(Vector2i(2, 2)).end.x, 1))
		var her := map.tile_to_world(Vector2i(2, 2 + above))
		var place := PendingWarning.down_her_line(map, row, her, Vector2.RIGHT)
		t.check((place != Vector2.INF) == (above == 3),
				"with the sidewalk %d tiles above her he has %s" % [above, place])

## **The route runs on past her in the outermost tile of the map too**, nearer its side than the half tile a route's
## far end keeps from it.
func _test_the_route_runs_past_her_at_the_side_of_the_map(t: TestRunner) -> void:
	var map := _map_with(Lattices.game(), Rect2i(0, 0, 1, 1))
	for x: float in [8.0, map.world_size().x - 8.0]:
		var her := Vector2(x, 400.0)
		var route := PendingWarning.route_down_her_line(map, her + Vector2.DOWN * 200.0, her, Vector2.DOWN)
		t.check(route[1].is_equal_approx(her + Vector2.UP * 200.0),
				"from the side of the map at %.0f px it ends as far past her (%s)" % [x, route[1]])

## **Nor does it end short of her with her back to the end of the map**, however near it she stands.
func _test_the_route_reaches_her_at_the_end_of_the_map(t: TestRunner) -> void:
	var map := _map_with(Lattices.game(), Rect2i(0, 0, 1, 1))
	for off in range(int(Tuning.PLAYER_BODY_RADIUS), 80, 3):
		var her := Vector2(300.0, map.world_size().y - float(off))
		var route := PendingWarning.route_down_her_line(map, her + Vector2.UP * 200.0, her, Vector2.UP)
		if route[1].y < her.y or route[1].y > map.world_size().y:
			t.check(false, "%d px from the end of the map it ends at %s, her at %s" % [off, route[1], her])
			return
	t.check(true, "it reaches her and stays on the map")

## A map of `lattice` whose one ground is the sidewalk `ground`.
static func _map_with(lattice: StreetLattice, ground: Rect2i) -> CityMap:
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	map.fill_rect(ground, GameEnums.TileType.SIDEWALK)
	return map
