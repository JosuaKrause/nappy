extends RefCounted
## `RunConfig`, the run's configuration resolved once at boot: what it reads on which build, that
## a resolved one cannot change, what a recipe puts on top of it, and that `main` hands the world,
## the day, the baby and the escape's clock the plain values out of it. Every config here is parsed
## from the words a test would type (`RunConfig.parse()`), never from this process's own command
## line.
##
## **Combined by composition, for this reason:** `RunConfig` is a plain value, and its own rules (what it
## reads on which build, that a resolved one cannot change, what a recipe puts on top) are checked on
## parsed values with nothing built. What the rest holds is that `main`, the city and the
## simulation's builder hand each of their parts the value it asks for, a guarantee between the
## configuration and the parts it reaches, which only the real composition shows: a boot of `main`,
## and a built `City` with its simulation stood by a builder (`RunCity.build()`) for the values
## handed through the city's and the builder's setup. Cities come from the cache
## (`tests/city_map_cache.gd`).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const Boot := preload("res://tests/booted_main.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
const UI := preload("res://tests/ui_screens.gd")
const RecordingShadowDrawer := preload("res://tests/recording_shadow_drawer.gd")
## The save every boot is handed, so nothing here reaches `user://save.json`.
const _SCRATCH_SAVE := "user://test_run_config_scratch.json"
const SEED := 4242
## Seconds between two forced rows, short so the first comes within a short walk, and how far the
## walk is sped up (`Engine.time_scale`) and how many game seconds it may take: the wait, one
## retry of a second if the first site is refused (`EventDirector.due()`) and the row's warning
## before it arrives, all under the 11 seconds the day's own first row waits
## (`EventDirector.AHEAD_INTERVAL`).
const FORCED_INTERVAL := 2.0
const FORCED_SCALE := 3.0
const FORCED_WITHIN := 6.0
## Where the forced walk starts down the arterial's sidewalk, as a share of the map's height: on the
## built city (`_test_the_forced_row_is_handed_to_the_director()`), and on the booted one, whose day
## has `SEED`'s sidewalk barred where the built one's walk runs, so that no cyclist can come there.
const BUILT_WALK_FROM := 0.5
const BOOTED_WALK_FROM := 0.3

func run(t: TestRunner) -> void:
	_test_a_release_build_reads_no_command_line_flag(t)
	_test_a_debug_build_reads_them(t)
	_test_tasks_starts_the_run_with_that_many_tasks(t)
	_test_a_release_page_opens_the_bundle_only_with_debug(t)
	_test_the_polygon_shadows_switch_reads_like_the_frame_record(t)
	_test_a_resolved_config_cannot_change(t)
	_test_a_recipe_stands_in_for_the_run_flags(t)
	_test_the_charger_timing_is_the_flags_or_the_shipped_one(t)
	_test_the_settings_are_the_flags_or_the_games(t)
	_test_a_refused_setting_leaves_the_games(t)
	_test_the_flag_table_says_what_each_setting_takes(t)
	_test_the_step_rate_is_the_flags_or_once_each_way(t)
	_test_the_walking_trial_is_a_debug_pages_alone(t)
	_test_how_far_the_lead_grows_is_the_flags_or_the_games(t)
	_test_the_day_and_the_section_lengths(t)
	_test_every_rig_flag_makes_a_rig(t)
	_test_the_title_is_skipped_by_a_rig_or_a_recipe(t)
	await _test_main_hands_the_baby_and_the_city_plain_values(t)
	await _test_the_city_hands_each_value_to_its_part(t)
	await _test_the_forced_row_is_handed_to_the_director(t)
	_test_the_escape_clock_takes_its_length_and_invincible(t)
	await _test_touch_and_web_are_the_runs_answers(t)
	await _test_a_reloaded_ending_rig_draws_the_inaccurate_line(t)

## `--reloaded` is read on the command line of a debug build, and `main` marks the run with it before
## `--ending` draws its screen: the ending a rig draws then carries the line under the total, and
## without the flag it does not.
func _test_a_reloaded_ending_rig_draws_the_inaccurate_line(t: TestRunner) -> void:
	t.check(RunConfig.parse(_words(["--reloaded"]), "", true).asks_for_a_reloaded_run()
			and not RunConfig.parse(_words(["--ending", "bad"]), "", true).asks_for_a_reloaded_run()
			and not RunConfig.parse(_words(["--reloaded"]), "", false).asks_for_a_reloaded_run(),
			"the flag is read in a debug build when given, and not in a release build")
	for reloaded: bool in [false, true]:
		var words := ["--ending", "bad", "--no-save", "--no-telemetry"]
		if reloaded:
			words.append("--reloaded")
		var run := RunState.new()
		var home := Boot.home_playing(t, run)
		var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, RunConfig.parse(_words(words), "", true),
				func(main: Boot.MainScript) -> void: main.use_sitting_home(home), false, MapCache.source())
		var body: Label = Boot.summary(booted.main).get_node("Root/Center/Lines/Body")
		t.check(body.text.contains(Texts.TIME_PLAYED_INACCURATE.strip_edges()) == reloaded,
				"the ending rig's total carries the inaccurate line only with --reloaded (%s)" % reloaded)
		booted.free_all()
		home.free()

static func _words(words: Array) -> PackedStringArray:
	return PackedStringArray(words)

## A release build answers no command-line flag at all, whatever is typed: a public build cannot be
## told to jump to a day or stop its clock. `--no-telemetry` is the player's own opt-out and is the
## one word read there.
func _test_a_release_build_reads_no_command_line_flag(t: TestRunner) -> void:
	var words := _words(["--day", "5", "--seed", "7", "--invincible", "--layers", "1",
			"--route", "home", "--no-telemetry"])
	var release := RunConfig.parse(words, "", false)
	t.check(release.day_override() == 1 and release.seed_override() == 0
			and not release.is_invincible()
			and release.layers_override().is_empty() and release.route_targets().is_empty()
			and release.dev_flag_words().is_empty() and not release.runs_as_a_rig()
			and release.escape_bag() == DaySpec.DEFAULT_ESCAPE_BAG,
			"a release build reads none of the developer flags")
	t.check(release.refuses_telemetry(), "but does read the player's own --no-telemetry")

