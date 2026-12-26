extends RefCounted
## `DayController`'s clock: the countdown itself, and how often it tells anyone about it.
##
## `tick()` emits `EventBus.day_time_changed` for a label (`hud.gd`'s `_on_day_time_changed()`) that only reads to the whole
## second and only changes its urgency colour at the same boundary. It now emits only when the
## whole second actually displayed has changed, which this suite holds from the emitting side —
## `hud.gd` itself belongs to a different milestone and is read only.

func run(t: TestRunner) -> void:
	var standing: Array[Node] = t.get_children()
	_test_the_clock_emits_once_per_second_crossed(t)
	_test_a_day_starting_is_its_own_emit(t)
	_test_invincible_stops_emitting_once_the_first_second_is_told(t)
	_test_a_day_may_start_near_dusk(t)
	_test_the_escape_clock_moves_every_frame(t)
	await _test_a_drawn_frame_shows_the_escape_clock_between_ticks(t)
	_test_the_formatters(t)
	_test_a_frozen_escape_clock_stays_silent(t)
	_test_a_step_onto_the_road_or_calm_ground_is_told_once(t)
	_test_a_step_into_a_place_of_the_route_is_told_once(t)
	_test_each_section_is_won_at_its_own_goal(t)
	_test_a_way_out_is_as_deep_as_its_last_row(t)
	for child in t.get_children():
		if not child in standing:
			child.free()

## The stand-in for her the last `_rig()` handed its clock, which a test moves to a goal.
var _her: Node2D

func _rig(t: TestRunner) -> DayController:
	var player := Node2D.new()
	t.add_child(player)
	_her = player
	var day := DayController.new()
	t.add_child(day)
	day.set_process(false)
	# No map: `_is_home()` guards on it being null, and nothing in this suite reaches the return
	# phase, so a real `CityMap` would only cost time nothing here asks about.
	# A run of its own for each rig.
	var run := RunState.new()
	day.setup(run)
	day.use_the_walk(null, player)
	return day

## A map that answers only what `DayController` asks of the ground under her: sidewalk left of
## x = 100, road to x = 200, a park beyond.
class StripMap extends CityMap:
	func _init() -> void:
		super(Lattices.game())

	## Overrides CityMap.tile_type_at_world.
	func tile_type_at_world(world_position: Vector2) -> GameEnums.TileType:
		if world_position.x < 100.0:
			return GameEnums.TileType.SIDEWALK
		return GameEnums.TileType.ROAD if world_position.x < 200.0 else GameEnums.TileType.PARK

	## Overrides CityMap.is_calm_zone.
	func is_calm_zone(world_position: Vector2) -> bool:
		return Tile.is_calm(tile_type_at_world(world_position))

## A step onto the road and a step onto calm ground are each one `EventBus` signal, standing on
## either is none, and where she stands at dawn is no arrival.
func _test_a_step_onto_the_road_or_calm_ground_is_told_once(t: TestRunner) -> void:
	var day := _rig(t)
	var map := StripMap.new()
	day.use_the_walk(map, _her)
	var told: Array[String] = []
	var on_road := func() -> void: told.append("road")
	var on_calm := func() -> void: told.append("calm")
	EventBus.road_entered.connect(on_road)
	EventBus.calm_ground_entered.connect(on_calm)
	_her.global_position = Vector2(50.0, 0.0)
	day.start(100.0)
	day.tick(0.016)
	t.check(told.is_empty(), "standing on the sidewalk at dawn tells nothing (%s)" % [told])
	_her.global_position = Vector2(150.0, 0.0)
	day.tick(0.016)
	day.tick(0.016)
	t.check(told == ["road"], "stepping onto the road tells once however long she stays (%s)" % [told])
	_her.global_position = Vector2(250.0, 0.0)
	day.tick(0.016)
	t.check(told == ["road", "calm"], "then onto the park tells once (%s)" % [told])
	_her.global_position = Vector2(150.0, 0.0)
	day.tick(0.016)
	t.check(told == ["road", "calm", "road"], "back onto the road is another arrival (%s)" % [told])
	EventBus.road_entered.disconnect(on_road)
	EventBus.calm_ground_entered.disconnect(on_calm)
	day.free()

