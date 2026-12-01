extends RefCounted
## **Why two unchanged runs of one day part, with the camera's smoothing and its physics
## interpolation each on or off** (misty-penguin, measure first). Walks day 8 of run seed 777 twice
## for each of the four combinations, in one process, through the route rig on real frames (the
## fixture of `tests/test_repeatable_day.gd`: one tick a frame, `FAST` times real time), and
## prints per combination, one line each:
##
## - `CAMPROBE mode`: what the camera was set to and what it reports (a probe that did not set what
##   it says proves nothing);
## - `CAMPROBE camera`: the first tick at which the camera's own `get_screen_center_position()`,
##   read at the top of the tick (`physics_frame`), differs between the two runs, both places, and
##   the largest gap over all ticks;
## - `CAMPROBE view`: the same for the view `EventManager` told `VisibleView` that tick (read
##   after the frame), which is what the sight tests decide against;
## - `CAMPROBE event`: the first tick at which her place or the events' places differ;
## - `CAMPROBE trace`: the first line of the surroundings' own account of its decisions
##   (`RecordingTrace`) that differs, and the tick it was written;
## - `CAMPROBE lag`: how far the camera's place stands from her tick place plus the camera's offset;
## - `CAMPROBE model` (smoothing on, interpolation off only): how closely a smoothing run on each tick
##   from her tick place, with the camera's own speed, follows the camera, for one step a tick and for
##   several, started from the camera's place at tick `SETTLE`.
##
## - `CAMPROBE margin`: how far, per axis, the drawn camera read at the top of the tick (this tick and the
##   next, one frame a tick) stands from the place the decisions read that tick. **It samples one frame a
##   tick and so cannot see the largest gap**: the drawn camera reaches about one and a half ticks of travel
##   past the place read, on frames this does not take; `tests/test_camera_view_gap.gd` samples every drawn frame
##   and holds `VisibleView.margin_after()` to it. The decisions read the place the camera held on the tick
##   (`StrollerViewFocus`) unless `MP_DRAWN_VIEW=1` leaves the manager reading the drawn camera as it stands,
##   the reader before the change.
##
## - `CAMPROBE tickplace` and `CAMPROBE tickmodel`: the camera's place read right after its own physics
##   step, by a node that runs after it in the same tick (`AfterTheCamera`), compared across runs and
##   against `n` steps of `speed * delta` toward her place a tick.
##
## Environment: `MP_SET_BEFORE_THE_TREE=1` switches the camera before it enters the tree (the default
## is after, as `Stroller` does); `MP_ONLY_ON_ON=1` runs smoothing on with interpolation on only;
## `MP_FAST` (frames' speed against real time, 4 unless said), `MP_ONLY_SMOOTHED=1`
## (only the smoothing-on, interpolation-off combination), `MP_DEBUG=1` (a line of the camera's
## numbers every 25 ticks). `--fixed-fps 60` on the engine's command line gives every frame the same
## delta, which `tools/test.sh` does not pass: run the engine as `tools/test.sh` does, with it added.
##
## Run: `tools/test.sh probes/misty_penguin_camera_places.gd`. It is not a suite: nothing in the
## full run names it. It combines the camera, the director and the rig because the question is
## whether the three agree (as in `test_repeatable_day.gd`).

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const SEED := 4242
const RUN_SEED := 777
const DAY := 8
const TICKS := 400
## How much faster than real time the frames run (the suite's value, 4, unless `MP_FAST` says otherwise).
var FAST := float(OS.get_environment("MP_FAST")) if OS.get_environment("MP_FAST") != "" else 4.0
## Walks per combination; each is compared with the first.
const RUNS := 3
## Ticks left out of the "steady" gap: the camera starts at the world's origin and travels to her.
const SETTLE := 40