func _test_a_debug_build_reads_them(t: TestRunner) -> void:
	var debug := RunConfig.parse(_words(["--day", "99", "--seed", "7", "--invincible",
			"--layers", "1,3", "--ground-mode", "3", "--day-length", "40", "--escape-bag", "B", "--daylight", "0.25",
			"--window-shine", "0.5"]),
			"", true)
	t.check(debug.day_override() == Tuning.RUN_LENGTH_DAYS, "--day is clamped into the run")
	t.check(debug.seed_override() == 7 and debug.is_invincible()
			and debug.layers_override() == [1, 3]
			and debug.ground_mode() == 3 and is_equal_approx(debug.day_length_for(3), 40.0)
			and debug.escape_bag() == "B" and is_equal_approx(debug.daylight(), 0.25)
				and is_equal_approx(debug.window_shine(), 0.5),
			"and every other flag given is read")
	t.check(debug.dev_flag_words().size() == 17, "the words themselves are kept, all of them")

## `--tasks N` reaches the run's configuration on a debug build and not on a release one, `0` is a
## count of its own, and a value that is not a whole number from 0 to 8 is refused with the flag's
## own warning and read as "not given", never clamped into range.
func _test_tasks_starts_the_run_with_that_many_tasks(t: TestRunner) -> void:
	for count: int in [0, 3, DevFlags.MOST_TASKS]:
		t.check(_tasks(["--tasks", str(count)], true) == count,
				"a debug build starts the run with --tasks %d counted" % count)
	t.check(_tasks([], true) == -1, "no flag is the run's own count")
	t.check(_tasks(["--tasks", "3"], false) == -1, "a release build reads no --tasks")
	for refused: String in ["9", "-1", "x", "", "3.5", "100"]:
		t.check(_tasks(["--tasks", refused], true) == -1,
				"--tasks '%s' is refused and read as not given, not clamped" % refused)

## The count of tasks a config parsed from `words` starts the run with, `-1` for none.
func _tasks(words: Array, debug_build: bool) -> int:
	return RunConfig.parse(_words(words), "", debug_build).tasks_override()

## The release-safe bundle answers to a release page only once it asked `?debug=1`; using one of its
## parameters is what keeps that page off the save.
func _test_a_release_page_opens_the_bundle_only_with_debug(t: TestRunner) -> void:
	var none := PackedStringArray()
	var unasked := RunConfig.parse(none, "?day=9&invincible=1", false)
	t.check(unasked.day_override() == 1 and not unasked.is_invincible()
			and not unasked.is_live_debug()
			and not unasked.used_a_web_debug_flag(),
			"a release page that did not ask ?debug=1 reads nothing of the bundle")
	var asked := RunConfig.parse(none, "?debug=1&day=9&invincible=1", false)
	t.check(asked.day_override() == 9 and asked.is_invincible() and asked.is_live_debug()
			and asked.used_a_web_debug_flag() and asked.asks_for_the_readout(),
			"one that did reads the bundle and counts as having used it")
	t.check(asked.page_query_string() == "?debug=1&day=9&invincible=1",
			"and keeps the query it read for the readers that parse their own parameter")
	var readout_only := RunConfig.parse(none, "?debug=1", false)
	t.check(readout_only.is_live_debug() and not readout_only.used_a_web_debug_flag(),
			"?debug=1 alone opens the bundle without using any of it")

## `--polygon-shadows` is a switch of the live bundle: the command line's word on a debug build,
## `?polygonshadows=1` on a page that asked `?debug=1`, and nothing otherwise.
func _test_the_polygon_shadows_switch_reads_like_the_frame_record(t: TestRunner) -> void:
	var none := PackedStringArray()
	t.check(RunConfig.parse(_words(["--polygon-shadows"]), "", true).draws_shadows_as_polygons(),
			"a debug build reads --polygon-shadows")
	t.check(not RunConfig.parse(_words(["--polygon-shadows"]), "", false).draws_shadows_as_polygons(),
			"a release build does not")
	t.check(RunConfig.parse(none, "?debug=1&polygonshadows=1", false).draws_shadows_as_polygons(),
			"a release page that asked ?debug=1 reads ?polygonshadows=1")
	t.check(not RunConfig.parse(none, "?polygonshadows=1", false).draws_shadows_as_polygons()
			and not RunConfig.parse(none, "?debug=1&polygonshadows=0", false).draws_shadows_as_polygons()
			and not RunConfig.parse(none, "?debug=1", false).draws_shadows_as_polygons(),
			"and nothing else asks for it")
	t.check(RunConfig.parse(none, "?debug=1&polygonshadows=1", false).used_a_web_debug_flag(),
			"a page that typed it has used a debug flag, so it never touches the player's save")

## What a resolved config hands out cannot change it: its arrays are read-only and its words a copy,
## so no reader's edit of one reaches another reader. Its fields are private and written by
## `parse()` alone, so nothing else here writes one.
func _test_a_resolved_config_cannot_change(t: TestRunner) -> void:
	var config := RunConfig.parse(_words(["--layers", "1", "--route", "home", "--skip", "events",
			"--debug"]), "", true)
	t.check(config.layers_override().is_read_only() and config.route_targets().is_read_only()
			and config.skip_words().is_read_only(),
			"every array a resolved config holds is read-only")
	# The words and the movie flag it was parsed from are what `with_recipe()` (which `main` calls)
	# parses the run from again, so the run it gives is the same run.
	var movie := RunConfig.parse(_words(["--invincible", "--layers", "1"]), "", true, true)
	var again := movie.with_recipe({})
	t.check(again.records_a_movie() and again.is_invincible() and again.layers_override() == [1]
			and again.dev_flag_words() == movie.dev_flag_words(),
			"the run parsed again carries the movie flag and every word it was parsed from")
	var args := config.dev_flag_words()
	args.append("--invincible")
	t.check(not "--invincible" in config.dev_flag_words(),
			"the words are a value: a reader's copy does not change the config's")


## A recipe is one whole authored setup: its seed, day, escape part and parent stand in for the
## flags' own, on a new config, while the one it came from stays what it was.
func _test_a_recipe_stands_in_for_the_run_flags(t: TestRunner) -> void:
	var base := RunConfig.parse(_words(["--recipe", "scene.json", "--seed", "3", "--day", "2"]),
			"", true)
	var recipe := {"seed": 9, "kind": "escape", "setup": {"day": 7, "parent": "father",
			"progression": {"escape_part": "lobby"}}}
	var overlaid := base.with_recipe(recipe)
	t.check(overlaid.seed_override() == 9 and overlaid.day_override() == 7
			and overlaid.starts_in_the_escape()
			and overlaid.start_escape_at() == "lobby" and overlaid.parent_override() == "father",
			"the recipe's seed, day, escape part and parent are the run's")
	t.check(overlaid.recipe_path() == "scene.json",
			"the rest of the run is parsed from the same words")
	t.check(RunConfig.parse(_words(["--seed", "3"]), "", false, false, recipe).seed_override() == 0,
			"a release build keeps no recipe, whatever it is handed")
	t.check(base.seed_override() == 3 and base.day_override() == 2,
			"and the config it was put on is unchanged")

