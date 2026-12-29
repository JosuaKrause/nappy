extends RefCounted
## The questions `days.gd` asks the old game and how its answers are written, for
## `game/crates/rows/tests/old_game_days.rs` to give the same.
##
## One line an answer, tab-separated: what it is about, its key and its value. The inputs the flags are asked over are
## lines of their own, which the Rust side reads, so they are stated here alone. A case's getters that answer what the
## first case (no word, no query, a debug build) answers are left out, on both sides.

var _lines: PackedStringArray = []
var _baseline_flags: Dictionary = {}
var _baseline_config: Dictionary = {}


## Writes every answer into the file `path`.
func write(path: String) -> void:
	_texts()
	_days()
	_lessons()
	_steps()
	_word_readers()
	_cases()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()


## ---- how a value is written ----

func _text(value: String) -> String:
	return "\"" + _escape(value) + "\""


func _escape(value: String) -> String:
	return value.replace("\\", "\\\\").replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t") \
			.replace("\u001f", "\\u").replace("\"", "\\\"")


func _number(value: float) -> String:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return "f" + ("nan" if is_nan(value) else bytes.hex_encode())


func _single(value: float) -> String:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(4)
	bytes.encode_float(0, value)
	return "nan" if is_nan(value) else bytes.hex_encode()


func _value(value: Variant) -> String:
	match typeof(value):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			var flag: bool = value
			return "true" if flag else "false"
		TYPE_INT:
			var whole: int = value
			return str(whole)
		TYPE_FLOAT:
			var real: float = value
			return _number(real)
		TYPE_STRING, TYPE_STRING_NAME:
			var text: String = str(value)
			return _text(text)
		TYPE_VECTOR2:
			var place: Vector2 = value
			return "v(%s,%s)" % [_single(place.x), _single(place.y)]
		TYPE_DICTIONARY:
			var record: Dictionary = value
			var entries: PackedStringArray = []
			for key: Variant in record:
				entries.append("%s:%s" % [_value(key), _value(record[key])])
			return "{%s}" % ",".join(entries)
		_:
			var list: Array = Array(value)
			var items: PackedStringArray = []
			for item: Variant in list:
				items.append(_value(item))
			return "[%s]" % ",".join(items)


func _say(about: String, key: String, value: Variant) -> void:
	_lines.append("%s\t%s\t%s" % [about, key, _value(value)])


## ---- the texts ----

func _texts() -> void:
	var script: Script = load("res://src/ui/texts.gd")
	var constants: Dictionary = script.get_script_constant_map()
	for name: String in constants:
		var value: Variant = constants[name]
		if typeof(value) == TYPE_DICTIONARY:
			var record: Dictionary = value
			for key: Variant in record:
				_say("text", "%s[%s]" % [name, _value(key)], record[key])
		else:
			_say("text", name, value)
	for cause: String in ["crowd", "traffic", "self", "cyclist", "", "Crowd", "car_strike"]:
		_say("text", "crying_reason(%s)" % _escape(cause), Texts.crying_reason(cause))
	for nerves: int in range(-2, 9):
		_say("text", "nerve_stars(%d)" % nerves, Texts.nerve_stars(nerves))


## ---- the day's spec ----