class Walk:
	extends RefCounted
	var mode := ""
	## Per tick: the physics frame counter, her place, the camera's place at the top of the tick.
	var frames: Array[int] = []
	var her: Array[Vector2] = []
	var camera: Array[Vector2] = []
	var view: Array[Vector2] = []
	var events: Array[String] = []
	var trace_size: Array[int] = []
	## Per tick: the frame's own delta (`get_process_delta_time()`, wall-clock times `FAST`) and the
	## fraction of the next tick the frame is into.
	var delta: Array[float] = []
	## Per tick, read by a node that runs after the camera's own physics step in the same tick: the
	## camera's place, the tick's delta, her place and the camera's offset.
	var tick_place: Array[Vector2] = []
	var tick_delta: Array[float] = []
	var tick_her: Array[Vector2] = []
	var tick_offset: Array[Vector2] = []
	var fraction: Array[float] = []
	## Per tick: where the camera aims, her place plus the camera's offset (the look-ahead).
	var target: Array[Vector2] = []
	## Per tick: the camera's offset (the look-ahead, taken off her place for the model).
	var offset: Array[Vector2] = []
	var lines: Array[String] = []

## Reads the camera's place right after its physics step, as a later child of the stroller.
class AfterTheCamera:
	extends Node
	var camera: Camera2D
	var stroller: Stroller
	var walk: Walk

	func _physics_process(delta: float) -> void:
		walk.tick_place.append(camera.get_screen_center_position())
		walk.tick_delta.append(delta)
		walk.tick_her.append(stroller.global_position)
		walk.tick_offset.append(camera.offset)

func run(t: TestRunner) -> void:
	for smoothing: bool in [true, false]:
		for interpolated: bool in [true, false]:
			if OS.get_environment("MP_ONLY_SMOOTHED") != "" and not (smoothing and not interpolated):
				continue
			if OS.get_environment("MP_ONLY_ON_ON") != "" and not (smoothing and interpolated):
				continue
			var walks: Array[Walk] = []
			for r in RUNS:
				walks.append(await _walk_the_day(t, smoothing, interpolated))
			for r in range(1, RUNS):
				_report(walks[0], walks[r], r)
			for r in RUNS:
				_margin(walks[r], r)
				_lag(walks[r], r)
				_tick_model(walks[r], r)
			if smoothing and not interpolated:
				for r in RUNS:
					_model(walks[r], r)
	t.check(true, "ran")

func _report(one: Walk, other: Walk, run_number: int) -> void:
	var mode := "%s run 0 vs %d" % [one.mode, run_number]
	var tick_apart := 0
	var tick_worst := 0.0
	for i in range(SETTLE, mini(one.tick_place.size(), other.tick_place.size())):
		var gap := one.tick_place[i].distance_to(other.tick_place[i])
		if gap > 0.0:
			tick_apart += 1
		tick_worst = maxf(tick_worst, gap)
	print("CAMPROBE tickplace %s | the camera's place right after its physics step differs on %d of %d ticks after tick %d, largest %s px" % [
			mode, tick_apart, one.tick_place.size() - SETTLE, SETTLE, String.num(tick_worst, 6)])
	var steady_apart := 0
	var steady_worst := 0.0
	var steady_at := -1
	var n := mini(one.camera.size(), other.camera.size())
	var worst_cam := 0.0
	var first_cam := -1
	var worst_view := 0.0
	var first_view := -1
	var first_event := -1
	var counter_offset := 0 if one.frames[0] == other.frames[0] else other.frames[0] - one.frames[0]
	for i in n:
		var dc := one.camera[i].distance_to(other.camera[i])
		worst_cam = maxf(worst_cam, dc)
		if dc > 0.0 and first_cam < 0:
			first_cam = i
		if i >= SETTLE and dc > 0.0:
			steady_apart += 1
			if dc > steady_worst:
				steady_worst = dc
				steady_at = i
		var dv := one.view[i].distance_to(other.view[i])
		worst_view = maxf(worst_view, dv)
		if dv > 0.0 and first_view < 0:
			first_view = i
		if first_event < 0 and (one.her[i] != other.her[i] or one.events[i] != other.events[i]):
			first_event = i
	print("CAMPROBE mode %s | first physics frame %d vs %d" % [mode, one.frames[0], other.frames[0]])
	print("CAMPROBE camera %s | first apart %s | largest gap %s px" % [mode,
			_at(first_cam, one.camera, other.camera), String.num(worst_cam, 6)])
	print("CAMPROBE steady %s | after tick %d the camera differs on %d of %d ticks, largest %s px at tick %d (frame delta %s vs %s, fraction %s vs %s; her %s vs %s)" % [
			mode, SETTLE, steady_apart, n - SETTLE, String.num(steady_worst, 6), steady_at,
			String.num(one.delta[steady_at], 6) if steady_at >= 0 else "-", String.num(other.delta[steady_at], 6) if steady_at >= 0 else "-",
			String.num(one.fraction[steady_at], 4) if steady_at >= 0 else "-", String.num(other.fraction[steady_at], 4) if steady_at >= 0 else "-",
			_exact(one.her[steady_at]) if steady_at >= 0 else "-", _exact(other.her[steady_at]) if steady_at >= 0 else "-"])
	print("CAMPROBE view %s | first apart %s | largest gap %s px" % [mode,
			_at(first_view, one.view, other.view), String.num(worst_view, 6)])
	print("CAMPROBE event %s | first apart tick %d | her %s vs %s | %s vs %s" % [mode, first_event,
			one.her[first_event] if first_event >= 0 else "-", other.her[first_event] if first_event >= 0 else "-",
			one.events[first_event] if first_event >= 0 else "-", other.events[first_event] if first_event >= 0 else "-"])
	var line_at := -1
	for i in mini(one.lines.size(), other.lines.size()):
		if one.lines[i] != other.lines[i]:
			line_at = i
			break
	if line_at < 0 and one.lines.size() != other.lines.size():
		line_at = mini(one.lines.size(), other.lines.size())
	var tick_of_line := -1
	if line_at >= 0:
		for i in one.trace_size.size():
			if one.trace_size[i] > line_at:
				tick_of_line = i
				break
	print("CAMPROBE trace %s | lines %d vs %d | first differing line %d (written by tick %d) | %s || %s" % [
			mode, one.lines.size(), other.lines.size(), line_at, tick_of_line,
			one.lines[line_at] if line_at >= 0 and line_at < one.lines.size() else "-",
			other.lines[line_at] if line_at >= 0 and line_at < other.lines.size() else "-"])
	if counter_offset != 0:
		print("CAMPROBE counters %s | the runs started %d physics frames apart" % [mode, counter_offset])