## **How a run plays every charger** (`RunConfig.charger_timing()`): a debug build's `--chargers`,
## or a release page's `?chargers=` once it asked `?debug=1`, which then counts as having used the
## bundle; anywhere else the shipped timing, the one the catalogue is built from unless told
## otherwise (minty-dolphin #834).
func _test_the_charger_timing_is_the_flags_or_the_shipped_one(t: TestRunner) -> void:
	var none := PackedStringArray()
	var shipped := EventCatalogue.shipped_charger_timing()
	var flagged := RunConfig.parse(_words(["--chargers", "1.5", "1.2"]), "", true).charger_timing()
	t.check(is_equal_approx(flagged.warning(), 1.5)
			and is_equal_approx(flagged.notice(100.0), 120.0),
			"--chargers 1.5 1.2 warns for 1.5s with every radius at 1.2 times its own")
	var page := RunConfig.parse(none, "?debug=1&chargers=1.25,1.35", false)
	t.check(is_equal_approx(page.charger_timing().warning(), 1.25)
			and is_equal_approx(page.charger_timing().notice(100.0), 135.0)
			and page.used_a_web_debug_flag(),
			"a release page that asked ?debug=1 reads ?chargers= and counts as having used"
			+ " the bundle")
	for config: RunConfig in [RunConfig.parse(none, "?chargers=1.25,1.35", false),
			RunConfig.parse(_words(["--chargers", "1.5", "1.2"]), "", false),
			RunConfig.parse(none, "", true)]:
		t.check(config.charger_timing().same_as(shipped),
				"a run that asked for no timing it can read plays the shipped one")

## **The settings a run is started on** (`RunConfig.city_sizes()`, `RunConfig.ground_rule()`): a debug build's flags, or a
## release page's words once it asked `?debug=1`, which then counts as having used the bundle, so the page's save is
## neither read nor written; the game's own for every one not given.
func _test_the_settings_are_the_flags_or_the_games(t: TestRunner) -> void:
	var none := PackedStringArray()
	var asked := ["--block", "10x13", "--up-the-screen", "0.643", "0.8", "--archways", "2"]
	var flagged := RunConfig.parse(_words(asked), "", true)
	t.check(flagged.city_sizes().block() == Vector2i(10, 13) and flagged.city_sizes().archways() == 2
			and flagged.ground_rule().same_as(GroundRule.new(0.643, 0.8)) and flagged.settings_refusal() == "",
			"%s are the run's" % " ".join(_words(asked)))
	t.check(flagged.settings_in_words() == (["block 10x13", "archways 2", "up-the-screen 0.643 0.800"] as Array[String]),
			"and the ones that are not the game's own are what it names: %s" % [flagged.settings_in_words()])
	var page := RunConfig.parse(none, "?debug=1&block=12x12&streets-up=96%2C160&up-the-screen=0.643,0.8", false)
	t.check(page.city_sizes().block() == Vector2i(12, 12) and page.city_sizes().streets(true).road_px() == 160
			and page.ground_rule().same_as(GroundRule.new(0.643, 0.8)), "a page that asked ?debug=1 reads the same words")
	for setting: String in CitySizes.SETTINGS.keys() + GroundRule.SETTINGS.keys():
		t.check(RunConfig.parse(none, "?debug=1&%s=" % setting, false).used_a_web_debug_flag(),
				"a page that names %s leaves the save alone" % setting)
	for config: RunConfig in [RunConfig.parse(none, "?block=12x12&up-the-screen=0.643,0.8", false),
			RunConfig.parse(_words(asked), "", false), RunConfig.parse(none, "", true)]:
		t.check(config.settings_in_words().is_empty() and config.settings_refusal() == "",
				"a run that may ask for none, or asks for none, is on the game's own")

## A value that cannot be read or played on, and any setting but the game's own under a scene recipe, is refused by name,
## and then every setting is the game's, one that was no refusal beside it included.
func _test_a_refused_setting_leaves_the_games(t: TestRunner) -> void:
	for words: Array in [["--block", "9x13"], ["--tile", "wide"], ["--house-rows"], ["--up-the-screen", "0.39", "1"],
			["--up-the-screen", "1", "1.01"], ["--up-the-screen", "fast", "1"], ["--up-the-screen", "0.8"],
			["--block", "9x13", "--up-the-screen", "0.643", "1"], ["--up-the-screen", "0.2", "1", "--block", "12x12"],
			["--block", "12x12", "--recipe", "res://a.json"], ["--up-the-screen", "0.643", "1", "--recipe", "res://a.json"]]:
		var refused := RunConfig.parse(_words(words), "", true)
		t.check(refused.settings_refusal() != "" and refused.settings_in_words().is_empty(),
				"%s is refused, and the run is on the game's own: %s" % [words, refused.settings_refusal()])
	t.check(RunConfig.parse(PackedStringArray(), "?debug=1&up-the-screen=0.8", false).settings_refusal() != "",
			"and so is a page's one number where there are two")
	var shipped := Array(GroundRule.shipped().words().split(" "))
	t.check(RunConfig.parse(_words(["--recipe", "res://a.json", "--up-the-screen"] + shipped), "", true).settings_refusal() == "",
			"a recipe on the game's own settings is no refusal, asked for or not")

