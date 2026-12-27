extends Node
## Asks the old `GameSave` what it writes and what it reads back, and the old `VisitCounter` which names
## it sends, and writes the answers down; `ask.sh` beside it runs this and says how. The words after
## `--`: the folder, and `small` or `large`.
##
## `saves.answers` is one JSON value a line. A case is `{"in": text}`, a save as a file holds it, and
## what the old game made of it in a run begun on seed 1: `"read"` (nothing, or whether a day was under
## way), `"again"` (the run written out after), and where a day was under way `"charged"` and `"back"`
## (the run after the charge, and whether that went back to the checkpoint). Every save names the
## build by `BUILD_LINE` in place of the old game's own line, and the first line holds it.
##
## `counts.answers` is one value a line too: `{"tell": [name, words...], "at": [run day, hard, there]}`
## and `"sent"`, the names the page was handed after it, `there` being whether the page's counter had
## loaded. A line `{"new": true}` begins a page anew, and `{"options": ...}` holds what a count is sent
## with.

const EVENT_BUS_SCRIPT := preload("res://src/autoload/event_bus.gd")
const SCRATCH := "save.json"
## The line every recorded save names its build by. The old game's own names the commit, so with it the
## answers would come out otherwise at every commit, and the cuts, which go by a text's length, would
## fall elsewhere.
const BUILD_LINE := "v0.0.0 (recorded)"
const ROWS: Array[String] = ["charging_dog", "charging_dog_tutorial", "alley_robbery", "task_guard",
		"burning_building", "dog_walker", "chatting_mother", "checkpoint_hut", "cyclist"]
const ONE_SHOTS: Array[String] = ["fire_truck", "a_one_shot", "burnt \"door\"", "Überfall", ""]
const HINTS: Array[StringName] = [&"run", &"calm", &"push_poster", &"home"]

var _rng := RandomNumberGenerator.new()
var _lines := PackedStringArray()
var _folder := ""


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	_folder = words[0]
	var large := words[1] == "large"
	_rng.seed = hash("saves-and-counts")
	_ask_the_saves(150 if large else 20, 800 if large else 120)
	_write("saves.answers")
	_ask_the_counts(120 if large else 3, 400 if large else 260)
	_write("counts.answers")
	get_tree().quit()


