extends RefCounted
## What a run of the old game does over long random sequences of the calls a part makes on it, and what it writes down after
## each, for `game/crates/facts/tests/old_game/run.rs`.
##
## Every number with a point is written by its bits, so that a comparison is to the bit. A save of the run (`run_data()`)
## and its checkpoint are written again only when they changed. Nothing here touches a file of the player's: a `RunState`
## reads and writes nothing.

const OPS: Array[String] = [
	"start_run", "begin_day", "finish_day", "finish_day", "finish_day", "finish_day", "choose_mode",
	"restore_mode", "settle", "complete", "complete", "fail", "set_day", "set_nerves", "add_scar", "one_shot",
	"paste", "tear", "count_tear", "pasted_through", "pelican", "hint", "hint", "refund", "alley", "fenced",
	"last_day", "reload_note", "section", "ticks", "sabotage", "package", "put_down", "progress", "arcs",
	"reload",
]
const HINTS: Array[String] = ["way_to_park", "walk_wide", "seen/fire", "seen/dog", "head_home"]
const SCARS: Array[String] = ["fire", "barricade", "crash"]
const CAUSES: Array[String] = ["car_strike", "cyclist", "charging_dog", "night_raid", ""]
const STRUCK: Array[String] = ["", "pelican", "cyclist", "alley_robbery"]
const GROUPS: Array[String] = ["crowd", "traffic", "self", "homeless_yeller", "leaf_blower", "construction"]

var _rng := RandomNumberGenerator.new()
var _run: RunState
var _news: Array = []
var _lines: Array = []
var _last_data := ""
var _last_checkpoint := ""

var _root: Window

