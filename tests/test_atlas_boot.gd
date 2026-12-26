extends RefCounted
## What a booted game holds of the atlas, and never reloads (PLAYTEST-109: *"don't unload anything
## that might be needed in one day and in the next"*): a boot holds the run's own parent page and
## never the other, two consecutive days draw the very same page objects, everything a boot builds
## draws from the one library its sitting holds, a page only one day draws is taken for that day and
## given back after it on days played on, and no boot, held restart or hand-over to the
## escape loads a page on a library of a node's own. The rule about when a page may be read, and
## which page each picture is on, is `tests/test_atlas_loading.gd`'s.
##
## **A combined suite, for a stated reason**: the guarantee is a property of the whole process, which
## no single module holds. Whether a page stays resident is decided by the sum of what `main`, the
## city, the crowd, her and the screens each acquire and release on the one library, so the real
## `main.tscn` is booted (`tests/booted_main.gd`, on a sitting of the test's own, `Seat`) and the
## real city, crowd and stroller are built beside it, each handed the sitting's library as `main`
## hands its own. A fake for any of them would be a test that the fake is correct. The reads are off
## the run log's lines for each page (`tests/atlas_page_log.gd`), watched from before the first
## boot, so nothing a test reads depends on a suite before it.
##
## Two of the tests boot it for what is drawn from the library: one, on the day and in the escape's
## building, asks that everything it built draws from the one library its sitting holds; the other
## reads the run log across a played day, a held restart and day 14's hand-over for a page loaded on a
## library of a node's own.
##
## **Its cities come from the cache of generated cities** (`tests/city_map_cache.gd`): each
## seed's city is generated once in the test process and every case is handed a copy of its own,
## the same city `CityGenerator.generate()` builds for the seed.

const MapCache := preload("res://tests/city_map_cache.gd")
const MAIN_SCRIPT := preload("res://src/main.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const Boot := preload("res://tests/booted_main.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
## The seed of the run the city is handed (`RunCity.started_run()`).
const RUN_SEED := 2
const UI := preload("res://tests/ui_screens.gd")
const Seat := preload("res://tests/seat.gd")
const BakedRegions := preload("res://tests/baked_regions.gd")
const StandIns := preload("res://tests/edge_stand_ins.gd")
const PageLog := preload("res://tests/atlas_page_log.gd")
const RecordingLog := preload("res://tests/recording_log.gd")
const RecordingAtlas := preload("res://tests/recording_atlas.gd")
const SEED := 4242
## A save of the suite's own, handed to every boot, so nothing here reaches `user://save.json`.
const _SCRATCH_SAVE := "user://test_atlas_boot_scratch.json"

## A run log that keeps the loading moment `atlas` is in as each line of a day's plan is written, while the day is built.
class _MomentsOfThePlan extends RecordingLog:
	var atlas: AtlasLibrary
	var moments: Array[StringName] = []

	## Overrides recording_log.note.
	func note(kind: String, text: String) -> void:
		if kind == "plan":
			moments.append(atlas.moment_for_a_load())
		super(kind, text)

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_a_boot_holds_one_parent_and_never_the_other(t)
	await _test_two_days_never_reload_a_page(t)
	await _test_a_played_on_day_takes_its_pages_and_gives_them_back(t)
	await _test_a_days_streets_are_shut_in_a_loading_window(t)
	await _test_a_boot_hands_its_one_library_to_everything_it_draws(t)
	await _test_no_boot_loads_a_page_on_a_library_of_its_own(t)

## A boot takes the run's own parent and drops the other, and nothing over a run of several days
## — a city built and torn down, two crowds, the rig in and out of the tree — ever asks for the
## page the run cannot draw. The drop matters because the held restart (`main._restart_run()`)
## reloads the scene into the same process and rerolls the choice: without it one process that
## restarted once would be holding both, which is the waste the split exists to remove.
##
## Between days the run's own parent is back to the boot's single reference: the second boot's drop
## of the first run's parent is one `stop_holding()`, and it lets the page go only if nothing the
## days built still holds a reference; the second run's own is given back the same way at the end.
func _test_a_boot_holds_one_parent_and_never_the_other(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var atlas := seat.sitting.atlas()
	var pages := PageLog.new(atlas)
	for male: bool in [false, true]:
		# Handed the watch's log: a boot points the sitting's library at the log it writes.
		var booted := await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED), "--parent",
				"father" if male else "mother"], pages.boot_log(), false, MapCache.source())
		var mine := Stroller.parent_atlas(male, false)
		var theirs := Stroller.parent_atlas(not male, false)
		t.check(seat.run.header().parent_is_father() == male, "the boot plays the parent it was told to")
		t.check(pages.held(mine),
				"the boot holds the '%s' page the run draws from" % mine)
		t.check(not pages.held(theirs),
				"and holds nothing of '%s', which this run can never draw, with a day built and "
				% theirs + "she standing in it")
		booted.free_all()
		var theirs_read := pages.loads(theirs)
		for day: int in [1, 2, 3]:
			var city := _city(t, atlas)
			RunCity.crowd(city).start_day(day, _rng("parent-%s-%d" % [male, day]))
			var rig := _rig(t, male, atlas)
			t.check(pages.loads(theirs) == theirs_read,
					"day %d builds a city, a crowd and the rig without ever asking for '%s'"
					% [day, theirs])
			rig.free()
			city.free()
		t.check(pages.held(mine), "and the run's own parent stays held between days")
	t.check(pages.releases(Stroller.MOTHER_ATLAS) == 1,
			"a second boot that rerolled the choice gave the first run's parent back, the days "
			+ "between having left it the boot's single reference")
	atlas.stop_holding(Stroller.FATHER_ATLAS)
	t.check(pages.releases(Stroller.FATHER_ATLAS) == 1,
			"and the second run's own parent is back to the boot's single reference between days")
	pages.stop()
	seat.end()