func _spec_answers(name: String, spec: DaySpec, rows: EventCatalogue) -> void:
	var about: String = "day"
	var answers: Dictionary = {
		"day_number": spec.day_number(),
		"goal_kind": int(spec.goal_kind()),
		"section_kind": int(spec.section_kind()),
		"world_kind": int(spec.world_kind()),
		"title": spec.title(),
		"seconds_on_the_clock": spec.seconds_on_the_clock(),
		"crowd_share": spec.crowd_share(),
		"exit_points": spec.exit_points(),
		"exit_road_px": spec.exit_road_px(),
		"exit_row_px": spec.exit_row_px(),
		"counts_in_hundredths": spec.counts_in_hundredths(),
		"closes_the_streets": spec.closes_the_streets(),
		"start_point": int(spec.start_point()),
		"photographs_the_dawn": spec.photographs_the_dawn(),
		"runs_the_resistance": spec.runs_the_resistance(),
		"starts_with_the_baby_asleep": spec.starts_with_the_baby_asleep(),
		"spends_the_one_shots": spec.spends_the_one_shots(),
		"events_stream": spec.events_stream(),
		"shuts_the_spent_calm": spec.shuts_the_spent_calm(),
		"runs_the_daylight_down": spec.runs_the_daylight_down(),
		"is_dark_from_the_start": spec.is_dark_from_the_start(),
		"share_of_walls_drawn": spec.share_of_walls_drawn(),
		"walk_bag": spec.walk_bag(),
		"marbles_a_street": spec.marbles_a_street(),
		"draws_before_she_sets_off": spec.draws_before_she_sets_off(),
		"keeps_the_home_streets_clear": spec.keeps_the_home_streets_clear(),
		"owes_her_a_return": spec.owes_her_a_return(),
		"director_sends": int(spec.director_sends()),
		"handout_wait_share": spec.handout_wait_share(),
		"sends_a_pursuer_for_a_torn_poster": spec.sends_a_pursuer_for_a_torn_poster(),
		"keeps_her_walk_open": spec.keeps_her_walk_open(),
		"notices_one_at_a_time": spec.notices_one_at_a_time(),
		"keeps_the_unused_calm_clean": spec.keeps_the_unused_calm_clean(),
		"seal_pictures": int(spec.seal_pictures()),
		"seals_off_the_main_road": spec.seals_off_the_main_road(),
		"tutorial_walk": int(spec.tutorial_walk()),
		"walks_the_tutorial": spec.walks_the_tutorial(),
		"starts_car_free": spec.starts_car_free(),
		"opens_on_a_shot": spec.opens_on_a_shot(),
		"seals_off_every_other_street": spec.seals_off_every_other_street(),
		"pastes_the_posters": spec.pastes_the_posters(),
		"region_wall_stands": spec.region_wall_stands(),
		"guards_walk_the_city": spec.guards_walk_the_city(),
		"a_loss_costs_a_nerve(false)": spec.a_loss_costs_a_nerve(false),
		"a_loss_costs_a_nerve(true)": spec.a_loss_costs_a_nerve(true),
		"a_loss_undoes_the_attempt": spec.a_loss_undoes_the_attempt(),
		"a_win_regains_a_nerve": spec.a_win_regains_a_nerve(),
		"a_win_leads_into": int(spec.a_win_leads_into()),
		"is_saved_as_under_way": spec.is_saved_as_under_way(),
	}
	for key: String in answers:
		_say(about, "%s.%s" % [name, key], answers[key])
	var bag_rows: Dictionary = spec.walk_bag_rows(rows)
	var ids: Dictionary = {}
	for marble: String in bag_rows:
		var row: EventDef = bag_rows[marble]
		ids[marble] = row.id()
	_say("bagrows", name, ids)
	var handed: PackedStringArray = []
	for def: EventDef in rows.all():
		if spec.hands_the_director(def):
			handed.append(def.id())
	_say("handed", name, Array(handed))


func _days() -> void:
	_say("const", "day_spec.EMPTY_MARBLE", DaySpec.EMPTY_MARBLE)
	_say("const", "day_spec.DEFAULT_ESCAPE_BAG", DaySpec.DEFAULT_ESCAPE_BAG)
	_say("const", "day_spec.ESCAPE_BAGS", DaySpec.ESCAPE_BAGS)
	_say("const", "day_spec.ESCAPE_MARBLES_A_STREET", DaySpec.ESCAPE_MARBLES_A_STREET)
	_say("const", "day_spec.ESCAPE_HANDOUT_WAIT_SHARE", DaySpec.ESCAPE_HANDOUT_WAIT_SHARE)
	_say("const", "day_spec.GATEHOUSE_DAY_WALL_ROW_SHARE", DaySpec.GATEHOUSE_DAY_WALL_ROW_SHARE)
	_say("const", "day_spec.BUILDING_DAY", DaySpec.BUILDING_DAY)
	_say("const", "day_spec.CITY_DAY", DaySpec.CITY_DAY)
	var rows: EventCatalogue = EventCatalogue.new(EventCatalogue.shipped_charger_timing(), Lattices.game())
	for day: int in range(0, 17):
		_spec_answers("for_day(%d)" % day, DaySpec.for_day(day), rows)
	_spec_answers("for_day(3,90)", DaySpec.for_day(3, 90.0), rows)
	for which: int in [0, 1, 2]:
		_spec_answers("for_section(%d)" % which,
				DaySpec.for_section(which, 180.0, "Escape the city"), rows)
	for bag: String in DaySpec.ESCAPE_BAGS:
		_spec_answers("for_section(2,%s)" % bag, DaySpec.for_section(2, 12.5, "", bag), rows)
	var spec: DaySpec = DaySpec.for_section(2, 180.0)
	spec.use_exits({CityExit.Kind.TUNNEL: Vector2(10.5, -4.25), CityExit.Kind.BRIDGE: Vector2(0.1, 8300.7)}, 128.0, 32.0)
	_spec_answers("exits", spec, rows)