func record(folder: String, is_large: bool) -> void:
	var seeds := 40 if is_large else 6
	var steps := 400 if is_large else 25
	_root = (Engine.get_main_loop() as SceneTree).root
	_listen()
	var runs: Array = []
	for index in seeds:
		_rng.seed = 1000003 * (index + 1)
		runs.append(_one_run(steps))
	var answers := {"clocks": _clocks(), "causes": _causes(), "runs": runs}
	var file := FileAccess.open(folder.path_join("run.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(answers, "", false))
	file.close()

func _listen() -> void:
	var bus: Node = _root.get_node("EventBus")
	bus.connect("nerves_changed", func(n: int) -> void: _news.append(["nerves", n]))
	bus.connect("resistance_progress_changed", func(n: int) -> void: _news.append(["progress", n]))
	bus.connect("resistance_step_completed", func(n: int) -> void: _news.append(["completed", n]))
	bus.connect("resistance_step_failed", func(n: int) -> void: _news.append(["failed", n]))
	bus.connect("run_ended", func(n: int) -> void: _news.append(["ended", n]))
	bus.connect("went_back_to_a_checkpoint",
			func(day: int, lost: int) -> void: _news.append(["went_back", day, lost]))

func _bits(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	bytes.reverse()
	return bytes.hex_encode()

## The value with every float written by its bits; an int stays an int, so the two are told apart.
func _plain(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			var number: float = value
			return "#" + _bits(number)
		TYPE_DICTIONARY:
			var found: Dictionary = value
			var out := {}
			for key: Variant in found:
				out[str(key)] = _plain(found[key])
			return out
		TYPE_ARRAY:
			var list: Array = value
			var out: Array = []
			for one: Variant in list:
				out.append(_plain(one))
			return out
	return value

func _clocks() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var out: Array = []
	for index in 200:
		var seconds := rng.randf_range(0.0, 6000.0)
		if index % 4 == 0:
			seconds = float(rng.randi_range(0, 4000)) / 30.0
		out.append([_bits(seconds), RunState.format_clock(seconds),
				RunState.format_clock_hundredths(seconds), RunState.format_clock_seconds(seconds)])
	return out

func _causes() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	var out: Array = []
	for index in 300:
		var result: int = rng.randi_range(0, 3)
		var reason: String = CAUSES[rng.randi_range(0, CAUSES.size() - 1)]
		var struck: String = STRUCK[rng.randi_range(0, STRUCK.size() - 1)]
		var landed := {}
		var pairs: Array = []
		for _one in rng.randi_range(0, 4):
			var name: String = GROUPS[rng.randi_range(0, GROUPS.size() - 1)]
			var points := float(rng.randi_range(0, 4)) * 1.5
			landed[name] = points
		for name: String in landed:
			var points: float = landed[name]
			pairs.append([name, _bits(points)])
		var named := LossCause.of(result as GameEnums.DayResult, reason, struck, landed)
		out.append([result, reason, struck, pairs, named, LossCause.names_one_thing(named)])
	return out

func _one_run(steps: int) -> Array:
	_run = RunState.new()
	_run.use_trace(RunTrace.new(func(kind: String, text: String) -> void: _lines.append([kind, text])))
	_last_data = ""
	_last_checkpoint = ""
	var out: Array = []
	out.append(_step("start_run", [_rng.randi()]))
	for _index in steps:
		var op: String = OPS[_rng.randi_range(0, OPS.size() - 1)]
		out.append(_step(op, _arguments(op)))
	return out

func _arguments(op: String) -> Array:
	match op:
		"start_run":
			return [_rng.randi()]
		"finish_day":
			# The result, and the section whose rules it is, 0 for an ordinary day.
			var section := 0
			if _rng.randi_range(0, 9) == 0:
				section = _rng.randi_range(1, 2)
			return [_rng.randi_range(0, 3), section]
		"choose_mode", "restore_mode":
			return [_rng.randi_range(0, 3) == 0]
		"settle":
			return [_rng.randi_range(-1, 3), _rng.randi_range(0, 3)]
		"complete":
			return [_rng.randi_range(0, 14), _rng.randi_range(0, 1) == 1]
		"fail":
			return [_rng.randi_range(0, 14)]
		"set_day":
			return [_rng.randi_range(1, 14)]
		"set_nerves":
			return [_rng.randi_range(1, 5)]
		"add_scar":
			var x := 10.5 + 1.0 * _rng.randi_range(0, 2) * _rng.randf()
			var y := 20.25 + 3.0 * _rng.randi_range(0, 2)
			return [SCARS[_rng.randi_range(0, 2)], _bits(x), _bits(y)]
		"one_shot":
			return ["shot_%d" % _rng.randi_range(0, 5)]
		"paste":
			return [_rng.randi_range(0, 3), _rng.randi_range(0, 2), _rng.randi_range(0, 4),
					_rng.randi_range(0, 1) == 1, 1 if _rng.randi_range(0, 1) == 1 else -1]
		"tear":
			return [_rng.randi_range(0, 3), _rng.randi_range(0, 2), _rng.randi_range(0, 3)]
		"pasted_through":
			return [_rng.randi_range(0, 14)]
		"hint":
			return [HINTS[_rng.randi_range(0, HINTS.size() - 1)], _rng.randi_range(0, 4) == 0]
		"refund":
			return [HINTS[_rng.randi_range(0, HINTS.size() - 1)]]
		"alley":
			return [_rng.randi_range(0, 3), _rng.randi_range(0, 3)]
		"fenced":
			return [_rng.randi_range(-1, 3), _rng.randi_range(0, 3), _rng.randi_range(1, 4)]
		"last_day":
			return [_bits(_rng.randf_range(0.0, 600.0))]
		"section":
			return [_rng.randi_range(0, 2)]
		"ticks":
			return [_rng.randi_range(0, 200000)]
		"progress":
			return [_rng.randi_range(0, 7)]
		"arcs":
			return [_rng.randi_range(0, 3), _rng.randi_range(0, 3), _rng.randi_range(0, 2), _rng.randi_range(1, 14)]
	return []

func _float_of(bits: String) -> float:
	var bytes := bits.hex_decode()
	bytes.reverse()
	return bytes.decode_double(0)

## Makes the call, then writes down what the run answers to it.
func _step(op: String, a: Array) -> Dictionary:
	_news.clear()
	_lines.clear()
	var answers := {}
	var calendar := _run.calendar()
	match op:
		"start_run":
			var seed_value: int = a[0]
			_run.start_run(seed_value)
		"begin_day":
			calendar.begin_day()
		"finish_day":
			var result: int = a[0]
			var section: int = a[1]
			var spec: DaySpec = null
			if section != 0:
				spec = DaySpec.for_section(section, RunConfig.FINALE_LENGTH_SECONDS)
			answers["goes_on"] = calendar.finish_day(result as GameEnums.DayResult, spec)
		"choose_mode":
			var hard: bool = a[0]
			calendar.choose_mode(hard)
		"restore_mode":
			var hard: bool = a[0]
			calendar.restore_mode(hard)
		"settle":
			var x: int = a[0]
			var y: int = a[1]
			calendar.remember_where_she_settled(Vector2i(x, y))
		"complete":
			var step: int = a[0]
			var counts: bool = a[1]
			_run.complete_resistance_step(step, counts)
		"fail":
			var step: int = a[0]
			_run.fail_resistance_step(step)
		"set_day":
			var day: int = a[0]
			_run.header().set_day(day)
		"set_nerves":
			var nerves: int = a[0]
			_run.header().set_nerves(nerves)
		"add_scar":
			var id: String = a[0]
			var x: String = a[1]
			var y: String = a[2]
			_run.add_scar(id, Vector2(_float_of(x), _float_of(y)))
		"one_shot":
			var id: String = a[0]
			if not _run.attempt_spend().consumed_one_shots().has(id):
				_run.attempt_spend().consumed_one_shots().append(id)
		"paste":
			var x: int = a[0]
			var y: int = a[1]
			var kind: int = a[2]
			var offset: bool = a[3]
			var side: int = a[4]
			_run.posters().paste(Vector2i(x, y), kind, offset, side)
		"tear":
			var x: int = a[0]
			var y: int = a[1]
			var which: int = a[2]
			answers["tore"] = _run.posters().tear(Vector2i(x, y), which)
		"count_tear":
			_run.posters().count_a_tear()
		"pasted_through":
			var day: int = a[0]
			_run.posters().mark_pasted_through(day)
		"pelican":
			_run.pelican().count_a_draw()
		"hint":
			var id: String = a[0]
			var stays: bool = a[1]
			answers["shows"] = _run.hints().record_show(StringName(id), stays)
		"refund":
			var id: String = a[0]
			_run.hints().refund_show(StringName(id))
		"alley":
			var x: int = a[0]
			var y: int = a[1]
			_run.facts().record_completed_alley_tile(Vector2i(x, y))
		"fenced":
			var x: int = a[0]
			var y: int = a[1]
			var act: int = a[2]
			_run.facts().remember_fenced_park(Vector2i(x, y), act)
		"last_day":
			var seconds: String = a[0]
			_run.facts().set_last_day_seconds(_float_of(seconds))
		"reload_note":
			_run.facts().note_a_reload_mid_day()
		"section":
			var section: int = a[0]
			_run.facts().set_escape_section(section)
		"ticks":
			var ticks: int = a[0]
			_run.header().set_play_ticks(ticks)
			_run.header().count_a_play_tick()
		"sabotage":
			_run.resistance().record_the_sabotage()
		"package":
			_run.resistance().pick_up_package()
		"put_down":
			_run.resistance().put_down_package()
		"progress":
			var count: int = a[0]
			_run.resistance().set_progress(count)
		"arcs":
			var x: int = a[0]
			var y: int = a[1]
			var stage: int = a[2]
			var day: int = a[3]
			_run.attempt_spend().block_arcs().restore({
				"stage": [{"x": x, "y": y, "v": stage}], "changed_on": [{"x": x, "y": y, "v": day}]})
		"reload":
			# The save as the old game writes it to text, then read back as a loaded game reads it.
			var text := JSON.stringify(_run.run_parts().run_data())
			a = [text]
			var data: Dictionary = JSON.parse_string(text)
			_run.run_parts().restore_run_data(data)
	answers.merge(_questions())
	return {"op": op, "a": a, "r": answers}

func _questions() -> Dictionary:
	var calendar := _run.calendar()
	var out := {}
	var data := JSON.stringify(_plain(_run.run_parts().run_data()), "", false)
	if data != _last_data:
		out["data"] = data
		_last_data = data
	var checkpoint := JSON.stringify(_plain(calendar.checkpoint()), "", false)
	if checkpoint != _last_checkpoint:
		out["checkpoint"] = checkpoint
		_last_checkpoint = checkpoint
	var day := _run.header().day()
	var events := calendar.day_rng()
	var crowd := calendar.day_rng(day, "crowd")
	var graffiti := _run.run_rng("graffiti")
	var settled: Array = []
	for block: Vector2i in calendar.settled_this_act():
		settled.append([block.x, block.y])
	var scars: Array = []
	for id: String in SCARS:
		var at := _run.attempt_spend().scar_position(id)
		var every: Array = []
		for one: Vector2 in _run.attempt_spend().scar_positions(id):
			every.append([_bits(one.x), _bits(one.y)])
		scars.append([_run.attempt_spend().has_scar(id), _bits(at.x), _bits(at.y), every])
	var walls: Array = []
	for x in 4:
		for y in 3:
			var tile := Vector2i(x, y)
			walls.append([_run.posters().has_sheet(tile), _run.posters().has_intact_sheet(tile),
					_run.posters().is_torn(tile)])
	var shows: Array = []
	for id: String in HINTS:
		shows.append(_run.hints().shows_left(StringName(id), 3))
	var under: Array = []
	var found := _run.hints().shown_under(&"seen")
	for name: StringName in found:
		under.append([String(name), found[name]])
	out.merge({
		"hard": calendar.in_hard_mode(),
		"settled": settled,
		"act": calendar.current_act(),
		"final": calendar.is_final_day(),
		"good": calendar.earned_good_ending(),
		"sabotage": _run.sabotage_available(),
		"joined": _run.has_joined_resistance(),
		"taken": _run.neighbor_was_taken(),
		"goes_back": calendar.a_loss_goes_back_to_the_checkpoint(),
		"day_draw": events.randi(),
		"crowd_draw": _bits(crowd.randf()),
		"run_draw": graffiti.randi(),
		"ticks": _run.header().play_ticks(),
		"seconds": _bits(_run.header().play_seconds()),
		"short": _run.facts().total_time_is_short(),
		"scars": scars,
		"walls": walls,
		"tears": _run.posters().tears_made(),
		"draws": _run.pelican().draws(),
		"shows_left": shows,
		"under": under,
		"news": _news.duplicate(true),
		"lines": _lines.duplicate(true),
	})
	return out
