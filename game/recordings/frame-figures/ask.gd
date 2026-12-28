extends Node
## **Asks the old game what the part `frame-figures` is held to**, one subject a run. `ask.sh` beside it says how it is
## run; what it sets in the environment: `FF_SUBJECT`, `numbers` or `moment`, and `FF_OUT`, the file. A `moment` boots
## the game from `main.tscn` under this node with the dev flags after `--`, lets it walk `FF_STEPS` steps of the physics,
## stops it and writes down everything its debug view reads of the world and every line it draws of it.
##
## A line of the file is words apart by a space. A whole number is written as it is, a `float` as its 8 bytes and a part
## of a place or a color as its 4, in hex, the low byte first; a text as the hex of its UTF-8, `-` for an empty one.

const Heard := preload("res://game/recordings/frame-figures/heard.gd")
const MainScript := preload("res://src/main.gd")
const SCRATCH := "user://frame-figures-ask"

var _out: FileAccess
var _main: MainScript
var _steps := 0
var _last := 0
var _asked := false


## A run log that writes nothing on disk.
class SilentLog extends "res://tests/recording_log.gd":
	## Overrides Telemetry.note.
	func note(_kind: String, _text: String) -> void:
		pass


## A screen whose pictures the script draws.
class Screen extends TelemetryScreen:
	signal drawn_one
	var can := true

	## Overrides TelemetryScreen.can_draw.
	func can_draw() -> bool:
		return can

	## Overrides TelemetryScreen.drawn.
	func drawn() -> void:
		await drawn_one

	## Overrides TelemetryScreen.picture.
	func picture() -> Image:
		return Image.create(2, 2, false, Image.FORMAT_RGB8)


class Waiter extends RefCounted:
	signal over


## A clock the script moves, whose waits it ends.
class Hand extends BurstRecorder.Clock:
	var at := 0
	var waits: Array = []

	## Overrides BurstRecorder.Clock.usec.
	func usec() -> int:
		return at

	## Overrides BurstRecorder.Clock.after.
	func after(seconds: float) -> Signal:
		var waiter := Waiter.new()
		waits.append([at + int(round(seconds * 1000000.0)), waiter])
		return waiter.over


func _ready() -> void:
	name = "Ask"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 2147483647
	if not Heard.listen():
		get_tree().quit(2)
		return
	_out = FileAccess.open(OS.get_environment("FF_OUT"), FileAccess.WRITE)
	if _out == null:
		get_tree().quit(2)
		return
	if OS.get_environment("FF_SUBJECT") == "numbers":
		_numbers.call_deferred()
		return
	_last = OS.get_environment("FF_STEPS").to_int()
	get_tree().node_added.connect(_node_came)
	var silent := SilentLog.new()
	silent.begin_run(0)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.call("use_run_log", silent)
	add_child(_main)


func _node_came(node: Node) -> void:
	if node is EventManager:
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = 1 << 40


func _physics_process(_delta: float) -> void:
	if _main == null:
		return
	var lock: RigLock = _main.get("_rig_lock") as RigLock
	if lock != null:
		lock.set("_quit_deadline_msec", 0)
	if _asked:
		return
	var day: DayController = _main.get("_day") as DayController
	if day == null or not day.is_running():
		return
	_steps += 1
	if _steps >= _last:
		_asked = true
		_moment.call_deferred()


# ------------------------------------------------------------------------------------------------------ words ---

static func _d(value: float) -> String:
	return PackedFloat64Array([value]).to_byte_array().hex_encode()


static func _f(value: float) -> String:
	return PackedFloat32Array([value]).to_byte_array().hex_encode()


static func _v(at: Vector2) -> String:
	return _f(at.x) + _f(at.y)


static func _c(color: Color) -> String:
	return _f(color.r) + _f(color.g) + _f(color.b) + _f(color.a)


static func _t(text: String) -> String:
	return "-" if text == "" else text.to_utf8_buffer().hex_encode()


## The points of a line, together in one word; `-` for none.
static func _points(points: PackedVector2Array) -> String:
	var words := PackedStringArray()
	for point in points:
		words.append(_v(point))
	return "-" if words.is_empty() else "".join(words)


func _say(words: Array) -> void:
	var line := PackedStringArray()
	for word: Variant in words:
		line.append(str(word))
	_out.store_line(" ".join(line))


func _done() -> void:
	_say(["done"])
	_out.close()
	get_tree().quit()