## ---- the tutorial's lessons ----

func _lessons() -> void:
	_say("const", "tutorial_lessons.TAKES_THE_SIDEWALK_SHE_COMES_BY", Array(TutorialLessons.TAKES_THE_SIDEWALK_SHE_COMES_BY))
	_say("const", "tutorial_lessons.A_PINCH", TutorialLessons.A_PINCH)
	_say("const", "tutorial_lessons.SHUTS_HER_SIDEWALK_IN_TRAFFIC", TutorialLessons.SHUTS_HER_SIDEWALK_IN_TRAFFIC)
	_say("const", "tutorial_lessons.THE_LOUD_CRASH", TutorialLessons.THE_LOUD_CRASH)
	_say("const", "tutorial_lessons.SHUTS_HER_FIRST_SIDEWALK", TutorialLessons.SHUTS_HER_FIRST_SIDEWALK)
	_say("const", "tutorial_lessons.SHUTS_HER_SIDEWALK", TutorialLessons.SHUTS_HER_SIDEWALK)
	_say("const", "tutorial_lessons.PACES_HER_SIDEWALK", TutorialLessons.PACES_HER_SIDEWALK)
	for walk: int in [0, 1, 2]:
		var layout: TutorialLessons.Layout = TutorialLessons.layout_for(walk as DaySpec.TutorialWalk)
		var about: String = "layout%d" % walk
		for lesson: int in [2, 3, 4, 5, 6, 7, 8]:
			_say("lesson", "%s.street_of(%d)" % [about, lesson], layout.street_of(lesson as TutorialLessons.Lesson))
		for street: int in range(-1, 6):
			_say("lesson", "%s.is_crossed_onto(%d)" % [about, street], layout.is_crossed_onto(street))
		var slots: Array = []
		for slot: TutorialLessons.Slot in layout.slots():
			slots.append([slot.row_id(), slot.street(), int(slot.sidewalk()), int(slot.from())])
		_say("lesson", "%s.slots" % about, slots)
		var mouths: Array = []
		for mouth: TutorialLessons.NamedMouth in layout.named_mouths():
			mouths.append([mouth.junction(), mouth.picture()])
		_say("lesson", "%s.named_mouths" % about, mouths)


## ---- the resistance's steps ----

func _step_fields(step: ResistanceSteps.Step) -> Array:
	if step == null:
		return []
	return [step.index, step.title, step.day, step.is_pickup, step.grants_progress, Array(step.placement),
			step.task_event_id, int(step.target_kind), step.is_one_place, step.deadline_fraction, step.needs_goal,
			step.brief, step.header, step.applies_package_weight, step.completes_at_inner_radius,
			step.is_a_guarded_band, step.trap_row, step.trap_noun, step.at_a_front_door, step.lingers_after_handover,
			step.rigs_within, step.lays_its_rigged_row_just_ahead()]