func _write(file_name: String) -> void:
	var file := FileAccess.open(_folder.path_join(file_name), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("ask: %s, %d lines" % [file_name, _lines.size()])
	_lines.clear()


func _say(value: Dictionary) -> void:
	_lines.append(JSON.stringify(value))


# ------------------------------------------------------------------- saves ---

func _ask_the_saves(runs: int, mutations: int) -> void:
	_say({"build": BUILD_LINE})
	var texts: Array[String] = []
	for i in runs:
		var run := _a_run(i)
		var walk := _rng.randi_range(0, 2)
		var text := _file_text(run, walk == 1, walk == 2)
		texts.append(text)
		_read_back(text)
		# Half of them are read and written once more, as a game taken up twice holds them.
		if i % 2 == 0:
			var second := RunState.new()
			second.start_run(1)
			var save := _save_holding(text)
			save._read_now(second)
			save.free()
			var later := _file_text(second, walk == 1, false)
			texts.append(later)
			_read_back(later)
	# Every refusal and every odd shape there is a name for, and then drawn ones.
	var fixed := _fixed_mutations(texts[texts.size() - 1])
	for text in fixed:
		_read_back(text)
	for i in mutations - fixed.size():
		_read_back(_mutated(texts[_rng.randi_range(0, texts.size() - 1)]))


## A save as the old game writes it, but for the build's line.
func _file_text(run: RunState, day_under_way: bool, section_under_way: bool) -> String:
	var data := GameSave._file_data(run, day_under_way, section_under_way)
	data["build"] = BUILD_LINE
	return JSON.stringify(data)


func _save_holding(text: String) -> GameSave:
	var path := _folder.path_join(SCRATCH)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return GameSave.new(path)


func _read_back(text: String) -> void:
	var run := RunState.new()
	run.start_run(1)
	var save := _save_holding(text)
	var read := save._read_now(run)
	save.free()
	DirAccess.remove_absolute(_folder.path_join(SCRATCH))
	var answer := {"in": text, "read": read,
			"again": _file_text(run, false, false)}
	if read.get("day_under_way", false):
		answer["back"] = run.calendar().a_loss_goes_back_to_the_checkpoint()
		run.calendar().finish_day(GameEnums.DayResult.LOST_HARD_FAIL)
		answer["charged"] = _file_text(run, false, false)
	_say(answer)


## A run some days in, made by the game's own writers.
func _a_run(number: int) -> RunState:
	var run := RunState.new()
	run.start_run(_rng.randi() if number % 5 != 0 else number + 1)
	if number % 4 == 1:
		run.calendar().choose_mode(true)
	# The first fourteen stand on each day in turn; the others wherever their days leave them.
	var days := number if number < 14 else _rng.randi_range(0, 16)
	for i in days:
		_live_a_day(run, number < 14 or _rng.randf() < 0.75)
		if run.header().ending() != GameEnums.Ending.NONE:
			break
	_live_some(run)
	if number % 7 == 3:
		run.header().set_nerves(1)
	if number % 9 == 4:
		run.facts().set_escape_section(_rng.randi_range(1, 2))
	return run


func _live_a_day(run: RunState, wins: bool) -> void:
	run.calendar().begin_day()
	_live_some(run)
	if _rng.randf() < 0.7:
		run.calendar().remember_where_she_settled(_cell())
	var result := GameEnums.DayResult.WON
	if not wins:
		result = _rng.randi_range(1, 3) as GameEnums.DayResult
	run.calendar().finish_day(result)


func _cell() -> Vector2i:
	return Vector2i(_rng.randi_range(-1, 20), _rng.randi_range(-1, 20))


func _live_some(run: RunState) -> void:
	var day := run.header().day()
	run.header().set_play_ticks(run.header().play_ticks() + _rng.randi_range(0, 20000))
	if _rng.randf() < 0.4:
		run.complete_resistance_step(_rng.randi_range(1, 16), _rng.randf() < 0.6)
	if _rng.randf() < 0.2:
		run.fail_resistance_step(_rng.randi_range(1, 16))
	if _rng.randf() < 0.2:
		run.add_scar(ROWS[_rng.randi_range(0, ROWS.size() - 1)],
				Vector2(_rng.randf_range(-3000.0, 3000.0), _rng.randi_range(-99, 99) * 0.5))
	if _rng.randf() < 0.2:
		var spent := ONE_SHOTS[_rng.randi_range(0, ONE_SHOTS.size() - 1)]
		if spent not in run.attempt_spend().consumed_one_shots():
			run.attempt_spend().consumed_one_shots().append(spent)
	if _rng.randf() < 0.15:
		var block := _cell()
		var plan := BlockPlan.of(GameEnums.BlockPurpose.RESIDENTIAL).then(
				GameEnums.BlockPurpose.BURNT_OUT, 1, GameEnums.BlockCause.FIRE)
		run.attempt_spend().block_arcs().apply_cause({block: plan}, block,
				GameEnums.BlockCause.FIRE, day)
	if _rng.randf() < 0.3:
		var side := -1 if _rng.randf() < 0.5 else 1
		run.posters().paste(_cell(), _rng.randi_range(0, 4), _rng.randf() < 0.3, side)
		run.posters().mark_pasted_through(day)
		if _rng.randf() < 0.5:
			var sheet := _cell()
			run.posters().paste(sheet, _rng.randi_range(0, 4), false, 1)
			run.posters().paste(sheet, _rng.randi_range(0, 4), true, 1)
			if run.posters().tear(sheet, run.posters().tears_made()):
				run.posters().count_a_tear()
	for i in _rng.randi_range(0, 2):
		run.pelican().count_a_draw()
	if _rng.randf() < 0.3:
		run.hints().record_show(HINTS[_rng.randi_range(0, HINTS.size() - 1)], _rng.randf() < 0.3)
	if _rng.randf() < 0.2:
		run.resistance().pick_up_package()
	if _rng.randf() < 0.05:
		run.resistance().record_the_sabotage()
	if _rng.randf() < 0.2:
		run.facts().record_completed_alley_tile(_cell())
	if _rng.randf() < 0.15:
		run.facts().remember_fenced_park(_cell(), _rng.randi_range(2, 4))
	if _rng.randf() < 0.3:
		run.facts().set_last_day_seconds(_rng.randf_range(0.0, 400.0))
	if _rng.randf() < 0.1:
		run.facts().note_a_reload_mid_day()


## The odd values a key may be found holding.
func _odd() -> Variant:
	var odd: Array = [null, true, false, 0, 1, 7, 7.9, -3, "7", "v7", "x", "", [], {}, [1], {"x": 1}]
	return odd[_rng.randi_range(0, odd.size() - 1)]


func _fixed_mutations(text: String) -> Array[String]:
	var data: Dictionary = JSON.parse_string(text)
	var found: Array[String] = ["", " ", "{", "}", "[1]", "null", "7", "\"text\"", "{}",
			text.substr(0, text.length() >> 1), text + "x", text + " {}", JSON.stringify(data, "\t"),
			" \n" + text + "\n"]
	var versions: Array = [6, 8, 7.0, 7.9, "7", "v7", "7.5", "-7", true, null, [], {}]
	for version: Variant in versions:
		found.append(_with(data, "format_version", version))
	for key: String in data.keys():
		found.append(_without(data, key))
	found.append(_with(data, "one_more", [1, 2]))
	var flags: Array = [null, true, false, 0, 1.5, "true", [], {}]
	for key: String in ["hard_mode", "day_under_way", "section_under_way"]:
		for flag: Variant in flags:
			found.append(_with(data, key, flag))
	var riders: Array = [null, [], {}, 3]
	for key: String in ["posters", "pelican", "hints"]:
		for rider: Variant in riders:
			found.append(_with(data, key, rider))
	var state: Dictionary = data["state"]
	for field: String in state.keys():
		found.append(_with(data, "state", _less(state, field)))
	var whole := _less(data, "checkpoint")
	var checkpoints: Array = [null, [], {}, 4, {"state": []}, {"state": {}}, whole,
			{"state": _less(state, "day")}, {"state": state}]
	for kept: Variant in checkpoints:
		found.append(_with(data, "checkpoint", kept))
	return found


func _less(data: Dictionary, key: String) -> Dictionary:
	var copy := data.duplicate(true)
	copy.erase(key)
	return copy


func _without(data: Dictionary, key: String) -> String:
	return JSON.stringify(_less(data, key))


func _with(data: Dictionary, key: String, value: Variant) -> String:
	var copy := data.duplicate(true)
	copy[key] = value
	return JSON.stringify(copy)


## A save with one thing about it changed: cut short, or a key of the file or of its checkpoint gone
## or holding something else. What stands inside a part's own record is the part's, not the save's.
func _mutated(text: String) -> String:
	if _rng.randf() < 0.1:
		return text.substr(0, _rng.randi_range(0, text.length()))
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return text
	var data: Dictionary = parser.data
	var key: String = data.keys()[_rng.randi_range(0, data.size() - 1)]
	if _rng.randf() < 0.3:
		return _without(data, key)
	if key == "checkpoint" and _rng.randf() < 0.7 and data[key] is Dictionary:
		var kept: Dictionary = data[key]
		var state: Dictionary = kept.get("state", {})
		if not state.is_empty():
			var field: String = state.keys()[_rng.randi_range(0, state.size() - 1)]
			var copy := kept.duplicate(true)
			copy["state"] = _less(state, field)
			return _with(data, key, copy)
	if key in ["state", "escape_section", "completed_resistance_alley_tiles", "fenced_park",
			"fenced_park_act", "last_day_seconds", "reloaded_mid_day"]:
		return _without(data, key)
	return _with(data, key, _odd())


# ------------------------------------------------------------------ counts ---

var _sent: Array[String] = []
var _there := true
var _options_said := false


func _count_script(script: String) -> void:
	var from := script.find("count(") + 6
	var options: Dictionary = JSON.parse_string(script.substr(from, script.find("); }") - from))
	if not _options_said:
		_options_said = true
		_say({"options": options})
	var path: String = options["path"]
	_sent.append(path)


func _is_there() -> bool:
	return _there


func _ask_the_counts(pages: int, steps: int) -> void:
	for page in pages:
		var run := RunState.new()
		run.start_run(1)
		var counter := VisitCounter.new()
		counter.configure(RunConfig.parse(PackedStringArray(), "", false), run)
		counter.send_through(GoatCounterOutbox.new(_count_script),
				GoatCounterPlatform.new(true, false, _is_there, "release"))
		var bus: EVENT_BUS_SCRIPT = EVENT_BUS_SCRIPT.new()
		var flow := RunFlow.new()
		counter.listen(bus)
		counter.listen_to_the_flow(flow)
		_say({"new": true})
		var mode_hard := false
		_there = page % 2 == 0
		for step in steps:
			if _rng.randf() < 0.05:
				_there = not _there
			elif _rng.randf() < 0.1:
				_there = true
			if _rng.randf() < 0.05:
				mode_hard = not mode_hard
				run.calendar().restore_mode(mode_hard)
			if _rng.randf() < 0.08:
				run.header().set_day(_day())
			var at := [run.header().day(), mode_hard, _there]
			_sent = []
			var told := _tell(bus, flow)
			_say({"tell": told, "at": at, "sent": _sent})
		counter.free()
		bus.free()


## Day 1 and day 2 often, since their milestones are theirs alone.
func _day() -> int:
	var days: Array[int] = [1, 1, 1, 2, 2, 2, 3, 5, 9, 14, 15, 16]
	return days[_rng.randi_range(0, days.size() - 1)]


func _yes() -> bool:
	return _rng.randf() < 0.5


## Tells the counter one thing drawn and says which, as the words a test makes it of.
func _tell(bus: EVENT_BUS_SCRIPT, flow: RunFlow) -> Array:
	var day := _day()
	var row := ROWS[_rng.randi_range(0, ROWS.size() - 1)]
	var yes := _yes()
	var step := _rng.randi_range(1, 6) if _rng.randf() < 0.9 else _rng.randi_range(0, 40)
	var lesser := _rng.randi_range(0, 3)
	var ghost := Node2D.new()
	var said: Array = []
	match _rng.randi_range(0, 46):
		0:
			said = ["run_begun", day, yes]
			bus.run_begun.emit(day, yes)
		1:
			var causes: Array[String] = ["", "car", "traffic", "crowd", "charging-dog"]
			var cause := causes[_rng.randi_range(0, causes.size() - 1)]
			said = ["day_ended", day, lesser, cause]
			bus.day_ended.emit(day, lesser as GameEnums.DayResult, cause, 12.0)
		2:
			said = ["run_restarted", day]
			bus.run_restarted.emit(day)
		3:
			var ending := maxi(lesser, 1)
			said = ["run_ended", ending]
			bus.run_ended.emit(ending as GameEnums.Ending)
		4, 5:
			said = ["resistance_contact_available", step]
			bus.resistance_contact_available.emit(step)
		6, 7:
			said = ["resistance_step_completed", step]
			bus.resistance_step_completed.emit(step)
		8:
			said = ["resistance_step_failed", step]
			bus.resistance_step_failed.emit(step)
		9:
			said = ["resistance_mark_seen", step]
			bus.resistance_mark_seen.emit(step)
		10:
			said = ["event_sighted", row]
			bus.event_sighted.emit(row)
		11:
			said = ["event_lit_unmet", row]
			bus.event_lit_unmet.emit(row)
		12:
			said = ["city_gone_dark"]
			bus.city_gone_dark.emit()
		13:
			said = ["pursuit_warned", row]
			bus.pursuit_warned.emit(row)
		14:
			said = ["pursuit_began", row]
			bus.pursuit_began.emit(row)
		15:
			said = ["pursuit_caught", row]
			bus.pursuit_caught.emit(row)
		16:
			said = ["pursuit_cut_short", row]
			bus.pursuit_cut_short.emit(row)
		17:
			said = ["pursuit_ended", row, yes]
			bus.pursuit_ended.emit(row, yes)
		18:
			said = ["encounter_seen", day, row]
			bus.encounter_seen.emit(day, row)
		19:
			var seen := _yes()
			said = ["encounter_influenced", day, row, seen]
			bus.encounter_influenced.emit(day, row, seen)
		20:
			said = ["encounter_passed", day, row]
			bus.encounter_passed.emit(day, row)
		21:
			said = ["run_bout_began", day]
			bus.run_bout_began.emit(day)
		22:
			said = ["pelican_spawned"]
			bus.pelican_spawned.emit(ghost)
		23:
			said = ["pelican_sighted"]
			bus.pelican_sighted.emit(ghost)
		24:
			said = ["pelican_excited_her"]
			bus.pelican_excited_her.emit(ghost)
		25:
			said = ["pelican_struck_her"]
			bus.pelican_struck_her.emit(ghost)
		26:
			said = ["poster_torn"]
			bus.poster_torn.emit()
		27:
			said = ["poster_pursuit_sent"]
			bus.poster_pursuit_sent.emit()
		28:
			said = ["passer_by_taken"]
			bus.passer_by_taken.emit()
		29:
			said = ["player_detained", row]
			bus.player_detained.emit(row)
		30:
			said = ["escape_begun"]
			bus.escape_begun.emit()
		31:
			said = ["escape_city_entered"]
			bus.escape_city_entered.emit()
		32:
			said = ["escape_lost"]
			bus.escape_lost.emit(1, 1)
		33:
			said = ["escape_out"]
			bus.escape_out.emit(0)
		34:
			var by_key := _yes()
			said = ["controls_chosen", yes, by_key]
			bus.controls_chosen.emit(yes, by_key)
		35:
			said = ["road_entered"]
			bus.road_entered.emit()
		36:
			said = ["calm_ground_entered"]
			bus.calm_ground_entered.emit()
		37:
			var places: Array[String] = ["NONE", "REMEMBERED_PARK_JUNCTION", "REMEMBERED_PARK",
					"DEAD_END", "PARK"]
			var place := _rng.randi_range(0, 4)
			said = ["tutorial_place_entered", places[place]]
			var index := TutorialRoute.Place.keys().find(places[place])
			bus.tutorial_place_entered.emit(index as TutorialRoute.Place)
		38:
			said = ["return_phase_started"]
			bus.return_phase_started.emit()
		39:
			said = ["run_mode_chosen", yes, day]
			bus.run_mode_chosen.emit(yes, day)
		40:
			var checkpoints: Array[int] = [1, 4, 8, 12]
			said = ["went_back_to_a_checkpoint", checkpoints[lesser], day]
			bus.went_back_to_a_checkpoint.emit(checkpoints[lesser], day)
		_:
			# A walk begins often: what follows is counted under it.
			said = ["day_started", day]
			var spec: DaySpec
			if day < DaySpec.BUILDING_DAY:
				spec = DaySpec.for_day(day, 210.0)
			else:
				spec = DaySpec.for_section(DaySpec.Section.BUILDING if day == DaySpec.BUILDING_DAY
						else DaySpec.Section.CITY, 180.0)
			flow.day_started.emit(spec)
	ghost.free()
	return said