# ---------------------------------------------------------------------------------------------------- numbers ---

func _numbers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	_ledger(rng, 6, 16667, 44)
	_ledger(rng, 64, 8333, 200)
	_ledger(rng, 1, 16667, 10)
	_graph(rng)
	_watch(rng, true)
	_watch(rng, false)
	_trace(rng, 60.0, 500)
	_trace(rng, -1.0, 40)
	await _bursts(rng)
	_shots(rng)
	_done()


## A time step in steps of half a millisecond, so that costs tie.
static func _step(rng: RandomNumberGenerator, most: int) -> int:
	return rng.randi_range(0, most) * 500


func _enter(ledger: FrameLedger, rng: RandomNumberGenerator, now: int) -> int:
	if rng.randf() < 0.35:
		return now
	var bucket := rng.randi_range(0, 13)
	var from := now
	var outer := ledger.enter(bucket, now)
	now += _step(rng, 12) if rng.randf() < 0.9 else 30000
	ledger.switch_to(outer, now)
	_say(["enter", bucket, from, now])
	return now


func _ledger(rng: RandomNumberGenerator, capacity: int, budget: int, frames: int) -> void:
	var ledger := FrameLedger.new(capacity, budget)
	var fits: int = [200, 44, 30][rng.randi_range(0, 2)] if capacity != 6 else 44
	_say(["ledger", capacity, budget, fits])
	var fit := func(line: String) -> bool: return line.length() <= fits
	_say(["readout", _t(ledger.readout_line(fit))])
	var now := 1000
	for i in frames:
		_say(["frame"])
		var steps := rng.randi_range(0, 2)
		for s in steps:
			ledger.physics_step(now)
			_say(["step", now])
			now += _step(rng, 8)
			now = _enter(ledger, rng, now)
			if rng.randf() < 0.7:
				ledger.physics_end(now)
				_say(["tail", now])
				now += _step(rng, 3)
		ledger.process_start(now)
		_say(["process", now])
		now += _step(rng, 10)
		now = _enter(ledger, rng, now)
		var keep := rng.randf() < 0.85
		ledger.keep_this_frame(keep)
		var counters: Array[int] = []
		for counter: int in [FrameLedger.CROWD_AGENTS, FrameLedger.LIVE_EVENTS, FrameLedger.PLAYER_X,
				FrameLedger.PLAYER_Y, FrameLedger.DAY, FrameLedger.PROCESS_FRAME,
				FrameLedger.OPENING_SHOT, FrameLedger.WATER_PICTURES, FrameLedger.DRAW_CALLS]:
			var value := rng.randi_range(-3, 400)
			ledger.set_counter(counter, value)
			counters.append(value)
		var jobs := 0
		if rng.randf() < 0.3:
			jobs = rng.randi_range(1, 4)
			ledger.add(rng.randi_range(FrameLedger.JOBS_GROUND, FrameLedger.GUARD_PREPARATIONS), jobs)
		for kind in 7:
			var many := rng.randi_range(0, 3)
			ledger.add(FrameLedger.DRAWS_CROWD + kind, many)
			counters.append(many)
		var drawn := rng.randf() < 0.9
		# The boundaries of a slow frame: exactly one and a half budgets, and a microsecond past.
		if i % 17 == 5:
			now = _to_length(ledger, now, budget * 3 / 2)
		if i % 17 == 9:
			now = _to_length(ledger, now, budget * 3 / 2 + 1)
		var end := now
		ledger.process_end(now)
		now += _step(rng, 14)
		var render := 0
		var after := 0
		if drawn:
			ledger.pre_draw(now)
			render = now
			now += _step(rng, 12)
			ledger.drawn(now)
			after = now
			now += _step(rng, 20)
		_say(["end", end, int(keep), jobs, render, after, " ".join(counters.map(func(n: int) -> String: return str(n)))])
		now = maxi(now, _next_start(ledger, now, i, budget))
		_say(["next", now])
		# The next frame's first call closes this one.
		ledger.process_start(now)
		_say(["readout", _t(ledger.readout_line(fit))])
	for row in ledger.rows():
		var words: Array = ["row", row[FrameLedger.START], row[FrameLedger.FRAME], row[FrameLedger.SLOW]]
		for bucket in 14:
			words.append(row[FrameLedger.FIRST_BUCKET + bucket])
		var jobs := 0
		for counter: int in [FrameLedger.JOBS_GROUND, FrameLedger.JOBS_BUILDING, FrameLedger.JOBS_PROP,
				FrameLedger.JOBS_SHADOW, FrameLedger.JOBS_DECAL, FrameLedger.GUARD_PREPARATIONS]:
			jobs += row[FrameLedger.FIRST_COUNTER + counter]
		for counter: int in [FrameLedger.PHYSICS_STEPS, FrameLedger.TIMER_CALLS]:
			words.append(row[FrameLedger.FIRST_COUNTER + counter])
		words.append(jobs)
		for counter: int in [FrameLedger.DRAWN, FrameLedger.DRAW_CALLS, FrameLedger.CROWD_AGENTS,
				FrameLedger.LIVE_EVENTS, FrameLedger.PLAYER_X, FrameLedger.PLAYER_Y, FrameLedger.DAY,
				FrameLedger.PROCESS_FRAME, 22, 23, 24, 25, 26, 27, 28, FrameLedger.OPENING_SHOT,
				FrameLedger.WATER_PICTURES]:
			words.append(row[FrameLedger.FIRST_COUNTER + counter])
		words.append(ledger.slow_cause(row))
		_say(words)
	var report := ledger.report(EventsAhead.WORK_AHEAD_BUDGET_USEC)
	_say(["summary", _t(JSON.stringify(report["summary"]))])
	_say(["kept", report["capacity"], report["retained"], report["overwritten"], report["slow_frames_ever"]])


