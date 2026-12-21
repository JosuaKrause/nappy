extends RefCounted
## `ClearGround` answers, for a tile and a kind, whether nothing today stops that kind there, and
## forgets what it answered when the day's record or the ground under the bodies moves.
##
## On a hand-drawn map (`StreetMap.full()`, the streets and nothing on them) with one thing laid at
## a time on one tile of a street, which is what keeps each answer attributable: a soft seal, a hold,
## a closure and a body (or the lane it shuts) each shut the tile to the kinds they stop and to no others, each is seen
## only after `refresh()` (the answer is kept, and a suite that did not refresh would read it
## stale) and each is forgotten once it is taken off; a precinct, the void round an authored scene's
## stretch and the map's edge each end a run for the kinds they stop. The whole tick on real cities is
## `test_crowd_step_unchanged.gd`'s.

## One tile of an ordinary vertical street's footway, well inside a segment, with the street going
## on down from it for a few rows.
func _tile() -> Vector2i:
	return Vector2i(Lattices.up().period() + 1, 7)

func run(t: TestRunner) -> void:
	_test_nothing_on_a_street_is_clear_to_every_kind(t)
	_test_a_hold_shuts_a_street_to_every_kind_once_refreshed(t)
	_test_a_closure_shuts_a_tile_to_every_kind_once_refreshed(t)
	_test_a_soft_seal_shuts_a_tile_to_a_walker_and_not_a_car(t)
	_test_a_body_ends_the_run_of_the_kinds_it_stops(t)
	_test_a_precinct_is_a_street_to_a_walker_and_a_wall_to_a_car(t)
	_test_the_void_round_a_stretch_ends_a_run(t)
	_test_the_map_edge_ends_a_run(t)

## Whether `kind` is clear on `tile`, asked as a scan does: the run of one from the tile before it.
func _clear(ground: ClearGround, kind: int, tile: Vector2i) -> bool:
	return ground.clear_run(kind, tile + Vector2i.UP, Vector2i.DOWN, 1) == 1

func _all_kinds_clear(ground: ClearGround, tile: Vector2i) -> bool:
	return _clear(ground, ClearGround.WALKER, tile) and _clear(ground, ClearGround.CAR_VERTICAL, tile) \
			and _clear(ground, ClearGround.CAR_HORIZONTAL, tile)

func _none_clear(ground: ClearGround, tile: Vector2i) -> bool:
	return not _clear(ground, ClearGround.WALKER, tile) \
			and not _clear(ground, ClearGround.CAR_VERTICAL, tile) \
			and not _clear(ground, ClearGround.CAR_HORIZONTAL, tile)

func _refreshed(map: CityMap) -> ClearGround:
	var ground := ClearGround.new()
	ground.refresh(map)
	return ground

func _test_nothing_on_a_street_is_clear_to_every_kind(t: TestRunner) -> void:
	var map := StreetMap.full()
	var tile := _tile()
	t.check(map.is_street(tile) and map.street_network().segment_containing(tile) != null,
			"fixture: the tile is street ground on a segment")
	var ground := ClearGround.new()
	t.check(ground.clear_run(ClearGround.WALKER, tile + Vector2i.UP, Vector2i.DOWN, 3) == 0,
			"before the first refresh nothing is answered clear")
	ground.refresh(map)
	t.check(_all_kinds_clear(ground, tile), "a street tile with nothing on it is clear to every kind")
	t.check(ground.clear_run(0, tile + Vector2i.UP, Vector2i.DOWN, 3) == 0,
			"no kind (0) is never clear, so a kind with no lookup asks every tile")
	t.check(ground.clear_run(ClearGround.WALKER, tile + Vector2i.UP, Vector2i.DOWN, 4) == 4,
			"a run along a clear street is as long as it is asked for")
	var building := Vector2i(Lattices.up().width() + 2, Lattices.across().width() + 2)
	t.check(not map.is_street(building) and _none_clear(ground, building),
			"a building is clear to no kind")

func _test_a_hold_shuts_a_street_to_every_kind_once_refreshed(t: TestRunner) -> void:
	var map := StreetMap.full()
	var tile := _tile()
	var key := map.street_network().segment_containing(tile).key()
	var ground := _refreshed(map)
	t.check(_all_kinds_clear(ground, tile), "fixture: clear before the hold")
	map.hold_segment(key, HeldStreets.Why.CLOSURE)
	t.check(_all_kinds_clear(ground, tile),
			"a hold written after the answer was kept is not seen before the next refresh")
	ground.refresh(map)
	t.check(_none_clear(ground, tile), "a hold on a street shuts every tile of it to every kind")
	map.clear_day_holds()
	ground.refresh(map)
	t.check(_all_kinds_clear(ground, tile), "the holds cleared, the tile is clear again")