## The shell tools refuse a value before Godot starts by the form the flag table gives it, and print in `--help` what it
## is: the numbers of both are the ones the game refuses by.
func _test_the_flag_table_says_what_each_setting_takes(t: TestRunner) -> void:
	var block := _ends(CitySizes.BLOCK_TILES)
	var tile := _ends(CitySizes.TILE_PX)
	var street := ",".join([_ends(CitySizes.SIDEWALK_PX), _ends(CitySizes.ROAD_PX)])
	var forms := {
		"block": "x".join([block, block]), "tile": "x".join([tile, tile]), "streets-up": street, "streets-across": street,
		"house-rows": _ends(CitySizes.HOUSE_ROWS), "archways": _ends(CitySizes.ARCHWAYS),
		"roof-reach": _ends(CitySizes.ROOF_REACH_PX),
		"up-the-screen": "%s..1" % GroundRule.LEAST,
		"lead-grows": "/".join([_ends(Vector2i(0, roundi(Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST))),
				_ends(Vector2i(0, roundi(Tuning.CAMERA_LEAD_GROWS_DOWN)))]),
	}
	var source := FileAccess.get_file_as_string("res://src/dev/dev_flags.gd")
	var table := source.get_slice("## DEV_FLAG_VALUES\n", 1).get_slice("## END_DEV_FLAG_VALUES", 0)
	for setting: String in CitySizes.SETTINGS.keys() + GroundRule.SETTINGS.keys() + ["lead-grows"]:
		var form: String = forms[setting]
		var line := ""
		for candidate in table.split("\n"):
			if candidate.contains("--%s " % setting):
				line = candidate.get_slice("--%s " % setting, 1)
		t.check(line.get_slice(" ", 0) == form, "the table's form of --%s is %s: '%s'" % [setting, form, line])
		var said := line.trim_prefix(form)
		for number in form.replace("x", "..").replace(",", "..").replace("/", "..").split(".."):
			t.check(said.contains(number), "and its words name %s: '%s'" % [number, said])

func _ends(least_and_most: Vector2i) -> String:
	return "%d..%d" % [least_and_most.x, least_and_most.y]

## **How much further the camera leads her as she goes on** (`RunConfig.lead_growth()`): the game's own reach
## unless `--lead-grows` names one across, and one down with it if it likes, neither longer than the longest
## that keeps things from appearing in her view.
func _test_how_far_the_lead_grows_is_the_flags_or_the_games(t: TestRunner) -> void:
	var games := RunConfig.parse(_words([]), "", true).lead_growth()
	t.check(games.x > 0.0 and games.x <= Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST and games.y > 0.0,
			"with no flag the lead grows by the game's own reach (%v)" % games)
	for asked: Array in [[["--lead-grows", "80"], Vector2(80.0, games.y)],
			[["--lead-grows", "80", "20"], Vector2(80.0, 20.0)],
			[["--lead-grows", "80", "--no-save"], Vector2(80.0, games.y)],
			[["--lead-grows", "0"], Vector2.ZERO],
			[["--lead-grows", str(Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST + 1.0)], games],
			[["--lead-grows", "80", str(Tuning.CAMERA_LEAD_GROWS_DOWN + 1.0)], games],
			[["--lead-grows", "-1"], games], [["--lead-grows", "far"], games]]:
		var words: Array = asked[0]
		var expected: Vector2 = asked[1]
		var got := RunConfig.parse(_words(words), "", true).lead_growth()
		t.check(got == expected, "%s asks for %v (%v)" % [" ".join(PackedStringArray(words)), expected, got])

## `?trial=walking` is asked of a page with `?debug=1` and of no other, it keeps the page off the player's save, and any other
## word is refused.
func _test_the_walking_trial_is_a_debug_pages_alone(t: TestRunner) -> void:
	var page := RunConfig.parse(_words([]), "?debug=1&trial=walking&run=x", false)
	t.check(page.asks_for_the_walking_trial() and page.used_a_web_debug_flag(),
			"a page that asked ?debug=1 reads ?trial=walking and counts as having used the bundle")
	for query: String in ["?trial=walking", "?debug=1", "?debug=1&trial=running", ""]:
		t.check(not RunConfig.parse(_words([]), query, false).asks_for_the_walking_trial(), "'%s' asks for no trial" % query)

## **How quickly the parent steps** (`RunConfig.step_rate()`): a debug build's `--step-rate`, or a release
## page's `?steprate=` once it asked `?debug=1`, which then counts as having used the bundle; anywhere else,
## once for both ways.
func _test_the_step_rate_is_the_flags_or_once_each_way(t: TestRunner) -> void:
	var none := PackedStringArray()
	t.check(RunConfig.parse(_words(["--step-rate", "1", "1.5"]), "", true).step_rate() == Vector2(1.0, 1.5),
			"--step-rate 1 1.5 steps half as quickly again up and down the screen")
	var page := RunConfig.parse(none, "?debug=1&steprate=0.5,2", false)
	t.check(page.step_rate() == Vector2(0.5, 2.0) and page.used_a_web_debug_flag(),
			"a release page that asked ?debug=1 reads ?steprate= and counts as having used the bundle")
	for config: RunConfig in [RunConfig.parse(none, "?steprate=0.5,2", false),
			RunConfig.parse(_words(["--step-rate", "1", "1.5"]), "", false),
			RunConfig.parse(none, "", true)]:
		t.check(config.step_rate() == Vector2.ONE, "a run that asked for nothing steps as the legs ask")
	for words: Array in [["--step-rate", "5", "1"], ["--step-rate", "1", "0.1"], ["--step-rate", "x", "1"],
			["--step-rate", "1", "x"], ["--step-rate", "1"]]:
		t.check(RunConfig.parse(_words(words), "", true).step_rate() == Vector2.ONE,
				"%s is refused whole, and the parent steps as the legs ask" % " ".join(words))
	for query: String in ["?debug=1&steprate=1", "?debug=1&steprate=1,2,3", "?debug=1&steprate=5,1",
			"?debug=1&steprate=x,1"]:
		t.check(RunConfig.parse(none, query, false).step_rate() == Vector2.ONE, "%s is refused whole" % query)

## A day's length is decided in one place and handed on as a number: `--day-length` for every day
## and every escape section when given, else each one's own.
func _test_the_day_and_the_section_lengths(t: TestRunner) -> void:
	var plain := RunConfig.parse(PackedStringArray(), "", true)
	for day: int in [1, Tuning.RUN_LENGTH_DAYS]:
		t.check(is_equal_approx(plain.day_length_for(day), Tuning.day_length(day)),
				"day %d runs its own length with no flag" % day)
	t.check(is_equal_approx(plain.escape_section_length(), RunConfig.FINALE_LENGTH_SECONDS),
			"and an escape section its own")
	var short := RunConfig.parse(_words(["--day-length", "30"]), "", true)
	t.check(is_equal_approx(short.day_length_for(1), 30.0)
			and is_equal_approx(short.escape_section_length(), 30.0),
			"--day-length compresses a day and an escape section alike")
	t.check(is_equal_approx(short.rig_quit_seconds(), DevFlags.rig_quit_seconds_from(-1.0, 30.0)),
			"and a rig with no --after quits a margin past the day it plays")