## The open frame's `process_end` at a time that will make the frame exactly `length` long, where it is not longer
## already: the next frame's start is then taken from it.
func _to_length(ledger: FrameLedger, now: int, length: int) -> int:
	_say(["exact", length])
	ledger.set_meta(&"length", length)
	return now


func _next_start(ledger: FrameLedger, now: int, _i: int, _budget: int) -> int:
	if not ledger.has_meta(&"length"):
		return now
	var length: int = ledger.get_meta(&"length")
	ledger.remove_meta(&"length")
	var start: int = ledger.get("_frame_start")
	return start + length


func _graph(rng: RandomNumberGenerator) -> void:
	var graph := FrameGraph.new()
	add_child(graph)
	graph.use_text_colour(Color(1.0, 1.0, 1.0, 0.7))
	_say(["graph"])
	_draw_graph(graph)
	var deltas: Array[float] = [0.0167, 0.016700001, 0.016699999, 0.0333, 0.033300001, 0.033299999, 0.0, 0.2]
	for i in 260:
		deltas.append(rng.randf_range(0.004, 0.045) if rng.randf() < 0.95 else rng.randf_range(0.05, 0.4))
	for i in deltas.size():
		graph.push(deltas[i])
		_say(["push", _d(deltas[i])])
		if i in [0, 7, 100, 239, 240, deltas.size() - 1]:
			_draw_graph(graph)
	graph.clear()
	_say(["clear"])
	_draw_graph(graph)
	graph.queue_free()


func _draw_graph(graph: FrameGraph) -> void:
	_say(["classes", "".join(graph.classes().map(func(n: int) -> String: return str(n))) if graph.classes().size() > 0 else "-",
			_d(graph.mean())])
	Heard.manual = true
	Heard.calls = []
	graph._draw()
	for call: Array in Heard.calls:
		match call[0]:
			"rect":
				var box: Rect2 = call[1]
				_say(["box", _v(box.position), _v(box.size), _c(call[2])])
			"segment":
				_say(["segment", _v(call[1]), _v(call[2]), _c(call[3]), _f(call[4])])
			"string":
				_say(["string", _v(call[1]), _t(call[2]), call[3], _c(call[4])])
			_:
				_say(["other", call[0]])
	_say(["drawn"])
	Heard.manual = false


