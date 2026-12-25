extends RefCounted
## What the `TelemetryObserver` notes of a walk, read off a recording run log
## (`tests/recording_log.gd`) and not off a file: the escape's sections, a stuck walk, the trail
## and the events she met, and the frame line.
##
## The observer is handed the log it writes into (`TelemetryObserver.new(run_log)`), so every case
## here hands it the recording fake and asserts the lines it was handed, in the fake's shape
## (`"<clock> <kind> <text>"`). How the real log lays a line out on disk, and the pictures it
## writes, are `tests/test_telemetry.gd`'s. The observer is the one object under test, with real
## frames passing so its per-frame watchers run as they do in play.
##
## **The player and the baby are built bare** (`Stroller.new()`, `Baby.new()`) and not faked: the
## observer is typed against those classes and has no narrower interface to hand a fake, and what
## it reads off them (a position, a velocity, the meters) is state a case sets on the real node, as
## the game does. **The day's clock is the real one**, which a case runs with `start()` and `tick()`; the case that
## reads how a day ended hands it the shared fake clock (`tests/ended_clock.gd`) instead, answering what
## ended the day (the loss's sentence, the way out) as the case sets it, since walking the clock's
## losing paths is its own suite's job. The
## event source it watches is a stand-in where a case needs one (`StandInSource`, holding one plain
## `EventInstance` set up with a catalogue row), since the observer asks it only for
## `instances()` and its event sources, which answer nothing there.
##
## **No case builds a real `City`**: the observer is handed the run and the clock (`setup()`), and
## per walk the map she walks, its events, her and the baby, and in a city the city's map, today's
## streets and the crowd's sources (`watch()`), and the cases hand it a
## `RunState`, a map, a `StandInEvents` (a `FakeEventManager` that answers a day's plans and their
## live instances as the case sets them), a `DayStreets` of no day (`DayStreets.new()`, which holds
## a null tree and no closures as a day with none does) and the base `ExcitementSources`, which
## answers nothing. A map is a
## hand-drawn one (`StreetMap.full()`) for a case that needs only streets under her feet, and a
## generated one (`CityMapCache.of()`, a copy of a city built once per process, no `City` node) for
## the case that plans a day from it and the case that walks it across roads and calm ground.
##
## **The screen-edge badges are a stand-in** where a case hands them (`StandInBadges`, an `EdgeBadges`
## answering the list the case sets, in the shape the badge model answers), since the badges are the
## edge's own decision and `tests/test_badge_model.gd` tests it; every other case hands none, the base
## with no badges up.
##
## The case that plans a day beside the observer
## (`_test_the_trail_and_the_met_events_scan_do_not_touch_gameplay`) is a combined suite for a
## stated reason: it pins a guarantee between the observer and the planner, that four hundred frames
## of the observer's watchers leave the map a later day is planned from as it was, so that day plans
## identically. Only the planner's input can show it, so that case plans a day over a generated map
## (a hand-drawn one has no calm ground or home for a day to plan on); the observer is handed no
## random stream, so it has none to disturb.
##
## **The case that holds the run log's arrivals beside the day clock's**
## (`_test_the_log_and_the_day_clock_tell_the_same_arrivals`) is a combined suite for a stated reason: the
## run log's `cross` and `calm` lines (the observer's) and `EventBus.road_entered` and
## `calm_ground_entered` (the real day clock's, for GoatCounter) are one moment derived in two places
## that cannot be one object (the observer is in the tree only while a run is traced, the day clock
## always), so a guarantee between the two is all that keeps them from drifting. The clock the rig
## already holds is the real one for it, and the map is a generated one for a walk across roads,
## crossings and calm ground.