## One rig list: every flag on it makes the run a rig, `--tap` included, as do a movie recording
## and a scripted recipe; a plain debug run with other flags is a person's.
func _test_every_rig_flag_makes_a_rig(t: TestRunner) -> void:
	for words: Array in [["--screenshot", "x.png"], ["--walk", "1e"], ["--flee"],
			["--press", "pause", "1"], ["--tap", "1", "1"], ["--route", "home"]]:
		t.check(RunConfig.parse(_words(words), "", true).runs_as_a_rig(), "%s is a rig" % [words])
	t.check(RunConfig.parse(PackedStringArray(), "", true, true).runs_as_a_rig(),
			"a movie recording is a rig")
	t.check(RunConfig.parse(_words(["--recipe", "x.json", "--recipe-mode", "scripted"]), "", true)
			.runs_as_a_rig(), "a scripted recipe is a rig")
	t.check(not RunConfig.parse(_words(["--seed", "1", "--day", "9"]), "", true).runs_as_a_rig(),
			"a run that only chooses where it starts is a person's")
	t.check(not RunConfig.parse(_words(["--walk", "1e"]), "", false).runs_as_a_rig(),
			"and nothing is a rig on a release build")

func _test_the_title_is_skipped_by_a_rig_or_a_recipe(t: TestRunner) -> void:
	t.check(not RunConfig.parse(PackedStringArray(), "", true).skips_the_title(),
			"a plain run opens on the title")
	t.check(RunConfig.parse(_words(["--screenshot", "x.png"]), "", true).skips_the_title(),
			"a screenshot rig photographs the day, not the title")
	t.check(not RunConfig.parse(_words(["--screenshot", "x.png", "--title"]), "", true)
			.skips_the_title(), "unless --title asks for the title itself")
	t.check(RunConfig.parse(_words(["--no-title"]), "", true).skips_the_title(),
			"--no-title skips it")
	t.check(RunConfig.parse(_words(["--frame-record", "--after", "5"]), "", true).skips_the_title(),
			"so does a timed frame record")
	t.check(RunConfig.parse(_words(["--recipe", "x.json", "--title"]), "", true).skips_the_title(),
			"and a recipe, which is one authored day, always does")
	t.check(RunConfig.parse(_words(["--route", "mark,home"]), "", true).skips_the_title(),
			"a --route walk needs the day running, so it never waits on the title")
	t.check(not RunConfig.parse(_words(["--route", "mark,home", "--title"]), "", true)
			.skips_the_title(), "unless --title asks for the title itself")
	t.check(not RunConfig.parse(_words(["--route", "mark,home"]), "", false).skips_the_title(),
			"and a release build's title is its front door whatever the command line says")

## A world as loud everywhere as a live row standing on her, for asking whether a baby's meter can
## rise at all: one source of `NOISE` points a second, standing on the world itself.
class LoudWorld extends WorldContext:
	const NOISE := 50.0

	var _noise := ExcitementSource.new(self)

	## Overrides WorldContext.excitement_sources_at.
	func excitement_sources_at(_world_position: Vector2) -> Array:
		return [[_noise, NOISE]]

## Whether `baby`'s excitement rises over a few physics ticks against a `LoudWorld`, her meter
## ticking whether or not the title holds the game paused, and her own world, `own` (the city
## `main` put her in), handed back after: what `Baby.freeze_excitement()`, which `main` tells her on
## an invincible run, stops.
func _her_excitement_rises(t: TestRunner, baby: Baby, own: WorldContext) -> bool:
	var loud := LoudWorld.new()
	t.add_child(loud)
	var mode := baby.process_mode
	baby.process_mode = Node.PROCESS_MODE_ALWAYS
	baby.set_world(loud)
	var before := baby.excitement_level()
	for _tick in 3:
		await t.get_tree().physics_frame
	var rose := baby.excitement_level() > before
	baby.set_world(own)
	baby.process_mode = mode
	loud.free()
	return rose

## How many of `agents` stand somewhere other than `at`, their places a while ago.
func _how_many_moved(agents: Array[CrowdAgent], at: Array[Vector2]) -> int:
	var moved := 0
	for i in agents.size():
		if agents[i].global_position != at[i]:
			moved += 1
	return moved