## *"don't unload anything that might be needed in one day and in the next."* The check is the
## page **object**, not the reference count: a count that dips to nought and comes back would
## look identical from the outside and would have cost a blocking read from disk in between.
func _test_two_days_never_reload_a_page(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var atlas := seat.sitting.atlas()
	var pages := PageLog.new(atlas)
	(await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED), "--parent", "mother"],
			pages.boot_log(), false, MapCache.source())).free_all()

	var city := _city(t, atlas)
	RunCity.crowd(city).start_day(1, _rng("day-1"))
	var rig := _rig(t, false, atlas)
	var first := _page_objects(atlas, pages)
	t.check(first.size() >= MAIN_SCRIPT.RESIDENT_GROUPS.size(),
			"there were pages to compare (%d)" % first.size())
	# The whole day torn down the way quitting to the title tears it down: the rig out of the
	# tree, the city freed, every consumer's `_exit_tree()` release run.
	rig.free()
	RunCity.crowd(city).clear()
	city.free()
	# What moves behind the houses' windows is the city's own page: it goes with the houses, and the next city takes it
	# while the boot still loads.
	t.check(first.has(RoomMoves.ATLAS_GROUP) and not pages.held(RoomMoves.ATLAS_GROUP),
			"what moves behind the windows is held as long as the city stands")
	first.erase(RoomMoves.ATLAS_GROUP)
	for group: StringName in first.keys():
		t.check(pages.held(group),
				"'%s' survives the day it was drawn in" % group)

	var tomorrow := _city(t, atlas)
	RunCity.crowd(tomorrow).start_day(2, _rng("day-2"))
	var rig_tomorrow := _rig(t, false, atlas)
	var second := _page_objects(atlas, pages)
	var reloaded: Array[String] = []
	for group: StringName in first.keys():
		if first[group] != second.get(group):
			reloaded.append(String(group))
	t.check(reloaded.is_empty(),
			"the next day draws the very same page objects, none re-read from disk (%s)"
			% ", ".join(reloaded))
	rig_tomorrow.free()
	RunCity.crowd(tomorrow).clear()
	tomorrow.free()
	pages.stop()
	seat.end()