const PlanSignature := preload("res://tests/plan_signature.gd")
const CityMapCache := preload("res://tests/city_map_cache.gd")
const RecordingLog := preload("res://tests/recording_log.gd")
const EndedClock := preload("res://tests/ended_clock.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
## The seed of the run the observer is handed, a run of the test's own.
const RUN_SEED := 2
## The seed of the generated city the one planning case runs on.
const CITY_SEED := 4242
## How many frames the arrivals walk takes, a tile each.
const WALK_FRAMES := 400

## One observer in the tree watching a running day clock, with the player, the baby and the clock
## it is handed (`setup()`), and the world it is watching (`watch()`): a day's city (`day` given),
## the escape's building on `map`, or with neither a city of streets the rig makes itself, which
## keeps a trail as every city does. A test places the player, lets time pass
## through `frame()`, which moves the day's clock on and waits for a real frame — the observer
## mirrors that clock into the run log's as every real frame does — and reads the run log or the
## observer's own queries. The observer writes into the recording log it is handed (`_fresh_log()`); the
## test opens that log and its day itself.
class Rig extends RefCounted:
	const LENGTH := 180.0
	## How much of the day each real frame stands for: a tenth of a second, so a two-second hold is
	## twenty frames and not a hundred and twenty.
	const STEP := 0.1
	var observer: TelemetryObserver
	var player := Stroller.new()
	var baby := Baby.new()
	var clock := DayController.new()
	var tree: SceneTree
	var elapsed := 0.0
	## The city of streets the rig made itself, handed neither a map nor a day; freed with it.
	var _own_day: WatchedDayParts

	func _init(parent: Node, run_log: Telemetry, map: WorldMap = null, day: WatchedDayParts = null,
			spikes := false, badges: EdgeBadges = null) -> void:
		observer = TelemetryObserver.new(run_log)
		baby.use_bus(EventBus)
		tree = parent.get_tree()
		if day == null and map == null:
			_own_day = WatchedDayParts.new(StreetMap.full())
			day = _own_day
		if day != null:
			observer.setup(day.run, clock, null, spikes, badges)
			observer.watch(day.map, day.events, player, baby, day.map, day.streets, day.crowd, "")
		else:
			observer.setup(null, clock, null, spikes, badges)
			observer.watch(map, null, player, baby, null, null, null, "the building")
		parent.add_child(observer)
		clock.start(LENGTH)

	## Lets `seconds` of the day pass in one real frame.
	func frame(seconds := STEP) -> void:
		elapsed += seconds
		clock.tick(seconds)
		await tree.process_frame

	func free_all() -> void:
		for node: Node in [observer, player, baby, clock]:
			node.free()
		if _own_day:
			_own_day.free_all()

## What a day's observer is handed besides her, the baby and the clock: the run, the city's map, the
## day's events, today's streets and the crowd's sources, each a plain value or a stand-in.
class WatchedDayParts extends RefCounted:
	var run := RunState.new()
	var map: CityMap
	var events := StandInEvents.new()
	var streets := DayStreets.new()
	var crowd := ExcitementSources.new()

	func _init(a_map: CityMap) -> void:
		run.start_run(RUN_SEED)
		map = a_map

	## Frees the stand-in events and every instance a case set up on them.
	func free_all() -> void:
		for instance in events.made:
			if is_instance_valid(instance):
				instance.free()
		events.free()

## A day's events as the observer asks them (`plans()` and `instances()`): the plans a case sets,
## each placed with its instance live where the case put it. The base fake answers nothing else,
## and the real manager's streaming, which makes a plan live, is `tests/test_event_manager.gd`'s.
class StandInEvents extends FakeEventManager:
	var placed: Array[EventPlan] = []
	## The instance of each plan placed, which `free_all()` frees.
	var made: Array[EventInstance] = []

	## A plan of `row` placed at `at`, its instance live there.
	func place(row: String, at: Vector2) -> EventPlan:
		var plan := EventPlan.new(Shipped.rows().by_id(row), at)
		var instance := EventInstance.new()
		instance.setup(plan.row(), at)
		plan.enter_the_world(instance.standing())
		made.append(instance)
		placed.append(plan)
		return plan

	## Overrides FakeEventManager.plans.
	func plans() -> Array[EventPlan]:
		return placed

	## Overrides FakeEventManager.instances.
	func instances() -> Array[EventInstance]:
		return made

## The recording log the case in hand writes into, made by `_fresh_log()` so no case reads another's
## lines. Freed with the suite.
var _log: CountingLog
var _made: Array[CountingLog] = []

## The recording log, counting how often the observer restarts a section's clock through
## `restart_section_clock()`, which also restarts the real log's snapshot schedule, as against
## `set_clock(0.0)`, which moves the clock alone.
class CountingLog extends RecordingLog:
	var restarts := 0

	## Overrides recording_log.restart_section_clock.
	func restart_section_clock() -> void:
		restarts += 1
		super()

## The lines of `kind`, by the kind field the log keeps them in (`"<clock> <kind> <text>"`), so a
## word in a line's text is never taken for its kind.
func _lines_of(kind: String) -> Array[String]:
	var found: Array[String] = []
	for line in _log.lines:
		if line.get_slice(" ", 1) == kind:
			found.append(line)
	return found

## The event source of a building with one live event, as `EventManager` answers the observer.
class StandInSource extends FakeEventManager:
	var live: Array[EventInstance] = []

	## Overrides FakeEventManager.instances.
	func instances() -> Array[EventInstance]:
		return live

## The screen-edge badges as the observer reads them (`announcing()`): the list a case sets, each
## entry the badge value the badge model answers for a badge that is up.
class StandInBadges extends EdgeBadges:
	var up: Array[EdgeBadges.Badge] = []

	## Overrides EdgeBadges.announcing.
	func announcing() -> Array[EdgeBadges.Badge]:
		return up

func run(t: TestRunner) -> void:
	await _test_the_escape_is_in_the_run_log_as_a_day_is(t)
	_test_a_retried_section_restarts_the_clock(t)
	await _test_a_stuck_player_is_logged_once(t)
	await _test_a_free_walk_is_never_logged_as_blocked(t)
	await _test_idling_with_no_input_is_never_logged_as_blocked(t)
	await _test_a_capture_is_never_logged_as_blocked(t)
	await _test_the_trail_is_sampled_by_distance_not_by_frame(t)
	await _test_the_trail_carries_whether_she_was_running(t)
	await _test_a_lost_day_restarts_the_trail(t)
	await _test_met_means_entering_the_outer_radius_not_merely_being_streamed_in(t)
	await _test_the_trail_and_the_met_events_scan_do_not_touch_gameplay(t)
	await _test_the_observer_watches_its_frames_on_real_frames(t)
	await _test_the_turn_lines_follow_the_tick_and_not_the_frame(t)
	await _test_a_badge_it_is_handed_is_written_as_it_goes_up_and_comes_down(t)
	await _test_the_log_names_the_patrol_for_its_mark(t)
	await _test_the_man_out_for_a_passer_by_is_not_written_as_a_chase(t)
	await _test_the_log_and_the_day_clock_tell_the_same_arrivals(t)
	for made in _made:
		made.free()

## Makes a recording log and makes it the one the next case writes into.
func _fresh_log() -> void:
	_log = CountingLog.new()
	_made.append(_log)

## A retried section's clock starts at zero, and it gets there through the log's
## `restart_section_clock()`, which clears the automatic-snapshot schedule the real log keeps
## (`tests/test_telemetry.gd` asserts what that call does to the schedule).
func _test_a_retried_section_restarts_the_clock(t: TestRunner) -> void:
	_fresh_log()
	var player := Stroller.new()
	var baby := Baby.new()
	baby.use_bus(EventBus)
	var clock := DayController.new()
	var observer := TelemetryObserver.new(_log)
	observer.setup(null, clock, null, false)
	observer.watch(WorldMap.open_ground(), null, player, baby, null, null, null, "the building")
	_log.begin_run(0)
	_log.begin_section(DaySpec.BUILDING_DAY, "Escape the building", 4242, 180.0)
	_log.set_clock(45.0)
	observer.start(true)
	t.check(_log.restarts == 1,
			"a retry puts the clock back through restart_section_clock(), which restarts the "
			+ "snapshot schedule with it, and not through set_clock(0.0) (%d calls)" % _log.restarts)
	t.check(_log.clock() == 0.0, "a retry's clock starts over at zero, as it always did")
	t.check(_log.lines[-1].begins_with("0.0 start restarted"),
			"and the start line says it began again, timed from its own start (got '%s')"
			% _log.lines[-1])
	observer.free()
	clock.free()
	baby.free()
	player.free()

## A point on the first sidewalk tile of `map`, where she can stand for a case that needs only a
## street under her feet.
func _on_a_sidewalk(map: CityMap) -> Vector2:
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if map.tile_at(Vector2i(x, y)) == GameEnums.TileType.SIDEWALK:
				return map.tile_to_world(Vector2i(x, y))
	return Vector2.ZERO

## *"The escape shouldn't behave any different than the rest of the game."* Both sections are
## watched by the day's own observer, handed the day's clock and told which world she is in — so
## this drives the calls the run session makes, in its order, against a building of one masked man
## (a plain `EventInstance` set up with the catalogue's `masked_pursuer` row, as the real building's
## answers: waiting, not telegraphing, warning by radius) and a city of streets only: a section entered, a frame of every watcher, the masked man met, the section lost through
## the day's own `day_finished()`, the same section again, then the city entered and left by the
## tunnel. What a day writes that a section has nothing to say about — the corridor, the chalk
## mark — must stay silent rather than crash.
func _test_the_escape_is_in_the_run_log_as_a_day_is(t: TestRunner) -> void:
	var start := Vector2(100.0, 100.0)
	var man := EventInstance.new()
	man.setup(Shipped.rows().by_id("masked_pursuer"), start + Vector2(0.0, -200.0))
	var events := StandInSource.new()
	events.live.append(man)
	var player := Stroller.new()
	player.reset_at(start, Vector2.UP)
	var baby := Baby.new()
	baby.use_bus(EventBus)
	var clock := EndedClock.new()
	_fresh_log()
	# The run the escape's city stands in, handed to the observer as the session hands it the boot's.
	var day := WatchedDayParts.new(StreetMap.full())
	var observer := TelemetryObserver.new(_log)
	observer.setup(day.run, clock, null, false)
	t.add_child(observer)

	_log.begin_run(0)
	_log.begin_section(DaySpec.BUILDING_DAY, "Escape the building", 4242, 180.0)
	observer.watch(CityMap.new(Lattices.game()), events, player, baby, null, null, null, "the building")
	observer.start(false)
	clock.start(180.0)
	# One frame of every watcher a day runs, in a building with no map, no corridor, no crowd and
	# no resistance: the ones with nothing to ask have to say nothing rather than fail.
	await t.get_tree().process_frame
	player.global_position = man.global_position + Vector2(man.heard_within() * 0.5, 0.0)
	clock.tick(12.5)
	await t.get_tree().process_frame
	clock.says = "They were on the stairs."
	observer.day_finished(GameEnums.DayResult.LOST_HARD_FAIL, "masked-pursuer")
	player.global_position = start
	observer.start(true)

	player.global_position = _on_a_sidewalk(day.map)
	observer.watch(day.map, day.events, player, baby, day.map, day.streets, day.crowd, "the city")
	observer.start(false)
	clock.start(180.0)
	await t.get_tree().process_frame
	_log.set_clock(40.0)
	clock.tick(40.0)
	clock.way_out = CityExit.Kind.TUNNEL
	observer.day_finished(GameEnums.DayResult.WON)

	_log.end_run()
	var starts := _lines_of("start")
	var losts := _lines_of("lost")
	var lost := losts[0] if losts.size() == 1 else ""
	var nears := _lines_of("near")
	var near := nears[0] if not nears.is_empty() else ""
	var homes := _lines_of("home")
	var home := homes[0] if homes.size() == 1 else ""
	t.check(losts.size() == 1 and homes.size() == 1,
			"one lost line and one home line (%d, %d)" % [losts.size(), homes.size()])
	t.check(starts.size() == 3, "each section start writes a start line (%d)" % starts.size())
	if starts.size() == 3:
		t.check(starts[0].contains("entered the building at ("),
				"the building is entered at one of its own tiles (got '%s')" % starts[0])
		t.check(starts[1].begins_with("0.0 ") and starts[1].contains("restarted the building"),
				"a retry says so, timed from its own start (got '%s')" % starts[1])
		t.check(starts[2].contains("entered the city at ("),
				"and the city is entered the same way (got '%s')" % starts[2])
	t.check(near.contains("masked_pursuer"),
			"meeting the masked man is a near line, as meeting a dog is (got '%s')" % near)
	t.check(lost.begins_with("12.5 ")
			and lost.contains("lost_hard_fail in the building after 12.5s to masked-pursuer")
			and lost.contains("They were on the stairs.") and lost.contains("near: masked_pursuer"),
			"losing the section names the result, the section, the cause, the reason and what was "
			+ "near (got '%s')" % lost)
	t.check(lost.contains("exc ") and lost.contains("events "),
			"with the meter breakdown a day's losing line carries (got '%s')" % lost)
	t.check(home.contains("escaped by the tunnel, 140.0s to spare"),
			"and getting out is a home line with the way out and the margin (got '%s')" % home)
	t.check(_lines_of("path").is_empty() and _lines_of("contact").is_empty(),
			"no corridor and no chalk mark are written for a walk that has neither")

	observer.free()
	clock.free()
	baby.free()
	player.free()
	day.free_all()
	man.free()
	events.free()

## A bare observer in the tree on a running day clock, with a map of no streets for the tile in the
## sentence: `Rig.new(t, _log, CityMap.new(Lattices.game()))` hands the observer what `main` hands the escape's —
## the player, the baby, the day's clock and the world — and every test lets real frames pass.
## `CityMap.new(Lattices.game())` is a real map with nothing generated onto it — `world_to_tile` is arithmetic on
## `Tuning.TILE_SIZE` and asks the generator for nothing.
func _blocked_rig(t: TestRunner) -> Rig:
	_fresh_log()
	return Rig.new(t, _log, CityMap.new(Lattices.game()))

## Holds `action` for `hold` seconds of real frames — `Input.action_press`, the same call
## `src/dev/auto_screenshot.gd` uses for `--walk`, so this is the polled state `Stroller` itself
## reads and not a shortcut invented for the test. `here` is where she stands throughout, which is
## the rig's stand-in for a wall: displacement is exactly zero rather than merely small.
func _hold_against_a_wall(rig: Rig, action: String, here: Vector2, hold: float) -> void:
	rig.player.global_position = here
	Input.action_press(action)
	for i in int(round(hold / Rig.STEP)):
		await rig.frame()
	Input.action_release(action)

func _blocked_lines() -> Array[String]:
	return _lines_after_the_run("blocked")

## The lines of `kind` once the run is over.
func _lines_after_the_run(kind: String) -> Array[String]:
	_log.end_run()
	return _lines_of(kind)

## Held for a couple of seconds against a wall that never gives: one line, not one a frame, and
## it is not written until the hold has actually run past `BLOCKED_HOLD_TIME`.
func _test_a_stuck_player_is_logged_once(t: TestRunner) -> void:
	var rig := _blocked_rig(t)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, 180.0)

	await _hold_against_a_wall(rig, "move_right", Vector2(100.0, 100.0), 2.0)

	var blocked := _blocked_lines()
	t.check(blocked.size() == 1,
			"pressing into a wall for 2s writes exactly one blocked entry (got %d)"
			% blocked.size())
	if not blocked.is_empty():
		t.check(blocked[0].contains("90°"),
				"and it names the bearing pressed (got '%s')" % blocked[0])
	rig.free_all()