func _watch(rng: RandomNumberGenerator, spikes: bool) -> void:
	var notes: Array = []
	var watch := FrameWatch.new(func(kind: String, text: String) -> void: notes.append([kind, text]))
	_say(["watch", int(spikes)])
	var since := 0.0
	var count := 0
	var work := 0.0
	var steps := 0.0
	var tile := Vector2i(3, 4)
	var events := 20
	for i in 700:
		if i == 333:
			watch.restart()
			since = 0.0
			count = 0
			work = 0.0
			steps = 0.0
			_say(["restart"])
		var delta := rng.randf_range(0.014, 0.019)
		if rng.randf() < 0.03:
			delta = rng.randf_range(0.04, 0.3)
		if rng.randf() < 0.1:
			tile = Vector2i(rng.randi_range(-2, 90), rng.randi_range(0, 90))
		if rng.randf() < 0.1:
			events = rng.randi_range(0, 60)
		var step_ms := rng.randi_range(0, 300) / 10.0
		var work_ms := rng.randi_range(0, 400) / 10.0
		var draws := rng.randi_range(0, 4000)
		var objects := rng.randi_range(0, 4000)
		var primitives := rng.randi_range(0, 90000)
		since += delta
		count += 1
		work = maxf(work, work_ms)
		steps = maxf(steps, step_ms)
		Heard.frames_a_second = count
		Heard.monitors = {Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME: float(draws),
			Performance.RENDER_TOTAL_OBJECTS_IN_FRAME: float(objects),
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME: float(primitives),
			Performance.TIME_PROCESS: work / 1000.0, Performance.TIME_PHYSICS_PROCESS: steps / 1000.0}
		var scene := func() -> Array: return [tile, events]
		watch.watch(delta, spikes, scene)
		_say(["picture", _d(delta), tile.x, tile.y, events, _d(step_ms), _d(work_ms), draws, objects, primitives])
		for note: Array in notes:
			_say(["note", note[0], _t(note[1])])
		notes.clear()
		if since >= 1.0:
			since = 0.0
			count = 0
			work = 0.0
			steps = 0.0


func _trace(rng: RandomNumberGenerator, refresh: float, frames: int) -> void:
	var trace := FrameTrace.new()
	var capacity := 120
	trace.buffer = FrameTraceBuffer.new(capacity)
	_say(["trace", capacity, _d(refresh)])
	var now := 1000000
	for i in frames:
		now += rng.randi_range(8, 50) * 1000 if rng.randf() < 0.97 else 2000000
		var stopped := i < 3 or rng.randf() < 0.04
		var values: Array[int] = []
		for v in 16:
			values.append(rng.randi_range(0, 100000))
		Heard.now_usec = now
		Heard.stopped = stopped
		Heard.process_frame = i
		Heard.drawn_frame = i + 7
		Heard.counters = PackedInt64Array(values)
		trace._sample()
		# picture steps draws events agents x y day readout graph log
		_say(["presented", now, int(stopped), i, values[0], values[1], values[4], values[6], values[10],
				values[11], values[12], values[13], values[14], values[15]])
	var report := trace.buffer.report(refresh)
	var columns: Array = report["columns"]
	for row: Array in report["samples"]:
		var words: Array = ["sample"]
		for column: String in ["post_draw_usec", "interval_usec", "process_frame", "physics_frame", "draw_calls",
				"live_events", "crowd_agents", "player_x_millipx", "player_y_millipx", "day", "readout_on",
				"graph_on", "telemetry_on"]:
			words.append(row[columns.find(column)])
		_say(words)
	_say(["summary", _t(JSON.stringify(report["summary"]))])
	_say(["kept", report["capacity"], report["retained"], report["dropped_after_capacity"]])
	trace.free()