## `main` is the one place the configuration is read: the baby, the city it builds and the parts
## its builder stands in the city are handed plain values, and none reads a flag of its own.
func _test_main_hands_the_baby_and_the_city_plain_values(t: TestRunner) -> void:
	for invincible: bool in [false, true]:
		var words := _words(["--skip", "shadows,motion", "--debug", "--ground-mode", "1",
				"--blackout", "--pelican", "--force", "cyclist", str(FORCED_INTERVAL)])
		if invincible:
			words.append("--invincible")
		# A named city, so every run of this suite asks of the same one.
		words.append_array(_words(["--no-save", "--no-telemetry", "--seed", str(SEED)]))
		# The run this boot plays is the test's own, parked in a home the game takes it from.
		var run := RunState.new()
		var home := Boot.home_playing(t, run)
		var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, RunConfig.parse(words, "", true),
				func(main: Boot.MainScript) -> void: main.use_sitting_home(home), false, MapCache.source())
		var baby := Boot.baby(booted.main)
		var rises := false
		if baby:
			rises = await _her_excitement_rises(t, baby, Boot.city(booted.main))
		t.check(baby != null and rises != invincible,
				"the baby's meter is frozen exactly when the run is invincible (%s)" % invincible)
		# The city's own ground and shadows are read outward: the mode the flags chose, and a shadow
		# layer that draws nothing once every chunk it stands is asked to draw again.
		var city := Boot.city(booted.main)
		var shadows := city.get_node("BuildingShadows") as BuildingShadows
		var shade := RecordingShadowDrawer.new()
		shadows.draw_through(shade)
		var chunks := 0
		for chunk in shadows.get_children():
			if chunk is CanvasItem:
				(chunk as CanvasItem).queue_redraw()
				chunks += 1
		await t.get_tree().process_frame
		t.check(city.ground_mode_in_force() == SceneryGround.Mode.ALL and chunks > 0
				and shade.draws.is_empty(),
				"the city is handed what the flags chose for its own ground and shadows")
		# The parts the builder stood are handed what the flags chose for each
		# (`main._simulation_builder()`).
		t.check(city != null and RunCity.events(city).world.surroundings().draws()
				and RunCity.events(city).world.surroundings().pelican_rig()
				== EventSpawner.PelicanRig.ALWAYS,
				"and the events it stands are handed theirs")
		# `--blackout` and `--force` have no reader but the parts' own behavior, read on the run
		# that nothing but a win ends (`DayController.set_invincible()`), so the ticks can take their time.
		if invincible and city != null:
			# Past the title and the day's brief, as a played day is, so she walks the city and its
			# parts are handed her (`WorldSimulation.meet_her()`).
			var title := Boot.title(booted.main)
			if title and title.is_open():
				await Boot.press_title(t, booted.main)
			if t.get_tree().paused:
				await Boot.press_continue(t, booted.main)
			# `--skip motion`: the crowd the builder stood stands where the day placed it while
			# the game runs, and walks once it is let (the control, so the ticks did run it).
			var crowd := RunCity.crowd(city)
			var agents := crowd.agents()
			var at: Array[Vector2] = []
			for agent in agents:
				at.append(agent.global_position)
			await PhysicsTicks.pass_ticks(t, 30)
			var walked := _how_many_moved(agents, at)
			t.check(not agents.is_empty() and walked == 0,
					"the crowd is handed --skip motion: it has not moved (%d of %d moved)"
					% [walked, agents.size()])
			crowd.leave_out(false, false)
			await PhysicsTicks.pass_ticks(t, 30)
			walked = _how_many_moved(agents, at)
			t.check(walked > 0,
					"and walks once it is let (%d of %d moved)" % [walked, agents.size()])
			var her := Boot.player(booted.main)
			# Far from the station on day 1, with no sabotage done: the lights go out only if the
			# blackout was handed `--blackout`.
			var lot := city.map().tile_rect_to_world(Lattices.game().blocks_rect(city.map().power_station_blocks()))
			her.set_physics_process(false)
			her.global_position = Vector2(lot.get_center().x,
					lot.end.y + Blackout.BLACKOUT_DISTANCE + 8.0)
			await PhysicsTicks.pass_ticks(t, 2)
			t.check(not city.traffic_signals().is_powered(),
					"the blackout is handed --blackout: far from the station the lights go out")
			# The row and its seconds are two hand-ins. A forced day owes the one forced row where day 1
			# owes many, and the cyclist on the walk says the seconds. Whether a cyclist can come is the
			# generated street's matter, since a badge goes up only for one who can
			# (`PendingWarning.down_her_line()`), and a booted `main` has no drawn
			# street: she walks a stretch of this city's sidewalk that one can come down.
			var owed := RunCity.events(city).owed_ahead()
			t.check(owed == 1, "the events are handed --force: the day owes the forced row alone (%d)" % owed)
			var first := await _first_cyclist_on_a_walk(t, RunCity.events(city), her, city.map(),
					BOOTED_WALK_FROM)
			t.check(first >= FORCED_INTERVAL - _walk_step() and first <= FORCED_WITHIN,
					"and the seconds with it: the cyclist comes after its wait (%.1fs)" % first)
		booted.free_all()
		home.free()

## **An atlas library that counts the crowd's pictures it hands out**, the `crowd/` regions a walker's
## or a car's look asks for as it draws (`CrowdAgent.picture_region()`). Handed to the city the way
## `main` hands it the sitting's library (`City.equip()`); the simulation's builder is equipped with
## the same library (`RunCity.build()`, as `main` equips its own), hands it the crowd, and the crowd
## every agent it makes.
class CrowdPictureCount extends AtlasLibrary:
	var asked := 0

	## Overrides AtlasLibrary.region.
	func region(name: StringName) -> AtlasTexture:
		if String(name).begins_with("illustrated/crowd-"):
			asked += 1
		return super.region(name)

## What the city is handed reaches the part it belongs to, and the crowd's agents get theirs.
func _test_the_city_hands_each_value_to_its_part(t: TestRunner) -> void:
	var run := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	var pictures := CrowdPictureCount.new()
	city.schedule_scenery(SceneryGround.Mode.STEPPED, true)
	city.leave_out(true)
	t.add_child(city)
	# The other seven are the simulation's, handed to its builder as `main._simulation_builder()`
	# hands them.
	var builder := RunCity.new_builder()
	builder.leave_out(true, true, true)
	builder.force_the_blackout()
	builder.make_every_cyclist_a_pelican()
	RunCity.build(city, run, MapCache.of(SEED), builder, false, pictures)
	# The shadow layer is the scene's own child, found by the name the scene gives it. What it draws
	# is read off a recording drawer handed to it the way the city hands its own, every chunk it
	# stands asked to draw again: under `--skip shadows` none draws a tile.
	var shadows := city.get_node("BuildingShadows") as BuildingShadows
	var shade := RecordingShadowDrawer.new()
	shadows.draw_through(shade)
	var chunks := 0
	for chunk in shadows.get_children():
		if chunk is CanvasItem:
			(chunk as CanvasItem).queue_redraw()
			chunks += 1
	await t.get_tree().process_frame
	t.check(city.ground_mode_in_force() == SceneryGround.Mode.STEPPED and chunks > 0
			and shade.draws.is_empty(), "the ground and the shadows")
	# The frame lock reaches the residency: an ordinary update under the stepped mode, after the
	# view's first (which prepares what it shows wherever it stands), prepares the whole ground
	# region that enters the load view in that one call, where an unlocked residency queues it.
	# The view stands in the map's far south-east, away from the doorstep, with the load view's east
	# edge a few pixels short of a region's border, which the second update's step then crosses.
	var far := city.map().world_size() * 0.75
	var border := SceneryGround.key_for(city.map().world_to_tile(far)).x
	var border_x := SceneryGround.bounds(Vector2i(border, 0), city.map().grid()).position.x
	var first := Rect2(border_x - 8.0 - 640.0 - SceneryResidency.LOAD_MARGIN, far.y,
			640.0, 480.0)
	city.scenery.update(first)
	city.scenery.update(Rect2(first.position + Vector2(64.0, 0.0), first.size))
	var entered := false
	for key: Vector2i in city.scenery_ground.chunks():
		entered = entered or key.x == border
	t.check(entered and city.scenery_ground.pending().is_empty(),
			"and the scenery, whose update prepares the whole load view in one frame")
	t.check(not RunCity.events(city).world.surroundings().draws()
			and RunCity.events(city).world.surroundings().pelican_rig()
			== EventSpawner.PelicanRig.ALWAYS,
			"the events")
	# The blackout counts the city as sabotaged: with her far from the station, the lights go out.
	var lot := city.map().tile_rect_to_world(Lattices.game().blocks_rect(
			city.map().power_station_blocks()))
	var she := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	she.add_child(camera)
	t.add_child(she)
	she.set_physics_process(false)
	RunCity.show_her_to_the_walls_and_the_blackout(city, she)
	she.global_position = Vector2(lot.get_center().x, lot.end.y + Blackout.BLACKOUT_DISTANCE + 8.0)
	await PhysicsTicks.pass_ticks(t, 2)
	she.free()
	t.check(not city.traffic_signals().is_powered(), "and the blackout, which puts the lights out with no sabotage done")
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	RunCity.crowd(city).start_day(1, rng)
	var agents := RunCity.crowd(city).agents()
	var at: Array[Vector2] = []
	for agent in agents:
		at.append(agent.global_position)
	for i in 30:
		await t.get_tree().physics_frame
	t.check(not agents.is_empty() and pictures.asked == 0,
			"and every agent the crowd makes skips its drawing (%d of %d agents' pictures asked for)"
			% [pictures.asked, agents.size()])
	var moved := 0
	for i in agents.size():
		if agents[i].global_position != at[i]:
			moved += 1
	t.check(moved == 0, "and the crowd's physics frames under --skip motion move none of them (%d moved)" % moved)
	# The control: the same crowd without the flags does move and draw on the same frames, so the
	# frames above really ran the crowd and would have drawn it.
	RunCity.crowd(city).leave_out(true, false)
	for agent in agents:
		agent.skip_drawing(false)
		agent.queue_redraw()
	for i in 30:
		await t.get_tree().physics_frame
	moved = 0
	for i in agents.size():
		if agents[i].global_position != at[i]:
			moved += 1
	t.check(moved > 0, "and without the flag the same frames do move them (%d moved)" % moved)
	t.check(pictures.asked > 0,
			"and draw them once they are told to draw (%d pictures asked for)" % pictures.asked)
	city.free()