## The same held key, but she is actually covering ground — her position advances every frame by
## more than `TelemetryObserver.BLOCKED_DRIFT` before the hold ever reaches
## `TelemetryObserver.BLOCKED_HOLD_TIME`. A run this ordinary must never read as stuck.
func _test_a_free_walk_is_never_logged_as_blocked(t: TestRunner) -> void:
	var rig := _blocked_rig(t)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, 180.0)

	Input.action_press("move_right")
	var here := Vector2(100.0, 100.0)
	for i in int(round(3.0 / Rig.STEP)):
		here.x += Tuning.WALK_SPEED * Rig.STEP
		rig.player.global_position = here
		await rig.frame()
	Input.action_release("move_right")

	t.check(_blocked_lines().is_empty(), "walking freely for 3s is never logged as blocked")
	rig.free_all()

## `Stroller.is_idle()`, which the observer's idling watch reads, is the legitimate stand-still,
## and a different condition from this one on purpose: idling asks nothing about input at all, so a player who
## simply lets go of every key must never be told she is blocked.
func _test_idling_with_no_input_is_never_logged_as_blocked(t: TestRunner) -> void:
	var rig := _blocked_rig(t)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, 180.0)

	rig.player.global_position = Vector2(100.0, 100.0)
	for i in int(round(3.0 / Rig.STEP)):
		await rig.frame()

	t.check(_blocked_lines().is_empty(),
			"standing idle with no direction held is never logged as blocked")
	rig.free_all()