## A route whose places are the ones a test sets on tiles, in place of one laid on a city
## (`TutorialRoute.place_at()` is `tests/test_tutorial_route.gd`'s).
class PlacedRoute extends TutorialRoute:
	var _placed := {}

	func _init() -> void:
		super(null, StreetNetwork.Segment.new(Lattices.game(), Vector2i.ZERO, true), [] as Array[StreetNetwork.Segment],
				[] as Array[Vector2i], Vector2i.ZERO, Rect2i())

	## Puts `place` on `tile`.
	func put(tile: Vector2i, place: TutorialRoute.Place) -> void:
		_placed[tile] = place

	## Overrides TutorialRoute.place_at.
	func place_at(tile: Vector2i) -> TutorialRoute.Place:
		var place: TutorialRoute.Place = _placed.get(tile, TutorialRoute.Place.NONE)
		return place

## A step into a place of the day's tutorial route is one `EventBus.tutorial_place_entered` naming it,
## standing in it is none, leaving it and coming back is another, no place is told, where she stands at
## dawn is no arrival, a walk handed no route tells nothing, and the next walk's `use_the_walk()`
## lets go of the last walk's route.
func _test_a_step_into_a_place_of_the_route_is_told_once(t: TestRunner) -> void:
	var day := _rig(t)
	var route := PlacedRoute.new()
	var junction := Vector2i(3, 0)
	var park := Vector2i(5, 0)
	route.put(junction, TutorialRoute.Place.REMEMBERED_PARK_JUNCTION)
	route.put(park, TutorialRoute.Place.REMEMBERED_PARK)
	var told: Array[int] = []
	var on_place := func(place: TutorialRoute.Place) -> void: told.append(place)
	EventBus.tutorial_place_entered.connect(on_place)
	var map := StripMap.new()
	day.use_the_walk(map, _her)
	day.use_the_route(route)
	_her.global_position = map.tile_to_world(junction)
	day.start(100.0)
	day.tick(0.016)
	t.check(told.is_empty(), "standing in a place at dawn tells nothing (%s)" % [told])
	_her.global_position = map.tile_to_world(Vector2i.ZERO)
	day.tick(0.016)
	t.check(told.is_empty(), "a tile that is no place tells nothing (%s)" % [told])
	_her.global_position = map.tile_to_world(junction)
	day.tick(0.016)
	day.tick(0.016)
	t.check(told == [TutorialRoute.Place.REMEMBERED_PARK_JUNCTION],
			"stepping into a place tells it once however long she stays (%s)" % [told])
	_her.global_position = map.tile_to_world(park)
	day.tick(0.016)
	t.check(told == [TutorialRoute.Place.REMEMBERED_PARK_JUNCTION, TutorialRoute.Place.REMEMBERED_PARK],
			"then into the next place tells that one (%s)" % [told])
	_her.global_position = map.tile_to_world(Vector2i.ZERO)
	day.tick(0.016)
	_her.global_position = map.tile_to_world(park)
	day.tick(0.016)
	t.check(told.size() == 3 and told[2] == TutorialRoute.Place.REMEMBERED_PARK,
			"leaving a place and coming back is another arrival (%s)" % [told])
	day.use_the_walk(map, _her)
	_her.global_position = map.tile_to_world(Vector2i.ZERO)
	day.start(100.0)
	_her.global_position = map.tile_to_world(junction)
	day.tick(0.016)
	t.check(told.size() == 3, "a walk handed no route tells no place (%s)" % [told])
	day.use_the_route(route)
	day.use_the_route(null)
	_her.global_position = map.tile_to_world(park)
	day.tick(0.016)
	t.check(told.size() == 3, "a route handed as none tells none (%s)" % [told])
	EventBus.tutorial_place_entered.disconnect(on_place)
	day.free()

