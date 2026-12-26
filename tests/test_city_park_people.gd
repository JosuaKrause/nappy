extends RefCounted
## The city's park people (`City.people_the_parks()`, `City.park_people_within()`): the
## figures every park dressed today stands, kept clear of its trees and swings, none on the
## ground the day's dawn spoiled, registered with the scenery residency, and the same on every
## dressing of the same day. Where each figure stands in a park is `tests/test_park_people.gd`'s.
##
## **A real `City`, built over a map from the cache** (`tests/city_map_cache.gd`), because this is a
## direct test of the city: what it stands is the city's own dressing of its parks, its trees and
## swings placed from the city seed, and its own scenery residency.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const MapCache := preload("res://tests/city_map_cache.gd")
const SEED := 4242

## How much of the game a case that waits for motions plays, in seconds, and how much faster than the clock on
## the wall: longer than any of the park's people stays without one.
const PLAYED := 8.0
const FASTER := 20.0

## A screen with no viewport behind it, whose box a case moves.
class MovedView extends DrawnView:
	var _shown := Rect2()

	func look_at(shown: Rect2) -> void:
		_shown = shown

	## Overrides DrawnView.has_screen.
	func has_screen() -> bool:
		return true

	## Overrides DrawnView.box.
	func box() -> Rect2:
		return _shown

var _city: City
var _run: RunState
## No calm ground spoiled.
var _none: Array[Rect2i] = []

func run(t: TestRunner) -> void:
	_run = RunCity.started_run(SEED)
	_city = RunCity.new_city(CITY_SCENE)
	t.add_child(_city)
	var builder := RunCity.new_builder()
	builder.leave_out(true, true, false)
	RunCity.build(_city, _run, MapCache.of(SEED), builder)
	_test_every_park_is_peopled_clear_of_its_trees_and_swing(t)
	_test_a_park_stands_the_benches_and_trees_the_map_has(t)
	_test_whoever_chases_her_is_kept_off_the_fountains_and_statues(t)
	_test_the_parks_lamps_are_lit_with_the_streets(t)
	_test_the_park_people_wait_for_the_scenery_round_them(t)
	_test_the_same_day_stands_the_same_people(t)
	_test_a_spoiled_park_stands_nobody(t)
	_test_nobody_stands_on_the_ground_the_dawn_kept_clear(t)
	_test_a_day_not_peopled_has_nobody_in_its_parks(t)
	_test_someone_who_stepped_away_is_no_longer_in_the_park(t)
	_test_the_park_people_are_neither_crowd_nor_noise(t)
	await _test_the_park_people_move_only_where_the_handed_view_shows_them(t)
	_city.free()

## Day `day` dressed (`City.start_day()`), and its parks peopled clear of `spoiled` unless
## `peopled` is false. Answers the day's park blocks.
func _dress(day: int, spoiled: Array[Rect2i] = [], peopled := true,
		kept_clear: Array[Rect2] = []) -> Array[Vector2i]:
	var state := CityState.new()
	state.begin_day(_city.map().plans_by_block(), day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [SEED, day])
	_city.start_day(state, day, rng, DaySpec.for_day(day))
	if peopled:
		_city.people_the_parks(spoiled, kept_clear)
	var parks: Array[Vector2i] = []
	for block: Vector2i in _city.map().blocks_with_plans():
		if state.purpose_of(_city.map().plans_by_block(), block) == GameEnums.BlockPurpose.PARK:
			parks.append(block)
	return parks

func _everyone() -> Array[ParkFigure]:
	return _city.park_people_within(Rect2(Vector2.ZERO, _city.map().world_size()))

func _in(block: Vector2i) -> Array[ParkFigure]:
	var ground := _city.map().tile_rect_to_world(_city.map().layout_of(block).open_ground())
	return _city.park_people_within(ground)

## The room `figure` is given, as world ground.
func _room_of(figure: ParkFigure) -> Rect2:
	if figure.look().kind() == ParkPeople.Pose.SITTING:
		var drawn := ParkSeat.drawn(figure.look().way())
		return Rect2(figure.position + drawn.position, drawn.size)
	var room: Vector2 = ParkPeople.ROOM_FOR[figure.look().kind()]
	return Sprites.standing_rect(figure.position, room)

## The ground the parks' trees and playgrounds' pieces are drawn over, where the map has them.
func _park_pictures(parks: Array[Vector2i]) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for block in parks:
		for tree in _city.map().park_furniture(block).trees():
			found.append(tree.drawn())
		for piece in _city.map().park_furniture(block).pieces():
			found.append(piece.drawn())
	return found

