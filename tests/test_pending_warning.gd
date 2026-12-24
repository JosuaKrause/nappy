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
	_test_there_is_no_place_where_its_line_ends_just_behind_it(t)
	_test_the_street_and_the_sidewalk_the_badge_chose_are_kept(t)
	_test_a_place_wherever_she_goes_down_the_line(t)
	_test_nobody_comes_where_the_line_is_shut_under_the_badge(t)
	_test_a_body_anywhere_on_the_way_to_her_shuts_a_lane(t)
	_test_it_crosses_the_road_only_where_her_side_has_no_ground(t)
	_test_from_the_road_he_is_on_the_nearer_sidewalk(t)
	_test_it_passes_a_side_street_on_her_side(t)
	_test_it_does_not_ride_the_road_to_her_where_her_side_is_shut(t)
	_test_it_is_moved_over_a_square_laid_on_the_street(t)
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
## with one tile of sidewalk to stand on and road from there to her, the first row of road of the second street across, a
## place just out of her sight in the middle of the last row of the block before it (592 to 624 px) is moved three rows on
## to the middle of that one, 720 px, over two rows of 36 and into one of 48. Asked of the loose dog, which no badge
## announces: one tile is no line for a row that keeps to its own.
func _test_it_is_moved_down_her_line_tile_by_tile(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("loose_dog")
	var column := lattice.up().start_of(1)
	var her := Vector2(628.0, 100.0)
	var lone := _map_with(lattice, Rect2i(column, 0, 1, lattice.box_rect(Vector2i(2, 2)).end.y))
	her.y += 544.0 - PendingWarning.down_her_line(lone, row, her, Vector2.DOWN).y
	var map := _map_with(lattice, Rect2i(column, lattice.across().start_of(1) + 2, 1, 1))
	map.fill_rect(Rect2i(column, 0, 1, lattice.across().start_of(1) + 2), GameEnums.TileType.ROAD)
	var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	t.check(place == Vector2(628.0, 720.0), "the dog is created in the middle of that tile, at 628, 720 (%s)" % place)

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

## The line a row warned of first is warned down runs on open past its place for as far as her view can come while the
## badge is up: a body across both lanes just beyond the place takes it from the charging dog and the cyclist, and not
## from the loose dog, which no badge announces.
func _test_there_is_no_place_where_its_line_ends_just_behind_it(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var column := lattice.up().start_of(1)
	var map := _map_with(lattice, Rect2i(column, 0, 2, lattice.box_rect(Vector2i(2, 2)).end.y))
	var her := map.tile_to_world(Vector2i(column, 3))
	var dog := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY)
	var cyclist := Shipped.rows().by_id("cyclist")
	var loose := Shipped.rows().by_id("loose_dog")
	var places := [_dog_place(map, dog, her), PendingWarning.down_her_line(map, cyclist, her, Vector2.DOWN),
			PendingWarning.down_her_line(map, loose, her, Vector2.DOWN)]
	var beyond := map.world_to_tile(places[2] as Vector2).y + 3
	map.obstruct_tiles(1, [Vector2i(column, beyond), Vector2i(column + 1, beyond)])
	t.check(not places.has(Vector2.INF), "each has a place while the sidewalk runs on (%s)" % [places])
	t.check(_dog_place(map, dog, her) == Vector2.INF
			and PendingWarning.down_her_line(map, cyclist, her, Vector2.DOWN) == Vector2.INF,
			"a body three tiles behind it, where she could walk it into sight, takes the charging dog's and the cyclist's")
	t.check(PendingWarning.down_her_line(map, loose, her, Vector2.DOWN) == places[2], "the loose dog keeps its own")

## **The street and the sidewalk a badge chose are kept however she goes while it is up** ("the placement shouldn't jump
## around because she chose a different direction", inbox #2481 in cozy-puffin): the cyclist and the charging dog are each
## warned of down the map at a crossing of two streets, and she runs on, turns about, turns into the street to either
## side or crosses the road. Each time it is created on the line its badge chose, out of her sight from where she then
## stands, and only as far along it as her going that way asks; and its badge has pointed down that line all the while.
func _test_the_street_and_the_sidewalk_the_badge_chose_are_kept(t: TestRunner) -> void:
	var map := _crossing()
	var street := map.lattice().up()
	# On the outer lane of the west sidewalk, level with the crossing street's north sidewalk.
	var her := map.tile_to_world(Vector2i(street.start_of(1), map.lattice().across().start_of(1)))
	for id: String in ["cyclist", "charging_dog"]:
		var row := EventSpawner.as_warned(Shipped.rows().by_id(id).for_day(Tuning.RUN_TAUGHT_DAY))
		var box := EventFootprints.footprint_of(row)
		var no_camera := func() -> VisibleView: return null
		for way: Vector2 in [Vector2.ZERO, Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			var where := PendingWarning.kept_down_her_line(map, row, Vector2.DOWN, no_camera) if id == "cyclist" \
					else PendingWarning.kept_down_her_heading(map, row, Vector2.DOWN, no_camera)
			var made := [Vector2.INF]
			var warning := PendingWarning.new(row, where, func(place: Vector2, _her: Vector2) -> bool:
				made[0] = place
				return true)
			t.check(warning.put_up(her), "%s is warned of" % id)
			warning.keep_to_the_line(Vector2.DOWN)
			var chosen := warning.points_at()
			var now := her
			var strayed := 0
			for _tick in 200:
				now += way * Tuning.RUN_SPEED * 0.02
				if warning.tick(0.02, now):
					break
				strayed += int(not is_equal_approx(warning.points_at().x, chosen.x))
			var at: Vector2 = made[0]
			t.check(at != Vector2.INF and is_equal_approx(at.x, chosen.x)
					and SpawnSiting.is_out_of_sight(VisibleView.around(now, null), box, now, at),
					"gone %s under its badge, %s comes down the line it chose, out of sight (%s, chosen %s)" % [way, id, at, chosen])
			t.check(strayed == 0, "and its badge pointed down that line all the while (%d ticks not)" % strayed)
			t.check(is_zero_approx(way.y) or signf(at.y - chosen.y) == way.y,
					"and only as far along it as her going %s asks" % way)

## **Wherever she goes along the line under his badge there is a place on it for the cyclist, on a sidewalk**, though
## the crossing street's road lies across it, which is no ground of his: from every tile of her street toward the crossing
## where he is warned of, and from every eighth pixel she can be at when his second is up.
func _test_a_place_wherever_she_goes_down_the_line(t: TestRunner) -> void:
	var map := _crossing()
	var row := Shipped.rows().by_id("cyclist")
	var column := map.lattice().up().start_of(1)
	var warned := 0
	var asked := 0
	var wrong: Array[Vector2] = []
	for tile in range(2, map.lattice().across().end_of(1) + 4):
		var her := map.tile_to_world(Vector2i(column, tile))
		var where := PendingWarning.kept_down_her_line(map, row, Vector2.DOWN, func() -> VisibleView: return null)
		if where.call(her) == Vector2.INF:
			continue
		warned += 1
		var reach := int(Tuning.RUN_SPEED * row.warned_for())
		# Back toward the start of the street as far as the map goes: she cannot stand above its edge.
		for on in range(maxi(-reach, int(Tuning.TILE_SIZE * 0.5) - int(her.y)), reach, 8):
			asked += 1
			var at: Vector2 = where.call(her + Vector2.DOWN * float(on))
			if at == Vector2.INF or map.tile_at(map.world_to_tile(at)) != GameEnums.TileType.SIDEWALK:
				wrong.append(her + Vector2.DOWN * float(on))
	t.check(warned > 3 and asked > 0 and wrong.is_empty(),
			"warned of from %d tiles, he has a place on a sidewalk from all %d places (%d without: %s)"
			% [warned, asked, wrong.size(), wrong.slice(0, 3)])

## **Nobody is created behind something shut under his badge**: with a body put across the kept sidewalk between him and
## her once the badge is up, there is no place on the line, though the sidewalk over the road is open; and once it is
## gone he has his own again. A body behind her takes nothing, and takes nothing still once she has gone back past it,
## the way to her being asked no further than level with where she stood when his badge went up.
func _test_nobody_comes_where_the_line_is_shut_under_the_badge(t: TestRunner) -> void:
	var map := _crossing()
	var column := map.lattice().up().start_of(1)
	var row := Shipped.rows().by_id("cyclist")
	var her := map.tile_to_world(Vector2i(column, 6))
	var where := PendingWarning.kept_down_her_line(map, row, Vector2.DOWN, func() -> VisibleView: return null)
	var chosen: Vector2 = where.call(her)
	map.obstruct_tiles(1, [Vector2i(column, 9), Vector2i(column + 1, 9)])
	t.check(chosen != Vector2.INF and where.call(her) == Vector2.INF, "shut between them, he does not come")
	map.release_obstruction(1)
	map.obstruct_tiles(1, [Vector2i(column, 4), Vector2i(column + 1, 4)])
	var again: Vector2 = where.call(her)
	t.check(again != Vector2.INF and again.x == chosen.x, "shut behind her, he does (%s, chosen %s)" % [again, chosen])
	var past: Vector2 = where.call(map.tile_to_world(Vector2i(column, 2)))
	t.check(past != Vector2.INF and past.x == chosen.x,
			"and once she has turned back past it (%s, chosen %s)" % [past, chosen])

## A street running down the map and one crossing it, both laid as the game's are, buildings elsewhere.
static func _crossing() -> CityMap:
	var lattice := Lattices.game()
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i(3, 3)).end)
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	Lattices.lay_a_street(map, Vector2i(0, lattice.across().start_of(1)), map.size_in_tiles().x, false)
	Lattices.lay_a_street(map, Vector2i(lattice.up().start_of(1), 0), map.size_in_tiles().y, true)
	return map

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