func _bursts(rng: RandomNumberGenerator) -> void:
	var folder := "%s/%d/asked" % [SCRATCH, Time.get_ticks_usec()]
	var screen := Screen.new()
	var hand := Hand.new()
	var notes: Array = []
	var recorder := BurstRecorder.new(screen, hand,
			func(kind: String, text: String) -> void: notes.append([kind, text]))
	var now := 5000000
	# A whole one, one asked for while it runs, one cut short at once, one cut short midway, one of a fast and one of a
	# slow screen, and one on a screen that cannot draw.
	for plan: Array in [[40, 90, -1, true], [80, 30, -1, true], [20, 25, 0, true], [30, 25, 12, true],
			[150, 30, -1, true], [200, 900, -1, true], [50, 10, -1, false]]:
		var most: int = plan[0]
		var spread: int = plan[1]
		var cancel_at: int = plan[2]
		screen.can = plan[3]
		now += 4000000
		hand.at = now
		var context := "(3,4) | exc %d, sleep %d | playing" % [rng.randi_range(0, 99), rng.randi_range(0, 99)]
		var started := recorder.start(folder, context)
		_say(["start", now, int(screen.can), _t(context), int(started)])
		for i in most:
			now += rng.randi_range(spread / 2, spread * 3 / 2) * 1000 + rng.randi_range(1, 999)
			hand.at = now
			if i == cancel_at:
				recorder.cancel("day ended")
				_say(["cancel", now, _t("day ended")])
				break
			if i == 3 and most == 80:
				var again := recorder.start(folder, context)
				_say(["start", now, int(screen.can), _t(context), int(again)])
			_fire(hand)
			screen.drawn_one.emit()
			_say(["picture", now])
		if recorder._is_active():
			recorder.cancel("run ended")
			_say(["cancel", now, _t("run ended")])
		for note: Array in notes:
			_say(["note", note[0], _t(note[1])])
		notes.clear()
		var made := DirAccess.get_directories_at(folder)
		made.sort()
		for burst in made:
			if FileAccess.file_exists("%s/%s/told" % [folder, burst]):
				continue
			var manifest := FileAccess.get_file_as_string("%s/%s/burst.json" % [folder, burst])
			var frames := PackedStringArray()
			for file in DirAccess.get_files_at("%s/%s" % [folder, burst]):
				if file.ends_with(".png"):
					frames.append(file)
			frames.sort()
			_say(["manifest", _t("asked/%s/burst.json" % burst), _t(manifest), _t(",".join(frames))])
			FileAccess.open("%s/%s/told" % [folder, burst], FileAccess.WRITE).close()
		_say(["ran"])
		await get_tree().process_frame


## Ends every wait whose time has come.
func _fire(hand: Hand) -> void:
	while true:
		var due := -1
		for i in hand.waits.size():
			if int(hand.waits[i][0]) <= hand.at and (due < 0 or int(hand.waits[i][0]) < int(hand.waits[due][0])):
				due = i
		if due < 0:
			return
		var waiter: Waiter = hand.waits[due][1]
		hand.waits.remove_at(due)
		waiter.over.emit()


func _shots(rng: RandomNumberGenerator) -> void:
	var shots := TelemetryShots.new()
	_say(["shots"])
	var clock := 0.0
	for i in 300:
		clock += rng.randi_range(0, 8) * 0.5
		var what := rng.randi_range(0, 30)
		if what == 0:
			shots.restart_schedule()
			_say(["restart_schedule"])
		elif what == 1:
			shots.restart_names()
			_say(["restart_names"])
		elif what < 8:
			shots.take_asked()
			var said := shots.next_name("asked", "-attempt%d" % rng.randi_range(1, 3))
			_say(["asked", _t(said)])
		else:
			var may := shots.allows(clock)
			_say(["allows", _d(clock), int(may)])
			if may:
				shots.take(clock)
				_say(["take", _d(clock), _t(shots.next_name("lost", ""))])


# ----------------------------------------------------------------------------------------------------- moment ---

func _moment() -> void:
	var tree := get_tree()
	tree.paused = true
	var readout: DebugReadout = _main.get("_readout") as DebugReadout
	var layers: DebugLayers = readout.get("_debug_layers") as DebugLayers
	var player: Stroller = readout.get("_player") as Stroller
	var city: CityMap = readout.get("_map") as CityMap
	var here := player.global_position
	var view := Rect2(here - Vector2(640.0, 360.0), Vector2(1280.0, 720.0))
	_say(["view", _v(view.position), _v(view.size)])
	_startle(layers, here)
	# Every canvas draws itself once more, so that what each lays is heard.
	Heard.manual = false
	Heard.pages.clear()
	Heard.bases.clear()
	var canvases: Array[Node] = tree.root.find_children("*", "CanvasItem", true, false)
	for canvas in canvases:
		(canvas as CanvasItem).queue_redraw()
	await tree.process_frame
	await tree.process_frame
	_say_events(layers)
	_say_agents(layers)
	_say_fields(layers, view)
	_say_shadows(layers, view, canvases)
	_say_bodies(layers, view, player)
	_say_routes(readout)
	_say_ways(readout)
	_say_readout(readout, layers, player, city)
	_done()


## The walker and the car next to her are startled, so that a burst's two rings are among what is asked.
func _startle(layers: DebugLayers, here: Vector2) -> void:
	for cars: bool in [false, true]:
		var nearest: CrowdAgent = null
		for agent: CrowdAgent in layers._agents():
			if agent.is_car() == cars and (nearest == null
					or agent.global_position.distance_to(here) < nearest.global_position.distance_to(here)):
				nearest = agent
		if nearest != null:
			nearest.mood().startle(30.0, 2.0, 50.0, 110.0)