func _steps() -> void:
	_say("const", "resistance_steps.NEIGHBOR_DAY", ResistanceSteps.NEIGHBOR_DAY)
	_say("const", "resistance_steps.MAST_WITHIN_THE_NEXT", ResistanceSteps.MAST_WITHIN_THE_NEXT)
	_say("const", "resistance_steps.TASK_CONTACT_WITHIN_THE_NEXT", ResistanceSteps.TASK_CONTACT_WITHIN_THE_NEXT)
	_say("const", "resistance_steps.VAN_WITHIN_THE_NEXT", ResistanceSteps.VAN_WITHIN_THE_NEXT)
	_say("const", "resistance_steps.NARROW_KINDS", Array(ResistanceSteps.NARROW_KINDS))
	var all: Array[ResistanceSteps.Step] = ResistanceSteps.all()
	for step: ResistanceSteps.Step in all:
		var key: String = "step%d" % step.index
		_say("step", key, _step_fields(step))
		_say("step", key + ".answers_at_several_places", ResistanceSteps.answers_at_several_places(step))
		_say("step", key + ".sits_on_a_bare_point", ResistanceSteps.sits_on_a_bare_point(step))
		_say("step", key + ".stands_on_held_ground", ResistanceSteps.stands_on_held_ground(step))
	_say("step", "warning_step", _step_fields(ResistanceSteps.warning_step()))
	_say("step", "swing_day", ResistanceSteps.swing_day())
	for day: int in range(0, 17):
		_say("step", "guarded_row_on(%d)" % day, ResistanceSteps.guarded_row_on(day))
		_say("step", "narrow_target_on(%d)" % day, _step_fields(ResistanceSteps.narrow_target_on(day)))
		var indexes: Array[int] = []
		for step: ResistanceSteps.Step in all:
			if step.day == day:
				indexes.append(step.index)
		var done_sets: Array = [[]]
		if not indexes.is_empty():
			done_sets.append([indexes[0]])
			done_sets.append(indexes.duplicate())
		for set_number: int in done_sets.size():
			var done: Array = done_sets[set_number]
			var typed_done: Array[int] = []
			typed_done.assign(done)
			var none: Array[int] = []
			for goal: bool in [false, true]:
				_say("step", "for_day(%d,done%d,%s)" % [day, set_number, goal],
						_step_fields(ResistanceSteps.for_day(day, typed_done, none, goal)))
				_say("step", "for_day(%d,failed%d,%s)" % [day, set_number, goal],
						_step_fields(ResistanceSteps.for_day(day, none, typed_done, goal)))
	for index: int in range(-1, 20):
		_say("step", "by_index(%d)" % index, _step_fields(ResistanceSteps.by_index(index)))


## ---- the texts a flag's value is read with ----

const _WORDS: Array[String] = ["", "0", "1", "-1", "+1", "12abc", "abc", " 7", "7 ", "1.9", "-0.5", ".5", "5.", "1e3",
		"1E3", "1e", "e5", "1e+2", "1e-2", "0x10", "--3", "-+3", "+-3", "- 3", "1,5", "9999999999999999999999",
		"-9999999999999999999999", "0.643", "1.0", "0.1", "0.2", "0.3", "3.14159265358979323846", "100.5", "-12.75",
		"1234567890123456789.5", "000000000000000000001.5", "0.00000000000000000000001", "1e400", "1e-400",
		"inf", "nan", "1.2.3", "1..", "..1", "-", "+", ".", "4294967297", "2147483648", "%20", "%2c", "%2C", "a+b",
		"%", "%2", "%ZZ", "%C3%A9", "%00", "100%", "10x13", "80%2C128", "a%3Db", "é", "½"]


func _word_readers() -> void:
	for word: String in _WORDS:
		var escaped: String = _escape(word)
		_say("word", "to_int(%s)" % escaped, word.to_int())
		_say("word", "to_float(%s)" % escaped, word.to_float())
		_say("word", "is_valid_int(%s)" % escaped, word.is_valid_int())
		_say("word", "is_valid_float(%s)" % escaped, word.is_valid_float())
		_say("word", "uri_decode(%s)" % escaped, word.uri_decode())


## ---- the flags and the run's settings ----

const _VALUES: Array[String] = ["0", "1", "2", "3", "5", "14", "15", "99", "-3", "1.5", "0.5", "0.05", "abc", "",
		"--seed", "100", "101", "0.643", "0.4", "1.05", "1.4", "0.99", "4.0", "4.5", "0.25", "10x13", "32x32",
		"80,128", "2", "A", "g", "H", "mother", "father", "events,crowd", "events,nope", "1,3,5", "4,8,x",
		"joystick", "tap", "good", "bad", "free", "scripted", "lobby", "floor:3", "city", "c.png", "cyclist",
		"mark,task,,calm"]