## **She has stepped off her sidewalk into the road, past what stands across it: he is still on that side** (PLAYTEST-34
## 4), and with a body in each of its lanes on his way he waits rather than comes down the other one, for good, since his
## sidewalk is kept from his badge on.
func _test_from_the_road_he_is_on_the_nearer_sidewalk(t: TestRunner) -> void:
	var map := _crossing()
	var row := Shipped.rows().by_id("cyclist")
	var street := map.lattice().up()
	for low: bool in [true, false]:
		var lanes: Array = [0, 1] if low else [street.width() - 1, street.width() - 2]
		var her := map.tile_to_world(Vector2i(street.start_of(1)
				+ (street.road_start() if low else street.road_end() - 1), 6))
		var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
		t.check(place != Vector2.INF and lanes.has(map.world_to_tile(place).x - street.start_of(1)),
				"from the road beside it he comes down the nearer sidewalk (%s)" % place)
		map.obstruct_tiles(1, [Vector2i(street.start_of(1) + int(lanes[0]), 8), Vector2i(street.start_of(1) + int(lanes[1]), 8)])
		t.check(PendingWarning.down_her_line(map, row, her, Vector2.DOWN) == Vector2.INF,
				"and with that one shut he does not come down the other")
		map.release_obstruction(1)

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
	map.fill_rect(Rect2i(street.start_of(1) + street.road_start(), 0, street.road(), map.size_in_tiles().y),
			GameEnums.TileType.SQUARE)
	var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	t.check(place != Vector2.INF and map.world_to_tile(place) == Vector2i(street.start_of(1) + street.road_start(), plain.y),
			"he comes down the paving beside her lanes (%s)" % ("none" if place == Vector2.INF
			else str(map.world_to_tile(place))))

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
