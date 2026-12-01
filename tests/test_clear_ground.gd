extends RefCounted
## `ClearGround` answers, for a tile and a kind, whether nothing today stops that kind there, and
## forgets what it answered when the day's record or the ground under the bodies moves.
##
## On a hand-drawn map (`StreetMap.full()`, the streets and nothing on them) with one thing laid at
## a time on one tile of a street, which is what keeps each answer attributable: a soft seal, a hold,
## a closure and a body each shut the tile to the kinds they stop and to no others, each is seen
## only after `refresh()` (the answer is kept, and a suite that did not refresh would read it
## stale) and each is forgotten once it is taken off; a precinct, the void round an authored scene's
## stretch and the map's edge each end a run for the kinds they stop. The whole tick on real cities is
## `test_crowd_step_unchanged.gd`'s.

const MapCache := preload("res://tests/city_map_cache.gd")

## One tile of an ordinary vertical street's footway, well inside a segment, with the street going
## on down from it for a few rows.
func _tile() -> Vector2i:
	return Vector2i(CityMap.period() + 1, 7)

func run(t: TestRunner) -> void:
	_test_nothing_on_a_street_is_clear_to_every_kind(t)
	_test_a_hold_shuts_a_street_to_every_kind_once_refreshed(t)
	_test_a_closure_shuts_a_tile_to_every_kind_once_refreshed(t)
	_test_a_soft_seal_shuts_a_tile_to_a_walker_and_not_a_car(t)
	_test_a_body_shuts_a_tile_to_every_kind_and_a_run_stops_at_it(t)
	_test_a_precinct_is_a_street_to_a_walker_and_a_wall_to_a_car(t)
	_test_the_void_round_a_stretch_ends_a_run(t)
	_test_the_map_edge_ends_a_run(t)
	_test_a_new_day_moves_the_day_record(t)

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
	var building := Vector2i(Tuning.STREET_WIDTH + 2, Tuning.STREET_WIDTH + 2)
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

func _test_a_body_shuts_a_tile_to_every_kind_and_a_run_stops_at_it(t: TestRunner) -> void:
	var map := StreetMap.full()
	var tile := _tile()
	var ground := _refreshed(map)
	var from := tile + Vector2i.UP
	t.check(ground.clear_run(ClearGround.CAR_VERTICAL, from, Vector2i.DOWN, 5) == 5,
			"fixture: five clear tiles down the street")
	var third := tile + Vector2i.DOWN * 2
	map.obstruct_tiles(1, [third] as Array[Vector2i])
	ground.refresh(map)
	t.check(ground.clear_run(ClearGround.CAR_VERTICAL, from, Vector2i.DOWN, 5) == 2,
			"a body on the third tile ends a car's run after two")
	t.check(ground.clear_run(ClearGround.WALKER, from, Vector2i.DOWN, 5) == 2,
			"and a walker's")
	map.release_obstruction(1)
	ground.refresh(map)
	t.check(ground.clear_run(ClearGround.CAR_VERTICAL, from, Vector2i.DOWN, 5) == 5,
			"the body taken off, the run is whole again")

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
	t.check(ground.clear_run(ClearGround.CAR_VERTICAL, Vector2i(CityMap.period() + 1, 0),
			Vector2i.UP, 3) == 0, "nor the first tile off its north edge")

## A new day repaints the map, which replaces the day's records without a closure to write them.
func _test_a_new_day_moves_the_day_record(t: TestRunner) -> void:
	var map: CityMap = MapCache.of(4242)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	var before := map.day_record_version()
	map.repaint(state)
	t.check(map.day_record_version() != before,
			"repainting the map for a day moves the day record, so what kept it reads it again")