func _say_events(layers: DebugLayers) -> void:
	for instance: EventInstance in layers._live():
		var row: EventDef = instance.get("_def") as EventDef
		var birds := instance.flock_offsets()
		var velocities := instance.flock_velocities()
		var flock := PackedStringArray()
		for i in birds.size():
			flock.append(_v(birds[i]) + _v(velocities[i]))
		_say(["event", instance.row_id(), int(instance.is_gone()), _v(instance.global_position),
				_v(instance.solid_axis()), _v(instance.travel_velocity()), _points(instance.walks()),
				"-" if flock.is_empty() else "".join(flock), _d(instance.age()), int(instance.is_telegraphing()),
				_d(instance.current_intensity()), _d(instance.telegraphs_for()), int(row.ends_the_day()),
				int(row.passes_walls()), _d(instance.core_within()), _d(instance.heard_within()),
				_d(instance.field_rings().y), _shape(instance.field_shape())])


## A ground shape as `kind radius half_length half_extents`, `-` for none.
static func _shape(shape: GroundShape) -> String:
	if shape == null:
		return "-"
	var half := shape.rect_half_extents() if shape.is_rect() else Vector2.ZERO
	var kind := "rect" if shape.is_rect() else ("segment" if shape.is_segment() else "point")
	return "%s,%s,%s,%s" % [kind, _d(shape.rounding_radius()), _d(shape.spine_half_length()), _v(half)]


func _say_agents(layers: DebugLayers) -> void:
	for agent: CrowdAgent in layers._agents():
		var burst := "-"
		if agent.mood().is_startled():
			var jolt := agent.mood().jolt_radii()
			burst = _d(jolt.x) + _d(jolt.y)
		_say(["agent", "car" if agent.is_car() else "walker", _v(agent.global_position), _v(agent.heading()),
				_v(agent.velocity()), _d(agent.speed()), burst])


func _say_fields(layers: DebugLayers, view: Rect2) -> void:
	Heard.walls.clear()
	# The view keeps each cut from picture to picture; every wall is asked anew here, to be heard.
	layers.set("_cuts", {})
	var runs := layers.field_runs(view)
	for wall: Array in Heard.walls:
		_say(["wall", _v(wall[0]), _v(wall[1])])
	for drawn: Array in runs:
		for run: PackedVector2Array in drawn[0]:
			_say(["field", _c(drawn[1]), _points(run)])


## The lines the call of one of the layers' `_draw_…` leaves.
func _lines_of(draws: Callable) -> Array:
	Heard.manual = true
	Heard.calls = []
	draws.call()
	Heard.manual = false
	return Heard.calls