## Each flag and how many words it can be given, for the made cases.
const _FLAGS: Array = [["--seed", 1], ["--day", 1], ["--day-length", 1], ["--daylight", 1], ["--meters", 2],
		["--chargers", 2], ["--block", 1], ["--tile", 1], ["--streets-up", 1], ["--streets-across", 1],
		["--house-rows", 1], ["--archways", 1], ["--roof-reach", 1], ["--up-the-screen", 2], ["--step-rate", 2],
		["--spawn", 1], ["--follow", 1], ["--route", 1], ["--force", 2], ["--pelican", 0], ["--overview", 0],
		["--zoom", 1], ["--start-escape", 1], ["--blackout", 0], ["--escape-bag", 1], ["--building-flash-gap", 1],
		["--ground-mode", 1], ["--ending", 1], ["--reloaded", 0], ["--controls", 1], ["--layers", 1], ["--debug", 0],
		["--skip", 1], ["--invincible", 0], ["--no-focus-pause", 0], ["--no-save", 0], ["--spikes", 0],
		["--frame-trace", 0], ["--frame-record", 0], ["--polygon-shadows", 0], ["--no-telemetry", 0],
		["--screenshot", 1], ["--after", 1], ["--walk", 1], ["--smooth-walk", 0], ["--flee", 1], ["--press", 2],
		["--tap", 2], ["--touch", 0], ["--steady-camera", 0], ["--lead-grows", 2], ["--web", 0], ["--title", 0],
		["--no-title", 0], ["--quit-when-still", 1], ["--player-view", 0], ["--parent", 1], ["--hard", 0],
		["--nerves", 1], ["--tasks", 1], ["--zoom-out", 2], ["--caption", 1], ["--title-card", 1], ["--recipe", 1],
		["--recipe-mode", 1], ["--recipe-validate", 0], ["--recipe-manifest", 1], ["--recipe-draft", 1]]

const _QUERY_KEYS: Array[String] = ["debug", "day", "invincible", "layers", "controls", "escape", "meters",
		"chargers", "daylength", "ending", "blackout", "escapebag", "buildingflashgap", "groundmode",
		"framerecord", "polygonshadows", "steprate", "seed", "skip", "block", "tile", "streets-up",
		"streets-across", "house-rows", "archways", "roof-reach", "up-the-screen", "nosave", "nofocuspause",
		"telemetry", "dpr", ""]

const _QUERY_VALUES: Array[String] = ["", "1", "0", "2", "14", "20", "-4", "abc", "1.5,2", "1.2,1.3", "60,20",
		"a", "E", "events,crowd", "10x13", "80%2C128", "0.643,1", "0.643%201", "1,3,7", "true", "%31"]


var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _pick(values: Array[String]) -> String:
	return values[_rng.randi_range(0, values.size() - 1)]


## A case: the words, the query, the build, the movie writer, a recipe and the display.
func _case(args: PackedStringArray, query := "", debug := true, movie := false, recipe := {}, headless := true) -> void:
	var number: int = _baseline_count
	_baseline_count += 1
	var recipe_words: PackedStringArray = []
	for key: String in recipe:
		recipe_words.append("%s=%s" % [key, str(recipe[key])])
	var escaped: PackedStringArray = []
	for word: String in args:
		escaped.append(_escape(word))
	_lines.append("case\t%d\t%s\t%s\t%s\t%s\t%s\t%s" % [number, str(debug), str(movie), str(headless),
			_escape("\u001f".join(recipe_words)), _escape(query), "\u001f".join(escaped)])
	var data: Dictionary = _recipe_of(recipe)
	_flags_of(number, DevFlags.new(args, query, debug, movie, data))
	_config_of(number, RunConfig.parse(args, query, debug, movie, data, headless))


var _baseline_count: int = 0


## The recipe a case names, as the loaded recipe's data: `seed`, `kind`, and `day`, `parent` and `escape_part`.
func _recipe_of(recipe: Dictionary) -> Dictionary:
	if recipe.is_empty():
		return {}
	var data: Dictionary = {}
	var setup: Dictionary = {}
	for key: String in recipe:
		var value: Variant = recipe[key]
		match key:
			"seed", "kind":
				data[key] = value
			"day", "parent":
				setup[key] = value
			"escape_part":
				setup["progression"] = {key: value}
			_:
				data[key] = value
	if not setup.is_empty():
		data["setup"] = setup
	return data