func _test_the_clock_emits_once_per_second_crossed(t: TestRunner) -> void:
	var day := _rig(t)
	var emits := [0]
	var on_emit := func(_remaining: float, _total: float) -> void:
		emits[0] += 1
	EventBus.day_time_changed.connect(on_emit)

	# Starting at a half second (rather than a whole one) keeps every check below a comfortable
	# margin away from a boundary, so float accumulation over many small `delta` steps can never
	# land a check exactly on one -- the plain source of a flaky off-by-one here.
	day.start(10.5)
	emits[0] = 0 # start()'s own emit is the next test's question, not this one's.
	var step := 1.0 / 60.0

	# A dozen frames, comfortably inside the same whole second (10.5 down to 10.3): nothing to
	# tell the HUD that it has not already been told.
	for i in 12:
		day.tick(step)
	t.check(emits[0] == 0,
			"frames that stay inside the same whole second do not re-emit (%d emits)" % emits[0])

	# Forty-eight more frames (a second in total, so down to 9.5) cross exactly one whole-second
	# boundary (10 -> 9), comfortably clear of 10.0 and 9.0 either side -- one emit is owed for
	# it, not one per frame the crossing happened to take.
	for i in 48:
		day.tick(step)
	t.check(emits[0] == 1,
			"crossing one whole-second boundary is told exactly once (%d emits)" % emits[0])

	EventBus.day_time_changed.disconnect(on_emit)
	day.free()

func _test_a_day_starting_is_its_own_emit(t: TestRunner) -> void:
	var day := _rig(t)
	var emits := [0]
	var on_emit := func(_remaining: float, _total: float) -> void:
		emits[0] += 1
	EventBus.day_time_changed.connect(on_emit)

	day.start(300.0)
	t.check(emits[0] == 1,
			"starting a day is a change in its own right and is always told, whatever the " +
			"countdown does on the frames after")

	EventBus.day_time_changed.disconnect(on_emit)
	day.free()

## `--invincible` (`DayController.set_invincible()`) freezes `seconds_left()` outright (see
## `tick()`), so once the first second of a frozen day has been told, the value driving the
## gate never changes again -- the gate must not re-emit an unchanging number just because
## `tick()` keeps being called.
func _test_invincible_stops_emitting_once_the_first_second_is_told(t: TestRunner) -> void:
	var day := _rig(t)
	day.set_invincible(true)
	var emits := [0]
	var on_emit := func(_remaining: float, _total: float) -> void:
		emits[0] += 1
	EventBus.day_time_changed.connect(on_emit)

	day.start(10.0)
	emits[0] = 0
	for i in 120:
		day.tick(1.0 / 60.0)
	t.check(emits[0] == 0,
			"a frozen clock has nothing new to tell the HUD after its first frame, so it stays " +
			"silent rather than repeating the same number 120 times (%d emits)" % emits[0])

	EventBus.day_time_changed.disconnect(on_emit)
	day.free()

## A day that is told to starts with a share of its light and of its clock left, and runs on from there; with nothing told it
## has all of both.
func _test_a_day_may_start_near_dusk(t: TestRunner) -> void:
	var whole := _rig(t)
	whole.start(200.0)
	t.check(is_equal_approx(whole.fraction_remaining(), 1.0), "a day starts with all its light")
	whole.free()
	var late := _rig(t)
	late.set_daylight_at_the_start(0.25)
	late.start(200.0)
	t.check(is_equal_approx(late.fraction_remaining(), 0.25), "or with the share it is told (%.2f)" % late.fraction_remaining())
	late.tick(10.0)
	t.check(is_equal_approx(late.fraction_remaining(), 0.2), "and it goes on from there as any other (%.2f)" % late.fraction_remaining())
	late.free()