## Whether a smoothing the stroller could run itself on each tick, from her place alone with the
## camera's offset added after (the look-ahead is not smoothed), follows the camera: the camera's own exponential step (`speed * dt`, or
## `1 - exp(-speed * dt)`) with the tick's own `dt`, started from the camera's place at tick
## `SETTLE`, then compared with the camera's place on every later tick, the camera's place of the same
## tick and of the next (the order the camera and the stroller step in is not assumed).
func _model(walk: Walk, run_number: int) -> void:
	var speed := 6.0
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	for name: String in ["speed*dt", "2 steps of speed*dt", "3 steps of speed*dt", "4 steps of speed*dt", "1-exp(-speed*dt)", "speed*frame delta", "1-exp(-speed*frame delta)"]:
		for lag: int in [0, 1]:
			var m := walk.camera[SETTLE + lag] - walk.offset[SETTLE + lag]
			var worst := 0.0
			var total := 0.0
			var counted := 0
			for i in range(SETTLE + 1, walk.camera.size() - lag):
				var c := 0.0
				match name:
					"speed*dt":
						c = speed * dt
					"1-exp(-speed*dt)":
						c = 1.0 - exp(-speed * dt)
					"2 steps of speed*dt":
						c = 1.0 - pow(1.0 - speed * dt, 2.0)
					"3 steps of speed*dt":
						c = 1.0 - pow(1.0 - speed * dt, 3.0)
					"4 steps of speed*dt":
						c = 1.0 - pow(1.0 - speed * dt, 4.0)
					"speed*frame delta":
						c = minf(1.0, speed * walk.delta[i])
					_:
						c = 1.0 - exp(-speed * walk.delta[i])
				m = m + (walk.target[i] - m) * c
				var err := (m + walk.offset[i]).distance_to(walk.camera[i + lag])
				worst = maxf(worst, err)
				total += err
				counted += 1
			print("CAMPROBE model %s run %d | step %s | camera read %d tick(s) after the target | largest error %s px, mean %s px over %d ticks" % [
					walk.mode, run_number, name, lag, String.num(worst, 6), String.num(total / float(counted), 6), counted])

