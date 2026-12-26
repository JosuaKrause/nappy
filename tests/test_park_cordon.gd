extends RefCounted
## Day 12's park closed by a police cordon (`ParkCordon`) once she has reached its swing.
##
## The player's words *(azure-puffin, inbox #666: "the park "closing down" is not diegetic -- the
## material changes in front of the player"; "(B) for the park with the added danger that you can
## get trapped inside (which would end the day). the policemen must come from offscreen"; and
## "Cordon closes round the edge (Recommended)")*. A real `City` stands under every check, with the
## day planned and the swing's task reached through the director, as play reaches it.
##
## **Its cities are drawn** (`DrawnStreetMap`): the streets of a full-size map, her home on a block, a
## chalk mark's alley, and the swing's park laid as the generator lays one, one block or a four-block
## zone, so no seed is searched for and a change to the generator cannot move a case.
##
## **A real city, for a stated reason**: the cordon's guarantees (the police come from off screen,
## being shut in ends the day, the park's people are walked out) are a property of the cordon, the
## day's events, the walk's ground and the swing task the director offers, together, on the drawn
## streets. Two cases are not covered by it and stand on a drawn map in a bare world, with no city, no
## day and no events handed in: that the officers are placed by the siting the cordon is handed and
## that its figures ask the library it is handed. Their park is the swing's, drawn on that map.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const CordonInTheWorld := preload("res://tests/cordon_in_the_world.gd")
const ResistanceReads := preload("res://tests/resistance_reads.gd")
const RecordingAtlas := preload("res://tests/recording_atlas.gd")
## The seed of the run every case stands in, which draws the day's streams and nothing of the city.
const RUN_SEED := 4243
## The block of the drawn swing park (`_a_swing_park()`) and the anchor of the drawn four-block zone,
## the park whose people are still walking out when the rest of its edge is taped: 22 tiles a side
## and some two dozen people.
const SWING_PARK_BLOCK := Vector2i(2, 3)
const FOUR_BLOCK_PARK_BLOCK := Vector2i(7, 3)
## Her home's block and the block a chalk mark's alley runs through.
const HOME_BLOCK := Vector2i(2, 8)
const MARK_ALLEY_BLOCK := Vector2i(6, 6)
## How many times the game's view box the four-block case's camera takes in about her, so the whole
## park, 704px a side, is in it wherever its swing stands: everyone in it gets up and walks out in
## turn, and the last of them are still crossing it when the rest of its edge is taped. **A stand-in,
## not a view the game shows**: the game's view box is 640x360 in every presentation, and at it the
## last walker is out before the gap closes, so the wait is not reached there; the wider view is what
## makes this case hold the wait to its job.
const WHOLE_PARK_VIEW := 4.0
const STEP := 1.0 / 60.0
## How long a check waits for the cordon to close before calling it stuck.
const PATIENCE := 40.0
## How long the one person of `SlowToGetUp` sits on, longer than anybody's turn would otherwise take to come.
const KEPT_SEATED := 3.0
## How long she stands at the swing before she walks out in the walking check: time to see the
## officers and decide, on top of the walk itself.
const REACTION := 2.0
## How far from the swing the suite's people stand at the most: half the distance past which she
## could not be watching (`Tuning.OUT_OF_SIGHT`), so a person sent off is walking, not gone.
const PERSON_REACH := Tuning.OUT_OF_SIGHT * 0.5
## How far inside the park's edge the busker of the tape-through-a-person case stands: nearer than
## the walker reach (his body radius, half the tape's depth and a margin) the tape would go up through him.
const PERSON_EDGE_INSET := 10.0

## Whether `_at_the_swing()` draws the four-block zone as the swing's park, and not the one-block park.
var _four_blocks := false
## The city the running test stands in, made fresh by `_at_the_swing()` and freed by `_end()`.
var _city: City
## The run that city stands in, made fresh with it and handed to the city (`RunCity.build()`).
var _run: RunState
## The library `_city` and its parts draw from, which the happenings and the cordons are handed.
var _library: AtlasLibrary
## Where the swing is, set by `_at_the_swing()` before it runs its `before_the_touch`.
var _swing_now := Vector2.ZERO
## Seconds the suite has ticked the happenings since the touch: the time since the swing.
var _clock := 0.0
## The park's ground and the rectangle the tape stands on, read off the map once the city is built
## (`CordonInTheWorld`).
var _ground_rect := Rect2()
var _line_rect := Rect2()

func run(t: TestRunner) -> void:
	# Finishing the swing's task the game's way makes the director's own happenings take the park
	# first, so the suite's own `take_the_park()` would return false. The director therefore leaves
	# the task open.
	_test_reaching_the_swing_sends_the_police_and_the_ground_stays_grass(t)
	_test_the_officers_come_from_out_of_her_sight_and_walk_into_it(t)
	_test_the_officers_are_placed_by_the_siting_they_are_handed(t)
	_test_the_cordons_figures_ask_the_library_it_is_handed(t)
	_test_at_the_last_gap_an_officer_stands_at_each_side(t)
	_test_a_taper_with_only_the_edge_row_to_walk_is_walked_on_to_ground_off_the_park(t)
	_test_the_open_edge_shrinks_to_one_gap_nearest_her(t)
	_test_the_last_gap_is_on_ground_that_reaches_home_under_the_days_obstruction(t)
	_test_standing_at_the_swing_shuts_her_in_and_ends_the_day(t)
	_test_walking_out_from_the_swing_gets_her_out_in_time(t)
	_test_a_taped_stretch_is_solid_and_no_tape_goes_up_through_her(t)
	_test_no_tape_goes_up_through_the_pram(t)
	_test_no_tape_goes_up_through_one_of_the_parks_people(t)
	_test_the_parks_people_are_walked_out_through_the_gap(t)
	_test_the_parks_own_people_get_up_and_walk_out_ahead_of_the_tape(t)
	_test_who_may_not_get_up_yet_is_waited_for(t)
	_test_on_a_four_block_park_the_last_gap_waits_for_the_parks_people(t)
	_test_a_person_walked_out_never_ends_in_her_view(t)
	_test_the_way_out_never_crosses_ground_the_day_shut_beside_the_gap(t)
	_test_someone_already_leaving_is_walked_out_through_the_gap(t)
	_test_an_escort_sent_back_alone_is_let_out_before_the_gap_shuts(t)
	_test_a_slow_person_leaving_alone_holds_the_gap_from_across_the_park(t)
	_test_the_park_stays_taken_and_the_cordon_goes_with_the_day(t)
	_test_the_ground_outside_the_park_is_worked_out_ahead_as_she_nears_it(t)

# ------------------------------------------------------------------ fixture ---

## Day 12 on the suite's city with the mark read and the swing's task offered; `before_the_touch`
## runs before she reaches the swing. Answers the director, the happenings, the park, the swing and
## the city state; `_end()` frees the director, the city and the run.
##
## **By default the park is taken by happenings of the suite's own**, handed the day's obstruction as the
## director hands it to its own when the swing is reached (`ResistanceReads.day_reachability()`), so the cordon
## is read off `ResistanceHappenings.cordon` without the director's tick or its other duties.
## `through_the_director` reaches the swing through the director as play does, which takes the park
## in the director's own happenings; `happenings` is then null and the cordon is read off the world
## (`CordonInTheWorld`).
##
## `ground_of` makes, from the city's map, the ground outside the park the happenings are handed to
## work out ahead, and
## `takes_the_park` false leaves the park to the suite's own `take_the_park()`.
##
## `before_the_day` runs once the day is planned and before the director reads the day's obstruction
## (`ResistanceDirector.reach_obstruction()`), so what it closes is part of that obstruction.
func _at_the_swing(t: TestRunner, before_the_touch := Callable(), through_the_director := false,
		before_the_day := Callable(), ground_of := Callable(),
		takes_the_park := true) -> Dictionary:
	_run = RunState.new()
	_run.start_run(RUN_SEED)
	_city = RunCity.new_city(CITY_SCENE)
	t.add_child(_city)
	_library = AtlasLibrary.new()
	RunCity.build(_city, _run, _drawn_city(), null, false, _library)
	GivenRun.completed_steps(_run, [])
	GivenRun.failed_steps(_run, [])
	_run.resistance().set_progress(0)
	_run.resistance().put_down_package()
	var day := ResistanceSteps.swing_day()
	_run.header().set_day(day)
	var state := _run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(_city.map().plans_by_block(), day)
	_city.start_day(state, day, _rng(day, "closures"))
	# What the day closes is closed before its walk starts, which is when where she can get to from
	# home is worked out (`DayReach`).
	if before_the_day.is_valid():
		before_the_day.call()
	RunCity.events(_city).start_day(DaySpec.for_day(day), _rng(day, "events"), [], _city.map().doorstep_world_position())
	var director := ResistanceDirector.new()
	t.add_child(director)
	director.set_process(false)
	director.setup(Shipped.rows(), _city.map(), _run, RunCity.events(_city),
			_city.streets(), _city.fronts(), _city, null, RunCity.spawn_siting(_city))
	director.start_day(day, _rng(day, "resistance"), 300.0)
	var mark := director.current_step()
	director.contact().complete_now()
	var task := director.current_step()
	t.check(task != null and task.target_kind == ResistanceSteps.TargetKind.PARK_SWING,
			"day 12 sends her to the swing")
	var swing := director.contact_position()
	_swing_now = swing
	_clock = 0.0
	var swing_park := CityGenerator.swing_park(_city.map())
	_ground_rect = CordonInTheWorld.park_ground(_city.map(), swing_park)
	_line_rect = CordonInTheWorld.tape_line(_city.map(), swing_park)
	if before_the_touch.is_valid():
		before_the_touch.call()
	var happenings: ResistanceHappenings = null
	if through_the_director:
		director.contact().complete_now()
	else:
		happenings = ResistanceHappenings.new()
		happenings.use_bus(EventBus)
		happenings.setup(Shipped.rows(), _city.map(), _run, RunCity.events(_city),
				_city.streets(),
				_city.fronts(), _city, _library, null, RunCity.spawn_siting(_city))
		if ground_of.is_valid():
			happenings.use_park_ground(ground_of.call(_city.map()))
		happenings.start_day(day, false)
		if takes_the_park:
			happenings.take_the_park(ResistanceReads.day_reachability(_city)[1])
	return {"director": director, "happenings": happenings, "state": state,
			"park": CityGenerator.swing_park(_city.map()), "swing": swing, "day": day}