func _say_shadows(layers: DebugLayers, view: Rect2, canvases: Array[Node]) -> void:
	var near := view.grow(200.0)
	# The canvas an event's look casts its shadow on need not stand under the event.
	var cast_by: Dictionary = {}
	for instance: EventInstance in layers._live():
		var look: Object = instance.get("_look") as Object
		for shadow: Object in _shadow_nodes(look):
			cast_by[shadow.get_instance_id()] = instance
	# What each thing near her lays of shadow, by the thing: an event, a walker or a car, a prop.
	var owners: Dictionary = {}
	for canvas in canvases:
		var page: Array = Heard.pages.get(canvas.get_instance_id(), [])
		var casts: Array = []
		for call: Array in page:
			var color: Variant = call[call.size() - 2] if call[0] != "string" else Color.WHITE
			if color is Color and (color as Color).is_equal_approx(Palette.SHADOW):
				casts.append(call)
		if casts.is_empty():
			continue
		var owner: Node = cast_by.get(canvas.get_instance_id(), canvas) as Node
		while owner != null and not (owner is EventInstance or owner is CrowdAgent or owner is Prop
				or owner is Stroller):
			owner = owner.get_parent()
		var group := "other"
		if owner is EventInstance:
			group = "event" if (owner as EventInstance).flock_offsets().is_empty() else "flock"
		elif owner is CrowdAgent:
			group = "agent"
		elif owner is Prop:
			group = "prop"
		elif owner is Stroller:
			group = "her"
		var at: Vector2 = ((owner if owner != null else canvas) as Node2D).global_position
		if not near.has_point(at):
			continue
		for call: Array in casts:
			var frame: Transform2D = call[call.size() - 1]
			match call[0]:
				"picture", "laid":
					var box: Rect2 = frame * (call[1] as Rect2)
					_say(["cast", group, "picture" if call[0] == "picture" else "oval", _v(box.position),
							_v(box.size)])
				"polygon":
					var points: PackedVector2Array = frame * (call[1] as PackedVector2Array)
					_say(["cast", group, "polygon", _points(points)])
				_:
					_say(["cast", group, "other", call[0]])
	# The lines the old view traces for the same things, and hers.
	var whole := _lines_of(layers._draw_shadows).size()
	var told := 0
	for instance: EventInstance in layers._live():
		if instance.is_gone():
			continue
		var outlines := instance.shadow_outlines(instance.global_position)
		told += outlines.size()
		if near.has_point(instance.global_position):
			for outline in outlines:
				var of := "event" if instance.flock_offsets().is_empty() else "flock"
				_say(["shade", of, _points(_closed(outline))])
	for agent: CrowdAgent in layers._agents():
		var outlines := agent.shadow_outlines(agent.global_position)
		told += outlines.size()
		if near.has_point(agent.global_position):
			for outline in outlines:
				_say(["shade", "agent", _points(_closed(outline))])
	for prop: Node2D in layers._current_props():
		if prop is Prop:
			var outlines := (prop as Prop).shadow_outlines(prop.global_position)
			told += outlines.size()
			if near.has_point(prop.global_position):
				for outline in outlines:
					_say(["shade", "prop", _points(_closed(outline))])
	var calls := _lines_of(layers._draw_shadows)
	for i in range(told, whole):
		var call: Array = calls[i]
		_say(["shade", "her", _points(call[1])])


## The canvases a look casts shadows on: its own, and a roadblock's for its barriers and each of its guards, which
## stand in the street outside the event's node.
static func _shadow_nodes(look: Object) -> Array[Object]:
	var nodes: Array[Object] = []
	if look == null:
		return nodes
	var all: Array = [look.get("_shadow")]
	if look is RoadblockLook:
		all.append(look.call("_band_shadow"))
		var posted: Dictionary = look.get("_posted")
		var guards: Array = posted.values()
		guards.append(look.get("_far_node"))
		for guard: Variant in guards:
			if guard != null:
				all.append((guard as Object).get("shadow"))
	for node: Variant in all:
		if node != null:
			nodes.append(node as Object)
	return nodes


static func _closed(outline: PackedVector2Array) -> PackedVector2Array:
	var closed := outline.duplicate()
	closed.append(outline[0])
	return closed


func _say_bodies(layers: DebugLayers, view: Rect2, player: Stroller) -> void:
	var near := view.grow(100.0)
	var world: Node = layers.get("_world") as Node
	for node: Node in DebugLayers.collision_nodes_under(world):
		var at: Vector2 = (node as Node2D).global_position
		var turn: float = (node as Node2D).global_rotation
		var shape := ""
		if node is CollisionPolygon2D:
			var points: PackedVector2Array = (node as CollisionPolygon2D).global_transform \
					* (node as CollisionPolygon2D).polygon
			if not near.has_point(points[0]):
				continue
			shape = "outline %s %s %s" % [_v(Vector2.ZERO), _v(Vector2.RIGHT), _points(points)]
		else:
			if not near.has_point(at):
				continue
			var of: Shape2D = (node as CollisionShape2D).shape
			if of is CircleShape2D:
				shape = "disc %s %s %s" % [_v(at), _v(Vector2.RIGHT), _d((of as CircleShape2D).radius)]
			elif of is RectangleShape2D:
				shape = "rectangle %s %s %s" % [_v(at), _v(Vector2.RIGHT.rotated(turn)),
						_v((of as RectangleShape2D).size * 0.5)]
			elif of is CapsuleShape2D:
				var capsule := of as CapsuleShape2D
				shape = "capsule %s %s %s %s" % [_v(at), _v(Vector2.UP.rotated(turn)),
						_d(maxf(0.0, capsule.height * 0.5 - capsule.radius)), _d(capsule.radius)]
		_say(["solid", shape])
		var drawn := _lines_of(layers._draw_collision_node.bind(node))
		for call: Array in drawn:
			_say_body_line(call)
	_say(["her", _v(player.global_position), int(player.is_carrying()), _shape(player.shape()),
			_shape(player.pram_shape()), _v(layers._pram_position())])
	for node: Node in DebugLayers.collision_nodes_under(player):
		var drawn := _lines_of(layers._draw_collision_node.bind(node))
		_say(["circle", _v((node as Node2D).global_position)])
		for call: Array in drawn:
			_say_body_line(call)
	var strikes := _lines_of(layers._draw_bodies)
	for call: Array in strikes:
		if call[0] == "line" and (call[2] as Color) == DebugLayers.FIELD_LETHAL:
			_say(["strike", _c(call[2]), _points(call[1])])