## **A page only one day draws is there before that day is walked, on days played on too**: the continue at
## the end of the day before reads it, in the day brief's moment, and the continue at the end of the day itself
## drops it, since neither a boot nor a brief stands between two days played on. The page asked about is the
## park's day's, the policemen who carry the barrier's poles.
func _test_a_played_on_day_takes_its_pages_and_gives_them_back(t: TestRunner) -> void:
	var day := ResistanceSteps.swing_day()
	var group := CarriedPoles.ATLAS_GROUP
	var seat := Seat.new(t)
	var pages := PageLog.new(seat.sitting.atlas())
	var booted := await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED), "--day", str(day - 1),
			"--no-title"], pages.boot_log(), false, MapCache.source())
	var main := booted.main
	t.check(not pages.held(group), "the day before holds nothing of '%s'" % group)
	await _win_the_day(t, main)
	t.check(seat.run.header().day() == day, "the continue has started day %d" % day)
	t.check(pages.held(group) and pages.last_moment(group) == AtlasLibrary.MOMENT_DAY_BRIEF,
			"and day %d has '%s', read in the day brief's moment (held %s, read in '%s')"
			% [day, group, pages.held(group), pages.last_moment(group)])
	await _win_the_day(t, main)
	t.check(seat.run.header().day() == day + 1, "the next continue has started day %d" % (day + 1))
	t.check(not pages.held(group), "which has let '%s' go" % group)
	booted.free_all()
	pages.stop()
	seat.end()

## **A day is built with a loading window open**, at the boot and at a day's continue, so what only today's streets draw, the
## three pages of the crane that shuts one, is read there and never in a walked frame. Asked of the moment in force as the
## lines of the day's plan are written, which every city's day writes, with a crane in it or without.
func _test_a_days_streets_are_shut_in_a_loading_window(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var log := _MomentsOfThePlan.new()
	log.atlas = seat.sitting.atlas()
	log.begin_run(0)
	var booted := await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED), "--day", "1", "--no-title"], log, false,
			MapCache.source())
	var at_the_boot := log.moments.duplicate()
	log.moments.clear()
	await _win_the_day(t, booted.main)
	for asked: Array in [[at_the_boot, AtlasLibrary.MOMENT_STARTUP, "the boot"],
			[log.moments, AtlasLibrary.MOMENT_DAY_BRIEF, "a day's continue"]]:
		var moments: Array = asked[0]
		t.check(not moments.is_empty() and moments.count(asked[1]) == moments.size(),
				"%s plans its day in the '%s' moment (%s)" % [asked[2], asked[1], moments])
	booted.free_all()
	seat.sitting.atlas().use_trace_note(Callable())
	log.free()
	seat.end()

## Ends the day under way as won and presses its summary's continue, the next day under way when this returns.
func _win_the_day(t: TestRunner, main: Node) -> void:
	Boot.day(main).day_finished.emit(GameEnums.DayResult.WON)
	await t.get_tree().physics_frame
	await Boot.press_continue(t, main)
	# A page dropped as the old day's officers leave the tree has its line by the next frame.
	await t.get_tree().process_frame