func _compare_and_say(about: String, number: int, answers: Dictionary, baseline: Dictionary) -> void:
	for key: String in answers:
		var value: String = _value(answers[key])
		if number == 0:
			baseline[key] = value
			_lines.append("%s\t0.%s\t%s" % [about, key, value])
		elif baseline[key] != value:
			_lines.append("%s\t%d.%s\t%s" % [about, number, key, value])


func _flags_of(number: int, flags: DevFlags) -> void:
	var answers: Dictionary = {
		"enabled": flags.enabled(),
		"active_args": Array(flags.active_args()),
		"readout_requested": flags.readout_requested(),
		"live_debug_requested": flags.live_debug_requested(),
		"web_debug_flag_used": flags.web_debug_flag_used(),
		"no_telemetry": flags.no_telemetry(),
		"start_times_requested": flags.start_times_requested(),
		"skip_words": Array(flags.skip_words()),
		"seed_override": flags.seed_override(),
		"day_override": flags.day_override(),
		"spawn_target": flags.spawn_target(),
		"follow_target": flags.follow_target(),
		"route_targets": Array(flags.route_targets()),
		"forced_row": flags.forced_row(),
		"forced_interval": flags.forced_interval(),
		"pelican": flags.pelican(),
		"meters_override": flags.meters_override(),
		"charger_timing_override": flags.charger_timing_override(),
		"settings_asked": flags.settings_asked(),
		"step_rate": flags.step_rate(),
		"overview_requested": flags.overview_requested(),
		"blackout_requested": flags.blackout_requested(),
		"escape_bag": flags.escape_bag(),
		"building_flash_gap": flags.building_flash_gap(),
		"lead_growth": flags.lead_growth(),
		"ground_mode": flags.ground_mode(),
		"start_escape": flags.start_escape(),
		"start_escape_at": flags.start_escape_at(),
		"day_length_override": flags.day_length_override(),
		"daylight": flags.daylight(),
		"zoom_override": flags.zoom_override(),
		"ending_override": flags.ending_override(),
		"reloaded_requested": flags.reloaded_requested(),
		"controls_word": flags.controls_word(),
		"layers_override": Array(flags.layers_override()),
		"invincible": flags.invincible(),
		"no_focus_pause": flags.no_focus_pause(),
		"no_save": flags.no_save(),
		"spikes_requested": flags.spikes_requested(),
		"frame_trace_requested": flags.frame_trace_requested(),
		"frame_record_requested": flags.frame_record_requested(),
		"polygon_shadows_requested": flags.polygon_shadows_requested(),
		"quit_when_still_requested": flags.quit_when_still_requested(),
		"quit_when_still_seconds": flags.quit_when_still_seconds(),
		"touch_forced": flags.touch_forced(),
		"steady_camera_forced": flags.steady_camera_forced(),
		"web_preview": flags.web_preview(),
		"title_requested": flags.title_requested(),
		"no_title_requested": flags.no_title_requested(),
		"screenshot_path": flags.screenshot_path(),
		"recording": flags.recording(),
		"player_view_requested": flags.player_view_requested(),
		"parent_override": flags.parent_override(),
		"hard_mode_requested": flags.hard_mode_requested(),
		"nerves_override": flags.nerves_override(),
		"tasks_override": flags.tasks_override(),
		"zoom_out_seconds": flags.zoom_out_seconds(),
		"zoom_out_delay": flags.zoom_out_delay(),
		"caption_text": flags.caption_text(),
		"title_card_text": flags.title_card_text(),
		"recipe_path": flags.recipe_path(),
		"recipe_mode": flags.recipe_mode(),
		"recipe_scripted": flags.recipe_scripted(),
		"recipe_validate": flags.recipe_validate(),
		"recipe_manifest_path": flags.recipe_manifest_path(),
		"recipe_draft_path": flags.recipe_draft_path(),
		"is_rig": flags.is_rig(),
		"rig_after": flags.rig_after(),
	}
	_compare_and_say("flag", number, answers, _baseline_flags)


