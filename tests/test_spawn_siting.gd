extends RefCounted
## **Where something sent at her may start, on ground this suite builds by hand** (`SpawnSiting`):
## each rule by its name against a yard of sidewalk with a building, a walled alley and a region
## body put where a test needs them, the day's view a fake the test looks wherever it likes; the
## chase a start is sited for (`Navigator.reaches()`); and the one search a task's trap and a torn
## poster's pursuer both start from, answering each caller's own bearings by the same rules.

const TILE := float(Tuning.TILE_SIZE)
## Where she stands in every yard: far from the home block, with the whole view and a start just out
## of sight on every side inside the map.
const HER_TILE := Vector2i(40, 20)
## What the thing sent at her draws about its feet: a figure's box, taller than it is wide.
const BOX := Rect2(-10.0, -40.0, 20.0, 44.0)

func run(t: TestRunner) -> void:
	_test_legal_ground(t)
	_test_out_of_sight_and_off_the_view(t)
	_test_the_view_of_a_tick_is_placed_against_with_its_margin(t)
	_test_clear_of_the_boundary_and_a_clear_run(t)
	_test_a_body_spanning_the_road_is_read_by_its_shape(t)
	_test_a_chase_reaches_her_or_does_not(t)
	_test_one_search_answers_both_callers(t)
	_test_the_boundary_refuses_a_start_even_as_the_fallback(t)
	_test_across_the_street(t)
	_test_the_ground_a_contact_stands_on(t)
	_test_open_where_legal_is_open_to_it_on_legal_ground(t)
	_test_a_drawing_is_off_the_view_as_a_whole(t)
	_test_a_drawing_is_on_the_view_by_its_centre_and_corners_wherever_it_stands(t)
	_test_a_siting_over_a_fixed_view(t)
	_test_a_thing_comes_to_her_only_down_an_open_way(t)

## A yard of sidewalk `size` tiles, on square tiles (`Lattices.square_tiles()`), so a tile's middle is `_centre()`.
static func _yard(size := Vector2i(60, 40)) -> CityMap:
	var map := CityMap.new(Lattices.square_tiles(), size)
	map.fill_rect(Rect2i(Vector2i.ZERO, size), GameEnums.TileType.SIDEWALK)
	return map