## `--force <row> <seconds>` reaches the director that sites what she meets: a city handed the flag
## sends that row, the first one after the wait the flag names rather than the
## day's own 11 to 26 seconds (`EventDirector.AHEAD_INTERVAL`). Run on the manager's own physics
## ticks with her walking down the street by hand, the way the loose dog's suite does, and read
## off the instances the manager puts in the world: a day's own first row would not come in that
## time, and a flag the director never took up would send no cyclist on day 1.
func _test_the_forced_row_is_handed_to_the_director(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var run := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var builder := RunCity.new_builder()
	builder.force_a_row("cyclist", FORCED_INTERVAL)
	RunCity.build(city, run, MapCache.of(SEED), builder)
	RunCity.events(city).stream_within(Tuning.EVENT_STREAM_RADIUS)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	RunCity.events(city).use_player(her)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var consumed: Array[String] = []
	var spec := DaySpec.for_day(1)
	RigStreets.begin(city.streets(), city.map(), spec)
	RunCity.events(city).start_day(spec, rng, consumed)
	var first := await _first_cyclist_on_a_walk(t, RunCity.events(city), her, city.map(),
			BUILT_WALK_FROM)
	t.check(first < INF and first >= FORCED_INTERVAL - _walk_step(),
			"the forced cyclist comes after the wait the flag names, not before (%.1fs)" % first)
	t.check(first <= FORCED_WITHIN, "and within the walk, not after the day's own 11s or more")
	her.free()
	city.free()

## One tick of `_first_cyclist_on_a_walk()`'s walk, in game seconds.
static func _walk_step() -> float:
	return 1.0 / Engine.physics_ticks_per_second * FORCED_SCALE

## **How far into a walk the first cyclist comes**, in game seconds, or INF for none: her walked
## south down the middle of the arterial's sidewalk by hand at `Tuning.WALK_SPEED` from `from` of the
## map's height, on real physics ticks `FORCED_SCALE` times real time, for `FORCED_WITHIN` seconds,
## the way the loose dog's suite walks her, and read off the cyclists `events` puts in the world that
## it had not before. Her own physics is off for it, so only the walk moves her.
func _first_cyclist_on_a_walk(t: TestRunner, events: EventManager, her: Stroller,
		map: CityMap, from: float) -> float:
	her.set_physics_process(false)
	var start := CrowdLanes.arterial_pavement(map)
	start.y = map.world_size().y * from
	her.global_position = start
	var step := _walk_step()
	var before := events.instances().duplicate()
	var seen := {"first": INF}
	var each := func(n: int) -> void:
		her.velocity = Vector2.DOWN * Tuning.WALK_SPEED
		her.global_position += her.velocity * step
		for instance in events.instances():
			if instance.row_id() == "cyclist" and not before.has(instance) \
					and seen["first"] == INF:
				seen["first"] = n * step
	await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(FORCED_WITHIN, FORCED_SCALE), each,
			FORCED_SCALE)
	var first: float = seen["first"]
	return first

## The escape's clock is a day's: a section's spec carries the section length it is handed, and the
## day's clock runs it and stands still when it is handed `invincible`.
func _test_the_escape_clock_takes_its_length_and_invincible(t: TestRunner) -> void:
	var spec := DaySpec.for_section(DaySpec.Section.BUILDING, 25.0)
	var clock := DayController.new()
	clock.set_invincible(true)
	clock.use_the_spec(spec)
	t.add_child(clock)
	clock.set_process(false)
	clock.start(spec.seconds_on_the_clock())
	t.check(is_equal_approx(clock.seconds_left(), 25.0), "a section runs the length handed in")
	clock.tick(5.0)
	t.check(is_equal_approx(clock.seconds_left(), 25.0), "and stands still when invincible")
	clock.free()