## M59's own interaction: `chatting_mother` locks input with `Stroller.detain()`, and a captured
## player may well be holding a key the whole way through it — which is exactly what
## the blocked watcher reads. Without the gate on `_player.is_detained()` a capture would write
## itself down twice: once as `chat`, by `EventManager`, and once as `blocked`, by the observer, for
## the same held key. And the gate has to let go the instant the capture ends, or a real stall
## picked up right after one hides behind a stale anchor.
func _test_a_capture_is_never_logged_as_blocked(t: TestRunner) -> void:
	var rig := _blocked_rig(t)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, 180.0)

	# A conversation running: holding a direction the whole way through it must never surface as
	# a stall, whatever `BLOCKED_HOLD_TIME` says.
	rig.player.detain(2.0)
	await _hold_against_a_wall(rig, "move_right", Vector2(100.0, 100.0), 2.5)

	# The capture is over — a Stroller out of the tree has no physics frames to count it down, so
	# she is put back where she stands the way `main` puts her back (`reset_at()` ends a detention)
	# — and the same held key against the same wall is a genuine stall again.
	var during := _lines_of("blocked").size()
	t.check(during == 0, "a held key through the capture itself writes no blocked entry (got %d)" % during)
	rig.player.reset_at(Vector2(100.0, 100.0))
	await _hold_against_a_wall(rig, "move_right", Vector2(100.0, 100.0), 1.5)

	var blocked := _blocked_lines()
	t.check(blocked.size() == 1,
			"the capture writes nothing, and a real stall right after it is still caught (got %d)"
			% blocked.size())
	rig.free_all()


## An observer on a running day clock with the player standing where a test places her. The trail
## is the observer's own record of the frames that passed, so the frames are real ones.
func _trail_rig(t: TestRunner) -> Rig:
	_fresh_log()
	return Rig.new(t, _log)

## Distance sampling, not frame sampling: many small steps inside one tile must leave the trail
## alone, and the first step to cross a tile of distance — however many frames it took — must add
## exactly one point.
func _test_the_trail_is_sampled_by_distance_not_by_frame(t: TestRunner) -> void:
	var rig := _trail_rig(t)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, 180.0)
	var here := Vector2(100.0, 100.0)

	rig.player.global_position = here
	await rig.frame()
	t.check(rig.observer.trail().size() == 1, "the very first sample always leaves a point")

	for i in 20:
		here.x += 1.0
		rig.player.global_position = here
		await rig.frame()
	t.check(rig.observer.trail().size() == 1,
			"twenty one-pixel steps inside a tile leave the trail at one point (got %d)"
			% rig.observer.trail().size())

	here.x += TelemetryObserver.TRAIL_SAMPLE_DISTANCE
	rig.player.global_position = here
	await rig.frame()
	t.check(rig.observer.trail().size() == 2,
			"crossing a tile of distance writes exactly one more point, however many frames it took")

	_log.end_run()
	rig.free_all()