## **Every park the day dresses has people, and none of them stands in a tree or a piece of the playground**
## (inbox #2077 in dappled-otter): each park block holds figures, and no figure's picture overlaps a
## park tree's or a piece's; the children are at the pieces, each at a place of its own (`Playground.children()`).
func _test_every_park_is_peopled_clear_of_its_trees_and_swing(t: TestRunner) -> void:
	var parks := _dress(1)
	var empty: Array[Vector2i] = []
	for block in parks:
		if _in(block).is_empty():
			empty.append(block)
	t.check(not parks.is_empty() and empty.is_empty(),
			"every park of the day is peopled (%d parks, none in %s)" % [parks.size(), empty])
	var pictures := _park_pictures(parks)
	var crossing := 0
	for figure in _everyone():
		if figure.look().who() in ParkPersonLook.CHILDREN:
			continue
		var rect := _room_of(figure)
		for picture in pictures:
			if rect.intersects(picture):
				crossing += 1
	t.check(not pictures.is_empty() and crossing == 0,
			"and no grown-up stands in a tree or a piece of the playground (%d of %d pictures crossed)"
			% [crossing, pictures.size()])

## **A park stands what its one owner has, and no more** (`CityMap.park_furniture()`): a `ParkThing` at the place of each of its
## things, and what stops her (`ParkFurniture.solids()`) is solid on the ground its foot covers, a tree at its trunk, and a lamp nowhere.
func _test_a_park_stands_the_benches_and_trees_the_map_has(t: TestRunner) -> void:
	var parks := _dress(1)
	var owed: Array[Vector2] = []
	var feet := {}
	for block in parks:
		var furniture := _city.map().park_furniture(block)
		for tree in furniture.trees():
			owed.append(tree.at())
		for bench in furniture.benches():
			owed.append(bench.at())
		for thing in furniture.others():
			owed.append(thing.at())
			# Its front plank is a picture of its own.
			if thing.thing() == ParkThing.SANDBOX:
				owed.append(thing.at())
		for solid in furniture.solids():
			feet[solid.at()] = solid.foot()
	var stood: Array[Vector2] = []
	var unlike := 0
	for node in _city.props():
		var thing := node as ParkThing
		if thing == null:
			continue
		var at := thing.position - thing.sorts_at()
		stood.append(at)
		var bodies := node.find_children("*", "CollisionShape2D", true, false)
		if thing.sorts_at().y <= 0.0 and bodies.is_empty() == feet.has(at):
			unlike += 1
		for body: CollisionShape2D in bodies:
			var solid := body.shape.get_rect()
			var foot: Rect2 = feet.get(at, Rect2())
			unlike += int(not Rect2(body.global_position + solid.position, solid.size).grow(0.01).encloses(foot)
					or not foot.grow(0.01).encloses(Rect2(body.global_position + solid.position, solid.size)))
	owed.sort()
	stood.sort()
	t.check(not owed.is_empty() and stood == owed, "each thing the map has in a park stands once (%d, owed %d)" % [stood.size(), owed.size()])
	t.check(unlike == 0, "what is solid is so on its foot, a tree at its trunk and a lamp nowhere (%d are not)" % unlike)

## **What is too high to run over is on the map's record of solid bodies** once the parks have their people, and nothing else of a
## park is; asked again it is there once, so that the next day's clearing takes all of it.
func _test_whoever_chases_her_is_kept_off_the_fountains_and_statues(t: TestRunner) -> void:
	var map := _city.map()
	var parks := _dress(1)
	_city.people_the_parks(_none)
	var high := 0
	var wrong := 0
	for block in parks:
		for thing in map.park_furniture(block).solids():
			var tile := map.world_to_tile(thing.foot().get_center())
			high += int(thing.stops_a_chaser())
			wrong += int(map.is_obstructed(tile) != thing.stops_a_chaser())
			wrong += int(thing.stops_a_chaser() and int(map.obstructed_tiles().get(tile, 0)) != 1)
	t.check(high > 0 and wrong == 0, "each of the %d fountains and statues keeps a chaser off, and nothing else (%d wrong)" % [high, wrong])
	map.clear_day_obstructions()