## How far the camera's own place sits from her place plus the camera's offset (the look-ahead) at
## the top of each tick after `SETTLE`: with the smoothing on, the smoothing's lag; with it off and
## the interpolation on, the interpolation's gap, at most one tick of travel.
## The camera's place read right after its physics step (`AfterTheCamera`): how far it is from a
## smoothing of her tick place run `n` steps of `speed * delta` a tick, with the tick's own delta,
## started from the camera's place at tick `SETTLE`, for each `n`, with the camera's offset added after.
func _tick_model(walk: Walk, run_number: int) -> void:
	var speed := 6.0
	for steps: int in [1, 2, 3]:
		var m := walk.tick_place[SETTLE] - walk.tick_offset[SETTLE]
		var worst := 0.0
		var total := 0.0
		var counted := 0
		for i in range(SETTLE + 1, walk.tick_place.size()):
			var c := minf(1.0, speed * walk.tick_delta[i])
			for _s in steps:
				m = m + (walk.tick_her[i] - m) * c
			var err := (m + walk.tick_offset[i]).distance_to(walk.tick_place[i])
			worst = maxf(worst, err)
			total += err
			counted += 1
		print("CAMPROBE tickmodel %s run %d | %d step(s) of speed*delta a tick | largest error %s px, mean %s px over %d ticks" % [
				walk.mode, run_number, steps, String.num(worst, 6), String.num(total / float(counted), 6), counted])

func _lag(walk: Walk, run_number: int) -> void:
	var worst := 0.0
	var total := 0.0
	var counted := 0
	for i in range(SETTLE, walk.camera.size()):
		var gap := walk.camera[i].distance_to(walk.target[i] + walk.offset[i])
		worst = maxf(worst, gap)
		total += gap
		counted += 1
	print("CAMPROBE lag %s run %d | camera against her tick place plus offset | largest %s px, mean %s px over %d ticks" % [
			walk.mode, run_number, String.num(worst, 4), String.num(total / float(counted), 4), counted])

## How far the drawn camera stands from the view the decisions were taken against, per axis, over the
## ticks after `SETTLE`: the camera read at the top of the same tick and of the next.
func _margin(walk: Walk, run_number: int) -> void:
	var worst := Vector2.ZERO
	for i in range(SETTLE, walk.view.size() - 1):
		for drawn: Vector2 in [walk.camera[i], walk.camera[i + 1]]:
			var gap := (drawn - walk.view[i]).abs()
			worst = Vector2(maxf(worst.x, gap.x), maxf(worst.y, gap.y))
	print("CAMPROBE margin %s run %d | the drawn camera stands at most %s px (x) and %s px (y) from the view the decisions read" % [
			walk.mode, run_number, String.num(worst.x, 3), String.num(worst.y, 3)])

func _at(tick: int, one: Array[Vector2], other: Array[Vector2]) -> String:
	if tick < 0:
		return "none in %d ticks" % one.size()
	return "tick %d (%s vs %s)" % [tick, _exact(one[tick]), _exact(other[tick])]

func _exact(v: Vector2) -> String:
	return "(%s, %s)" % [String.num(v.x, 6), String.num(v.y, 6)]

## Switches the camera's smoothing and interpolation as asked. Done after the camera entered the tree
## (the default here, as `Stroller._apply_the_camera_mode()` does it) or before it
## (`MP_SET_BEFORE_THE_TREE`).
func _set_the_camera(camera: Camera2D, smoothing: bool, interpolated: bool) -> void:
	camera.position_smoothing_enabled = smoothing
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT if interpolated \
			else Node.PHYSICS_INTERPOLATION_MODE_OFF