## The third component of a sample is `Stroller.run_excess_ratio()` at the moment it was taken —
## 0.0 at a walk, above 0.0 the instant she is running faster than a walk — so the dusk map can
## colour a run stretch differently from a walked one without a second trail to keep in step.
func _test_the_trail_carries_whether_she_was_running(t: TestRunner) -> void:
	var rig := _trail_rig(t)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, 180.0)
	rig.player.velocity = Vector2.ZERO
	rig.player.global_position = Vector2.ZERO
	await rig.frame()
	t.check(rig.observer.trail()[0].z == 0.0, "a sample taken at a walk carries no run ratio")

	rig.player.velocity = Vector2(Tuning.RUN_SPEED, 0.0)
	rig.player.global_position = Vector2(TelemetryObserver.TRAIL_SAMPLE_DISTANCE, 0.0)
	await rig.frame()
	t.check(rig.observer.trail()[1].z > 0.0,
			"and a sample taken at a sprint carries its run_excess_ratio (got %.2f)"
			% rig.observer.trail()[1].z)

	_log.end_run()
	rig.free_all()

## `start()` resets everything else about yesterday, and the trail is no exception: a rewound
## day was not walked, so the picture of it must start from nothing rather than carrying the
## abandoned attempt's trail into the retry.
func _test_a_lost_day_restarts_the_trail(t: TestRunner) -> void:
	var day := WatchedDayParts.new(StreetMap.full())
	_fresh_log()
	var rig := Rig.new(t, _log, null, day)
	# Not added to the tree: a bare `Stroller.new()` has no `Camera2D` child, which only the scene
	# it is normally instanced from provides, and `start()` reads nothing that needs one.
	rig.player.reset_at(_on_a_sidewalk(day.map), Vector2.DOWN)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, 180.0)

	rig.observer.start(false)
	rig.player.global_position += Vector2(200.0, 0.0)
	await rig.frame()
	t.check(not rig.observer.trail().is_empty(), "the trail records a point during the day")

	rig.observer.start(false)
	t.check(rig.observer.trail().is_empty(),
			"a new day's start — including a rewound day's — starts the trail over from nothing")

	_log.end_run()
	rig.free_all()
	day.free_all()

## The dusk map's whole reason to exist: `has_been_in_the_world()` is true of a plan the moment
## `EventManager.stream_around` loads it at `Tuning.EVENT_STREAM_RADIUS` (900px), which is more
## than twice the reach (`def.heard_within()`, typically 150px) of a row that has not telegraphed
## anything yet. "Met" has to be the narrower, honest question — did the field that actually costs
## her something ever reach her — or a day that met eight of forty events would read as forty.
func _test_met_means_entering_the_outer_radius_not_merely_being_streamed_in(t: TestRunner) -> void:
	var day := WatchedDayParts.new(StreetMap.full())
	var at := _on_a_sidewalk(day.map)
	# A plan live where it was placed, as streaming leaves one that has not telegraphed: in the
	# world, with her still outside its reach.
	var plan := day.events.place("loudspeaker", at)

	_fresh_log()
	var rig := Rig.new(t, _log, null, day)
	_log.begin_run(0)
	_log.begin_day(3, 1, 1, 1, 180.0)

	rig.player.global_position = at + Vector2(plan.heard_within() + 200.0, 0.0)
	await rig.frame()
	t.check(not rig.observer.met_events().has(plan),
			"being streamed in is not being met — she has not come within the outer radius yet")

	rig.player.global_position = at + Vector2(plan.heard_within() - 10.0, 0.0)
	await rig.frame()
	t.check(rig.observer.met_events().has(plan),
			"entering the outer radius — the field she can actually feel — is what counts as met")

	_log.end_run()
	rig.free_all()
	day.free_all()

## `_test_tracing_a_day_does_not_change_it` is the invariant's own test, and it does not reach
## either of these two: it calls `EventScheduler.build_day` directly and never instantiates an
## observer at all, so it says nothing about the trail or the met-events watcher — the two
## per-frame watchers M66 added, both of which run every frame the observer is alive and both of
## which read live gameplay objects (the player's position; every event instance's
## `global_position`). Neither takes a `RandomNumberGenerator` — there is no `rng` parameter to
## consume from, unlike the hoisted-roll systems the invariant's comment warns about — and neither
## writes anywhere but the observer's own trail and met events. That is a claim about the
## code, and this is the test that would catch it being wrong: it drives both across four hundred
## real frames of a real day, with the log on, and requires the day after to plan exactly as it
## would have if the drive had never happened — the only way that can hold is if nothing either
## watcher did changed `map`, the one input the next day's plan reads here (the plan is made from
## a fresh random stream, so what the check pins is the map).
func _test_the_trail_and_the_met_events_scan_do_not_touch_gameplay(t: TestRunner) -> void:
	var map := CityMapCache.of(CITY_SEED)
	var day := WatchedDayParts.new(map)
	var at := map.doorstep_world_position()
	var plan := day.events.place("loudspeaker", at)

	# What day 4 plans, computed before the trail is ever walked.
	var quiet := PlanSignature.of(map, 4)

	_fresh_log()
	var rig := Rig.new(t, _log, null, day)
	rig.player.global_position = at + Vector2(plan.heard_within() + 200.0, 0.0)

	_log.begin_run(0)
	_log.begin_day(3, 1, 1, 1, 180.0)
	var here: Vector2 = rig.player.global_position
	var towards := (at - here).normalized()
	for i in 400:
		here += towards * TelemetryObserver.TRAIL_SAMPLE_DISTANCE
		rig.player.global_position = here
		await rig.frame()
	_log.end_run()

	t.check(rig.observer.trail().size() > 300,
			"the drive actually sampled the trail, not a vacuous pass (got %d points)"
			% rig.observer.trail().size())
	t.check(not rig.observer.met_events().is_empty(),
			"and walked close enough to mark the plan met, so the scan actually ran")

	var traced := PlanSignature.of(map, 4)
	t.check(quiet == traced, "four hundred frames of trail sampling and met-events scanning, "
			+ "with the log on, leave what day 4 plans untouched")

	rig.free_all()
	day.free_all()