## The parks' lamps hear the street lamps' own switch: dark by day, lit once the light goes, a park dressed while they are lit
## included, and dark with the power off.
func _test_the_parks_lamps_are_lit_with_the_streets(t: TestRunner) -> void:
	_dress(1)
	_city.set_daylight(1.0)
	t.check(_lit_in_the_parks() == 0, "by day no lamp of a park is lit")
	_city.set_daylight(0.1)
	var lit := _lit_in_the_parks()
	t.check(lit > 0 and lit == _lamps_of_the_parks().size(), "at dusk every one is (%d)" % lit)
	_dress(1)
	t.check(_lit_in_the_parks() == lit, "and so they are where a park is dressed while they shine")
	_city.street_lamps().switch_power(false)
	t.check(_lit_in_the_parks() == 0, "with the power off none is")
	_city.street_lamps().switch_power(true)
	_city.set_daylight(1.0)

func _lamps_of_the_parks() -> Array[Node2D]:
	return _city.props().filter(func(node: Node2D) -> bool: return node is ParkThing and node.has_node("GroundLight"))

func _lit_in_the_parks() -> int:
	return _lamps_of_the_parks().filter(func(node: Node2D) -> bool:
		return (node.get_node("GroundLight") as LampShine).visible).size()

## **A figure is prepared with the scenery round it, as the park's trees are**: registered with the
## residency, the one farthest from her door is not drawn while the view is on her door, and is
## once the scenery over it is prepared (`City.prepare_scenery_in()`, what the opening shot and her
## first frame are prepared through).
func _test_the_park_people_wait_for_the_scenery_round_them(t: TestRunner) -> void:
	_dress(1)
	var home := _city.map().home_world_position()
	var farthest: ParkFigure = null
	for figure in _everyone():
		if farthest == null or figure.position.distance_to(home) \
				> farthest.position.distance_to(home):
			farthest = figure
	if farthest == null:
		t.check(false, "the day stands park people")
		return
	t.check(not farthest.residence().is_resident(),
			"the figure farthest from her door is not drawn while the view is on the door")
	_city.prepare_scenery_in(Rect2(farthest.position - Tuning.VIEW_HALF_EXTENT,
			Tuning.VIEW_HALF_EXTENT * 2.0))
	t.check(farthest.residence().is_resident(), "and is once the scenery round it is prepared")

func _key(figure: ParkFigure) -> String:
	return "%d %s %s" % [figure.look().kind(), figure.position, figure.coat()]

## **The same day stands the same people**: dressing the day again, as a retry does, takes the
## first dressing's figures down and stands the same figures in the same places and coats, so
## nothing in a park differs from one attempt to the next.
func _test_the_same_day_stands_the_same_people(t: TestRunner) -> void:
	_dress(2)
	var first := _everyone()
	var keys := first.map(_key)
	_dress(2)
	var again := _everyone()
	t.check(not keys.is_empty() and again.map(_key) == keys,
			"a second dressing stands the same %d people" % keys.size())
	t.check(first.all(func(figure: ParkFigure) -> bool:
			return not is_instance_valid(figure) or figure.is_queued_for_deletion()),
			"and the first dressing's are taken down")

## **A park the dawn spoils stands nobody**, the things standing in it being what it is busy with
## today, and every other park stands what it would have.
func _test_a_spoiled_park_stands_nobody(t: TestRunner) -> void:
	var parks := _dress(1)
	if parks.is_empty():
		t.check(false, "the day has parks")
		return
	var spoiled_park := parks[0]
	var others := {}
	for block: Vector2i in parks.slice(1):
		others[block] = _in(block).map(_key)
	var spoiled: Array[Rect2i] = [_city.map().layout_of(spoiled_park).open_ground()]
	_dress(1, spoiled)
	t.check(_in(spoiled_park).is_empty(), "the spoiled park %s stands nobody" % spoiled_park)
	var same := true
	for block: Vector2i in others:
		same = same and _in(block).map(_key) == others[block]
	t.check(same, "and the other parks stand who they would have")

## **Nobody stands on ground the dawn kept clear** (the squirrels' group): every figure of a first
## dressing's picture is asked to be kept clear of, one at a time, and the dressing that follows
## stands no figure over it, and stands the rest of the park's people still.
func _test_nobody_stands_on_the_ground_the_dawn_kept_clear(t: TestRunner) -> void:
	_dress(1)
	var first := _everyone()
	if first.is_empty():
		t.check(false, "the day stands park people")
		return
	var asked := _room_of(first[0])
	var clear: Array[Rect2] = [asked]
	_dress(1, _none, true, clear)
	var over := 0
	for figure in _everyone():
		if _room_of(figure).intersects(asked):
			over += 1
	t.check(over == 0, "no figure's picture is over the ground asked clear (%d are)" % over)
	t.check(_everyone().size() >= first.size() - 1,
			"and the park still stands its people, one spot rolled again at most (%d of %d)"
			% [_everyone().size(), first.size()])