## **One library per sitting, and everything a boot builds draws from it.** The pages a boot holds
## for the process are held on the library its `Sitting` holds, and a node that acquired or drew on
## a library of its own would load its page again outside the boot's window, unmanaged, and write a
## second load line for it. So every node under a booted `main` that holds a library — the city and
## its furniture, crowd and events, her, the screens' buttons and lines, the badge, the symbol, and
## in the escape's building the interior and its events — holds the sitting's, on the day and in
## the building alike. A node still holding a public `atlas` it was never handed fails this by name;
## a node handed its library through `use_atlas()` keeps it private, so the sitting's library is a
## recording one (`tests/recording_atlas.gd`) and every help text, mode button, closure piece, the
## on-screen controls, the save symbol and the building standing must have asked it for its page,
## which a node handed another library, or none, did not. The badge acquires nothing, so a
## stand-in danger is raised for it and the picture it draws is read off the sitting's library.
## Her own page is taken in her `_enter_tree()`, and the events' manager's in its own, so the
## sitting's library counts both among the askers. The cordon's figures, the contact and the
## crowd's agents are handed theirs where they are made, and `test_park_cordon.gd`,
## `test_resistance_arrow.gd` and `test_atlas_stroller_crowd.gd` read the same off the library
## each is handed. And the pages the boot took for the process are the sitting's library's: they
## still answer on it once everything the boot built is gone.
func _test_a_boot_hands_its_one_library_to_everything_it_draws(t: TestRunner) -> void:
	for section: int in [DaySpec.Section.NONE, DaySpec.Section.BUILDING]:
		var seat := Seat.new(t, func(run: RunState) -> void:
				run.start_run(SEED)
				if section != DaySpec.Section.NONE:
					run.header().set_day(Tuning.RUN_LENGTH_DAYS)
				run.facts().set_escape_section(section))
		var recording := RecordingAtlas.new()
		seat.sitting.use_atlas(recording)
		var booted := await seat.boot(t, _SCRATCH_SAVE, [])
		var main := booted.main
		var where := "the day" if section == DaySpec.Section.NONE else "the building"
		var atlas: AtlasLibrary = seat.sitting.atlas()
		var holders := 0
		var help_texts := 0
		var mode_buttons := 0
		var closure_pieces := 0
		var controls := 0
		var save_symbols := 0
		var buildings := 0
		var managers := 0
		var crowds := 0
		var strollers := 0
		var edge: DangerEdge = null
		var player: Stroller = null
		var strays: Array[String] = []
		var stack: Array[Node] = [main]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			stack.append_array(node.get_children())
			help_texts += 1 if node is HelpText else 0
			mode_buttons += 1 if node is ModeButton else 0
			closure_pieces += 1 if node is ClosureMarker or node is StreetFillingSprite else 0
			controls += 1 if node is TouchControls else 0
			save_symbols += 1 if node is SaveIndicator else 0
			buildings += 1 if node is InteriorScene else 0
			managers += 1 if node is EventManager else 0
			crowds += 1 if node is Crowd and not (node as Crowd).agents().is_empty() else 0
			strollers += 1 if node is Stroller else 0
			if node is Stroller and player == null:
				player = node
			if node is DangerEdge and edge == null:
				edge = node
			if node is City:
				holders += 1
				if (node as City).atlas() != atlas and strays.size() < 5:
					strays.append(str(main.get_path_to(node)))
				continue
			if node is Sitting or not "atlas" in node:
				continue
			holders += 1
			if node.get("atlas") != atlas and strays.size() < 5:
				strays.append(str(main.get_path_to(node)))
		# A guard that the sweep was not vacuous: the nodes holding a public library are the ones that
		# draw from it themselves; a node handed its library through `use_atlas()` keeps it
		# private and is held to the sitting's by what it asked of it, below. The building's
		# boot builds none that holds one by name, so only the day's sweep must find a node.
		t.check(holders > 0 or section != DaySpec.Section.NONE,
				"%s: the boot built nodes that draw from a library (%d)" % [where, holders])
		t.check(strays.is_empty(), "%s: every one draws from the sitting's library (not: %s)"
				% [where, ", ".join(strays)])
		# The nodes handed their library through `use_atlas()` keep it private, so what each asked is
		# read off the sitting's library, which counts its callers: every help text and every mode
		# button standing took its page on it, and one handed another library took it there instead.
		t.check(help_texts > 0 and recording.acquired_from("res://src/ui/help_text.gd") >= help_texts,
				"%s: every help text asked the sitting's library for its page (%d of %d)"
				% [where, recording.acquired_from("res://src/ui/help_text.gd"), help_texts])
		t.check(mode_buttons > 0 and recording.acquired_from("res://src/ui/mode_button.gd") >= mode_buttons,
				"%s: every mode button asked the sitting's library for its page (%d of %d)"
				% [where, recording.acquired_from("res://src/ui/mode_button.gd"), mode_buttons])
		# A closure's barrier panels, posts and cause, the park's fence among them, take their page in
		# `ClosureMarker._enter_tree()`, a closed street's in `StreetFillingSprite`'s; the building stands none.
		var closure_asks := recording.acquired_from("res://src/routes/closure_marker.gd") \
				+ recording.acquired_from("res://src/city/street_filling_sprite.gd")
		t.check(section != DaySpec.Section.NONE or closure_pieces > 0,
				"%s: the day stands closure pieces to ask about (%d)" % [where, closure_pieces])
		t.check(closure_asks >= closure_pieces,
				"%s: every closure piece asked the sitting's library for its page (%d of %d)"
				% [where, closure_asks, closure_pieces])
		# The on-screen controls and the save symbol take `ui` in their `_enter_tree()`, and the
		# building `interior` in its own. Both boots here raise the symbol (only the `--escape`
		# flag's escape, which touches no save, raises none), and only the escape stands the building.
		var control_asks := recording.acquired_from("res://src/ui/touch_controls.gd")
		t.check(controls > 0 and control_asks >= controls,
				"%s: the on-screen controls asked the sitting's library for their page (%d of %d)"
				% [where, control_asks, controls])
		var symbol_asks := recording.acquired_from("res://src/ui/save_indicator.gd")
		t.check(save_symbols > 0 and symbol_asks >= save_symbols,
				"%s: the save symbol asked the sitting's library for its page (%d of %d)"
				% [where, symbol_asks, save_symbols])
		# The events' manager keeps its library private and takes its page in `_enter_tree()`, on the
		# day and in the building alike: one handed another library, or none, asks the sitting's nothing.
		var manager_asks := recording.acquired_from("res://src/events/simulation/event_manager.gd")
		t.check(managers > 0 and manager_asks >= managers,
				"%s: the event manager asked the sitting's library for its page (%d of %d)"
				% [where, manager_asks, managers])
		# The crowd keeps its library private too and takes its page when its first day starts, so
		# a crowd with agents standing asked the sitting's, or one handed another library asked
		# that.
		var crowd_asks := recording.acquired_from("res://src/crowd/crowd.gd")
		t.check(section != DaySpec.Section.NONE or (crowds > 0 and crowd_asks >= crowds),
				"%s: the crowd asked the sitting's library for its page (%d of %d)"
				% [where, crowd_asks, crowds])
		var stroller_asks := recording.acquired_from("res://src/player/stroller.gd")
		t.check(strollers > 0 and stroller_asks >= strollers,
				"%s: her own rig asked the sitting's library for its pages (%d of %d)"
				% [where, stroller_asks, strollers])
		t.check(edge != null and player != null,
				"%s: the boot built the screen-edge badge and her rig to raise one for" % where)
		if edge != null and player != null:
			await _raise_a_badge(t, main, edge, player, recording, where)
		var building_asks := recording.acquired_from("res://src/interior/interior_scene.gd")
		t.check(section == DaySpec.Section.NONE or buildings > 0,
				"%s: the escape stands the building to ask about (%d)" % [where, buildings])
		t.check(building_asks >= buildings,
				"%s: the building asked the sitting's library for its page (%d of %d)"
				% [where, building_asks, buildings])
		booted.free_all()
		t.check(atlas.region(_a_region_of(Crowd.ATLAS_GROUP)) != null
				and atlas.region(_a_region_of(EventPictures.ATLAS_GROUP)) != null,
				"%s: and the sitting's library is the one holding the boot's pages" % where)
		seat.end()