func _walk_the_day(t: TestRunner, smoothing: bool, interpolated: bool) -> Walk:
	var clock := Engine.time_scale
	var steps := Engine.max_physics_steps_per_frame
	Engine.time_scale = FAST
	Engine.max_physics_steps_per_frame = 1
	await t.get_tree().process_frame
	var run_state := RunState.new()
	run_state.start_run(RUN_SEED)
	var city: City = CITY_SCENE.instantiate()
	t.add_child(city)
	RunCity.build(city, run_state, MapCache.of(SEED))
	RunCity.events(city).stream_within(INF)
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), DAY)
	city.start_day(state, DAY, _rng("closures"))
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(DAY), _rng("events"), consumed)
	var stroller: Stroller = STROLLER_SCENE.instantiate()
	(stroller.get_node("Baby") as Baby).use_bus(EventBus)
	var camera: Camera2D = stroller.get_node("Camera2D")
	var before_the_tree := OS.get_environment("MP_SET_BEFORE_THE_TREE") != ""
	if before_the_tree:
		_set_the_camera(camera, smoothing, interpolated)
	t.add_child(stroller)
	if not before_the_tree:
		_set_the_camera(camera, smoothing, interpolated)
	var recorder := AfterTheCamera.new()
	recorder.camera = camera
	recorder.stroller = stroller
	stroller.add_child(recorder)
	stroller.global_position = city.map().doorstep_world_position()
	camera.reset_smoothing()
	RunCity.events(city).use_player(stroller)
	if OS.get_environment("MP_DRAWN_VIEW") == "":
		RunCity.events(city).use_view_focus(StrollerViewFocus.new(stroller))
	RunCity.show_her_to_the_walls_and_the_blackout(city, stroller)
	var resistance := ResistanceDirector.new()
	t.add_child(resistance)
	resistance.set_process(false)
	resistance.setup(Shipped.rows(), city.map(), run_state, RunCity.events(city),
			city.streets(), city.fronts(), city, null, RunCity.spawn_siting(city))
	resistance.use_player(stroller)
	resistance.start_day(DAY, _rng("resistance"), Tuning.day_length(DAY))
	var day := DayController.new()
	t.add_child(day)
	day.setup(run_state)
	day.use_the_walk(city.map(), stroller)
	day.set_process(false)
	day.start(600.0)
	var walk := Walk.new()
	recorder.walk = walk
	var trace := RecordingTrace.new(walk.lines)
	RunCity.events(city).world.surroundings().tracing_to(trace)
	var rig := RouteRigNoQuit.new()
	t.add_child(rig)
	var targets: Array[String] = ["mark", "task", "calm", "home"]
	rig.use_trace(trace)
	rig.setup(city.map(), RunCity.events(city), func(_name: String) -> Vector2: return Vector2.INF,
			stroller, stroller.get_node("Baby"), resistance, day, targets, run_state)
	rig.start_day(day.spec())
	walk.mode = "smoothing=%s interpolation=%s" % ["on" if smoothing else "off", "on" if interpolated else "off"]
	print("CAMPROBE set %s | camera smoothing %s, interpolated %s, process_callback %d, current %s, tree interpolation %s" % [
			walk.mode, camera.position_smoothing_enabled, camera.is_physics_interpolated_and_enabled(),
			camera.process_callback, camera.is_current(), t.get_tree().physics_interpolation])
	while walk.camera.size() < TICKS:
		await t.get_tree().physics_frame
		walk.frames.append(Engine.get_physics_frames())
		walk.camera.append(camera.get_screen_center_position())
		await t.get_tree().process_frame
		if OS.get_environment("MP_DEBUG") != "" and walk.camera.size() % 25 == 0:
			print("CAMDEBUG %s tick %d | her %s | camera node %s | offset %s | screen centre %s | velocity %s" % [
					walk.mode, walk.camera.size(), stroller.global_position, camera.global_position, camera.offset,
					camera.get_screen_center_position(), stroller.velocity])
		walk.target.append(stroller.global_position)
		walk.offset.append(camera.offset)
		walk.delta.append(t.get_tree().root.get_process_delta_time())
		walk.fraction.append(Engine.get_physics_interpolation_fraction())
		walk.view.append(RunCity.events(city).visible_view().camera_view().get_center())
		var total := Vector2.ZERO
		var instances := RunCity.events(city).instances()
		for instance: EventInstance in instances:
			total += instance.global_position
		walk.her.append(stroller.global_position)
		walk.events.append("%s %d" % [total, instances.size()])
		walk.trace_size.append(walk.lines.size())
	Engine.max_physics_steps_per_frame = steps
	Engine.time_scale = clock
	TouchControls.set_axis(&"move_left", &"move_right", 0.0)
	TouchControls.set_axis(&"move_up", &"move_down", 0.0)
	rig.free()
	day.free()
	stroller.free()
	resistance.free()
	city.free()
	return walk

func _rng(stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [SEED, DAY, stream])
	return rng