## **A dressing that is not peopled has nobody in its parks**, yesterday's taken down with the
## props: the escape's walk, with nobody on its streets, is dressed and never peopled
## (`DayDirector._plan_the_walk()`).
func _test_a_day_not_peopled_has_nobody_in_its_parks(t: TestRunner) -> void:
	_dress(1)
	var before := _everyone().size()
	_dress(1, _none, false)
	t.check(before > 0 and _everyone().is_empty(),
			"the repaint takes down the %d people and nobody stands until asked" % before)

## **Someone who stepped away is no longer in the park**: `park_people_within()` answers the
## people still there, so a cordon that walked one out is never handed them again.
func _test_someone_who_stepped_away_is_no_longer_in_the_park(t: TestRunner) -> void:
	_dress(1)
	var everyone := _everyone()
	if everyone.is_empty():
		t.check(false, "the day stands park people")
		return
	var leaving := everyone[0]
	leaving.step_away()
	t.check(leaving.is_gone() and not _everyone().has(leaving)
			and _everyone().size() == everyone.size() - 1,
			"the one who stepped away is gone and the rest still stand")

## **The park's people are silent scenery** (a park is quiet because nobody in it makes a sound): the
## crowd counts the same agents with them standing, and at every park's middle and at every
## figure's feet the city answers the baby with the same sources as before they stood.
func _test_the_park_people_are_neither_crowd_nor_noise(t: TestRunner) -> void:
	var parks := _dress(1, _none, false)
	var crowd := RunCity.crowd(_city)
	crowd.use_focus(null)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	crowd.start_day(1, rng)
	var agents := crowd.agent_count()
	var spots: Array[Vector2] = []
	for block in parks:
		spots.append(_city.map().tile_rect_to_world(Lattices.game().block_rect(block)).get_center())
	_city.people_the_parks(_none)
	for figure in _everyone():
		spots.append(figure.position)
	var answers := spots.map(_sources_at)
	_dress(1, _none, false)
	var without := spots.map(_sources_at)
	t.check(spots.size() > parks.size() and crowd.agent_count() == agents,
			"%d people stand and the crowd still counts %d agents"
			% [spots.size() - parks.size(), agents])
	t.check(answers == without, "and the baby is answered the same at every spot with them as without")

## How many sources the city answers the baby with at `spot`.
func _sources_at(spot: Vector2) -> int:
	return _city.excitement_sources_at(spot).size()

## **The people the city stands ask the view it was handed** (`City.use_the_drawn_view()`): with a park's scenery
## prepared and a view that shows somewhere else, none of them is drawn as time passes, and with the view on
## the park they are.
func _test_the_park_people_move_only_where_the_handed_view_shows_them(t: TestRunner) -> void:
	var view := MovedView.new()
	_city.use_the_drawn_view(view)
	var parks := _dress(1)
	var ground := _city.map().tile_rect_to_world(_city.map().layout_of(parks[0]).open_ground())
	# The scenery is kept prepared round the camera, here as in play.
	var camera := Camera2D.new()
	camera.position = ground.get_center()
	t.add_child(camera)
	camera.make_current()
	_city.prepare_scenery_in(ground)
	var drawn := [0]
	for figure in _in(parks[0]):
		figure.draw.connect(func() -> void: drawn[0] += 1)
	for _frame in 2:
		await t.get_tree().process_frame
	drawn[0] = 0
	await _play(t)
	t.check(drawn[0] == 0, "off the view the park's people are not drawn (%d times)" % drawn[0])
	view.look_at(ground)
	await _play(t)
	t.check(drawn[0] > 0, "and in it they are (%d times)" % drawn[0])
	_city.use_the_drawn_view(DrawnView.new())
	camera.free()

func _play(t: TestRunner) -> void:
	var clock := Engine.time_scale
	Engine.time_scale = FASTER
	var played := 0.0
	while played < PLAYED:
		await t.get_tree().process_frame
		played += t.get_process_delta_time()
	Engine.time_scale = clock