## The streets `_at_the_swing()` stands the city on: her home, a through-alley for the chalk mark and the
## swing's park, the four-block zone where `_four_blocks`.
func _drawn_city() -> CityMap:
	var alleys: Array[Vector2i] = [MARK_ALLEY_BLOCK]
	if _four_blocks:
		return DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], HOME_BLOCK, FOUR_BLOCK_PARK_BLOCK,
				alleys, Vector2i(2, 2))
	return DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], HOME_BLOCK, SWING_PARK_BLOCK, alleys)

func _end(fixture: Dictionary) -> void:
	(fixture.director as ResistanceDirector).free()
	_city.free()

func _rng(day: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [RUN_SEED, day, stream])
	return rng

## What the camera sees with her at `her[0]`: the game's own view box round her, against the whole
## of what `row` draws standing at `feet` — `SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`'s question.
## `scale` widens the view box by that factor about her, as a camera that takes in more would.
func _camera_on(her: Array, scale := 1.0) -> Callable:
	return func(row: EventDef, feet: Vector2) -> bool:
		var centre: Vector2 = her[0]
		var view := Rect2(centre - Tuning.VIEW_HALF_EXTENT * scale,
				Tuning.VIEW_HALF_EXTENT * 2.0 * scale)
		var box := EventFootprints.footprint_of(row)
		if not box.has_area():
			return view.has_point(feet)
		return view.intersects(Rect2(feet + box.position, box.size))

## The camera on `at` as the game's view is, or on nothing, then one tick of the happenings: what the
## cordon's officers are placed out of sight of is the city's own view (`SpawnSiting`'s).
func _tick(happenings: ResistanceHappenings, at: Vector2, camera := true, scale := 1.0) -> void:
	_look(_city, at if camera else null, scale)
	happenings.tick(STEP, at, Vector2.ZERO)
	_clock += STEP

## Streets with a swing park on one block and nothing else (`DrawnStreetMap`): the ground the cases
## that stand a cordon in a bare world ask of a map, the park's ground and the streets round it.
func _a_swing_park() -> CityMap:
	return DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], Vector2i(-1, -1), SWING_PARK_BLOCK)

func _ground() -> Rect2:
	return _ground_rect

func _line() -> Rect2:
	return _line_rect

static func _look(city: City, at: Variant, scale := 1.0) -> void:
	var view := RunCity.events(city).visible_view()
	if at == null:
		view.look(Rect2(), null)
	else:
		view.look(Rect2(at - Tuning.VIEW_HALF_EXTENT * scale,
				Tuning.VIEW_HALF_EXTENT * 2.0 * scale), null)

## Whether day 12's park is still being closed: the happenings have a cordon with a gap left.
static func _is_closing(happenings: ResistanceHappenings) -> bool:
	return happenings.cordon != null and not happenings.cordon.is_closed()

## Ticks the day's happenings with her at `her[0]`, `step_her` moving her first each frame, until
## the cordon closes or `PATIENCE` runs out.
func _run_until_closed(happenings: ResistanceHappenings, her: Array, shows: Callable,
		step_her := Callable(), each_frame := Callable()) -> void:
	var waited := 0.0
	while _is_closing(happenings) and waited < PATIENCE:
		if step_her.is_valid():
			step_her.call(STEP)
		_tick(happenings, her[0], shows.is_valid())
		if each_frame.is_valid():
			each_frame.call()
		waited += STEP

func _listen_for_hard_fails() -> Array:
	var fails: Array[String] = []
	var listen := func(reason: String) -> void:
		fails.append(reason)
	EventBus.hard_fail_triggered.connect(listen)
	return [fails, listen]

func _stop_listening(listener: Array) -> void:
	EventBus.hard_fail_triggered.disconnect(listener[1])

# ------------------------------------------------------------------- checks ---

## **The officers are placed by the siting the cordon is handed**, not by a view or a ground test of
## its own: the same park and the same her, once under a siting whose camera is the game's view about
## her and once under one whose camera is wide, set out on the first tick. Under each, every
## officer's drawing is wholly off its camera (`DRAWING_OFF_THE_VIEW`) and his feet are on ground
## open to him (`OPEN_TO_IT`) — asked of the siting, the public seam — and the wide camera puts them
## further out, which a cordon keeping a view of its own could not. The park is the swing's, drawn on
## a cached map and standing in a bare world, with no city, no day and no events handed in.
func _test_the_officers_are_placed_by_the_siting_they_are_handed(t: TestRunner) -> void:
	var map := _a_swing_park()
	var world := WorldContext.new()
	t.add_child(world)
	var park := CityGenerator.swing_park(map)
	var swing := CordonInTheWorld.park_ground(map, park).get_center()
	var navigator := Navigator.new(map)
	var box := EventFootprints.footprint_of(Shipped.rows()
			.by_id(ParkCordon.OFFICER_ROW))
	var distances: Array[float] = []
	for scale: float in [1.0, 3.0]:
		var view := VisibleView.new()
		view.look(Rect2(swing - Tuning.VIEW_HALF_EXTENT * scale,
				Tuning.VIEW_HALF_EXTENT * 2.0 * scale), null)
		var siting := SpawnSiting.new(map, navigator, func() -> VisibleView: return view)
		var cordon := ParkCordon.new(Shipped.rows(), map, navigator, null, world,
				null, park, siting)
		cordon.tick(STEP, swing)
		var ground := siting.ask_of_ground(Rect2(), Mover.on_foot())
		var drawn := siting.ask_of_drawing(box)
		var nearest := INF
		var placed := 0
		for officer in CordonInTheWorld.officers(world):
			placed += 1
			var at := officer.global_position
			nearest = minf(nearest, at.distance_to(swing))
			t.check(siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, drawn, at),
					"at %.0fx the view, an officer is placed with none of him on it" % scale)
			t.check(siting.allows(SpawnSiting.Rule.OPEN_TO_IT, ground, at),
					"at %.0fx the view, on ground open to him" % scale)
		t.check(placed == 2, "at %.0fx the view, both officers are placed (%d)" % [scale, placed])
		distances.append(nearest)
		cordon.clear()
	t.check(distances[1] > distances[0] + Tuning.TILE_SIZE,
			"and a wider camera puts them further out (%.0f, %.0f)" % [distances[0], distances[1]])
	world.free()