## **A missed hand-off is red wherever and whenever the node is made.** A node handed no library
## makes its own the first time it acquires, and a library no boot has claimed the loading moments
## on loads its page freely and calls the load `unmanaged` (`AtlasLibrary.MOMENT_UNMANAGED`): no
## engine error and no `OUTSIDE` line, only the run log's load line. The tree walk above sees only
## the nodes standing two frames into a boot. So this reads the run log across a boot whose day is
## started from the title and played for a second, the held restart's reload into a second boot,
## and day 14's hand-over into the escape's boot, all three taking the one sitting parked in a home
## of the test's own (`main.use_sitting_home()`, standing for the tree's root), and no page may be
## loaded in the unmanaged anywhere in it.
func _test_no_boot_loads_a_page_on_a_library_of_its_own(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var run := seat.run
	var home := seat.home
	var save := GameSave.new(_SCRATCH_SAVE)
	var reloads: Array[int] = []
	var lines: Array[String] = []

	# A recording run log keeping its lines in `lines`, handed to every boot, open before the first.
	var run_log := RecordingLog.new(lines)
	run_log.begin_run(SEED, false)
	var first := await _boot_in(t, home, save, reloads, run_log)
	await _press_tap(t, first)
	for _i in 60:
		await t.get_tree().physics_frame
	(_one(first, "PauseScreen") as PauseScreen).restart_requested.emit()
	t.check(reloads.size() == 1, "the held restart reloads")
	var parked := home.get_node_or_null(NodePath(Sitting.NODE_NAME))
	t.check(parked != null and _sittings_in(home) == [parked],
			"the held restart parks the one sitting in the home")
	_shut(t, first)
	# The restart handed the sitting a fresh run, which the reloaded boot plays.
	run = seat.sitting.take_the_run()

	# The restart closed the run log; the reloaded boot's lines go in once it is open again.
	run_log.begin_run(SEED, false)
	var second := await _boot_in(t, home, save, reloads, run_log)
	await _press_tap(t, second)
	# Day 14 after the hand-over (`DayEnd.continues_into_the_escape()`): every task done, a win.
	run.header().set_day(Tuning.RUN_LENGTH_DAYS)
	run.resistance().set_progress(Tuning.RESISTANCE_GOAL)
	run.resistance().record_the_sabotage()
	(_one(second, "DayController") as DayController).day_finished.emit(GameEnums.DayResult.WON)
	var summary := _one(second, "DaySummary")
	await UI.frames(t)
	UI.push(summary, UI.touch_at(UI.centre(UI.button(summary, "Continue")), true))
	await UI.frames(t)
	t.check(reloads.size() == 2 and run.facts().escape_section() == DaySpec.Section.BUILDING,
			"continuing past day 14's summary reloads into the escape's building")
	t.check(parked != null and _sittings_in(home) == [parked],
			"and the second boot took the parked sitting and parks the same one again, and no other")
	_shut(t, second)
	var escape := await _boot_in(t, home, save, reloads, run_log)
	t.check(_one(escape, "InteriorScene") != null, "and that boot builds the building")
	_shut(t, escape)

	var loads := 0
	var at_startup := 0
	var unmanaged: Array[String] = []
	for line in lines:
		if not ("atlas page" in line and " loaded in the " in line):
			continue
		loads += 1
		if ("loaded in the %s" % AtlasLibrary.MOMENT_STARTUP) in line:
			at_startup += 1
		if ("loaded in the %s" % AtlasLibrary.MOMENT_UNMANAGED) in line:
			unmanaged.append(line.strip_edges())
	t.check(at_startup > 0, "the log heard the boots load their pages (%d loads)" % loads)
	t.check(unmanaged.is_empty(), "no page was loaded on a library of a node's own (%s)"
			% " | ".join(unmanaged.slice(0, 3)))

	# Day 14's own hold of it is the played days'; these boots are of day 1 and of the escape.
	var the_trucks := lines.filter(func(line: String) -> bool:
			return VehicleKit.of(&"army_truck").page() in line and " loaded in the " in line)
	t.check(the_trucks.size() == 1 and ("loaded in the %s" % AtlasLibrary.MOMENT_ESCAPE) in str(the_trucks[0]),
			"the army trucks' page is no early day's, and the escape's boot reads it (%s)" % [the_trucks])

	run_log.free()
	seat.end()
	save.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_SCRATCH_SAVE))
	t.get_tree().paused = false