## `--touch` and `--web` are the run's configuration like every other flag, a debug build's alone,
## and reach the two platform questions through it: `TouchInput.available()` and
## `QuitOption.available()` read nothing off the command line, and `main` hands the answers to the
## five screens it builds: the HUD, the day summary, the touch controls, the pause and the title.
## The screens are read the way a player meets the answers, on two real boots (`_the_screens_answer()`).
func _test_touch_and_web_are_the_runs_answers(t: TestRunner) -> void:
	var words := _words(["--touch", "--web"])
	var debug := RunConfig.parse(words, "", true)
	var release := RunConfig.parse(words, "", false)
	t.check(debug.forces_touch() and debug.previews_the_web(), "a debug build reads --touch and --web")
	t.check(not release.forces_touch() and not release.previews_the_web(), "a release build reads neither")
	t.check(RunConfig.parse(_words(["--steady-camera"]), "", true).forces_steady_camera()
			and not RunConfig.parse(_words(["--steady-camera"]), "", false).forces_steady_camera()
			and not debug.forces_steady_camera(), "--steady-camera is a debug build's flag, and is off without it")
	t.check(TouchInput.available(debug), "--touch answers the touch question yes")
	t.check(not QuitOption.available(debug), "--web answers the quit question as the web does")
	t.check(TouchInput.available(release) == DisplayServer.is_touchscreen_available()
			and QuitOption.available(release),
			"with neither, the platform answers (this test process: no touch, quitting works)")
	# Each answer below is the opposite of what this headless process's platform gives (no touch,
	# quitting works), so each check fails if `main` stops handing that screen its answer.
	await _the_screens_answer(t, true)
	# The same boot with neither flag, which is what the first one is read against: the same
	# presses, answered the platform's way, so a press that missed its screen cannot pass the first.
	await _the_screens_answer(t, false)

## A real `main` booted on `--touch --web` (`flagged`) or on neither, its title, touch controls, day
## summary and pause screen pressed through the viewport: on a touch device a mouse click is not a
## press (the emulated click of a real touch would arrive twice), and where the platform cannot quit
## `Q` is not a key; on the platform this process has, a click is a press and `Q` quits. The quit is
## the one `main` is handed (`use_quit()`) in place of leaving the test runner. The HUD is read off
## where its meters stand, which is the touch layout's alone.
func _the_screens_answer(t: TestRunner, flagged: bool) -> void:
	var label := "on --touch --web" if flagged else "with neither flag"
	var quits := [0]
	var run := RunState.new()
	var home := Boot.home_playing(t, run)
	var words := ["--seed", str(SEED)]
	if flagged:
		words.append_array(["--touch", "--web"])
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config(words),
			func(main: Boot.MainScript) -> void:
				main.use_sitting_home(home)
				main.use_quit(func() -> void: quits[0] += 1),
			false, MapCache.source())
	var main := booted.main
	var wanted_quits := 0 if flagged else 1

	# The title: Q, a mouse click on its tap button, then a finger on it.
	var title := Boot.title(main)
	UI.push(title, _key(KEY_Q))
	await UI.frames(t)
	t.check(quits[0] == wanted_quits,
			"%s, Q on the title %s" % [label, "does nothing" if flagged else "quits"])
	UI.push(title, UI.mouse_at(UI.centre(UI.button(title, "Tap")), true))
	await UI.frames(t, 4)
	# A press starts the run under the morning fade's black, which closes the title.
	await Boot.wait_for_the_opening_shot(main)
	t.check(title.visible == flagged, "%s, a mouse click on the title's tap button %s" % [label,
			"is not a press" if flagged else "starts the run"])
	await Boot.skip_the_opening_shot(main)
	if flagged:
		await Boot.press_title(t, main)
		t.check(not title.visible, "%s, and a finger on it starts the run" % label)

	# The HUD's meters: top left on a touch device, where the touch controls leave the corner free.
	var meters := Boot.hud(main).get_node("Root/Meters") as Control
	t.check((meters.anchor_top == 0.0 and meters.offset_top == 40.0) == flagged,
			"%s, the HUD's meters stand %s" % [label,
			"top left, the touch layout" if flagged else "bottom left, the desktop layout"])

	# The touch controls: a mouse click far from her heads her that way, on a desktop alone.
	var click := Vector2(900.0, 500.0)
	UI.push(Boot.touch_controls(main), UI.mouse_at(click, true))
	await UI.frames(t)
	t.check(_a_walking_key_is_held() == not flagged, "%s, a mouse click on the screen %s" % [label,
			"walks nowhere" if flagged else "heads her that way"])
	_let_go_of_the_walking_keys(t, Boot.touch_controls(main), click)
	if flagged:
		UI.push(Boot.touch_controls(main), UI.touch_at(click, true))
		await UI.frames(t)
		t.check(_a_walking_key_is_held(), "%s, and a finger there heads her that way" % label)
		_let_go_of_the_walking_keys(t, Boot.touch_controls(main), click)

	# The day summary, raised by a lost day: a mouse click on its continue, then a finger on it.
	var summary := Boot.summary(main)
	EventBus.hard_fail_triggered.emit("car_strike")
	await Boot.wait_out_the_loss_beat(t, main)
	t.check(summary.is_showing(), "%s, a lost day raises the summary" % label)
	await UI.frames(t)
	UI.push(summary, UI.mouse_at(UI.centre(UI.button(summary, "Continue")), true))
	await UI.frames(t, 4)
	t.check(summary.is_showing() == flagged, "%s, a mouse click on the summary %s" % [label,
			"is not a press" if flagged else "goes on"])
	# A click that goes on starts the day behind her door's opening, which takes Esc until she steps out.
	await Boot.wait_out_her_door(t, main)
	if flagged:
		await Boot.press_continue(t, main)
		t.check(not summary.is_showing(), "%s, and a finger on it goes on" % label)

	# The pause: Esc opens it, then Q, a mouse click and a finger.
	var pause := Boot.pause(main)
	UI.push(pause, _key(KEY_ESCAPE))
	await UI.frames(t)
	t.check(pause.is_open(), "%s, Esc opens the pause" % label)
	UI.push(pause, _key(KEY_Q))
	await UI.frames(t)
	t.check(quits[0] == wanted_quits * 2,
			"%s, Q on the pause %s" % [label, "does nothing" if flagged else "quits"])
	UI.push(pause, UI.mouse_at(Vector2(100.0, 100.0), true))
	await UI.frames(t, 4)
	t.check(pause.is_open() == flagged, "%s, a mouse click on the pause %s" % [label,
			"is not a press" if flagged else "goes on"])
	if flagged:
		UI.push(pause, UI.touch_at(Vector2(100.0, 100.0), true))
		await UI.frames(t, 4)
		t.check(not pause.is_open(), "%s, and a finger on it goes on" % label)

	booted.free_all()
	home.free()

static func _a_walking_key_is_held() -> bool:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		if Input.is_action_pressed(action):
			return true
	return false

## Lifts what a press on the controls left held, the way a player does: the release of the press,
## then the keys themselves, since a heading held by a click stands until something stops it.
func _let_go_of_the_walking_keys(t: TestRunner, controls: TouchControls, at: Vector2) -> void:
	UI.push(controls, UI.touch_at(at, false))
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)

static func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event
