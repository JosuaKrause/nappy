extends "res://tests/resistance_rig.gd"
## **The director keeps a mark out of ground the day's bodies seal off from home, at its placing and at
## its moving**: a mark is drawn only where she can get to from home (`ResistanceDirector._pick_reachable()`),
## and a mark she has not seen moves only where a way stands to the new place over ground that has drawn
## (`_move_the_mark()`, `WayConfirmation`).
##
## **Hand-made walks over the least a director stands on** (`_build_the_least_in_a_new_run()`: a cached
## map, `FakeEventManager`, no city and no day planned). The subject is what the director does with the
## answers its walk gives, so the walk is a `FakeWalkEvents`: its plans are a barricade standing on the
## mark's tile, from which the director reads where she can get to (`DayReach.of()`), and, for the move, a
## reach it is handed, an undrawn unit just outside her (`FakeUnitDraw`) and a draw whose first ask stands
## a barricade on the new place and tells the reach, as a unit's draw does (`DayReach.shut_more()`). The
## real reach, confirmation and draw are checked once in their own suites.

## The day whose first step is the chalk mark.
const DAY := 6
## How far round her the ground has drawn in the move's walk: the nearest undrawn unit is this close, so no
## way of hers to a place is over drawn ground and a way from home is confirmed.
const UNDRAWN_NEARBY := 100.0
## How many mark tiles, farthest from the mark first, the move's control tries her standing outside of.
const TRIES := 40

## What the draw of the move's walk has been asked, and whether it is to stand its body on the new place.
var _draws_asked := 0
var _armed := false

func run(t: TestRunner) -> void:
	_test_a_mark_is_never_placed_where_the_days_bodies_seal_it_off_from_home(t)
	_test_a_mark_is_not_moved_to_a_place_the_ground_drawn_on_the_way_seals_off(t)
	_free_the_least()

## A barricade standing across the tile `tile` of the least's map.
func _barricade_on(tile: Vector2i) -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id("barricade"),
			_least_map.tile_to_world(tile) + Vector2(0.0, Tuning.TILE_SIZE * 0.5))

func _test_a_mark_is_never_placed_where_the_days_bodies_seal_it_off_from_home(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var open := _director_on_the_least(t)
	open.start_day(DAY, _rng(DAY, "resistance"), 300.0)
	var first := open.contact_position()
	open.free()
	var tile := _least_map.world_to_tile(first)
	var bodies: Array[EventPlan] = [_barricade_on(tile)]
	var reach := DayReach.of(_least_map, bodies)
	t.check(first != Vector2.INF and reach.reaches(_least_map.home_tile()) and not reach.reaches(tile),
			"the day's bodies seal off the ground the mark first fell on, or this checks nothing")

	_least_events.use_the_walk(FakeWalkEvents.new().set_plans(bodies))
	var sealed := _director_on_the_least(t)
	sealed.start_day(DAY, _rng(DAY, "resistance"), 300.0)
	var placed := sealed.contact_position()
	t.check(placed != Vector2.INF and placed.distance_to(first) > 0.5,
			"with that ground sealed off from home the same draw puts the mark elsewhere")
	t.check(placed != Vector2.INF and reach.reaches(_least_map.world_to_tile(placed)),
			"and on ground she can get to from home")
	sealed.free()

func _test_a_mark_is_not_moved_to_a_place_the_ground_drawn_on_the_way_seals_off(t: TestRunner) -> void:
	# Where a mark she has not seen is moved to when nothing draws on the way.
	var control := _director_where_the_ground_draws(t)
	var before := control.contact_position()
	var player := _rig_player(t, before)
	control.use_player(player)
	var tiles := _mark_tiles_of(_least_map)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _least_map.tile_to_world(a).distance_squared_to(before) \
				> _least_map.tile_to_world(b).distance_squared_to(before))
	var her := Vector2.INF
	var moved_to := Vector2.INF
	for index in mini(TRIES, tiles.size()):
		var at := _outside_its_mouth(_least_map, tiles[index])
		if at.distance_to(before) <= ResistanceDirector.NOTICE_RADIUS:
			continue
		player.global_position = at
		control.tick(STEP)
		if control.contact_position().distance_to(before) > 0.5:
			her = at
			moved_to = control.contact_position()
			break
	t.check(her != Vector2.INF, "with no ground drawing on her way, a mark she has not seen moves near her")
	player.free()
	control.free()
	if her == Vector2.INF:
		return

	# The same move where the ground drawn on the way stands a body on the new place.
	var refused := _director_where_the_ground_draws(t, _least_map.world_to_tile(moved_to))
	player = _rig_player(t, her)
	refused.use_player(player)
	_armed = true
	refused.tick(STEP)
	t.check(_draws_asked > 0, "the ground on the way to the new place was drawn before the move")
	t.check(refused.contact_position().distance_to(before) < 0.5,
			"a body drawn on the new place seals it off, so the mark stays where it stood")
	player.free()
	refused.free()

## A director over a least with a walk of a day with nothing standing and no unit drawn round her
## (`UNDRAWN_NEARBY`), where, once `_armed`, the first ask to draw the ground round a point stands a
## barricade on `onto` and tells the reach of it; with no `onto`, nothing is drawn. The day is
## started and the mark placed, as the walk is before she walks.
func _director_where_the_ground_draws(t: TestRunner, onto := Vector2i(-1, -1)) -> ResistanceDirector:
	_build_the_least_in_a_new_run(t)
	_draws_asked = 0
	_armed = false
	var reach := DayReach.of(_least_map, [] as Array[EventPlan])
	_least_events.use_the_walk(FakeWalkEvents.new().use_reach(reach)
			.use_unit_draw(FakeUnitDraw.new(UNDRAWN_NEARBY)))
	var drawn := [false]
	_least_events.use_the_drawing(func(_at: Vector2, _far: float) -> bool:
		if not _armed or onto == Vector2i(-1, -1):
			return false
		_draws_asked += 1
		if drawn[0]:
			return false
		drawn[0] = true
		var bodies: Array[EventPlan] = [_barricade_on(onto)]
		reach.shut_more(bodies)
		return true)
	var director := _director_on_the_least(t)
	director.start_day(DAY, _rng(DAY, "resistance"), 300.0)
	return director

## Every tile a chalk mark may stand on on `map`: one step in from each alley mouth.
func _mark_tiles_of(map: CityMap) -> Array[Vector2i]:
	var marks: Array[Vector2i] = []
	for tile in map.tiles_of_type(GameEnums.TileType.ALLEY):
		if _is_a_mouth(map, tile):
			marks.append(AlleyMarks.mark_tile_of_mouth(map, tile))
	return marks