func _say_body_line(call: Array) -> void:
	match call[0]:
		"line":
			_say(["body", _c(call[2]), _points(call[1])])
		"arc":
			_say(["ring", _c(call[6]), _v(call[1]), _d(call[2]), _d(call[3]), _d(call[4]), call[5]])
		_:
			_say(["other", call[0]])


func _say_routes(readout: DebugReadout) -> void:
	var lines: RouteLines = readout.get("_route_lines") as RouteLines
	var map: CityMap = lines.get("_map") as CityMap
	var day_streets: DayStreets = readout.get("_streets") as DayStreets
	var tree := day_streets.route_tree()
	for branch in tree.branches():
		var edge := map.calm_edge(branch.area)
		for route: Array in branch.routes:
			if route.is_empty():
				continue
			var cells := PackedStringArray()
			var centers := PackedStringArray()
			for cell: Vector2i in route:
				cells.append("%d,%d" % [cell.x, cell.y])
				centers.append(_v(tree.cell_centre(cell)))
			var inside := edge.tile_inside_from(route[0])
			_say(["route", "%d,%d" % [branch.area.x, branch.area.y], ";".join(cells), "".join(centers),
					_v(map.tile_to_world(inside)) if inside.x >= 0 else "-"])
	for call: Array in _lines_of(lines._draw):
		_say(["routeline", _c(call[2]), _points(call[1])])


func _say_ways(readout: DebugReadout) -> void:
	var lines: EventRouteLines = readout.get("_event_routes") as EventRouteLines
	for call: Array in _lines_of(lines._draw):
		match call[0]:
			"line":
				_say(["way", _c(call[2]), _points(call[1])])
			"circle":
				_say(["dot", _c(call[3]), _v(call[1]), _d(call[2])])
			"rect":
				var box: Rect2 = call[1]
				_say(["end", _c(call[2]), _v(box.position), _v(box.size)])
			_:
				_say(["other", call[0]])


func _say_readout(readout: DebugReadout, layers: DebugLayers, player: Stroller, city: CityMap) -> void:
	var day: DayController = readout.get("_day") as DayController
	var baby: Baby = readout.get("_baby") as Baby
	var events: EventManager = readout.get("_events") as EventManager
	var crowd: Crowd = readout.get("_crowd") as Crowd
	var spec: DaySpec = readout.get("_spec") as DaySpec
	var run: RunHeader = readout.get("_run") as RunHeader
	Heard.frames_a_second = 57
	Heard.monitors = {Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME: 123.0,
		Performance.RENDER_TOTAL_OBJECTS_IN_FRAME: 456.0, Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME: 78910.0,
		Performance.TIME_PROCESS: 0.0123, Performance.TIME_PHYSICS_PROCESS: 0.0045}
	readout._write_the_readout()
	var status: Label = readout.get("_status") as Label
	var here := player.global_position
	var tile := city.world_to_tile(here)
	var view := FrameRecorder._view_size()
	var ratio: float = view["device_pixel_ratio"]
	_say(["readout", run.run_seed(), run.day() if spec.section_kind() == DaySpec.Section.NONE else spec.day_number(),
			_t(spec.title()), day.phase(), _d(day.seconds_left()), _v(here), tile.x, tile.y, city.tile_at(tile),
			int(city.is_calm_zone(here)), int(city.is_alley(here)), _d(player.current_speed()),
			_d(player.run_excess_ratio()), events.active_count(), events.planned_count(), events.owed_ahead(),
			crowd.agent_count(), view["window_width"], view["window_height"], _d(ratio), view["drawn_width"],
			view["drawn_height"], _d(baby.last_frame_incoming()), _d(baby.last_frame_decay()),
			_t(BuildInfo.build_text()), _t(status.text)])