## The run log's `cross` and `calm` lines are written on the very steps `EventBus.road_entered` and
## `calm_ground_entered` are emitted on (the day clock's own arrival check, for GoatCounter), over a
## walk of the generated city that steps onto roads, crossings and calm ground and off them again,
## a tile a frame: two derivations of one moment, held to agree here, in order. The walk is begun
## three ways, on the doorstep, on a road and on calm ground, since each derivation reads where she
## stands at the start of a walk (`TelemetryObserver.start()`, `DayController.start()`) and where she
## starts is no arrival for either.
func _test_the_log_and_the_day_clock_tell_the_same_arrivals(t: TestRunner) -> void:
	var map := CityMapCache.of(CITY_SEED)
	var doorstep := map.world_to_tile(map.doorstep_world_position())
	var on_road := _where_a_walk_east_stays(map, func(tile: Vector2i) -> bool:
		return Tile.is_road(map.tile_at(tile)))
	var on_calm := _where_a_walk_east_stays(map, func(tile: Vector2i) -> bool:
		return map.is_calm_zone(map.tile_to_world(tile)))
	t.check(on_road != Vector2i(-1, -1) and on_calm != Vector2i(-1, -1),
			"the city has a road and calm ground to begin a walk on")
	await _walk_the_arrivals(t, "the doorstep", doorstep)
	await _walk_the_arrivals(t, "a road", on_road)
	await _walk_the_arrivals(t, "calm ground", on_calm)

## The first tile with `stands` true and its east neighbour too, away from the map's edge, or
## (-1, -1): a walk east from it does not leave what it began on at its first step, so an arrival
## written for that step is a drift in a start-of-walk read.
func _where_a_walk_east_stays(map: CityMap, stands: Callable) -> Vector2i:
	var size := map.size_in_tiles()
	for y in range(1, size.y - 1):
		for x in range(8, size.x - 8):
			var tile := Vector2i(x, y)
			if stands.call(tile) and stands.call(tile + Vector2i.RIGHT):
				return tile
	return Vector2i(-1, -1)

## One walk of the arrivals case, begun on `begin` (described as `where`), as the game begins a walk:
## the day clock and then the observer are started.
func _walk_the_arrivals(t: TestRunner, where: String, begin: Vector2i) -> void:
	var map := CityMapCache.of(CITY_SEED)
	var day := WatchedDayParts.new(map)
	_fresh_log()
	var rig := Rig.new(t, _log, null, day)
	var told: Array[String] = []
	var on_road := func() -> void: told.append("road")
	var on_calm := func() -> void: told.append("calm")
	EventBus.road_entered.connect(on_road)
	EventBus.calm_ground_entered.connect(on_calm)
	rig.clock.use_the_walk(map, rig.player)
	rig.player.global_position = map.tile_to_world(begin)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, 180.0)
	rig.clock.start(Rig.LENGTH)
	rig.observer.start(false)
	var size := map.size_in_tiles()
	var row := begin.y
	var column := begin.x
	var step := 1
	var disagreement := ""
	for frame in WALK_FRAMES:
		column += step
		if column < 1 or column >= size.x - 1:
			step = -step
			row = (row + 7) % (size.y - 2) + 1
			column = clampi(column, 1, size.x - 2)
		rig.player.global_position = map.tile_to_world(Vector2i(column, row))
		await rig.frame()
		var logged: Array[String] = []
		for line: String in _log.lines:
			var kind := line.get_slice(" ", 1)
			if kind == "cross":
				logged.append("road")
			elif kind == "calm":
				logged.append("calm")
		if logged != told:
			disagreement = "frame %d: clock %s, log %s" % [frame, told, logged]
			break
	_log.end_run()
	t.check(told.size() >= 3 and (where != "the doorstep" or (told.has("road") and told.has("calm"))),
			"the walk begun on %s made arrivals, onto both kinds from the doorstep, so the check is not vacuous (%s)"
			% [where, told])
	t.check(disagreement == "",
			"begun on %s, the run log's cross and calm lines and the day clock's arrivals agree, in order, frame by frame (%s)"
			% [where, disagreement])
	EventBus.road_entered.disconnect(on_road)
	EventBus.calm_ground_entered.disconnect(on_calm)
	rig.free_all()
	day.free_all()

## How long a frame is held up for the frame line, in milliseconds: past what the world is moved on by
## in one frame, however many ticks that is.
const LONG_FRAME_MSEC := 400
## How long a pause lasts there, longer than the held frame.
const PAUSE_MSEC := 900
## How long every other frame is held up, so that a second of them is a handful.
const SHORT_FRAME_MSEC := 60

## The observer on real frames, `--spikes` given, on the bare map rig: it hands its frame watch each
## frame's length and, for the spike line, her tile and the live events (none), so a `frame` line
## reaches the run log once a second of frames has passed. **The length is the real one**: a frame held
## up for 400 ms is the line's worst frame and the spike's at no less than that, though the world was
## moved on by a moment; and a pause longer than that, begun before it, is no frame at all.
func _test_the_observer_watches_its_frames_on_real_frames(t: TestRunner) -> void:
	_fresh_log()
	var rig := Rig.new(t, _log, CityMap.new(Lattices.game()), null, true)
	rig.observer.process_mode = Node.PROCESS_MODE_PAUSABLE
	rig.player.global_position = Vector2(100.0, 100.0)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, Rig.LENGTH)
	for _frame in 3:
		await _a_frame_held_for(rig, SHORT_FRAME_MSEC)
	t.get_tree().paused = true
	await _a_frame_held_for(rig, PAUSE_MSEC)
	await _a_frame_held_for(rig, SHORT_FRAME_MSEC)
	t.get_tree().paused = false
	for _frame in 3:
		await _a_frame_held_for(rig, SHORT_FRAME_MSEC)
	await _a_frame_held_for(rig, LONG_FRAME_MSEC)
	for _frame in 30:
		if not _lines_of("frame").is_empty():
			break
		await _a_frame_held_for(rig, SHORT_FRAME_MSEC)
	var framed := _lines_of("frame")
	t.check(framed.size() == 1, "the observer's frames write the frame line once a second of them has passed")
	if framed.size() == 1:
		var worst := framed[0].get_slice("worst frame ", 1).to_float()
		t.check(worst >= LONG_FRAME_MSEC and worst < PAUSE_MSEC,
				"its worst frame is the held one at its real length, and the pause is none (%s)" % framed[0])
	var spikes := _lines_of("spike")
	t.check(spikes.size() == 1 and spikes[0].get_slice("spike ", 1).to_float() >= LONG_FRAME_MSEC,
			"and so is the spike line's (%s)" % [spikes])
	_log.end_run()
	rig.free_all()