func _config_of(number: int, config: RunConfig) -> void:
	var timing: ChargerTiming = config.charger_timing()
	var answers: Dictionary = {
		"is_headless": config.is_headless(),
		"is_debug_build": config.is_debug_build(),
		"asks_for_the_readout": config.asks_for_the_readout(),
		"is_live_debug": config.is_live_debug(),
		"used_a_web_debug_flag": config.used_a_web_debug_flag(),
		"page_query_string": config.page_query_string(),
		"dev_flag_words": Array(config.dev_flag_words()),
		"refuses_telemetry": config.refuses_telemetry(),
		"asks_for_start_times": config.asks_for_start_times(),
		"seed_override": config.seed_override(),
		"day_override": config.day_override(),
		"parent_override": config.parent_override(),
		"asks_for_hard_mode": config.asks_for_hard_mode(),
		"nerves_override": config.nerves_override(),
		"tasks_override": config.tasks_override(),
		"daylight": config.daylight(),
		"is_invincible": config.is_invincible(),
		"starts_in_the_escape": config.starts_in_the_escape(),
		"start_escape_at": config.start_escape_at(),
		"ending_override": config.ending_override(),
		"controls_word": config.controls_word(),
		"refuses_saving": config.refuses_saving(),
		"skips_the_focus_pause": config.skips_the_focus_pause(),
		"forces_touch": config.forces_touch(),
		"lead_growth": config.lead_growth(),
		"forces_steady_camera": config.forces_steady_camera(),
		"previews_the_web": config.previews_the_web(),
		"spawn_target": config.spawn_target(),
		"meters_override": config.meters_override(),
		"charger_timing": [timing.warning(), timing.notice(1.0)],
		"city_sizes": config.city_sizes().words(),
		"ground_rule": config.ground_rule().words(),
		"settings_refusal": config.settings_refusal(),
		"settings_in_words": Array(config.settings_in_words()),
		"forced_row": config.forced_row(),
		"forced_interval": config.forced_interval(),
		"draws_cyclists_as_the_pelican": config.draws_cyclists_as_the_pelican(),
		"asks_for_the_blackout": config.asks_for_the_blackout(),
		"asks_for_a_reloaded_run": config.asks_for_a_reloaded_run(),
		"skip_words": Array(config.skip_words()),
		"leaves_out_the_events": config.leaves_out_the_events(),
		"leaves_out_the_crowd": config.leaves_out_the_crowd(),
		"leaves_out_the_shadows": config.leaves_out_the_shadows(),
		"leaves_out_the_motion": config.leaves_out_the_motion(),
		"escape_bag": config.escape_bag(),
		"building_flash_gap": config.building_flash_gap(),
		"ground_mode": config.ground_mode(),
		"step_rate": config.step_rate(),
		"layers_override": Array(config.layers_override()),
		"asks_for_the_player_view": config.asks_for_the_player_view(),
		"asks_for_the_overview": config.asks_for_the_overview(),
		"zoom_override": config.zoom_override(),
		"follow_target": config.follow_target(),
		"asks_for_spikes": config.asks_for_spikes(),
		"asks_for_a_frame_trace": config.asks_for_a_frame_trace(),
		"asks_for_a_frame_record": config.asks_for_a_frame_record(),
		"draws_shadows_as_polygons": config.draws_shadows_as_polygons(),
		"runs_as_a_rig": config.runs_as_a_rig(),
		"records_a_movie": config.records_a_movie(),
		"route_targets": Array(config.route_targets()),
		"screenshot_path": config.screenshot_path(),
		"rig_after": config.rig_after(),
		"quits_when_still": config.quits_when_still(),
		"quit_when_still_seconds": config.quit_when_still_seconds(),
		"zoom_out_seconds": config.zoom_out_seconds(),
		"zoom_out_delay": config.zoom_out_delay(),
		"caption_text": config.caption_text(),
		"title_card_text": config.title_card_text(),
		"recipe_path": config.recipe_path(),
		"plays_the_recipe_scripted": config.plays_the_recipe_scripted(),
		"validates_the_recipe": config.validates_the_recipe(),
		"recipe_manifest_path": config.recipe_manifest_path(),
		"recipe_draft_path": config.recipe_draft_path(),
		"day_length_for(1)": config.day_length_for(1),
		"day_length_for(6)": config.day_length_for(6),
		"day_length_for(14)": config.day_length_for(14),
		"escape_section_length": config.escape_section_length(),
		"rig_quit_seconds": config.rig_quit_seconds(),
		"screenshot_rig": config.screenshot_rig(),
		"skips_the_title": config.skips_the_title(),
		"warms_the_canvas_shaders": config.warms_the_canvas_shaders(),
	}
	_compare_and_say("config", number, answers, _baseline_config)