## The escape's clock reads to the hundredth and tells the HUD on every frame; a day's still emits
## once a second; the ending screens' formatter keeps three digits. *(inbox #746 in woolly-penguin.)*
func _test_the_escape_clock_moves_every_frame(t: TestRunner) -> void:
	var escape := _rig(t)
	escape.use_the_spec(DaySpec.for_section(DaySpec.Section.BUILDING, 180.0))
	var labels: Array[String] = []
	var on_emit := func(remaining: float, _total: float) -> void:
		labels.append(RunState.format_clock_hundredths(remaining))
	EventBus.day_time_changed.connect(on_emit)
	escape.start(180.0)
	labels.clear()
	for i in 10:
		escape.tick(0.016)
	t.check(labels.size() == 10,
			"the escape's clock emits on each of ten frames inside one second (%d)" % labels.size())
	var distinct := {}
	for l: String in labels:
		distinct[l] = true
	t.check(distinct.size() == 10,
			"and the label differs on every one of them (%d distinct)" % distinct.size())
	EventBus.day_time_changed.disconnect(on_emit)
	escape.free()

	var day := _rig(t)
	var emits := [0]
	var count := func(_r: float, _tt: float) -> void:
		emits[0] += 1
	EventBus.day_time_changed.connect(count)
	day.start(10.5)
	emits[0] = 0
	for i in 10:
		day.tick(0.016)
	t.check(emits[0] == 0, "a day's controller stays silent inside one second (%d)" % emits[0])
	EventBus.day_time_changed.disconnect(count)
	day.free()

## **Between two ticks a drawn frame shows the escape's hundredths a fraction of a tick on**
## (`DayController._process()`): the tick's countdown advanced by the physics interpolation
## fraction, never past where the next tick puts it, and the countdown itself untouched. A day's
## whole-second clock and a frozen escape clock are told nothing by a drawn frame. Each clock is let
## process for exactly one real frame (`_one_drawn_frame()`).
func _test_a_drawn_frame_shows_the_escape_clock_between_ticks(t: TestRunner) -> void:
	var tick := 1.0 / Engine.physics_ticks_per_second
	var shown := []
	var on_emit := func(remaining: float, _total: float) -> void:
		shown.append(remaining)
	EventBus.day_time_changed.connect(on_emit)
	var escape := _rig(t)
	escape.use_the_spec(DaySpec.for_section(DaySpec.Section.BUILDING, 180.0))
	escape.start(180.0)
	escape.tick(tick)
	var after_the_tick := escape.seconds_left()
	await _one_drawn_frame(t, escape, shown)
	t.check(shown.size() == 1 and shown[0] <= after_the_tick
			and shown[0] > after_the_tick - tick - 0.0001,
			"a drawn frame shows the countdown between this tick and the next (%s, %.4f)"
			% [shown, after_the_tick])
	t.check(is_equal_approx(escape.seconds_left(), after_the_tick),
			"and a drawn frame moves the countdown itself not at all")
	escape.free()
	for frozen: bool in [false, true]:
		var day := _rig(t)
		day.set_invincible(frozen)
		if frozen:
			day.use_the_spec(DaySpec.for_section(DaySpec.Section.CITY, 180.0))
		day.start(180.0)
		await _one_drawn_frame(t, day, shown)
		t.check(shown.is_empty(), "a %s is told nothing by a drawn frame (%s)"
				% ["frozen escape clock" if frozen else "day's clock", shown])
		day.free()
	EventBus.day_time_changed.disconnect(on_emit)

## Lets `clock` process for exactly one real frame, with `shown` emptied just before it: processing
## is turned on after a frame has begun and off once the next one begins, since `process_frame`
## fires ahead of the nodes' own `_process` of the frame it names.
func _one_drawn_frame(t: TestRunner, clock: DayController, shown: Array) -> void:
	await t.get_tree().process_frame
	clock.set_process(true)
	shown.clear()
	await t.get_tree().process_frame
	clock.set_process(false)

func _test_the_formatters(t: TestRunner) -> void:
	t.check(RunState.format_clock_hundredths(179.43) == "2:59.43",
			"hundredths: 2:59.43 (%s)" % RunState.format_clock_hundredths(179.43))
	t.check(RunState.format_clock_hundredths(0.0) == "0:00.00", "hundredths at zero")
	t.check(RunState.format_clock(179.432) == "2:59.432",
			"the ending's run length keeps three digits (%s)" % RunState.format_clock(179.432))

## A frozen `--invincible` escape clock has nothing new to tell the HUD, flag or not.
func _test_a_frozen_escape_clock_stays_silent(t: TestRunner) -> void:
	var escape := _rig(t)
	escape.set_invincible(true)
	escape.use_the_spec(DaySpec.for_section(DaySpec.Section.CITY, 180.0))
	var emits := [0]
	var count := func(_r: float, _tt: float) -> void:
		emits[0] += 1
	EventBus.day_time_changed.connect(count)
	escape.start(180.0)
	emits[0] = 0
	for i in 10:
		escape.tick(0.016)
	t.check(emits[0] == 0, "a frozen escape clock is silent (%d emits)" % emits[0])
	EventBus.day_time_changed.disconnect(count)
	escape.free()