## One real frame of `rig` that takes at least `msec` milliseconds.
func _a_frame_held_for(rig: Rig, msec: int) -> void:
	OS.delay_msec(msec)
	await rig.frame()

## One scripted walk, stepped on the physics tick by a node of its own that runs before the observer in
## each: she heads east for `EAST_TICKS` (longer than `TelemetryObserver.TURN_COMMIT_TIME`), then
## doubles back, her heading swinging on from due west by `SWING_DEGREES` a tick (so the bearing a
## `turn` line names says which instant the line was written on), and each tick moves the day's clock by
## its own length, as `main` does.
class WalkScript extends Node:
	const EAST_TICKS := 75
	const BACK_TICKS := 24
	const SWING_DEGREES := 3.0
	var ticks := 0
	var clock: DayController
	var player: Stroller

	func _init(a_clock: DayController, a_player: Stroller) -> void:
		clock = a_clock
		player = a_player
		process_physics_priority = -10

	func is_over() -> bool:
		return ticks >= EAST_TICKS + BACK_TICKS

	func _physics_process(delta: float) -> void:
		var heading := Vector2.RIGHT
		if ticks >= EAST_TICKS:
			heading = Vector2.LEFT.rotated(deg_to_rad(SWING_DEGREES) * (ticks - EAST_TICKS))
		player.velocity = heading * Tuning.WALK_SPEED
		clock.tick(delta)
		ticks += 1

## How much faster than real time the scripted walk runs (`Engine.physics_ticks_per_second` and
## `Engine.time_scale` both multiplied by it, so a tick is the same length of game time).
const WALK_FASTER := 8
## How long each frame of a hitching run is held up, in milliseconds, one run for each: at
## `WALK_FASTER` times the engine's tick rate, several ticks run in each frame the engine then
## catches up on, up to `HITCH_TICKS`, more than a frame of the game holds. Three sizes, so that no line falls on a frame's last tick by luck in all of them.
const HITCH_MSECS: Array[int] = [15, 25, 45]
const HITCH_TICKS := 8

## The `turn` lines the log holds after the scripted walk, whose frames are each held up by
## `hitch_msec` milliseconds: the same ticks, a frame to every few of them.
func _turn_lines_of_a_walk(t: TestRunner, hitch_msec: int) -> Array[String]:
	_fresh_log()
	var rig := Rig.new(t, _log, CityMap.new(Lattices.game()))
	rig.player.global_position = Vector2(100.0, 100.0)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, Rig.LENGTH)
	var walk := WalkScript.new(rig.clock, rig.player)
	t.add_child(walk)
	var rate := Engine.physics_ticks_per_second
	var clock := Engine.time_scale
	Engine.physics_ticks_per_second = rate * WALK_FASTER
	Engine.time_scale = clock * WALK_FASTER
	var steps := Engine.max_physics_steps_per_frame
	Engine.max_physics_steps_per_frame = HITCH_TICKS
	var frames := 0
	while not walk.is_over() and frames < 10000:
		await t.get_tree().process_frame
		frames += 1
		if hitch_msec > 0:
			OS.delay_msec(hitch_msec)
	Engine.physics_ticks_per_second = rate
	Engine.time_scale = clock
	Engine.max_physics_steps_per_frame = steps
	walk.free()
	var lines := _lines_after_the_run("turn")
	rig.free_all()
	return lines