## **A taper whose edge row is all that is left to walk still ends his round off the park**: where bodies
## stand on the ground beside the park, so no ground he may stand on lies within the search round a point
## of his walk (`ParkCordon.STANDING_SEARCH`), he takes the park's own edge row, and his round ends on the
## nearest ground off the park within `ParkCordon.OUTSIDE_SEARCH` tiles. A last gap does not close on a
## taper inside the park, so the cordon closes only if he gets out. The siting the cordon is handed stands
## for the bodies: ground within `BARRED_BESIDE_THE_PARK` tiles of the park is not open to an officer. The
## park is drawn on streets (`DrawnStreetMap`) in a bare world.
func _test_a_taper_with_only_the_edge_row_to_walk_is_walked_on_to_ground_off_the_park(t: TestRunner) -> void:
	var map := _a_swing_park()
	var world := WorldContext.new()
	t.add_child(world)
	var park := CityGenerator.swing_park(map)
	var swing := CordonInTheWorld.park_ground(map, park).get_center()
	var navigator := Navigator.new(map)
	var view := VisibleView.new()
	var siting := SitingBarredBesideThePark.new(map, navigator, func() -> VisibleView: return view,
			ClosurePlanner.calm_area_rect(map, park), BARRED_BESIDE_THE_PARK)
	var cordon := ParkCordon.new(Shipped.rows(), map, navigator, null, world, null, park, siting)
	var waited := 0.0
	while waited < PATIENCE and not cordon.is_closed():
		view.look(Rect2(swing - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		cordon.tick(STEP, Vector2.INF)
		waited += STEP
	t.check(not CordonInTheWorld.officers(world).is_empty(),
			"the cordon put its officers out, so the closing was asked of them")
	t.check(cordon.is_closed(),
			"with ground beside the park barred the cordon still closes: no taper is left in the park")
	cordon.clear()
	world.free()

## How many tiles round the park the siting of the check above bars to an officer: more than the search
## round a point of his walk reaches from the half tile out the walk is laid at, and fewer than the search
## that ends his round.
const BARRED_BESIDE_THE_PARK := 5

## A siting that bars ground beside the park (within `band` tiles of `park`), as the day's bodies on
## the sidewalk and street round it would, and answers as the real one does everywhere else.
class SitingBarredBesideThePark extends SpawnSiting:
	var _park: Rect2i
	var _band := 0

	func _init(map: CityMap, navigator: Navigator, view: Callable, park: Rect2i, band: int) -> void:
		super(map, navigator, view)
		_park = park
		_band = band

	## Overrides SpawnSiting.allows.
	func allows(rule: Rule, asked: Ask, at: Vector2) -> bool:
		if rule == Rule.OPEN_TO_IT:
			var tile := map().world_to_tile(at)
			if not _park.has_point(tile) and _park.grow(_band).has_point(tile):
				return false
		return super(rule, asked, at)

## One of the park's people who may not get up for a while, as a child on a swing may not until the seat hangs low.
class SlowToGetUp extends ParkFigure:
	## Overrides ParkFigure.gets_up_in.
	func gets_up_in(after: float) -> float:
		return after + KEPT_SEATED

## A world whose park holds the one person it is handed.
class WorldWithOnePerson extends WorldContext:
	var _person: ParkFigure

	func _init(person: ParkFigure) -> void:
		_person = person

	## Overrides WorldContext.park_people_within.
	func park_people_within(area: Rect2) -> Array[ParkFigure]:
		var found: Array[ParkFigure] = []
		if not _person.is_gone() and area.has_point(_person.position):
			found.append(_person)
		return found

## The table of the officers' hands, counting how often a hand's place is asked of it.
class AskedHands extends HandPlaces:
	var asked := 0

	## Overrides HandPlaces.hand.
	func hand(arm: String, number: int) -> Vector2:
		asked += 1
		return super(arm, number)

## **The cordon's officers, tape and posts ask the library the cordon is handed** for their pages, not
## a library of their own: a cordon handed a recording library (`tests/recording_atlas.gd`) and ticked
## until it has put out its officers, tape and posts has had each kind ask it, as many times as there
## are of them standing. **And the officers' hands are read off the table it is handed** (`use_hands()`), so the
## touch that sends for them reads none. The park is drawn on streets (`DrawnStreetMap`) in a bare world.
func _test_the_cordons_figures_ask_the_library_it_is_handed(t: TestRunner) -> void:
	var hands := AskedHands.new()
	var map := _a_swing_park()
	var world := WorldContext.new()
	t.add_child(world)
	var park := CityGenerator.swing_park(map)
	var swing := CordonInTheWorld.park_ground(map, park).get_center()
	var navigator := Navigator.new(map)
	var view := VisibleView.new()
	var siting := SpawnSiting.new(map, navigator, func() -> VisibleView: return view)
	var recording := RecordingAtlas.new()
	var cordon := ParkCordon.new(Shipped.rows(), map, navigator, null, world,
			recording, park, siting)
	cordon.use_hands(hands)
	var waited := 0.0
	while waited < PATIENCE and (CordonInTheWorld.tapes(world).is_empty() or CordonInTheWorld.posts(world).is_empty()):
		view.look(Rect2(swing - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		cordon.tick(STEP, swing)
		waited += STEP
	var officers := CordonInTheWorld.officers(world).size()
	var tapes := CordonInTheWorld.tapes(world).size()
	var planted := CordonInTheWorld.posts(world).size()
	t.check(officers > 0 and tapes > 0 and planted > 0,
			"the cordon put out officers, tape and posts (%d, %d, %d)" % [officers, tapes, planted])
	t.check(recording.acquired_from("res://src/resistance/cordon_officer.gd") >= officers,
			"every officer asked the cordon's library for his page (%d of %d)"
			% [recording.acquired_from("res://src/resistance/cordon_officer.gd"), officers])
	t.check(recording.acquired_from("res://src/resistance/cordon_tape.gd") >= tapes,
			"every piece of tape asked it for its own (%d of %d)"
			% [recording.acquired_from("res://src/resistance/cordon_tape.gd"), tapes])
	t.check(recording.acquired_from("res://src/resistance/cordon_pole.gd") >= planted,
			"and every pole (%d of %d)" % [recording.acquired_from("res://src/resistance/cordon_pole.gd"), planted])
	t.check(hands.asked > 0, "the officers read their hands off the table handed (%d asks)" % hands.asked)
	cordon.clear()
	world.free()

## **While the last gap is open an officer stands at each side of it and the way out between them is free**: she
## stands in it, so it cannot close, and both are farther from its middle than her whole shape reaches. It closes on
## the tick she is out of the way, since their rounds have run on by the clock, and then its middle pole goes down
## and they leave one behind the other. In a bare world with no events, so the two tapers are all there are.
func _test_at_the_last_gap_an_officer_stands_at_each_side(t: TestRunner) -> void:
	var map := _a_swing_park()
	var world := WorldContext.new()
	t.add_child(world)
	var park := CityGenerator.swing_park(map)
	var swing := CordonInTheWorld.park_ground(map, park).get_center()
	var navigator := Navigator.new(map)
	var view := VisibleView.new()
	var siting := SpawnSiting.new(map, navigator, func() -> VisibleView: return view)
	var cordon := ParkCordon.new(Shipped.rows(), map, navigator, null, world, AtlasLibrary.new(), park, siting)
	view.look(Rect2(swing - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
	cordon.tick(STEP, swing)
	var clock := STEP
	while clock < ParkCordon.PARK_CLOSING_SECONDS + 4.0:
		cordon.tick(STEP, cordon.last_gap)
		clock += STEP
	var out := Vector2(cordon.gap[0].outward)
	var sides: Array[float] = []
	for officer in CordonInTheWorld.officers(world):
		sides.append((officer.position - cordon.last_gap).dot(out.orthogonal()))
	t.check(not cordon.is_closed() and sides.size() == 2, "with her in the gap it stays open and the two wait (%d)"
			% sides.size())
	t.check(sides.size() == 2 and sides.min() < -ParkCordon.HER_REACH and sides.max() > ParkCordon.HER_REACH,
			"one at each side, clear of her way out (%s)" % [sides])
	cordon.tick(STEP, swing)
	t.check(cordon.is_closed(), "it closes on the tick she is out of the way")
	for _tick in 40:
		cordon.tick(STEP, swing)
	var at_the_middle := CordonInTheWorld.posts(world).filter(func(pole: CordonPole) -> bool:
		return pole.position.distance_to(cordon.last_gap) < 1.0)
	t.check(at_the_middle.size() == 1, "and its middle pole is put down (%d)" % at_the_middle.size())
	for _tick in 40:
		cordon.tick(STEP, swing)
	var leaving := CordonInTheWorld.officers(world)
	t.check(leaving.size() == 2 and leaving[0].position.distance_to(leaving[1].position) > ParkCordon.TAPER_SPACING * 0.6,
			"they leave one behind the other")
	cordon.clear()
	world.free()

## Reaching the swing takes the park, as before — requisitioned and no longer calm — and starts the
## cordon rather than mud: no tile of its ground changes, during the closing or after it. **Played
## through the director** as the game plays it: the swing's contact completed, a real `Stroller`
## handed to the director standing outside the park, and `director.tick()` run; the cordon is read
## off what it puts in the world (its officers, and whether the park is shut), never off the
## director's happenings.
func _test_reaching_the_swing_sends_the_police_and_the_ground_stays_grass(t: TestRunner) -> void:
	var fixture := _at_the_swing(t, Callable(), true)
	var state: CityState = fixture.state
	var park: Vector2i = fixture.park
	var director: ResistanceDirector = fixture.director
	t.check(state.purpose_of(_city.map().plans_by_block(), park) == GameEnums.BlockPurpose.REQUISITIONED,
			"reaching the swing takes the park")
	t.check(not (park in _city.map().calm_blocks_now()), "and the city stops counting it as calm")
	var rect := ClosurePlanner.calm_area_rect(_city.map(), park)
	var area := _city.map().tile_rect_to_world(rect)
	var inside := area.get_center()
	# A real `Stroller` as `main` hands one, with the camera node its `_ready()` looks for and its
	# own physics off: it stands where it is put.
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)
	player.global_position = inside + Vector2(area.size.x, 0.0)
	director.use_player(player)
	_look(_city, player.global_position)
	director.tick(STEP)
	t.check(not CordonInTheWorld.officers(_city).is_empty()
			and not CordonInTheWorld.is_shut(_city.map(), inside),
			"and the police are sent to cordon it")
	var before := {}
	for tile in _city.map().rect_tiles(rect):
		before[tile] = _city.map().tile_at(tile)
	var waited := 0.0
	while not CordonInTheWorld.is_shut(_city.map(), inside) and waited < PATIENCE:
		_look(_city, player.global_position)
		director.tick(STEP)
		waited += STEP
	t.check(CordonInTheWorld.is_shut(_city.map(), inside), "the cordon closes")
	var changed := 0
	for tile: Vector2i in before:
		if _city.map().tile_at(tile) != before[tile]:
			changed += 1
	t.check(changed == 0, "and not one tile of the park's ground changed (%d of %d)"
			% [changed, before.size()])
	director.use_player(null)
	player.free()
	_end(fixture)

## Nothing of an officer is in the camera's view where he is placed; each then walks into it, so
## his arrival is what she sees of the cordon coming.
func _test_the_officers_come_from_out_of_her_sight_and_walk_into_it(t: TestRunner) -> void:
	var fixture := _at_the_swing(t)
	var happenings: ResistanceHappenings = fixture.happenings
	var her := [fixture.swing]
	var shows := _camera_on(her)
	var row := Shipped.rows().by_id(ParkCordon.OFFICER_ROW)
	_tick(happenings, her[0], shows.is_valid())
	var placed := CordonInTheWorld.officers(_city)
	var unseen := 0
	for officer in placed:
		if not shows.call(row, officer.global_position):
			unseen += 1
	t.check(placed.size() == 2, "two officers come to tape it (%d)" % placed.size())
	t.check(unseen == placed.size(),
			"and every officer is placed with none of him in the camera's view (%d of %d)"
			% [unseen, placed.size()])
	var seen := {}
	var each_frame := func() -> void:
		for officer in CordonInTheWorld.officers(_city):
			if shows.call(row, officer.global_position):
				seen[officer] = true
	_run_until_closed(happenings, her, shows, Callable(), each_frame)
	t.check(seen.size() == placed.size(),
			"and each walks into her view on his way to the edge (%d of %d)"
			% [seen.size(), placed.size()])
	_end(fixture)

## The tape goes up a stretch at a time from where the officers arrived, both ways round, so what
## is open of the edge is always one gap, and the last of it is taped nearest where she stood (on
## the drawn park every edge leads home, so the nearest of all).
func _test_the_open_edge_shrinks_to_one_gap_nearest_her(t: TestRunner) -> void:
	var fixture := _at_the_swing(t)
	var happenings: ResistanceHappenings = fixture.happenings
	var swing: Vector2 = fixture.swing
	# She is outside the park, on the side of it the swing is nearest, so she is not shut in and the
	# gap is still decided by where she stood at the touch.
	var her := [swing]
	_tick(happenings, her[0], false)
	var cordon := happenings.cordon
	var gap := cordon.last_gap
	her[0] = gap + (gap - _ground().get_center()).normalized() * Tuning.TILE_SIZE * 3.0
	# Lambdas capture locals by value, so what they count lives in a dictionary.
	var seen := {"most_gaps": 0, "last": null, "taped": {}}
	var watch := func() -> void:
		for tape in CordonInTheWorld.tapes(_city):
			if not (seen.taped as Dictionary).has(tape):
				(seen.taped as Dictionary)[tape] = true
				seen.last = tape
		seen.most_gaps = maxi(seen.most_gaps, CordonInTheWorld.open_gaps(_city.map(), fixture.park))
	_run_until_closed(happenings, her, Callable(), Callable(), watch)
	t.check(not _is_closing(happenings), "the cordon closes")
	t.check(seen.most_gaps == 1, "and the open edge is one gap the whole time (at most %d)"
			% seen.most_gaps)
	t.check(CordonInTheWorld.open_gaps(_city.map(), fixture.park) == 0, "and none is left once it has")
	var line := _line()
	var corners := [line.position, Vector2(line.end.x, line.position.y), line.end,
			Vector2(line.position.x, line.end.y)]
	var nearest := INF
	for side in 4:
		nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(swing, corners[side],
				corners[(side + 1) % 4]).distance_to(swing))
	var last: CordonTape = seen.last
	var last_ends: PackedVector2Array = CordonInTheWorld.ends(last) if last else PackedVector2Array()
	var last_distance := Geometry2D.get_closest_point_to_segment(swing, last_ends[0], last_ends[1]) \
			.distance_to(swing) if last else INF
	t.check(last_distance <= nearest + Tuning.TILE_SIZE * 1.5,
			"the last stretch taped is beside the edge nearest the swing (%.0fpx, nearest %.0fpx)"
			% [last_distance, nearest])
	_end(fixture)

## **The last gap opens onto ground that still reaches home under the day's obstruction**, which the
## director hands the cordon when she reaches the swing. The longest side of the swing's park that
## needs tape is walled off from home by closures the day made before its walk started and its
## reach was worked out (`DayReach`): the ground just outside that side is walkable and level with
## her, but it is a pocket nothing leads home from. She stands there and the cordon is played through the director; the last
## stretch taped is far from her, on ground that leads home. A cordon handed no obstruction tapes the
## pocket's side last, the stretch nearest her.
func _test_the_last_gap_is_on_ground_that_reaches_home_under_the_days_obstruction(t: TestRunner) -> void:
	var side := {}
	var seal := func() -> void:
		var park := CityGenerator.swing_park(_city.map())
		var by_side: Dictionary[Vector2i, Array] = {}
		for entry: Array in CordonInTheWorld.edge_tiles_to_tape(_city.map(), park):
			var run: Array = by_side.get(entry[1], [])
			run.append(entry[0])
			by_side[entry[1]] = run
		var outward := Vector2i.ZERO
		for candidate: Vector2i in by_side:
			if outward == Vector2i.ZERO or by_side[candidate].size() > by_side[outward].size():
				outward = candidate
		var along := Vector2i(absi(outward.y), absi(outward.x))
		var rect := ClosurePlanner.calm_area_rect(_city.map(), park)
		var run: Array = by_side[outward]
		var first: Vector2i = run[0]
		var last: Vector2i = run[0]
		for tile: Vector2i in run:
			if tile.x + tile.y < first.x + first.y:
				first = tile
			if tile.x + tile.y > last.x + last.y:
				last = tile
		var walled: Array[Vector2i] = []
		var tile := first - along
		while tile != last + along * 2:
			walled.append(tile + outward * 2)
			tile += along
		for end: Vector2i in [first - along, last + along]:
			walled.append(end + outward)
			if not rect.has_point(end):
				walled.append(end)
		var closures: Array[RoadClosure] = _city.streets().closures().duplicate()
		closures.append(FakeClosure.new(walled))
		_city.map().close_streets(closures)
		side.pocket = _city.map().tile_to_world((first + last) / 2 + outward)
		side.outward = Vector2(outward)
	var fixture := _at_the_swing(t, Callable(), true, seal)
	var director: ResistanceDirector = fixture.director
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)
	player.global_position = (side.pocket as Vector2) + (side.outward as Vector2) * Tuning.TILE_SIZE * 0.5
	director.use_player(player)
	var last_tape: CordonTape = null
	var seen := {}
	var waited := 0.0
	_look(_city, player.global_position)
	director.tick(STEP)
	var park: Vector2i = fixture.park
	while CordonInTheWorld.open_gaps(_city.map(), park) > 0 and waited < PATIENCE:
		_look(_city, player.global_position)
		director.tick(STEP)
		for tape in CordonInTheWorld.tapes(_city):
			if not seen.has(tape):
				seen[tape] = true
				last_tape = tape
		waited += STEP
	t.check(CordonInTheWorld.open_gaps(_city.map(), park) == 0 and last_tape != null,
			"the cordon tapes the whole edge")
	if last_tape != null:
		var ends := CordonInTheWorld.ends(last_tape)
		var far := ((ends[0] + ends[1]) * 0.5).distance_to(player.global_position)
		t.check(far > Tuning.TILE_SIZE * 2.5,
				"the last stretch taped is not the walled-off one beside her (%.0fpx from her)" % far)
	director.use_player(null)
	player.free()
	_end(fixture)

## Standing at the swing: the last gap is taped with her inside — no sooner than
## `ParkCordon.PARK_CLOSING_SECONDS` after the touch, and later where the park is large or its edge
## long (`ParkCordon._time_the_close()`; the seed sweep holds how much warning she gets) — and that
## ends the day with the cordon's own reason, which has a sentence.
func _test_standing_at_the_swing_shuts_her_in_and_ends_the_day(t: TestRunner) -> void:
	var listener := _listen_for_hard_fails()
	var fixture := _at_the_swing(t)
	var happenings: ResistanceHappenings = fixture.happenings
	var her := [fixture.swing]
	_run_until_closed(happenings, her, _camera_on(her))
	var cordon := happenings.cordon
	var fails: Array[String] = listener[0]
	t.check(cordon.is_closed() and fails.size() == 1 and fails[0] == ParkCordon.TRAPPED,
			"standing at the swing, she is shut in, and it ends the day as the cordon's own hard "
			+ "fail (%s)" % [fails])
	t.check(_clock >= ParkCordon.PARK_CLOSING_SECONDS - 0.05,
			"the last gap is taped no sooner than %.0fs after the touch (%.1fs)"
			% [ParkCordon.PARK_CLOSING_SECONDS, _clock])
	t.check(Texts.HARD_FAIL_TEXT.has(ParkCordon.TRAPPED),
			"which the day's end has a sentence for")
	_stop_listening(listener)
	_end(fixture)

## Walking, not running, from the swing to the nearest edge after `REACTION` gets her out through
## the gap before it closes, and the gap she walks through is open when she crosses the tape's line.
func _test_walking_out_from_the_swing_gets_her_out_in_time(t: TestRunner) -> void:
	var listener := _listen_for_hard_fails()
	var fixture := _at_the_swing(t)
	var happenings: ResistanceHappenings = fixture.happenings
	var swing: Vector2 = fixture.swing
	var her := [swing]
	_tick(happenings, her[0], true)
	var cordon := happenings.cordon
	var exit := cordon.last_gap
	var out := exit + (exit - swing).normalized() * (Tuning.CLOSURE_BARRIER_DEPTH + Tuning.TILE_SIZE)
	var clock := [STEP]
	var crossed := [-1.0, false]
	var step_her := func(delta: float) -> void:
		clock[0] += delta
		if clock[0] < REACTION:
			return
		var was_inside := _line().has_point(her[0])
		var next: Vector2 = (her[0] as Vector2).move_toward(out, Tuning.WALK_SPEED * delta)
		her[0] = next
		if was_inside and not _line().has_point(next) and crossed[0] < 0.0:
			crossed[0] = clock[0]
			crossed[1] = CordonInTheWorld.is_beside_tape(_city, next, ParkCordon.HER_REACH)
	_run_until_closed(happenings, her, _camera_on(her), step_her)
	var fails: Array[String] = listener[0]
	t.check(cordon.is_closed() and fails.is_empty(),
			"walking out from the swing after %.0fs, she is outside when the last gap closes, "
			% REACTION + "and nothing ends the day (%s)" % [fails])
	t.check(crossed[0] > 0.0 and crossed[0] < _clock,
			"she crossed the line at %.1fs, before it closed at %.1fs (the walk: %.0fpx)"
			% [crossed[0], _clock, swing.distance_to(exit)])
	t.check(not crossed[1], "through a gap with no tape in it")
	_stop_listening(listener)
	_end(fixture)

## Each taped stretch stands a static body the length of the stretch on its line, and its edge
## tiles are recorded as obstructed. An officer whose stretch she is standing in waits until she
## has stepped off it.
func _test_a_taped_stretch_is_solid_and_no_tape_goes_up_through_her(t: TestRunner) -> void:
	var listener := _listen_for_hard_fails()
	var fixture := _at_the_swing(t)
	var happenings: ResistanceHappenings = fixture.happenings
	var her := [fixture.swing]
	_tick(happenings, her[0], false)
	var cordon := happenings.cordon
	her[0] = cordon.last_gap
	var waited := 0.0
	while waited < PATIENCE:
		_tick(happenings, her[0], false)
		waited += STEP
	t.check(_is_closing(happenings), "while she stands in the last gap, it stays open (%.0fs)"
			% PATIENCE)
	# An officer waits beside her: one within a tile and a half of her stands where he stood a frame
	# before, with the gap still to tape.
	var beside_her := func() -> Array[Vector2]:
		var found: Array[Vector2] = []
		for officer in CordonInTheWorld.officers(_city):
			if officer.global_position.distance_to(her[0]) <= Tuning.TILE_SIZE * 1.5:
				found.append(officer.global_position)
		return found
	var before: Array[Vector2] = beside_her.call()
	_tick(happenings, her[0], false)
	var after: Array[Vector2] = beside_her.call()
	var waiting := 0
	for at in after:
		if before.has(at):
			waiting += 1
	t.check(waiting >= 1, "an officer waits beside her (%d)" % waiting)
	her[0] = cordon.last_gap + (cordon.last_gap - _ground().get_center()).normalized() \
			* Tuning.TILE_SIZE * 2.0
	_run_until_closed(happenings, her, Callable())
	var tapes := CordonInTheWorld.tapes(_city)
	var fails: Array[String] = listener[0]
	_stop_listening(listener)
	t.check(cordon.is_closed() and CordonInTheWorld.open_gaps(_city.map(), fixture.park) == 0
			and fails.is_empty(),
			"once she steps out of it, it is taped with her outside: no hard fail shuts her in (%s)"
			% [fails])
	var bodies := 0
	for tape in tapes:
		if CordonInTheWorld.body_rect(tape).has_area():
			bodies += 1
	t.check(not tapes.is_empty() and bodies == tapes.size(), "every taped stretch is solid (%d of %d)"
			% [bodies, tapes.size()])
	# Along the whole of the edge that needs tape: a point every half tile along each side of the
	# line, on a stretch that needs tape, lies in some tape's body.
	var line := _line()
	var corners := [line.position, Vector2(line.end.x, line.position.y), line.end,
			Vector2(line.position.x, line.end.y)]
	var needed_tiles := {}
	for entry: Array in CordonInTheWorld.edge_tiles_to_tape(_city.map(), fixture.park):
		needed_tiles[entry[0]] = true
	var points := 0
	var covered := 0
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var steps := ceili(from.distance_to(to) / (Tuning.TILE_SIZE * 0.5))
		for i in range(1, steps):
			var point := from.lerp(to, float(i) / steps)
			if not needed_tiles.has(_city.map().world_to_tile(point)):
				continue
			points += 1
			for tape in tapes:
				if CordonInTheWorld.body_rect(tape).grow(0.5).has_point(point):
					covered += 1
					break
	t.check(points > 0 and covered == points, "along the whole of it (%d of %d points)"
			% [covered, points])
	var obstructed := 0
	for tile: Vector2i in needed_tiles:
		if _city.map().is_obstructed(tile):
			obstructed += 1
	t.check(obstructed == needed_tiles.size(), "and its edge tiles are obstructed (%d of %d)"
			% [obstructed, needed_tiles.size()])
	_end(fixture)

## **No tape goes up through the pram.** She stands facing the line just short of the last gap,
## from outside nosing in and from inside about to leave, at 20 to 26px, where her body clears the
## tape and the pram's circle (`Stroller.PRAM_BODY_RADIUS`, 8px, centred 14px out along her
## facing) does not: no stretch is taped while any of her collision shape would overlap its body,
## so the gap waits for her.
func _test_no_tape_goes_up_through_the_pram(t: TestRunner) -> void:
	var fixture := _at_the_swing(t)
	var happenings: ResistanceHappenings = fixture.happenings
	var director: ResistanceDirector = fixture.director
	_tick(happenings, fixture.swing, false)
	var first := happenings.cordon
	var stretch: ParkCordon.Stretch = first.gap[0]
	var middle := (stretch.a + stretch.b) * 0.5
	var outward := Vector2(stretch.outward)
	first.clear()
	var cases := 0
	var through := 0
	var held := 0
	for distance: float in [20.0, 22.0, 24.0, 26.0]:
		for side: float in [1.0, -1.0]:
			# Outside she faces in; inside she faces out: the pram toward the line either way.
			var her: Vector2 = middle + outward * distance * side
			var facing := -outward * side
			var cordon := ParkCordon.new(Shipped.rows(), _city.map(),
					_city.navigator(), RunCity.events(_city),
					_city, _library, fixture.park, RunCity.spawn_siting(_city),
					ResistanceReads.day_reachability(_city)[1])
			var waited := 0.0
			while not cordon.is_closed() and waited < PATIENCE:
				_look(_city, null)
				cordon.tick(STEP, her)
				waited += STEP
			cases += 1
			for tape in CordonInTheWorld.tapes(_city):
				if _overlaps_her(CordonInTheWorld.body_rect(tape), her, facing):
					through += 1
			if not cordon.is_closed():
				held += 1
			cordon.clear()
	t.check(cases == 8, "she stood at 20 to 26px from the line, both sides of it (%d)" % cases)
	t.check(through == 0, "and no stretch's tape went up through her body or the pram (%d)"
			% through)
	t.check(held == cases, "the gap she stands at stays open while she is there (%d of %d)"
			% [held, cases])
	_end(fixture)

## **No tape goes up through one of the park's people.** A busker stands just inside the park's top
## edge when the cordon starts, so the stretch of tape along that edge is the one his body is on until
## the escort reaches him and walks him out: no stretch is taped while his body would overlap its
## tape, whether he stands or walks, so the edge waits for him. (Her own body and the pram are the case above.)
func _test_no_tape_goes_up_through_one_of_the_parks_people(t: TestRunner) -> void:
	var person: Array = [null]
	var fixture := _at_the_swing(t, func() -> void:
		var park := CityGenerator.swing_park(_city.map())
		var area := _city.map().tile_rect_to_world(ClosurePlanner.calm_area_rect(_city.map(), park))
		person[0] = RunCity.events(_city).spawn_extra(Shipped.rows().by_id("busker"),
				Vector2(area.get_center().x, area.position.y + PERSON_EDGE_INSET)))
	var happenings: ResistanceHappenings = fixture.happenings
	var busker: EventInstance = person[0]
	var her := [fixture.swing]
	var shows := _camera_on(her)
	var through := 0
	var frames := 0
	var waited := 0.0
	while _is_closing(happenings) and waited < PATIENCE:
		if is_instance_valid(busker) and not busker.is_gone():
			RunCity.events(_city).world.where_she_is().tell(her[0])
			busker.step(STEP)
		_tick(happenings, her[0], shows.is_valid())
		waited += STEP
		if not is_instance_valid(busker) or busker.is_gone():
			continue
		frames += 1
		for tape in CordonInTheWorld.tapes(_city):
			if _circle_meets(CordonInTheWorld.body_rect(tape), busker.global_position,
					Tuning.PLAYER_BODY_RADIUS):
				through += 1
	t.check(busker != null and frames > 0, "a busker stands at the park's edge as the cordon starts (%d frames)" % frames)
	t.check(through == 0, "and no tape went up through his body (%d frames)" % through)
	_end(fixture)

## Whether a tape body's rect overlaps her body's circle or the pram's, with her facing `facing`.
func _overlaps_her(box: Rect2, her: Vector2, facing: Vector2) -> bool:
	var pram := her + facing * Tuning.PLAYER_BODY_RADIUS
	return _circle_meets(box, her, Tuning.PLAYER_BODY_RADIUS) \
			or _circle_meets(box, pram, Stroller.PRAM_BODY_RADIUS)

func _circle_meets(box: Rect2, centre: Vector2, radius: float) -> bool:
	var nearest := Vector2(clampf(centre.x, box.position.x, box.end.x),
			clampf(centre.y, box.position.y, box.end.y))
	return nearest.distance_to(centre) < radius

## **The park's people are walked out through the open edge** *(the entry: "the crowd inside
## leaves through the open edge")*. A busker standing in the park when the cordon starts: an
## officer comes in from out of her sight along the way out, reaches him and walks out behind him.
## Neither steps across tape that is up or onto ground nobody walks (a building), the busker
## crosses the line within the last gap, the gap closes only once both are through it, and the
## officer is gone where she cannot see him, not a fixed walk away.
func _test_the_parks_people_are_walked_out_through_the_gap(t: TestRunner) -> void:
	var person: Array = [null]
	var fixture := _at_the_swing(t, func() -> void:
		person[0] = _busker_in_the_park())
	var happenings: ResistanceHappenings = fixture.happenings
	var busker: EventInstance = person[0]
	t.check(busker != null and not busker.is_on_its_way_out(), "a busker stands in the park")
	# She stays at the swing, where the way out was planned from.
	var her := [fixture.swing]
	var shows := _camera_on(her)
	_tick(happenings, her[0], shows.is_valid())
	var cordon := happenings.cordon
	# The two tapers are put in the world first; the third officer is the busker's escort.
	var figures := CordonInTheWorld.officers(_city)
	var escort: CordonOfficer = figures[2] if figures.size() == 3 else null
	t.check(escort != null, "an officer is sent for him")
	if escort == null:
		_end(fixture)
		return
	t.check(not shows.call(Shipped.rows().by_id(ParkCordon.OFFICER_ROW),
			escort.global_position), "from out of her sight")
	var seen := {"through_tape": 0, "off_ground": 0, "crossed_at": Vector2.INF, "steps": 0,
			"busker_left": false, "closed_with_them_inside": false, "gone_seen": false,
			"escort_ahead": 0}
	var last := {"busker": busker.global_position, "escort": escort.global_position}
	var waited := 0.0
	while waited < PATIENCE and not escort.is_queued_for_deletion():
		if is_instance_valid(busker) and not busker.is_gone():
			RunCity.events(_city).world.where_she_is().tell(her[0])
			busker.step(STEP)
		var was_closed := cordon.is_closed()
		_tick(happenings, her[0], shows.is_valid())
		waited += STEP
		var walkers := {"escort": escort.global_position}
		if is_instance_valid(busker) and not busker.is_gone():
			walkers.busker = busker.global_position
		else:
			seen.busker_left = true
		for who: String in walkers:
			var now: Vector2 = walkers[who]
			var before: Vector2 = last[who]
			seen.steps += 1
			if not _city.map().is_walkable(_city.map().world_to_tile(now)):
				seen.off_ground += 1
			if CordonInTheWorld.is_across_tape(_city, before, now):
				seen.through_tape += 1
			if who == "busker" and _line().has_point(before) \
					and not _line().has_point(now):
				seen.crossed_at = now
			last[who] = now
		if walkers.has("busker") and busker.is_on_its_way_out() and _line().has_point(walkers.busker) \
				and not _line().has_point(escort.global_position):
			seen.escort_ahead += 1
		if not was_closed and cordon.is_closed():
			seen.closed_with_them_inside = _line().has_point(escort.global_position) \
					or (walkers.has("busker") and _line().has_point(walkers.busker))
		if escort.is_queued_for_deletion():
			seen.gone_seen = shows.call(Shipped.rows().by_id(ParkCordon.OFFICER_ROW),
					escort.global_position)
	# The gap closes after the escort is gone, so the cordon is ticked on until it does.
	_run_until_closed(happenings, her, shows)
	t.check(seen.steps > 0 and seen.through_tape == 0,
			"neither the busker nor his escort steps across tape that is up (%d of %d steps)"
			% [seen.through_tape, seen.steps])
	t.check(seen.off_ground == 0, "or onto ground nobody walks (%d)" % seen.off_ground)
	t.check(seen.escort_ahead == 0,
			"the officer walks out behind the busker, never out of the park ahead of him (%d frames)"
			% seen.escort_ahead)
	var crossed: Vector2 = seen.crossed_at
	t.check(crossed != Vector2.INF
			and crossed.distance_to(cordon.last_gap) <= Tuning.TILE_SIZE * 1.5,
			"the busker leaves the park through the last gap (%.0fpx from it)"
			% crossed.distance_to(cordon.last_gap))
	t.check(seen.busker_left, "and is gone")
	t.check(cordon.is_closed() and not seen.closed_with_them_inside,
			"the gap closes only once they are both out of it")
	t.check(escort.is_queued_for_deletion() and not seen.gone_seen,
			"and the officer is gone where she cannot see him (%.1fs)" % waited)
	_end(fixture)

## **The park's own people get up and walk out ahead of the tape** (the figures every park
## has, `ParkFigure`, stood on the city's parks before the touch): nobody vanishes in her view, since
## whoever she can see is replaced in the same tick by a walker standing where they stood, and a
## walker is gone only where she cannot see it; whoever she cannot see is gone at once. Nobody walks
## through tape that is up or over a bench, everyone crosses the line within the last gap, and the gap closes only
## once none of them is inside it. On the suite's city the park is small and everyone is out long
## before the close, so the gap's wait for them is held by the four-block park's case below.
func _test_the_parks_own_people_get_up_and_walk_out_ahead_of_the_tape(t: TestRunner) -> void:
	_the_parks_own_people_walk_out(t, 0, 1.0)

## **Nobody is walked out before they may get up** (`ParkFigure.gets_up_in()`, which a child on a swing puts off until the seat
## hangs low): the one person of a park, in her view, is still where they were until the moment they give, and gets up then. The
## park is drawn on streets in a bare world, with no city, no day and no events handed in.
func _test_who_may_not_get_up_yet_is_waited_for(t: TestRunner) -> void:
	var map := _a_swing_park()
	var park := CityGenerator.swing_park(map)
	var at := CordonInTheWorld.park_ground(map, park).get_center()
	var library := AtlasLibrary.new()
	var person := SlowToGetUp.new()
	person.dress(library, ParkPeople.Placed.new(at, Color.WHITE,
			ParkPersonLook.new(ParkPeople.Pose.STANDING, ParkPersonLook.GROWN_UPS[0], ParkPersonLook.SOUTH), 7))
	var world := WorldWithOnePerson.new(person)
	t.add_child(world)
	world.add_child(person)
	var navigator := Navigator.new(map)
	var view := VisibleView.new()
	view.look(Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
	var siting := SpawnSiting.new(map, navigator, func() -> VisibleView: return view)
	var cordon := ParkCordon.new(Shipped.rows(), map, navigator, null, world, library, park, siting)
	var waited := 0.0
	while waited < KEPT_SEATED + 1.0 and not person.is_gone():
		cordon.tick(STEP, Vector2.INF)
		waited += STEP
	t.check(person.is_gone() and absf(waited - KEPT_SEATED) <= STEP * 2.0,
			"they get up when they may, %.1fs on, and not before (%.2fs)" % [KEPT_SEATED, waited])
	cordon.clear()
	world.free()

## **On a four-block park the last gap waits for the park's people** (`FOUR_BLOCK_PARK_BLOCK`): some
## two dozen people, all of them in a view widened to take in the whole park (`WHOLE_PARK_VIEW`, a
## stand-in: no view the game shows takes in a four-block park), get up
## `ParkCordon.PARK_PEOPLE_STAGGER` apart and
## walk out across a park 22 tiles wide at `ParkCordon.PARK_CLOSING_LEAVE_SPEED`, so the last of
## them are still inside when every other stretch of the edge is taped. The gap stays open until
## none of them is inside, which the same checks as the small park's hold here, and nobody is shut
## in or crosses tape that is up.
func _test_on_a_four_block_park_the_last_gap_waits_for_the_parks_people(t: TestRunner) -> void:
	_four_blocks = true
	_the_parks_own_people_walk_out(t, 20, WHOLE_PARK_VIEW)
	_four_blocks = false

## The park's own people stood on the city's parks, the swing touched, and the cordon ticked with her
## at the swing until it has closed and every walker is gone, checking each tick what the cases
## above say. `at_least` is how many people the swing's park holds at the least, so a case about a
## large park fails rather than passes on a small one.
func _the_parks_own_people_walk_out(t: TestRunner, at_least: int, view_scale: float) -> void:
	var fixture := _at_the_swing(t, func() -> void:
		var none: Array[Rect2i] = []
		_city.people_the_parks(none))
	var happenings: ResistanceHappenings = fixture.happenings
	var park: Vector2i = fixture.park
	var area := _city.map().tile_rect_to_world(ClosurePlanner.calm_area_rect(_city.map(), park))
	var standing := _city.park_people_within(area)
	t.check(not standing.is_empty() and standing.size() >= at_least,
			"the swing's park has people in it (%d, at least %d)"
			% [standing.size(), at_least])
	var her := [fixture.swing]
	var shows := _camera_on(her, view_scale)
	var officer := Shipped.rows().by_id(ParkCordon.OFFICER_ROW)
	var benches := _city.map().park_furniture(park).benches()
	# The bench each walker got up from, until they are off it.
	var own := {}
	var seen := {"vanished": 0, "gone_in_view": 0, "through_tape": 0, "crossed_wide": 0, "sat": 0, "over_a_bench": 0,
			"walked": 0, "closed_with_them_inside": false, "closed_at": -1.0}
	var last := {}
	var waited := 0.0
	var cordon: ParkCordon = null
	while waited < PATIENCE:
		var there := standing.filter(func(figure: ParkFigure) -> bool: return not figure.is_gone())
		var was_closed := cordon != null and cordon.is_closed()
		_tick(happenings, her[0], shows.is_valid(), view_scale)
		cordon = happenings.cordon
		waited += STEP
		var walkers: Array[ParkLeaver] = []
		for node in _city.find_children("*", "ParkLeaver", true, false):
			var walker := node as ParkLeaver
			if not walker.is_queued_for_deletion():
				walkers.append(walker)
		for figure: ParkFigure in there:
			if figure.is_gone() and shows.call(officer, figure.position) \
					and not walkers.any(func(walker: ParkLeaver) -> bool:
						return walker.position.distance_to(figure.position) < 1.0):
				seen.vanished += 1
		# Where a walker is let go is where it stood in the tick that let it go: still in the tree,
		# queued for deletion, until the frame ends.
		for walker: ParkLeaver in last:
			if walkers.has(walker):
				continue
			var let_go_at: Vector2 = walker.position if is_instance_valid(walker) else last[walker]
			if shows.call(officer, let_go_at):
				seen.gone_in_view += 1
		var now := {}
		for walker in walkers:
			now[walker] = walker.position
			if last.has(walker):
				var before: Vector2 = last[walker]
				if CordonInTheWorld.is_across_tape(_city, before, walker.position):
					seen.through_tape += 1
				if _line().has_point(before) and not _line().has_point(walker.position) \
						and walker.position.distance_to(cordon.last_gap) > Tuning.TILE_SIZE * 1.5:
					seen.crossed_wide += 1
			else:
				seen.walked += 1
				for bench in benches:
					if bench.foot().has_point(walker.position):
						own[walker] = bench
						seen.sat += 1
			for bench in benches:
				if not bench.foot().has_point(walker.position):
					if own.get(walker) == bench:
						own.erase(walker)
						# Off it by its back, where the back rest stands.
						seen.over_a_bench += int((walker.position - bench.foot().get_center()).dot(ParkSeat.FACES[bench.way()]) < 0.0)
				elif own.get(walker) != bench:
					seen.over_a_bench += 1
		last = now
		if not was_closed and cordon != null and cordon.is_closed():
			seen.closed_at = waited
			seen.closed_with_them_inside = walkers.any(func(walker: ParkLeaver) -> bool:
					return _line().has_point(walker.position)) \
					or standing.any(func(figure: ParkFigure) -> bool:
						return not figure.is_gone() and _line().has_point(figure.position))
		if cordon != null and cordon.is_closed() and walkers.is_empty():
			break
	t.check(seen.walked > 0, "someone she can see gets up and walks out (%d)" % seen.walked)
	t.check(standing.all(func(figure: ParkFigure) -> bool: return figure.is_gone()),
			"and nobody of the park's people is left standing in it")
	t.check(seen.vanished == 0, "nobody vanishes in her view as they get up (%d)" % seen.vanished)
	t.check(seen.gone_in_view == 0, "nor once they are walking (%d)" % seen.gone_in_view)
	t.check(seen.sat > 0 and seen.over_a_bench == 0,
			"whoever sat gets up by the front of their bench, and nobody walks over another (%d sat, %d steps)" % [seen.sat, seen.over_a_bench])
	t.check(seen.through_tape == 0, "nobody walks through tape that is up (%d)" % seen.through_tape)
	t.check(seen.crossed_wide == 0, "everyone leaves the park through the last gap (%d did not)"
			% seen.crossed_wide)
	t.check(cordon != null and cordon.is_closed() and not seen.closed_with_them_inside,
			"and the gap closes only once they are all out of it (closed at %.1fs)" % seen.closed_at)
	_end(fixture)

## Where the suite's people stand: the park's north-west, or, on a park that puts that corner out of
## her reach, as near it as stays within `PERSON_REACH` of the swing. A person she could not be
## watching is gone the moment he is sent off (`EventDeparture.leave()`: gone once she could not be
## watching), so a corner past `Tuning.OUT_OF_SIGHT` of the swing, which the largest parks have,
## would have the checks about his walk out run on someone who never walks.
func _person_spot(far_from_the_swing := false) -> Vector2:
	var park := CityGenerator.swing_park(_city.map())
	var area := _city.map().tile_rect_to_world(ClosurePlanner.calm_area_rect(_city.map(), park))
	var spot := area.position + area.size * Vector2(0.25, 0.3)
	if far_from_the_swing:
		# The last gap is the edge nearest her, so the park's far corner is the place a slow walker
		# is still well short of it when the rest of the edge is taped.
		var inside := area.grow(-Tuning.TILE_SIZE * 1.5)
		var corners := [inside.position, inside.position + Vector2(inside.size.x, 0.0),
				inside.position + Vector2(0.0, inside.size.y), inside.end]
		spot = corners[0]
		for corner: Vector2 in corners:
			if corner.distance_to(_swing_now) > spot.distance_to(_swing_now):
				spot = corner
	var away := spot.distance_to(_swing_now)
	if away > PERSON_REACH:
		spot = _swing_now.lerp(spot, PERSON_REACH / away)
	return spot

## The suite's busker, standing in the park when the cordon starts (`_person_spot()`, at the park's
## far corner where `far_from_the_swing`). Given a `pace`, he
## is made from a copy of his row that leaves at that pace, since a busker has none of his own:
## the row is handed to his behaviours as he is set up, so a departure of his own
## (`_set_off_on_their_own()`) walks at it.
func _busker_in_the_park(pace := 0.0, far_from_the_swing := false) -> EventInstance:
	var row := Shipped.rows().by_id("busker")
	if pace > 0.0:
		var walking := row.redraft()
		walking.leaves_at(pace)
		row = walking.build()
	return RunCity.events(_city).spawn_extra(row, _person_spot(far_from_the_swing))

## **Spends the rows the day's units drew within twice `Tuning.OUT_OF_SIGHT` of `person`**
## (`EventDef.is_drawn_by_units()`), the units there drawn first so none draws a row there later,
## and gives their bodies back to the map (`CityMap.release_obstruction()`), as taking a plan out
## of the day does (`EventStreaming.take_away_the_unseen_within()`). The walk-out check's time
## bound (the view box's two half extents over his pace) is the walk of one turn on bare ground; a
## stall or a street musician a unit's draw happened to stand on his way makes him bend round it
## and adds a detour the bound does not allow. The check is about the way he plans out of her
## sight, so what the units drew round it is cleared and the day's luck does not move it. The
## ground the day always gives him stays: the region wall and its door, the seals, the playground.
func _clear_the_drawn_rows_round(person: EventInstance) -> void:
	var day := ResistanceSteps.swing_day()
	var beside := ResistanceSteps.guarded_row_on(day)
	RunCity.events(_city).draw_the_ground_round(person.global_position, Tuning.OUT_OF_SIGHT * 2.0)
	for plan in RunCity.events(_city).plans():
		if plan.is_placed() and plan.row().is_drawn_by_units(day, beside) \
				and plan.placed_at().distance_to(person.global_position) < Tuning.OUT_OF_SIGHT * 2.0:
			plan.spend()
			_city.map().release_obstruction(plan.get_instance_id())

## **A person walked out never ends in her view** *("Nothing vanishes while you are looking at
## it": the end of an event is a departure, not a deletion)*. The way out ends out of sight of where
## she stood at the touch, and it is her way out too: she walks it at `Tuning.WALK_SPEED`, setting
## off 4s and then 8s after he is sent off down it (read off him, `EventInstance.way_left()`, as his escort reads it), and stops where it ends. The busker walked out down it is
## seen to go on past her, and is gone only where the camera on her cannot see him. **And he walks
## on at his pace while she can see him**, never standing at a wall or the city's edge: once the
## way is walked he is in her view no longer than walking out of the view box square to its sides
## takes at `ParkCordon.PARK_CLOSING_LEAVE_SPEED`, never slower than half that pace in it, and never
## across tape that is up.
func _test_a_person_walked_out_never_ends_in_her_view(t: TestRunner) -> void:
	for set_off: float in [4.0, 8.0]:
		var person: Array = [null]
		var fixture := _at_the_swing(t, func() -> void: person[0] = _busker_in_the_park())
		var happenings: ResistanceHappenings = fixture.happenings
		var busker: EventInstance = person[0]
		_clear_the_drawn_rows_round(busker)
		var her := [fixture.swing]
		var shows := _camera_on(her)
		_tick(happenings, her[0], shows.is_valid())
		var way := PackedVector2Array()
		var sent_off_at := -1.0
		var clock := STEP
		var last := busker.global_position
		var ended_in_view := false
		var walked := false
		var in_view_after := 0.0
		var slow_in_view := 0.0
		var through_tape := 0
		var was_leaving := false
		while clock < PATIENCE * 2.0 and not busker.is_gone():
			if sent_off_at < 0.0 and not busker.is_gone() and busker.way_left().size() >= 2:
				# A copy: the packed array it answers is the departure's own, shared, and her walk drops its points.
				way = busker.way_left().duplicate()
				sent_off_at = clock
			if sent_off_at >= 0.0 and clock >= sent_off_at + set_off and not way.is_empty():
				her[0] = (her[0] as Vector2).move_toward(way[0], Tuning.WALK_SPEED * STEP)
				if (her[0] as Vector2).distance_to(way[0]) < 0.5:
					way.remove_at(0)
			RunCity.events(_city).world.where_she_is().tell(her[0])
			busker.step(STEP)
			_tick(happenings, her[0], shows.is_valid())
			clock += STEP
			if CordonInTheWorld.is_across_tape(_city, last, busker.global_position):
				through_tape += 1
			if busker.is_gone():
				ended_in_view = shows.call(busker.row(), last)
			elif walked and shows.call(busker.row(), busker.global_position):
				in_view_after += STEP
				if last.distance_to(busker.global_position) \
						< ParkCordon.PARK_CLOSING_LEAVE_SPEED * STEP * 0.5:
					slow_in_view += STEP
			walked = walked or (busker.is_on_its_way_out() and busker.way_left().is_empty())
			was_leaving = was_leaving or busker.is_on_its_way_out()
			last = busker.global_position
		t.check(was_leaving and busker.is_gone(),
				"setting off %.0fs after he is sent off down the way out: the busker walked out "
				% set_off + "ahead of her is gone in the end (%.1fs)" % clock)
		t.check(not ended_in_view, "and not where she can see him (%.0fpx from her)"
				% last.distance_to(her[0]))
		var out_of_view := (Tuning.VIEW_HALF_EXTENT.x + Tuning.VIEW_HALF_EXTENT.y) \
				/ ParkCordon.PARK_CLOSING_LEAVE_SPEED
		t.check(in_view_after <= out_of_view,
				"once the way is walked he is in her view %.1fs, " % in_view_after
				+ "no longer than walking out of it takes (%.1fs)" % out_of_view)
		t.check(slow_in_view < 0.25,
				"and walks at his pace while in it, never standing at a wall (%.1fs slow)"
				% slow_in_view)
		t.check(through_tape == 0, "and never steps across tape that is up (%d steps)"
				% through_tape)
		_end(fixture)

## **The way out crosses the park's edge on ground the day has not shut.** A gap is two stretches
## wide, so ground outside it can reach home on one tile while the tile the way walks out across is
## shut (the day's seal, or its fence, standing on it): the person walked out meets the solid in the
## gap, drops his way and stands in her view for good. Every other edge tile's outside is shut here,
## so the nearest gap to her has a shut tile in front of it somewhere; the way that person is sent
## down crosses no shut tile, and he is gone where she cannot see him.
func _test_the_way_out_never_crosses_ground_the_day_shut_beside_the_gap(t: TestRunner) -> void:
	var shut: Array[Vector2i] = []
	var close := func() -> void:
		var park := CityGenerator.swing_park(_city.map())
		var walled: Array[Vector2i] = []
		for entry: Array in CordonInTheWorld.edge_tiles_to_tape(_city.map(), park):
			var edge: Vector2i = entry[0]
			var out := edge + (entry[1] as Vector2i)
			if (edge.x + edge.y) % 2 == 1 and not walled.has(out):
				walled.append(out)
		var closures: Array[RoadClosure] = _city.streets().closures().duplicate()
		closures.append(FakeClosure.new(walled))
		_city.map().close_streets(closures)
		shut.assign(walled)
	var person: Array = [null]
	var fixture := _at_the_swing(t, func() -> void: person[0] = _busker_in_the_park(), false, close)
	var happenings: ResistanceHappenings = fixture.happenings
	var busker: EventInstance = person[0]
	_clear_the_drawn_rows_round(busker)
	var her := [fixture.swing]
	var shows := _camera_on(her)
	_tick(happenings, her[0], shows.is_valid())
	var way := PackedVector2Array()
	var clock := STEP
	var through_shut := 0
	var ended_in_view := false
	var last := busker.global_position
	while clock < PATIENCE * 2.0 and not busker.is_gone():
		if way.is_empty() and busker.way_left().size() >= 2:
			way = busker.way_left().duplicate()
			var from := way[0]
			for point in way:
				var steps := maxi(1, ceili(from.distance_to(point) / (Tuning.TILE_SIZE * 0.25)))
				for i in range(1, steps + 1):
					if shut.has(_city.map().world_to_tile(from.lerp(point, float(i) / steps))):
						through_shut += 1
				from = point
		RunCity.events(_city).world.where_she_is().tell(her[0])
		busker.step(STEP)
		_tick(happenings, her[0], shows.is_valid())
		clock += STEP
		if busker.is_gone():
			ended_in_view = shows.call(busker.row(), last)
		last = busker.global_position
	t.check(not way.is_empty() and through_shut == 0,
			"the way he is sent down crosses no ground the day shut (%d samples on it)" % through_shut)
	t.check(busker.is_gone() and not ended_in_view,
			"and he is gone where she cannot see him (%.1fs, %.0fpx from her)"
			% [clock, last.distance_to(her[0])])
	_end(fixture)

## **Someone already leaving on their own is walked out through the gap too**, rather than straight
## away from her through the tape: once when they set off before the swing is touched, and once
## when they set off after it, before their escort has reached them.
func _test_someone_already_leaving_is_walked_out_through_the_gap(t: TestRunner) -> void:
	for after_the_touch: float in [-1.0, 0.5]:
		var person: Array = [null]
		var fixture := _at_the_swing(t, func() -> void:
			person[0] = _busker_in_the_park(ParkCordon.PARK_CLOSING_LEAVE_SPEED)
			if after_the_touch < 0.0:
				_set_off_on_their_own(person[0], _swing_now))
		var happenings: ResistanceHappenings = fixture.happenings
		var busker: EventInstance = person[0]
		var her := [fixture.swing]
		var shows := _camera_on(her)
		var clock := 0.0
		var crossed_at := Vector2.INF
		var through_tape := 0
		var last := busker.global_position
		var cordon: ParkCordon = null
		while clock < PATIENCE and is_instance_valid(busker) and not busker.is_gone():
			if after_the_touch >= 0.0 and clock >= after_the_touch and not busker.is_on_its_way_out():
				_set_off_on_their_own(busker, her[0])
			RunCity.events(_city).world.where_she_is().tell(her[0])
			busker.step(STEP)
			_tick(happenings, her[0], shows.is_valid())
			cordon = happenings.cordon
			clock += STEP
			var now := busker.global_position
			if CordonInTheWorld.is_across_tape(_city, last, now):
				through_tape += 1
			if _line().has_point(last) and not _line().has_point(now):
				crossed_at = now
			last = now
		var when := "already leaving at the touch" if after_the_touch < 0.0 \
				else "setting off %.1fs after it" % after_the_touch
		t.check(crossed_at != Vector2.INF
				and crossed_at.distance_to(cordon.last_gap) <= Tuning.TILE_SIZE * 1.5,
				"a busker %s leaves the park through the last gap (%.0fpx from it)"
				% [when, crossed_at.distance_to(cordon.last_gap)])
		t.check(through_tape == 0, "without walking through tape (%d)" % through_tape)
		_end(fixture)

## Sends `person` off on a departure of their own, straight away from `her`, at the pace their row
## leaves at (`_busker_in_the_park()` gives a busker one).
func _set_off_on_their_own(person: EventInstance, her: Vector2) -> void:
	RunCity.events(_city).world.where_she_is().tell(her)
	person.leave_for_a_completed_task()

## **An escort sent back out alone is let out before the gap shuts.** His person goes before he
## reaches them, so he turns back from inside the park; the last gap is not taped with him inside
## it, and he never walks through tape. *(How long the gap is held for him is not asked: at any pace
## the game gives him he is out of the park long before the tapers are round, so only the slow
## person below holds a gap the tapers owe.)*
func _test_an_escort_sent_back_alone_is_let_out_before_the_gap_shuts(t: TestRunner) -> void:
	var person: Array = [null]
	var fixture := _at_the_swing(t, func() -> void: person[0] = _busker_in_the_park())
	var happenings: ResistanceHappenings = fixture.happenings
	var busker: EventInstance = person[0]
	var her := [fixture.swing]
	var shows := _camera_on(her)
	_tick(happenings, her[0], shows.is_valid())
	var cordon := happenings.cordon
	# The two tapers are put in the world first; the third officer is the busker's escort.
	var figures := CordonInTheWorld.officers(_city)
	var escort: CordonOfficer = figures[2] if figures.size() == 3 else null
	var waited := 0.0
	while waited < PATIENCE and escort and not _line().grow(-Tuning.TILE_SIZE).has_point(
			escort.global_position):
		_tick(happenings, her[0], shows.is_valid())
		waited += STEP
	t.check(escort != null and _line().has_point(escort.global_position),
			"an escort is inside the park on his way to the busker (%.1fs)" % waited)
	if escort == null:
		_end(fixture)
		return
	RunCity.events(_city).retire(busker)
	var last := escort.global_position
	var through_tape := 0
	var inside_at_the_close := false
	while waited < PATIENCE * 2.0 and not cordon.is_closed():
		var was_closed := cordon.is_closed()
		_tick(happenings, her[0], shows.is_valid())
		waited += STEP
		var now := escort.global_position
		if CordonInTheWorld.is_across_tape(_city, last, now):
			through_tape += 1
		if not was_closed and cordon.is_closed():
			inside_at_the_close = _line().has_point(now)
		last = now
	t.check(cordon.is_closed() and not inside_at_the_close,
			"with the busker gone, the gap closes only once he is out of it")
	t.check(through_tape == 0, "and he never walks through tape (%d)" % through_tape)
	_end(fixture)

## **Someone already leaving on their own, with no escort, holds the last gap from across the
## park.** They walk out at a tenth of the cordon's leaving pace, so the tapers have the rest of the
## edge up and owe the gap its tape while they are still inside the line and farther from the
## stretch than a body reaches (`ParkCordon.WALKER_REACH`): nothing else keeps it down then, no
## escort's walk crosses it and no body is beside it. In those frames the gap stays untaped and the
## cordon open, and they leave through it without crossing tape.
func _test_a_slow_person_leaving_alone_holds_the_gap_from_across_the_park(t: TestRunner) -> void:
	var person: Array = [null]
	var fixture := _at_the_swing(t, func() -> void:
		person[0] = _busker_in_the_park(ParkCordon.PARK_CLOSING_LEAVE_SPEED / 10.0, true)
		_set_off_on_their_own(person[0], _swing_now))
	var happenings: ResistanceHappenings = fixture.happenings
	var busker: EventInstance = person[0]
	var her := [fixture.swing]
	var shows := _camera_on(her)
	var clock := 0.0
	var holding := 0
	var taped_on_them := 0
	var through_tape := 0
	var last := busker.global_position
	var cordon: ParkCordon = null
	var gap_tiles: Array[Vector2i] = []
	while clock < PATIENCE * 2.0 and is_instance_valid(busker) and not busker.is_gone():
		RunCity.events(_city).world.where_she_is().tell(her[0])
		busker.step(STEP)
		_tick(happenings, her[0], shows.is_valid())
		cordon = happenings.cordon
		if gap_tiles.is_empty():
			for stretch in cordon.gap:
				gap_tiles.append_array(stretch.tiles)
		clock += STEP
		var now := busker.global_position
		# The tapers owe the gap its tape once every other stretch that needs it is up; the gap is
		# taped when tape stands at the place it closes.
		if _line().grow(ParkCordon.WALKER_REACH).has_point(now) and not gap_tiles.is_empty() \
				and CordonInTheWorld.is_only_the_gap_open(_city.map(), fixture.park, gap_tiles):
			if cordon.last_gap.distance_to(now) > ParkCordon.WALKER_REACH + Tuning.TILE_SIZE:
				holding += 1
				if CordonInTheWorld.is_beside_tape(_city, cordon.last_gap, 4.0) or cordon.is_closed():
					taped_on_them += 1
		if CordonInTheWorld.is_across_tape(_city, last, now):
			through_tape += 1
		last = now
	t.check(holding > 0 and taped_on_them == 0,
			"the gap stays open while they are inside the line, away from it, and it is owed its "
			+ "tape (%d frames, %d with it taped or closed)" % [holding, taped_on_them])
	t.check(through_tape == 0, "and they never walk through tape (%d)" % through_tape)
	_end(fixture)

## The park stays requisitioned the next morning, and the cordon's nodes and obstructed tiles go
## with the day.
func _test_the_park_stays_taken_and_the_cordon_goes_with_the_day(t: TestRunner) -> void:
	var fixture := _at_the_swing(t)
	var happenings: ResistanceHappenings = fixture.happenings
	var her := [Vector2.INF]
	_run_until_closed(happenings, her, Callable())
	var tapes := CordonInTheWorld.tapes(_city)
	var tiles: Array[Vector2i] = []
	for entry: Array in CordonInTheWorld.edge_tiles_to_tape(_city.map(), fixture.park):
		tiles.append(entry[0])
	t.check(not tapes.is_empty(), "the cordon stands in the city")
	var day: int = fixture.day
	var state: CityState = fixture.state
	state.begin_day(_city.map().plans_by_block(), day + 1)
	t.check(state.purpose_of(_city.map().plans_by_block(), fixture.park)
			== GameEnums.BlockPurpose.REQUISITIONED, "the park stays taken")
	happenings.start_day(day + 1)
	var standing := 0
	for tape in tapes:
		if is_instance_valid(tape) and not tape.is_queued_for_deletion():
			standing += 1
	var still_obstructed := 0
	for tile in tiles:
		if _city.map().is_obstructed(tile):
			still_obstructed += 1
	t.check(standing == 0 and happenings.cordon == null,
			"and the next morning the cordon's tape is gone with the day (%d left)" % standing)
	t.check(still_obstructed == 0, "with every tile it obstructed given back (%d left)"
			% still_obstructed)
	_end(fixture)

## The ground outside the park is worked out as the day starts and made over as she comes near it, and
## the cordon is handed that ground, not one of its own: the happenings ask it under the day's
## obstruction at the dawn, again only once she is within reach of the park and a unit's draw has shut
## more ground since, and the cordon's first tick asks the same ground under the same obstruction.
func _test_the_ground_outside_the_park_is_worked_out_ahead_as_she_nears_it(t: TestRunner) -> void:
	var made: Array[RecordingParkGround] = []
	var fixture := _at_the_swing(t, Callable(), false, Callable(),
			func(map: CityMap) -> ParkCordonGround:
				made.append(RecordingParkGround.new(map))
				return made[0], false)
	var ground := made[0]
	var happenings: ResistanceHappenings = fixture.happenings
	var park_rect := ClosurePlanner.calm_area_rect(_city.map(), fixture.park)
	var park := _city.map().tile_rect_to_world(park_rect)
	t.check(ground.rects.size() == 1 and ground.rects[0] == park_rect,
			"it is worked out for the park's own ground as the day starts (%d asks)"
			% ground.rects.size())
	var blocked: Dictionary = ResistanceReads.day_reachability(_city)[1]
	t.check(ground.obstructions.size() == 1 and ground.obstructions[0] == blocked,
			"under the obstruction the dawn left")
	var far := park.get_center() + Vector2(ResistanceHappenings.PARK_GROUND_AHEAD * 4.0, 0.0)
	var near := park.position - Vector2(ResistanceHappenings.PARK_GROUND_AHEAD * 0.5, 0.0)
	_tick(happenings, far)
	_tick(happenings, near)
	_tick(happenings, near)
	t.check(ground.rects.size() == 1,
			"nothing is asked again while no unit's draw has shut more ground (%d asks)"
			% ground.rects.size())
	var reach: DayReach = RunCity.events(_city).walk_events().reach()
	var plan := EventPlan.new(Shipped.rows().by_id("barricade"), fixture.swing)
	reach.shut_more([plan] as Array[EventPlan])
	_tick(happenings, far)
	t.check(ground.rects.size() == 1, "nor is it while she is far from the park, whatever was drawn")
	_tick(happenings, near)
	blocked = reach.shut()
	t.check(ground.rects.size() == 2 and ground.rects[1] == park_rect
			and ground.obstructions[1] == blocked and blocked.size() > ground.obstructions[0].size(),
			"it is made over once she is near, under the ground the draw shut as well (%d asks, %d against %d tiles)"
			% [ground.rects.size(), blocked.size(), ground.obstructions[0].size()])
	_tick(happenings, near)
	t.check(ground.rects.size() == 2, "and not again until another draw shuts more")
	happenings.take_the_park(blocked)
	_tick(happenings, fixture.swing)
	var last := ground.rects.size() - 1
	t.check(last >= 2 and ground.rects[last] == park_rect and ground.obstructions[last] == blocked,
			"and the cordon's first tick asks that ground for the same park and obstruction")
	var asks := ground.rects.size()
	_tick(happenings, fixture.swing)
	t.check(ground.rects.size() == asks, "once the park is taken nothing is worked out ahead")
	_end(fixture)