func _test_a_closure_shuts_a_tile_to_every_kind_once_refreshed(t: TestRunner) -> void:
	var map := StreetMap.full()
	var tile := _tile()
	var ground := _refreshed(map)
	t.check(_all_kinds_clear(ground, tile), "fixture: clear before the closure")
	var shut: Array[RoadClosure] = [FakeClosure.new([tile] as Array[Vector2i])]
	map.close_streets(shut)
	t.check(map.is_closed(tile), "fixture: the closure closed the tile")
	t.check(_all_kinds_clear(ground, tile),
			"a closure written after the answer was kept is not seen before the next refresh")
	ground.refresh(map)
	t.check(_none_clear(ground, tile), "a closed tile is clear to no kind")
	map.close_streets([] as Array[RoadClosure])
	ground.refresh(map)
	t.check(_all_kinds_clear(ground, tile), "the closure lifted, the tile is clear again")

func _test_a_soft_seal_shuts_a_tile_to_a_walker_and_not_a_car(t: TestRunner) -> void:
	var map := StreetMap.full()
	var tile := _tile()
	var ground := _refreshed(map)
	t.check(_clear(ground, ClearGround.WALKER, tile), "fixture: clear before the seal")
	map.seal_soft_tile(tile)
	ground.refresh(map)
	t.check(not _clear(ground, ClearGround.WALKER, tile),
			"a soft seal shuts the pavement to a walker")
	t.check(_clear(ground, ClearGround.CAR_VERTICAL, tile)
			and _clear(ground, ClearGround.CAR_HORIZONTAL, tile),
			"and leaves it to a car, which a soft seal does not stop")
	map.clear_day_soft_seals()
	ground.refresh(map)
	t.check(_all_kinds_clear(ground, tile), "the seals cleared, the tile is clear to a walker again")

## A walker is stopped by the ground under a body and a car by its lane where a body shuts it: one on a footway ends
## a walker's run and no car's, one in a lane the runs of both, and not that of a car going across the street.
func _test_a_body_ends_the_run_of_the_kinds_it_stops(t: TestRunner) -> void:
	var map := StreetMap.full()
	var ground := _refreshed(map)
	var lane := Vector2i(Lattices.up().start_of(1) + Lattices.up().road_lanes()[0], _tile().y)
	for body: Array in [[_tile(), 2, 5], [lane, 2, 2]]:
		var from: Vector2i = body[0] + Vector2i.UP
		t.check(ground.clear_run(ClearGround.CAR_VERTICAL, from, Vector2i.DOWN, 5) == 5
				and ground.clear_run(ClearGround.WALKER, from, Vector2i.DOWN, 5) == 5,
				"fixture: five clear tiles down the street from %s" % from)
		map.obstruct_tiles(1, [from + Vector2i.DOWN * 3] as Array[Vector2i])
		ground.refresh(map)
		t.check(ground.clear_run(ClearGround.WALKER, from, Vector2i.DOWN, 5) == body[1],
				"a body on the third tile ends a walker's run after two")
		t.check(ground.clear_run(ClearGround.CAR_VERTICAL, from, Vector2i.DOWN, 5) == body[2]
				and ground.clear_run(ClearGround.CAR_HORIZONTAL, from, Vector2i.DOWN, 5) == 5,
				"and a car's down the street where it is in its lane: %s" % from)
		map.release_obstruction(1)
		ground.refresh(map)
		t.check(ground.clear_run(ClearGround.CAR_VERTICAL, from, Vector2i.DOWN, 5) == 5
				and ground.clear_run(ClearGround.WALKER, from, Vector2i.DOWN, 5) == 5,
				"the body taken off, the runs are whole again")

func _test_a_precinct_is_a_street_to_a_walker_and_a_wall_to_a_car(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.add_precinct(Vector4i(1, 1, 0, 1))
	var tile := _tile()
	t.check(map.street_kind_at(true, tile) == GameEnums.StreetKind.PEDESTRIAN,
			"fixture: the tile is on a precinct")
	var ground := _refreshed(map)
	t.check(_clear(ground, ClearGround.WALKER, tile), "a precinct is a street a walker may walk")
	t.check(not _clear(ground, ClearGround.CAR_VERTICAL, tile)
			and not _clear(ground, ClearGround.CAR_HORIZONTAL, tile),
			"and no road for a car, on either axis")

func _test_the_void_round_a_stretch_ends_a_run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var tile := _tile()
	map.begin_stretch()
	map.add_stretch_tile(tile, GameEnums.TileType.SIDEWALK)
	map.show_stretch()
	var cut_off := tile + Vector2i.DOWN
	t.check(map.is_cut_off(cut_off), "fixture: the street goes on past the stretch, cut off")
	var ground := _refreshed(map)
	t.check(_all_kinds_clear(ground, tile), "a tile of the stretch is clear")
	t.check(ground.clear_run(ClearGround.WALKER, tile + Vector2i.UP, Vector2i.DOWN, 3) == 1,
			"a run ends where the stretch's street is cut off")

func _test_the_map_edge_ends_a_run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var size := map.size_in_tiles()
	var ground := _refreshed(map)
	t.check(ground.clear_run(ClearGround.WALKER, Vector2i(size.x - 1, 7), Vector2i.RIGHT, 3) == 0,
			"the first tile off the map's east edge is clear to nobody")
	t.check(ground.clear_run(ClearGround.CAR_VERTICAL, Vector2i(Lattices.up().period() + 1, 0),
			Vector2i.UP, 3) == 0, "nor the first tile off its north edge")