func _cases() -> void:
	_rng.seed = 4243
	_case([])
	# Every flag with one and two words drawn from the pool, on a debug build and on a release one.
	for flag: Array in _FLAGS:
		var name: String = flag[0]
		var takes: int = flag[1]
		_case([name])
		for count: int in range(1, takes + 1):
			for _round: int in 6:
				var args: PackedStringArray = [name]
				for _word: int in count:
					args.append(_pick(_VALUES))
				_case(args)
		_case([name, _pick(_VALUES)], "", false)
		_case(["--debug", name, _pick(_VALUES)], "", false)
	# Flags in company, and a flag after another that takes words.
	for _round: int in 120:
		var args: PackedStringArray = []
		for _flag: int in _rng.randi_range(2, 5):
			var flag: Array = _FLAGS[_rng.randi_range(0, _FLAGS.size() - 1)]
			var name: String = flag[0]
			var takes: int = flag[1]
			args.append(name)
			for _word: int in _rng.randi_range(0, takes):
				args.append(_pick(_VALUES))
		_case(args, "", _rng.randf() < 0.85, _rng.randf() < 0.2, {}, _rng.randf() < 0.5)
	# The page's query: each key alone and with the readout, on a release page and a debug build.
	for key: String in _QUERY_KEYS:
		for value: String in [_pick(_QUERY_VALUES), _pick(_QUERY_VALUES), _pick(_QUERY_VALUES)]:
			var pair: String = key if value == "" and _rng.randf() < 0.5 else "%s=%s" % [key, value]
			_case([], "?" + pair, false)
			_case([], "?debug=1&" + pair, false)
			_case([], "?" + pair, true)
	for _round: int in 80:
		var parts: PackedStringArray = []
		if _rng.randf() < 0.7:
			parts.append("debug=1")
		for _part: int in _rng.randi_range(1, 4):
			parts.append("%s=%s" % [_QUERY_KEYS[_rng.randi_range(0, _QUERY_KEYS.size() - 1)], _pick(_QUERY_VALUES)])
		_case([], "?" + "&".join(parts), _rng.randf() < 0.4, false, {}, _rng.randf() < 0.5)
	for query: String in ["", "?", "debug=1", "?&&", "?debug=1&debug=0", "?debug=0&debug=1", "?debug=1=1", "?=1",
			"?debug=1&day=3&day=9", "?debug=1&seed=5&seed=6", "?debug=1&seed=0", "?seed=7", "?starttimes=1", "starttimes=1",
			"??starttimes=1", "?day=2&starttimes=1", "?debug=1&starttimes=1", "?starttimes", "?starttimes=", "?starttimes=0",
			"?starttimes=11", "?starttimes=1=1", "?starttimes=0&starttimes=1", "?starttimes=%31", "?Starttimes=1"]:
		_case([], query, false)
		_case(["--debug"], query, false)
	# A loaded recipe on top, on a debug build and, ignored, on a release one.
	for recipe: Dictionary in [{"seed": 4243.0}, {"day": 9.0, "parent": "father"}, {"kind": "escape"},
			{"kind": "escape", "escape_part": "lobby"}, {"kind": "city", "seed": 12.7, "day": 33.0},
			{"seed": "88"}, {"escape_part": 3.0, "kind": "escape"}]:
		_case(["--day", "3", "--seed", "1", "--parent", "mother"], "", true, false, recipe)
		_case(["--recipe", "a.json", "--recipe-mode", "scripted", "--block", "12x12"], "", true, false, recipe)
		_case(["--recipe", "a.json"], "", false, false, recipe)
	_case(["--recipe", "a.json", "--up-the-screen", "0.8", "0.9"])
	_case(["--block", "10x14", "--tile", "30x40", "--streets-up", "80,128", "--house-rows", "4"])
	_case(["--block", "9x14"])
	_case(["--archways", "2", "--roof-reach", "32", "--up-the-screen", "0.643", "1"])
	_case(["--recipe-mode", "scripted"])
	_case(["--recipe", "a.json", "--recipe-mode", "scripted"])
	_case(["--write-movie"], "", true, true)
	_case(["--frame-trace", "--after", "3"])
	_case(["--frame-record", "--after", "x"])
	_case(["--after", "500"], "", true, true)