## The real `main.tscn` handed the suite's scratch save, a reload that only counts, the `home`
## its sitting is parked in and taken from, and the suite's `run_log`, put in the tree with the two
## frames its `_ready()` awaits let pass.
func _boot_in(t: TestRunner, home: Node, save: GameSave, reloads: Array[int], run_log: Telemetry) -> MAIN_SCRIPT:
	var main: MAIN_SCRIPT = MAIN_SCENE.instantiate()
	main.configure(RunConfig.parse(PackedStringArray(["--no-save", "--no-telemetry", "--seed",
			str(SEED)]), "", true))
	main.use_save(save)
	main.use_sitting_home(home)
	main.use_run_log(run_log)
	main.use_reload(func() -> void: reloads.append(1))
	t.add_child(main)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	return main

func _shut(t: TestRunner, main: MAIN_SCRIPT) -> void:
	t.get_tree().paused = false
	main.free()

## A press on the title's tap button, pushed through the viewport where the layout draws it.
func _press_tap(t: TestRunner, main: MAIN_SCRIPT) -> void:
	var title := _one(main, "TitleScreen")
	await UI.frames(t)
	UI.push(title, UI.touch_at(UI.centre(UI.button(title, "Tap")), true))
	await UI.frames(t)
	await Boot.skip_the_opening_shot(main)