## **Each section is won at its own goal, through the day's own `day_finished`** *(minty-lemur #785:
## "the escape is just like a normal day with some special settings")*: the building when the
## building says she is through its service exit (`reach_the_exit()`), the city when she reaches
## one of its two ways out, however the baby is — and which way is kept. A day is never won by
## either: its goal is her front door.
func _test_each_section_is_won_at_its_own_goal(t: TestRunner) -> void:
	var results: Array[int] = []
	var on_finished := func(result: GameEnums.DayResult) -> void:
		results.append(result)

	var building := _rig(t)
	building.use_the_spec(DaySpec.for_section(DaySpec.Section.BUILDING, 180.0))
	building.day_finished.connect(on_finished)
	building.start(180.0)
	building.tick(0.016)
	t.check(results.is_empty(), "the building is not won by standing anywhere (%s)" % [results])
	building.reach_the_exit()
	t.check(results == [GameEnums.DayResult.WON] and not building.is_running(),
			"through its service exit, the building section is won (%s)" % [results])
	building.free()

	results.clear()
	var city := _rig(t)
	city.use_the_spec(DaySpec.for_section(DaySpec.Section.CITY, 180.0))
	city.spec().use_exits({CityExit.Kind.TUNNEL: Vector2(1000.0, 0.0),
			CityExit.Kind.BRIDGE: Vector2(-1000.0, 0.0)}, Lattices.up().road_px(),
			Lattices.across().frontage_tile_px())
	city.day_finished.connect(on_finished)
	city.start(180.0)
	city.reach_the_exit()
	city.tick(0.016)
	t.check(results.is_empty(), "the city is won by neither its building's exit nor standing away "
			+ "from its two ways out (%s)" % [results])
	# The street before the bridge, one tile short of its last row, is where the walk is still on.
	_her.global_position = Vector2(-1000.0, -float(Tuning.TILE_SIZE))
	city.tick(0.016)
	t.check(results.is_empty(),
			"a tile short of the bridge's last row she is still in the city (%s)" % [results])
	# On the last row, at the carriageway's far side, she is on the bridge.
	_her.global_position = Vector2(-1000.0 + Lattices.widest_road_px() * 0.5 - 1.0,
			float(Tuning.TILE_SIZE) * 0.5 - 1.0)
	city.tick(0.016)
	t.check(results == [GameEnums.DayResult.WON] and city.exit_taken() == CityExit.Kind.BRIDGE,
			"on the bridge's last row, awake, the city section is won by the bridge (%s, %d)"
			% [results, city.exit_taken()])
	city.free()

	results.clear()
	var day := _rig(t)
	day.day_finished.connect(on_finished)
	day.start(210.0)
	day.reach_the_exit()
	day.tick(0.016)
	t.check(results.is_empty(), "a day is won by neither (%s)" % [results])
	day.free()

## **A way out is won on the whole of its last row, however deep that is**: on the widths the player chose the row is
## 36 px deep, so 17 px from its middle, with 1 px of the row left before her, the section is won, and 19 px from it, on
## the row before, it is not.
func _test_a_way_out_is_as_deep_as_its_last_row(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	for along: float in [-19.0, -17.0, 17.0, 19.0]:
		var city := _rig(t)
		city.use_the_spec(DaySpec.for_section(DaySpec.Section.CITY, 180.0))
		city.spec().use_exits({CityExit.Kind.TUNNEL: Vector2(1000.0, 500.0)}, lattice.up().road_px(),
				lattice.across().frontage_tile_px())
		city.start(180.0)
		_her.global_position = Vector2(1000.0, 500.0 + along)
		city.tick(0.016)
		var won := absf(along) < 18.0
		t.check(city.is_running() != won, "%.0f px from the middle of a row 36 px deep, the section is %s"
				% [along, "won" if won else "still on"])
		city.free()