## **The `turn` lines are the ticks' and not the frames'**: she walks the same ticks in two runs, one of
## which has its frames held up so that the engine takes several ticks in each, and the log reads the
## same in both, line for line and bearing for bearing. Before the turn watch ran on the physics tick
## it sampled her heading once a frame, so the held-up run wrote its line on a later instant of the
## swing and two runs of one day differed in the `turn` lines alone.
func _test_the_turn_lines_follow_the_tick_and_not_the_frame(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var even := await _turn_lines_of_a_walk(t, 0)
	t.check(even.size() == 1, "the scripted walk doubles back once (got %d: %s)" % [
			even.size(), even])
	for msec in HITCH_MSECS:
		var hitching := await _turn_lines_of_a_walk(t, msec)
		t.check(hitching == even, "a run with %d ms frames writes the same turn lines (%s, then %s)"
				% [msec, even, hitching])

## **The screen-edge badges it is handed are written when one goes up and when it comes down**
## (`setup()`'s `EdgeBadges`, the edge's badge model in the game, which `main` hands on through
## `RunSession.watch()`): one `cue` line as a badge first appears, with how far and how fast its thing
## is coming, however many frames it stays up; and one as it is gone, with how long it was up and
## where its thing is now, here nowhere, since the case's events hold none.
func _test_a_badge_it_is_handed_is_written_as_it_goes_up_and_comes_down(t: TestRunner) -> void:
	_fresh_log()
	var badges := StandInBadges.new()
	var rig := Rig.new(t, _log, null, null, false, badges)
	_log.begin_run(0)
	_log.begin_day(1, 1, 1, 1, Rig.LENGTH)
	await rig.frame()
	t.check(_badge_lines().is_empty(), "with no badge up, no edge badge line is written")

	badges.up = [EdgeBadges.Badge.new("fire_truck", 640.0, 190.0)]
	for i in 15:
		await rig.frame()
	var lines := _badge_lines()
	t.check(lines.size() == 1 and lines[0].ends_with(
			"cue edge badge: fire_truck at 640px, closing 190px/s"),
			"a badge going up is written once, with its distance and approach, while it stays up (got %s)"
			% [lines])

	badges.up = []
	await rig.frame()
	await rig.frame()
	lines = _badge_lines()
	t.check(lines.size() == 2 and lines[1].ends_with(
			"cue edge badge gone: fire_truck after 1.5s, no longer in the world"),
			"its coming down is written once, with how long it was up and where its thing is (got %s)"
			% [lines])
	rig.free_all()

## The `cue` lines about the screen-edge badges.
func _badge_lines() -> Array[String]:
	var found: Array[String] = []
	for line in _lines_of("cue"):
		if line.contains("edge badge"):
			found.append(line)
	return found

## The run log names the patrol for the mark it raises over her, not a crowd car's horn. The
## observer is handed a day's parts on a street map (`WatchedDayParts`); the patrol is a live event
## driving a carriageway lane of it, told where she is by a `WhereSheIs` the case moves, the mark is
## raised over her head as the game raises it (`Stroller.warn()`), and real frames let the observer
## write the cue.
func _test_the_log_names_the_patrol_for_its_mark(t: TestRunner) -> void:
	var day := WatchedDayParts.new(StreetMap.full())
	var kerb := _a_kerb(day.map)
	t.check(kerb.size() == 3, "found a carriageway lane beside a sidewalk")
	if kerb.size() != 3:
		day.free_all()
		return
	var lane: Vector2 = kerb[0]
	var outward: Vector2 = kerb[1]
	var along: Vector2 = kerb[2]
	var route := PackedVector2Array([lane - along * 150.0, lane + along * 650.0])
	var where := WhereSheIs.nowhere()
	var car := EventInstance.new()
	car.setup(Shipped.rows().by_id("police_patrol"), route[0], route, along,
			EventSurroundings.new().reading(Shipped.rows()).on(day.map) \
			.hearing(where) \
			.drawing_through(RecordingEventDrawer.new()))
	t.add_child(car)
	car.set_process(false)
	day.events.made.append(car)
	# A car is created standing and drives off on its first step when nobody has been told where she
	# is, so it takes that step before it is told about her.
	car.step(1.0 / 60.0)
	_fresh_log()
	var rig := Rig.new(t, _log, null, day)
	rig.player.reset_at(lane, -along)
	where.tell(lane, lane - along * Tuning.PLAYER_BODY_RADIUS)
	t.check(car.closes_on(lane), "the car is closing on her in its lane")
	_log.begin_run(1, false)
	_log.begin_day(1, 1, 1, 1, 180.0)
	await rig.frame()
	var in_lane := await _the_mark_cue(rig, _log)
	t.check(in_lane.contains("| police_patrol "),
			"the log names the patrol for the mark (%s)" % in_lane)
	rig.player.global_position = lane + outward * float(Tuning.TILE_SIZE * 2)
	where.tell(rig.player.global_position,
			rig.player.global_position - along * Tuning.PLAYER_BODY_RADIUS)
	var out_of_lane := await _the_mark_cue(rig, _log)
	t.check(out_of_lane != "" and not out_of_lane.contains("| police_patrol"),
			"and out of its lane it names nothing of it (%s)" % out_of_lane)
	_log.end_run()
	rig.free_all()
	day.free_all()

## The chase span is the exchange of her and a man who comes for her. The man a van lets out for a passer-by
## (`PursuitSpec.after_a_passer_by()`) never does: the log writes no `came for her` line for him, his own
## `taken` line says what he did (`EventGrab`), and the man a van lets out who does come for her is
## still a chase. Two live men stand in the same place, the van's cold man and the escape van's.
func _test_the_man_out_for_a_passer_by_is_not_written_as_a_chase(t: TestRunner) -> void:
	var day := WatchedDayParts.new(StreetMap.full())
	var at := _on_a_sidewalk(day.map)
	var rows := Shipped.rows()
	var errand := rows.man_out_of(rows.by_id("abduction"), DaySpec.for_day(8))
	var hunter := rows.man_out_of(rows.escape_van(), DaySpec.for_day(10))
	t.check(errand.is_after_a_passer_by() and not hunter.is_after_a_passer_by() and errand.id() != hunter.id(),
			"the two men differ in their errand and in their row (%s, %s)" % [errand.id(), hunter.id()])
	for def: EventDef in [errand, hunter]:
		var man := EventInstance.new()
		man.setup(def, at + Vector2(0.0, 300.0), PackedVector2Array(), Vector2.UP,
				EventSurroundings.new().reading(rows).on(day.map).hearing(WhereSheIs.nowhere()) \
				.drawing_through(RecordingEventDrawer.new()))
		t.add_child(man)
		man.set_process(false)
		day.events.made.append(man)
	_fresh_log()
	var rig := Rig.new(t, _log, null, day)
	rig.player.reset_at(at, Vector2.UP)
	_log.begin_run(1, false)
	_log.begin_day(1, 1, 1, 1, 180.0)
	await rig.frame()
	await rig.frame()
	var came: Array[String] = []
	for line in _lines_of("chase"):
		if line.contains("came for her"):
			came.append(line)
	t.check(came.size() == 1 and came[0].contains(hunter.id()),
			"the man who comes for her is a chase and the man out for a passer-by is not (%s)" % [came])
	_log.end_run()
	rig.free_all()
	day.free_all()

## `[lane centre, outward toward the sidewalk, along the street]` of the first east-west carriageway
## lane on `map` with a sidewalk tile on its north side, or empty.
func _a_kerb(map: CityMap) -> Array:
	for y in range(1, map.size_in_tiles().y - 1):
		for x in range(8, map.size_in_tiles().x - 8):
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.ROAD:
				continue
			if map.tile_at(tile + Vector2i.UP) != GameEnums.TileType.SIDEWALK:
				continue
			var run := true
			for dx in range(-3, 4):
				run = run and map.tile_at(tile + Vector2i(dx, 0)) == GameEnums.TileType.ROAD \
						and map.tile_at(tile + Vector2i(dx, -1)) == GameEnums.TileType.SIDEWALK
			if run:
				return [map.tile_to_world(tile), Vector2.UP, Vector2.RIGHT]
	return []

## Raises the mark over her head, lets a frame pass for the observer to see it go up, takes it down
## and lets another pass for it to write the cue in `run_log`; returns the cue line the log gained,
## or "".
func _the_mark_cue(rig: Rig, run_log: CountingLog) -> String:
	var before := run_log.lines.size()
	rig.player.warn(Stroller.Alert.SOON, 5.0)
	await rig.frame()
	rig.player.stand_down(&"")
	await rig.frame()
	var lines: Array = run_log.lines
	for i in range(before, lines.size()):
		if String(lines[i]).contains("the mark over her head"):
			return String(lines[i])
	return ""