static func _centre(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * TILE

## A siting over `map` against a view the test holds (`view`, looked by the test) and the region
## `region` (null for none).
static func _siting(map: CityMap, view: VisibleView,
		region: SpawnSiting.Region = null) -> SpawnSiting:
	return SpawnSiting.new(map, Navigator.new(map), func() -> VisibleView: return view,
			func() -> SpawnSiting.Region: return region)

static func _view_about(at: Vector2) -> VisibleView:
	return VisibleView.around(at, null)

## Legal ground is walkable ground off the home block and outside a walled-off alley.
func _test_legal_ground(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var region := SpawnSiting.Region.new()
	var walled := Rect2i(Vector2i(10, 30), Vector2i(2, 4))
	region.walled_alleys = [walled]
	var siting := _siting(map, _view_about(her), region)
	var asked := siting.ask(BOX, Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
	var open := Vector2i(30, 30)
	t.check(siting.allows(SpawnSiting.Rule.LEGAL_GROUND, asked, _centre(open)),
			"open sidewalk is legal ground")
	map.set_tile(Vector2i(31, 30), GameEnums.TileType.BUILDING)
	t.check(not siting.allows(SpawnSiting.Rule.LEGAL_GROUND, asked, _centre(Vector2i(31, 30))),
			"a building is not")
	t.check(not siting.allows(SpawnSiting.Rule.LEGAL_GROUND, asked, _centre(walled.position)),
			"nor is a walled-off alley")
	t.check(SpawnSiting.is_legal_ground(map, walled.position, []),
			"which is legal again on a day that walls nothing")
	var home := Vector2i(-1, -1)
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if home == Vector2i(-1, -1) and map.is_on_home_block(Vector2i(x, y)):
				home = Vector2i(x, y)
	t.check(home != Vector2i(-1, -1)
			and not siting.allows(SpawnSiting.Rule.LEGAL_GROUND, asked, _centre(home)),
			"nor is the home block's own ground (%s)" % home)

## Out of sight is the whole drawing outside the view and at least the least distance from her; off
## the view is the point itself nowhere on it, and nothing is on a view never looked through.
func _test_out_of_sight_and_off_the_view(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var view := _view_about(her)
	var siting := _siting(map, view)
	var asked := siting.ask(BOX, Mover.on_foot(), her)
	var above := SpawnSiting.just_out_of_sight(asked.view, BOX, her, Vector2.UP)
	t.check(siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, above),
			"just out of sight above her is out of sight (%.1fpx up)" % (her.y - above.y))
	t.check(above.y + BOX.end.y < view.camera_view().position.y + 0.001,
			"and his whole drawing, feet and shadow, is above the view's top edge")
	t.check(not siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, above + Vector2(0.0, 6.0)),
			"a step down, his shadow shows")
	t.check(not siting.allows(SpawnSiting.Rule.OFF_THE_VIEW, asked, her + Vector2(300.0, 0.0)),
			"a point inside the view is on it")
	t.check(siting.allows(SpawnSiting.Rule.OFF_THE_VIEW, asked, her + Vector2(330.0, 0.0)),
			"a point past its edge is off it")
	view.look(Rect2(her + Vector2(100.0, 0.0) - Tuning.VIEW_HALF_EXTENT,
			Tuning.VIEW_HALF_EXTENT * 2.0), TouchCover.joystick())
	t.check(not siting.allows(SpawnSiting.Rule.OFF_THE_VIEW, asked, her + Vector2(330.0, 0.0)),
			"the view is asked as it is now: the camera led right puts that point back on it")
	var corner := view.camera_view().end - Vector2(4.0, 4.0)
	t.check(not view.sees(corner)
			and not siting.allows(SpawnSiting.Rule.OFF_THE_VIEW, asked, corner),
			"a point under a covered corner is unseen, but on the view, since it is drawn there")
	var blind := _siting(map, null)
	t.check(blind.allows(SpawnSiting.Rule.OFF_THE_VIEW, blind.ask(BOX, Mover.on_foot(), her), her),
			"with no view, nothing is on it")
	var near := Offscreen.min_boundary() - 10.0
	var around_her := SpawnSiting.seen_from(null, her)
	t.check(not SpawnSiting.is_out_of_sight(around_her, Rect2(), her, her + Vector2(0.0, -near)),
			"nothing is out of sight nearer her than the least distance")

## A view told from a tick's place (`look_from()`) is placed against grown by the margin the drawn camera can
## stand off it: the OFF_THE_VIEW rule, the drawing rule and the view placement is measured against
## (`seen_from()`) all answer for the grown view, one pixel past which a point is off it.
func _test_the_view_of_a_tick_is_placed_against_with_its_margin(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var margin := VisibleView.margin_after(5.6)
	var view := VisibleView.new()
	view.look_from(her, margin)
	var siting := _siting(map, view)
	var asked := siting.ask(BOX, Mover.on_foot(), her)
	var edge := view.camera_view().end.x
	t.check(not siting.allows(SpawnSiting.Rule.OFF_THE_VIEW, asked, Vector2(edge + margin - 1.0, her.y))
			and siting.allows(SpawnSiting.Rule.OFF_THE_VIEW, asked, Vector2(edge + margin + 1.0, her.y)),
			"a point is on the view up to the margin past the camera's edge and off it beyond")
	var tall := siting.ask_of_drawing(Rect2(-14.0, -48.0, 28.0, 52.0))
	t.check(not siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, tall, Vector2(her.x, view.camera_view().end.y + margin + 20.0))
			and siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, tall, Vector2(her.x, view.camera_view().end.y + margin + 60.0)),
			"a drawing is on it while any of it reaches that grown edge, and off it once its head clears")
	t.check(asked.view.camera_view().is_equal_approx(view.camera_view().grow(margin)),
			"and what a thing is placed out of sight of is the view grown by the margin")

## A run at her is refused through a region body's disc, and is clear only over ground he may walk.
func _test_clear_of_the_boundary_and_a_clear_run(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var region := SpawnSiting.Region.new()
	region.centres.append(her + Vector2(0.0, -100.0))
	region.radii.append(20.0)
	region.centres.append(her + Vector2(2000.0, 0.0))
	region.radii.append(20.0)
	var siting := _siting(map, _view_about(her), region)
	var asked := siting.ask(BOX, Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
	t.check(asked.centres.size() == 1, "only a body that could stand in a run at her is asked")
	var above := her + Vector2(0.0, -220.0)
	var beside := her + Vector2(-340.0, 0.0)
	t.check(not siting.allows(SpawnSiting.Rule.CLEAR_OF_THE_BOUNDARY, asked, above),
			"a run through the body's disc is refused")
	t.check(siting.allows(SpawnSiting.Rule.CLEAR_OF_THE_BOUNDARY, asked, beside),
			"one past it is not")
	t.check(siting.allows(SpawnSiting.Rule.CLEAR_RUN, asked, beside), "open ground is a clear run")
	map.set_tile(HER_TILE + Vector2i(-4, 0), GameEnums.TileType.BUILDING)
	t.check(not siting.allows(SpawnSiting.Rule.CLEAR_RUN, asked, beside),
			"a building on the line is not")

## **A body of the region that spans the road is read by its own shape** (`Region.laid_on()`): on the player's street
## running up, a road of 128 px, she stopped in front of the wall's road barrier stands 46 px along the street from
## its middle, inside the 64 px disc of its reach and outside the barrier, so a start behind her on her own side of the
## wall runs at her clear of it, and one on the far side does not.
func _test_a_body_spanning_the_road_is_read_by_its_shape(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var map := SpanningStreets.map_of(lattice)
	var barrier: EventPlan = null
	for plan in SealPlanner.place_hard_on(RunCity.rows_on(lattice), map, SpanningStreets.street_of(lattice, false),
			"roadblock", true):
		if plan.row().body().spans_the_road():
			barrier = plan
	t.check(barrier != null, "the wall's road barrier spans its road")
	if barrier == null:
		return
	var at := barrier.placed_at()
	var her := at + Vector2(0.0, 46.0)
	var siting := _siting(map, _view_about(her), SpawnSiting.Region.new([barrier] as Array[EventPlan]))
	var asked := siting.ask(BOX, Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
	t.check(siting.allows(SpawnSiting.Rule.CLEAR_OF_THE_BOUNDARY, asked, at + Vector2(0.0, 300.0)),
			"a start behind her on her side of the wall runs at her clear of it")
	t.check(not siting.allows(SpawnSiting.Rule.CLEAR_OF_THE_BOUNDARY, asked, at - Vector2(0.0, 300.0)),
			"one on the far side runs through it")

## A chase straight at her that slides along walls reaches her round a wall it meets at a slant,
## not through one it meets square-on, not through a region body, and not past its limit.
func _test_a_chase_reaches_her_or_does_not(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var navigator := Navigator.new(map)
	var walker := Mover.on_foot(EventInstance.FIGURE_RADIUS)
	var from := her + Vector2(-120.0, 200.0)
	t.check(navigator.reaches(from, her, walker, 400.0), "across open ground he reaches her")
	t.check(not navigator.reaches(from, her, walker, 100.0), "but not within less ground than that")
	for x in range(HER_TILE.x - 5, HER_TILE.x - 1):
		map.set_tile(Vector2i(x, HER_TILE.y + 3), GameEnums.TileType.BUILDING)
	t.check(not navigator.clear_line(from, her, walker) and navigator.reaches(from, her, walker,
			400.0), "a short wall in his way, met at a slant, he slides along and comes round")
	for x in range(HER_TILE.x - 8, HER_TILE.x + 8):
		map.set_tile(Vector2i(x, HER_TILE.y + 3), GameEnums.TileType.BUILDING)
	t.check(not navigator.reaches(her + Vector2(0.0, 200.0), her, walker, 400.0),
			"a long wall met square-on stops him")
	var open := _yard()
	var disc := her + Vector2(0.0, 100.0)
	var through_the_disc := func(a: Vector2, b: Vector2) -> bool:
		return Geometry2D.get_closest_point_to_segment(disc, a, b).distance_to(disc) <= 20.0
	t.check(not Navigator.new(open).reaches(her + Vector2(0.0, 200.0), her, walker, 400.0,
			through_the_disc), "a step the caller refuses ends the chase")

## The one search: a task's trap tries straight up and down in the order its stream drew and then
## its drawn cone, a torn poster's pursuer up or down by a hash and then a stepped cone, and both
## are answered by the same rules — the first start with a clear run, the first legal one standing
## in.
func _test_one_search_answers_both_callers(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var siting := _siting(map, _view_about(her))
	var asked := siting.ask(BOX, Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
	# A building band across the way up: the start above stands on open ground, but has no run.
	for x in range(HER_TILE.x - 3, HER_TILE.x + 4):
		map.set_tile(Vector2i(x, HER_TILE.y - 3), GameEnums.TileType.BUILDING)
	var drawn: Array[Vector2] = [Vector2.RIGHT.rotated(-PI / 2.0), Vector2.RIGHT.rotated(PI / 2.0)]
	var hashed: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.UP.rotated(PI / 6.0),
			Vector2.RIGHT, Vector2.LEFT]
	var trap := siting.start_out_of_sight(asked, drawn)
	var poster := siting.start_out_of_sight(asked, hashed)
	t.check(trap.clear and trap.at.y > her.y and not trap.beside,
			"the trap's search passes over the start above with no run and takes the one below")
	t.check(poster.clear and poster.at.is_equal_approx(trap.at),
			"the poster's search, asking up first too, lands on the same start below")
	for x in range(HER_TILE.x - 3, HER_TILE.x + 4):
		map.set_tile(Vector2i(x, HER_TILE.y + 3), GameEnums.TileType.BUILDING)
	var sideways := siting.start_out_of_sight(asked, hashed)
	t.check(sideways.clear and sideways.beside and is_equal_approx(sideways.at.y, her.y),
			"walled above and below, he comes along her street beside her")
	var only_up: Array[Vector2] = [Vector2.UP, Vector2.DOWN]
	var stood_in := siting.start_out_of_sight(asked, only_up)
	t.check(not stood_in.clear and stood_in.at.is_equal_approx(
			SpawnSiting.just_out_of_sight(asked.view, BOX, her, Vector2.UP)),
			"with no clear run on any bearing asked, the first legal start stands in")
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	map.set_tile(HER_TILE, GameEnums.TileType.SIDEWALK)
	t.check(siting.start_out_of_sight(asked, hashed).at == Vector2.INF,
			"with no legal start at all, nothing is sent")

## A start whose run at her goes through the boundary is refused outright, so it never stands in
## either: a torn poster's pursuer takes the trap's rule here.
func _test_the_boundary_refuses_a_start_even_as_the_fallback(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var region := SpawnSiting.Region.new()
	region.centres.append(her + Vector2(0.0, -100.0))
	region.radii.append(20.0)
	var siting := _siting(map, _view_about(her), region)
	var asked := siting.ask(BOX, Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
	for x in range(HER_TILE.x - 3, HER_TILE.x + 4):
		map.set_tile(Vector2i(x, HER_TILE.y + 3), GameEnums.TileType.BUILDING)
	var bearings: Array[Vector2] = [Vector2.UP, Vector2.DOWN]
	var start := siting.start_out_of_sight(asked, bearings)
	t.check(not start.clear and start.at.y > her.y,
			"through the door above he is never sent; the start below, with no run, stands in")

## Across the street at a front door: the nearest start below her, out of sight, whose own chase
## reaches her; nothing where the ground below is all building.
func _test_across_the_street(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var siting := _siting(map, _view_about(her))
	var asked := siting.ask(BOX, Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
	var across := siting.across_the_street(asked)
	t.check(across != Vector2.INF and across.y > her.y
			and siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, across)
			and siting.allows(SpawnSiting.Rule.REACHES_HER, asked, across),
			"on open ground the nearest tile below her and out of sight is his start (%s)" % across)
	t.check(is_equal_approx(across.x, her.x), "straight below her, the tie broken toward her")
	var size := map.size_in_tiles()
	var below := Rect2i(0, HER_TILE.y + 1, size.x, size.y - HER_TILE.y - 1)
	map.fill_rect(below, GameEnums.TileType.BUILDING)
	t.check(siting.across_the_street(asked) == Vector2.INF,
			"with nothing but building below her, there is no start across the street")

## What the resistance asks of every tile it places on: legal ground she can walk onto today. A soft
## seal or a stationary body leaves ground legal and closes it to her (`OPEN_TO_IT`); held ground is
## legal only to the rule that allows it; and a tile off the map is neither, even where the map reads
## it as an alley (a scene recipe's exterior).
func _test_the_ground_a_contact_stands_on(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var region := SpawnSiting.Region.new()
	var walled := Rect2i(Vector2i(10, 30), Vector2i(2, 4))
	region.walled_alleys = [walled]
	var siting := _siting(map, _view_about(her), region)
	var ground := siting.ask_of_ground(BOX)
	var open := Vector2i(30, 30)
	t.check(siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, _centre(open))
			and siting.allows_every(SpawnSiting.HELD_CONTACT_GROUND, ground, _centre(open)),
			"open sidewalk is ground a contact stands on, held or not")
	t.check(not siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, _centre(walled.position))
			and not siting.allows_every(SpawnSiting.HELD_CONTACT_GROUND, ground,
					_centre(walled.position)),
			"a walled-off alley is not, held ground allowed or not")
	map.seal_soft_tile(open)
	t.check(siting.allows(SpawnSiting.Rule.LEGAL_GROUND, ground, _centre(open))
			and not siting.allows(SpawnSiting.Rule.OPEN_TO_IT, ground, _centre(open)),
			"a soft-sealed tile is legal ground and closed to her")
	var body := Vector2i(31, 30)
	var covered: Array[Vector2i] = [body]
	map.obstruct_tiles(1, covered)
	t.check(siting.allows(SpawnSiting.Rule.LEGAL_GROUND, ground, _centre(body))
			and not siting.allows(SpawnSiting.Rule.OPEN_TO_IT, ground, _centre(body)),
			"so is a tile with a body on it")
	var off := Vector2i(-3, 5)
	map.show_recipe_window(Rect2i(Vector2i.ZERO, map.size_in_tiles()))
	t.check(Tile.is_walkable(map.tile_at(off)),
			"a recipe's exterior reads a tile off the map as an alley")
	t.check(not siting.allows(SpawnSiting.Rule.LEGAL_GROUND, ground, _centre(off))
			and not siting.allows(SpawnSiting.Rule.GROUND_EVEN_IF_HELD, ground, _centre(off))
			and not siting.allows(SpawnSiting.Rule.OPEN_TO_IT, ground, _centre(off)),
			"which is not ground a contact stands on, held or not")

## `is_open_where_legal()` answers `OPEN_TO_IT` for a tile that is legal ground: a soft seal and a
## body shut it to a figure on foot, a car (kept to the street, stopped by bodies and not by soft
## seals) is asked as `OPEN_TO_IT` asks, and a siting over no map is open ground.
func _test_open_where_legal_is_open_to_it_on_legal_ground(t: TestRunner) -> void:
	var map := _yard()
	var siting := _siting(map, _view_about(_centre(HER_TILE)))
	var on_foot := siting.ask_of_ground(BOX)
	var car := siting.ask_of_ground(BOX, Mover.vehicle())
	var open := Vector2i(30, 30)
	var sealed := Vector2i(31, 30)
	var body := Vector2i(32, 30)
	map.seal_soft_tile(sealed)
	var covered: Array[Vector2i] = [body]
	map.obstruct_tiles(1, covered)
	var differ := 0
	var tiles: Array[Vector2i] = [open, sealed, body]
	for ask: SpawnSiting.Ask in [on_foot, car]:
		for tile in tiles:
			if siting.is_open_where_legal(ask, tile) \
					!= siting.allows(SpawnSiting.Rule.OPEN_TO_IT, ask, _centre(tile)):
				differ += 1
	t.check(differ == 0, "the same answer as OPEN_TO_IT on an open tile, a soft-sealed one and a body's (%d differ)" % differ)
	t.check(siting.is_open_where_legal(on_foot, open) and not siting.is_open_where_legal(on_foot, sealed)
			and not siting.is_open_where_legal(on_foot, body),
			"a figure on foot is shut out by a soft seal and by a body")
	t.check(siting.is_open_where_legal(car, sealed) and not siting.is_open_where_legal(car, body),
			"a car is shut out by a body and not by a soft seal")
	t.check(SpawnSiting.over(null).is_open_where_legal(SpawnSiting.Ask.new(), open),
			"a siting over no map is open ground")

## A drawing is off the view when no part of its box, standing there, is on it: a point a step past
## the view's edge is off the view, and a drawing standing there that reaches back over the edge is
## not (`DRAWING_OFF_THE_VIEW`); a thing that draws nothing of its own is its feet.
func _test_a_drawing_is_off_the_view_as_a_whole(t: TestRunner) -> void:
	var map := _yard()
	var her := _centre(HER_TILE)
	var view := _view_about(her)
	var siting := _siting(map, view)
	var tall := siting.ask_of_drawing(Rect2(-14.0, -48.0, 28.0, 52.0))
	var point := siting.ask_of_drawing(Rect2())
	var edge := view.camera_view().end.y
	var feet := Vector2(her.x, edge + 8.0)
	t.check(siting.allows(SpawnSiting.Rule.OFF_THE_VIEW, tall, feet),
			"feet 8px below the view's bottom edge are off the view")
	t.check(not siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, tall, feet),
			"but the figure standing there, drawn above his feet, is on it")
	t.check(siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, point, feet),
			"and a thing that draws nothing of its own is off the view with its feet")
	t.check(siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, tall,
			Vector2(her.x, edge + 60.0)),
			"the figure whose head clears the edge is off it")
	t.check(not siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, tall, her),
			"and standing in the view he is on it")
	var unlooked := _siting(map, null)
	t.check(unlooked.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, tall, her),
			"nothing is on a view that does not exist")

## Whether a drawing's centre or any of its box's corners is in the view, at every foot position
## round the view's edge, for boxes of different sizes: what `DRAWING_OFF_THE_VIEW` refuses, held
## on a sweep that reaches from well inside the view to well past it, since a drawing far from the
## view is answered without asking its corners one by one.
func _test_a_drawing_is_on_the_view_by_its_centre_and_corners_wherever_it_stands(t: TestRunner) -> void:
	var map := _yard()
	var view := _view_about(_centre(HER_TILE))
	var siting := _siting(map, view)
	var whole := view.camera_view()
	var wrong := 0
	var asked := 0
	for box: Rect2 in [BOX, Rect2(-3.0, -3.0, 6.0, 6.0), Rect2(-80.0, -120.0, 160.0, 130.0),
			Rect2(5.0, 9.0, 31.0, 17.0)]:
		var ask := siting.ask_of_drawing(box)
		var half := box.size * 0.5
		var y := whole.position.y - 200.0
		while y <= whole.end.y + 200.0:
			var x := whole.position.x - 200.0
			while x <= whole.end.x + 200.0:
				var feet := Vector2(x, y)
				var centre := feet + box.get_center()
				var on := false
				for corner: Vector2 in [centre, centre + half, centre - half,
						centre + Vector2(half.x, -half.y), centre + Vector2(-half.x, half.y)]:
					on = on or whole.has_point(corner)
				asked += 1
				if siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, ask, feet) == on:
					wrong += 1
				x += 7.0
			y += 7.0
	t.check(asked > 1000, "there were drawings to ask (%d)" % asked)
	t.check(wrong == 0, "every one is on the view exactly when its centre or a corner is (%d wrong)"
			% wrong)

## The siting a placement builds when none is handed to it (`SpawnSiting.over()`): the sight rules
## against the one view it is given, and the column's lead up a lane from the view's half height and
## the drawing's own.
func _test_a_siting_over_a_fixed_view(t: TestRunner) -> void:
	var her := _centre(HER_TILE)
	var view := _view_about(her)
	var siting := SpawnSiting.over(null, view)
	var asked := siting.ask_in_sight(BOX, null, her)
	var above := SpawnSiting.just_out_of_sight(asked.view, BOX, her, Vector2.UP)
	t.check(siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, above)
			and not siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, her),
			"over a fixed view, just out of sight is out of sight and her own spot is not")
	t.check(is_equal_approx(SpawnSiting.lead_up_a_lane(BOX),
			Offscreen.min_boundary() + BOX.size.y),
			"a column's lead up a lane is the view's half height and its drawing's height")

## **A thing comes to her only down a way open until it is level with her** (`comes_to_her()`): from just out
## of sight above her down open ground it does; with a body on the tile below it, on one halfway to her or on the last
## before hers, it does not; one on the tile behind her changes nothing; and down a line that runs beside her
## view it does not however open the ground.
func _test_a_thing_comes_to_her_only_down_an_open_way(t: TestRunner) -> void:
	var her := _centre(HER_TILE)
	var map := _yard()
	var siting := _siting(map, _view_about(her))
	var asked := siting.ask_in_sight(BOX, Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
	var above := SpawnSiting.just_out_of_sight(asked.view, BOX, her, Vector2.UP)
	var further := above + Vector2.UP * TILE * 2.0
	t.check(siting.comes_to_her(asked, above, Vector2.DOWN)
			and siting.comes_to_her(asked, further, Vector2.DOWN), "open ground lets it come")
	var beside := further + Vector2.RIGHT * (Tuning.VIEW_HALF_EXTENT.x + TILE)
	t.check(not siting.comes_to_her(asked, beside, Vector2.DOWN), "a line beside her view never does")
	var below := map.world_to_tile(above) + Vector2i.DOWN
	for body: Vector2i in [below, below + Vector2i.DOWN * 2, HER_TILE + Vector2i.UP]:
		map.obstruct_tiles(1, [body])
		t.check(not siting.comes_to_her(asked, above, Vector2.DOWN)
				and not siting.comes_to_her(asked, further, Vector2.DOWN), "a body at %s stops it short of her" % body)
		map.release_obstruction(1)
	map.obstruct_tiles(1, [HER_TILE + Vector2i.DOWN])
	t.check(siting.comes_to_her(asked, above, Vector2.DOWN), "one behind her does not")
	var close := her + Vector2.DOWN * (TILE * 0.5 - 1.0)
	t.check(siting.comes_to_her(siting.ask_in_sight(BOX, Mover.on_foot(EventInstance.FIGURE_RADIUS), close), above,
			Vector2.DOWN), "nor with her back right against it")