## The one node under `root` whose script's class or file is named `type_name`, or null.
func _one(root: Node, type_name: String) -> Node:
	var found: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		var script: Script = node.get_script()
		if script and (script.get_global_name() == type_name
				or script.resource_path.get_file().get_basename().to_pascal_case() == type_name):
			found.append(node)
	return found[0] if found.size() == 1 else null

## The `Sitting` nodes parked directly under `home`, whatever the tree named them: a second one is
## renamed on entering, so reading `Sitting.NODE_NAME` alone would find the first and miss it.
func _sittings_in(home: Node) -> Array[Node]:
	var sittings: Array[Node] = []
	for child in home.get_children():
		if child is Sitting:
			sittings.append(child)
	return sittings

## Raises the screen-edge badge a danger out of sight and closing on her, the military convoy created
## under its warning (`EventInstance.arrive_from_its_warning()`, as `EventManager.spawn_warned()`
## creates it), brings: the booted edge, once the day is on screen, is pointed at a stand-in event source
## (`DangerEdge.setup()`, as the escape points it at the building's), and the convoy is walked
## toward her until the edge has drawn. The badge draws the convoy's silhouette from the library
## it was handed, so that picture is among what the sitting's recording library was asked for.
func _raise_a_badge(t: TestRunner, main: MAIN_SCRIPT, edge: DangerEdge, player: Stroller,
		recording: RecordingAtlas, where: String) -> void:
	# The edge is drawn once the day is on screen; the title stands over it until it is tapped.
	if not edge.is_visible_in_tree():
		await _press_tap(t, main)
	var row := Shipped.rows().by_id("military_convoy")
	var source := StandIns.Source.new(Shipped.rows(), EventSurroundings.new())
	source.visible_view().look_from(player.global_position)
	t.add_child(source)
	var convoy := StandIns.Coming.new(row, EventFootprints.drawn_box_of(row, true))
	convoy.position = player.global_position + Vector2(0.0, -421.0)
	convoy.arrive_from_its_warning()
	source.bring(convoy)
	edge.setup(source, player)
	recording.pictures_asked()
	for _i in 30:
		convoy.position.y += 8.0
		await t.get_tree().process_frame
	var picture := StringName(EventPictures.icon_for(row.picture()))
	t.check(recording.pictures_asked().has(picture),
			"%s: the screen-edge badge drew its picture from the sitting's library" % where)
	edge.setup(null, player)
	source.free()

func _rng(tag: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("test_atlas_boot:%s" % tag)
	return rng

func _city(t: TestRunner, atlas: AtlasLibrary) -> City:
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(SEED), null, false, atlas)
	return city

## A hand-built rig, the shape `tests/test_stroller.gd` uses: a `Camera2D` named for the lookup
## `_ready()` does, and physics off so nothing moves; handed `atlas` as `main._make_player()` hands
## the sitting's.
func _rig(t: TestRunner, male: bool, atlas: AtlasLibrary) -> Stroller:
	var rig := Stroller.new()
	rig.use_atlas(atlas)
	rig.draw_as_father(male)
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	rig.set_physics_process(false)
	return rig

## One live page texture per group the run log says is held, taken through `region()`, or for a page of numbers through
## `region_by_number()`, so the object compared is the one a draw call would actually reach.
func _page_objects(atlas: AtlasLibrary, watched: PageLog) -> Dictionary:
	var objects: Dictionary = {}
	var canvas := Node2D.new()
	for group: StringName in AtlasTable.baked().groups():
		if not watched.held(group):
			continue
		var sample := _a_region_of(group)
		if sample == &"":
			continue
		canvas.material = atlas.material_of(sample)
		var region := atlas.region_by_number(sample, canvas) if atlas.is_by_number(sample) else atlas.region(sample)
		if region != null:
			objects[group] = region.atlas
	canvas.free()
	return objects

func _a_region_of(group: StringName) -> StringName:
	var names := BakedRegions.on(group)
	return names[0] if not names.is_empty() else &""
