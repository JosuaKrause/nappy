extends RefCounted
## What `main` boots and wires, the developer readout it hosts, the focus pause and the return
## window, and the ground a view is painted on.
##
## **`main` is booted for real.** Where a check is about what `main` builds or connects, the real
## `scenes/main.tscn` boots under the suite (`configure()` hands it its run configuration the way
## `RunConfig.at_boot()` does in play, `use_reload()` and `use_quit()` stand in for the two calls
## that would take the runner's own scene away, `use_save()` a save at a scratch path), real frames
## let its boot finish (`tests/booted_main.gd`, which waits for her to stand in her world), and
## everything after that is what a player or the engine could do: a real touch pushed through the
## viewport onto the title's own button, the screens' signals, the engine's focus notifications on
## the `ReturnWindow` node, and real physics frames. Nodes are found by the names and classes the
## scene gives them. The readout, the return window and the screens are each driven alone through
## their own public setup where the check is theirs.
##
## A check that steps one step by hand with an injected delta says so where it does.
##
## **Its cities come from the cache of generated cities** (`tests/city_map_cache.gd`): each
## seed's city is generated once in the test process and every case is handed a copy of its own,
## the same city `CityGenerator.generate()` builds for the seed.
##
## **Combined by composition, for this reason:** `main` is the composition root, and what its suite holds
## is what it builds and connects, which nothing but the real scene can answer. The readout, the
## return window and the screens are each driven alone through their own setup where the check is
## theirs.

const MapCache := preload("res://tests/city_map_cache.gd")
const UI := preload("res://tests/ui_screens.gd")
const GroundCells := preload("res://tests/ground_cells.gd")
const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")
## Her street door, read off the city's nodes.
const HomeDoorReads := preload("res://tests/home_door_reads.gd")
const RecordingLog := preload("res://tests/recording_log.gd")
const StartTimesFake := preload("res://tests/start_times_page_fake.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const DAY_SUMMARY_SCENE := preload("res://scenes/ui/day_summary.tscn")
const PAUSE_SCREEN_SCENE := preload("res://scenes/ui/pause_screen.tscn")
const TITLE_SCREEN_SCENE := preload("res://scenes/ui/title_screen.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DaySummaryScript := preload("res://src/ui/day_summary.gd")
const STROLLER_SCENE: PackedScene = preload("res://scenes/player/stroller.tscn")

const SEED := 4242
## A second seed besides `SEED`: day 1's opening shot starts on every seed's city, since every
## generated city is laid round its tutorial route.
const SECOND_SEED := 166299
## The save every boot is handed, so nothing here reaches `user://save.json`.
const _SCRATCH_SAVE := "user://test_main_scratch.json"
## The factor the still-watch check's wait runs at, in ticks of that many times real time.
const _SCALE := 4.0
## The factor day 1's opening shot is played at when a check waits for its end.
const _SHOT_SCALE := 2.0
## How long the title waits before its press, in seconds, in the check that reads the pan's cars: the
## traffic of dawn itself, of a press at once, and of a player who reads the title first.
const _TITLE_WAITS: Array[float] = [0.0, 0.4, 3.0, 20.0]
## The factor that check plays the pan at.
const _PAN_SCALE := 4.0
var _save := GameSave.new(_SCRATCH_SAVE)

## A map source that records what it is asked and hands back the cache's city of that seed, the
## way a booted `main` is handed one (`use_city_maps()`).
class AskedSource extends RefCounted:
	var seeds: Array[int] = []
	var handed: Array[CityMap] = []

	func ask(seed_value: int, _lattice: StreetLattice) -> CityMap:
		seeds.append(seed_value)
		var map := MapCache.of(seed_value)
		handed.append(map)
		return map

## `main` builds its city on the map its source hands it: asked once, with the run's seed, and the
## city that stands is built on the very map it returned. A `main` that generated its own would ask
## nothing, and one that asked twice would have two maps to repaint for one city.
func _test_a_boot_builds_its_city_on_the_map_it_is_handed(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var source := AskedSource.new()
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED)], null, true,
			source.ask)
	var city := Boot.city(booted.main)
	t.check(source.seeds == [SEED],
			"a boot asks its map source once, with the run's seed (asked: %s)" % [source.seeds])
	t.check(city != null and source.handed.size() == 1 and city.map() == source.handed[0],
			"the city a boot walks stands on the map its source handed it")
	booted.free_all()
	seat.end()

## An authored scene's own map still wins: the source is never asked, and the city stands on the
## scene's map (its stretch active), not a generated one.
func _test_an_authored_scenes_map_wins_over_the_map_source(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var source := AskedSource.new()
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE,
			["--recipe", "res://scene-recipes/task-07-package.json"], null, true, source.ask)
	var city := Boot.city(booted.main)
	t.check(source.seeds.is_empty(),
			"a boot of an authored scene never asks the map source (asked: %s)" % [source.seeds])
	t.check(city != null and city.map().is_void(Vector2i.ZERO),
			"the city of an authored scene stands on the scene's own map")
	booted.free_all()
	seat.end()

## **A boot tells the start's figures their two moments**, under the page's `?starttimes=1`: the city's
## once it is built and no day is planned yet, and hers at the first picture after the title is up.
## The title's press begins play, which puts the line away. Without the word the page is asked nothing at all. The page is a fake, since a headless run draws
## no picture.
func _test_a_boot_tells_the_start_times_its_two_moments(t: TestRunner) -> void:
	for query: String in ["", "?starttimes=1"]:
		var page := StartTimesFake.new()
		page.step = 1.0
		var main := _instance([], Calls.new(), query)
		main.use_start_times_page(page)
		var days_planned: Array[bool] = []
		page.on_reading = func() -> void: days_planned.append(main.get_node_or_null("Day") != null)
		await _enter(t, main)
		page.draw()
		if query == "":
			t.check(page.asked.is_empty(),
					"a boot without the word asks the page nothing (asked: %s)" % [page.asked])
		else:
			var title := _one(main, "TitleScreen") as TitleScreen
			t.check(title != null and title.is_open(), "the boot stands on its title")
			t.check(page.asked == ["has line?", "clock", "picture", "clock", "facts", "show"],
					"the city's moment, then hers at the next picture: %s" % [page.asked])
			t.check(days_planned == [false, true],
					"the city stands before a day is planned, and she walks after (%s)" % [days_planned])
			t.check(page.shown.size() == 1, "one line is put up (%d)" % page.shown.size())
			await _press_on_the_title(t, main, "Tap")
			t.check(page.asked.back() == "away" and page.asked.count("away") == 1,
					"play puts the line away: %s" % [page.asked])
		page.on_reading = Callable()
		_shut(t, main)

## **The start's line goes however the first start is left, and never comes again.** The title's
## press is the case above. Here are the continue of a brief, the restart held on a screen that stands
## before play, the ending's continue, a restart before the line is up, and a walk begun with no screen
## in front of it. After a reload, the next boot on the same page takes no figures.
func _test_the_start_line_goes_however_the_first_start_is_left(t: TestRunner) -> void:
	var words := {"brief": ["--start-escape"], "restart": ["--start-escape"],
			"early restart": ["--start-escape"], "ending": ["--ending", "bad"],
			"no title": ["--no-title"]}
	for way: String in words:
		var home := Node.new()
		t.add_child(home)
		var page := StartTimesFake.new()
		var calls := Calls.new()
		var main := _instance(words[way] as Array, calls, "?starttimes=1")
		main.use_sitting_home(home)
		main.use_start_times_page(page)
		await _enter(t, main)
		var line_is_up := way != "early restart" and way != "no title"
		if line_is_up:
			page.draw()
			t.check(page.shown.size() == 1 and not page.asked.has("away"),
					"%s: the line stands before the start is left (%s)" % [way, page.asked])
		var summary := _one(main, "DaySummary") as DaySummaryScript
		await UI.frames(t)
		if way == "brief" or way == "ending":
			UI.push(summary, UI.touch_at(UI.centre(UI.button(summary, "Continue")), true))
			await UI.frames(t)
		elif way != "no title":
			summary.restart_requested.emit()
		page.draw()
		t.check(page.asked.count("away") == 1 and page.shown.size() == int(line_is_up),
				"%s: the line is put away and none is put up after (%s)" % [way, page.asked])
		var reloads := way != "brief" and way != "no title"
		t.check(calls.reloads.size() == int(reloads), "%s: reloads: %d" % [way, calls.reloads.size()])
		_shut(t, main)
		if reloads:
			var asked := page.asked.size()
			var next := _instance([], Calls.new(), "?starttimes=1")
			next.use_sitting_home(home)
			next.use_start_times_page(page)
			await _enter(t, next)
			page.draw()
			await _press_on_the_title(t, next, "Tap")
			t.check(page.asked.slice(asked) == ["has line?"],
					"%s: the next boot takes no figures (%s)" % [way, page.asked.slice(asked)])
			_shut(t, next)
		home.free()

## `--day-length` reaches the day a boot starts: the real `main` booted with `--day-length 77` walks
## a day whose clock is 77 seconds long, read off the day's own spec.
func _test_a_boot_gives_the_day_its_configured_length(t: TestRunner) -> void:
	var run := RunState.new()
	var home := Boot.home_playing(t, run)
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config(["--day-length", "77"]),
			func(main: Boot.MainScript) -> void: main.use_sitting_home(home))
	var spec: DaySpec = Boot.day(booted.main).spec()
	t.check(spec != null and is_equal_approx(spec.seconds_on_the_clock(), 77.0),
			"a boot with --day-length 77 starts a day 77s long (%s)" % [spec.seconds_on_the_clock() if spec else "no spec"])
	booted.free_all()
	home.free()

## **`main` hands the events the catalogue built at the run's own charger timing**, not the
## shipped one: a `--chargers` run plays every charger's warning as asked.
func _test_a_charger_timing_run_hands_its_catalogue_to_the_events(t: TestRunner) -> void:
	var calls := Calls.new()
	var main := await _boot(t, ["--chargers", "1.5", "1.2", "--day", "8"], calls)
	var asked := EventCatalogue.new(ChargerTiming.of(1.5, 1.2), Lattices.game())
	var moved := 0
	var nearer_the_asked := true
	for node: Node in _all(main, "EventInstance"):
		var instance := node as EventInstance
		var shipped := Shipped.rows().by_id(instance.row_id())
		var built := asked.by_id(instance.row_id())
		if shipped == null or built == null or built.notice_within() == shipped.notice_within():
			continue
		moved += 1
		var live := instance.row().notice_within()
		nearer_the_asked = nearer_the_asked \
				and absf(live - built.notice_within()) < absf(live - shipped.notice_within())
	t.check(moved > 0, "the day has a charger the timing moves (%d)" % moved)
	t.check(
			nearer_the_asked,
			"each reads as the row built at the run's timing (--chargers 1.5 1.2)")
	_shut(t, main)

## Every lattice `main` asked its city's map on, and a real city laid out on each.
class AskedStreets extends RefCounted:
	var streets: Array[StreetLattice] = []

	func ask(seed_value: int, lattice: StreetLattice) -> CityMap:
		streets.append(lattice)
		return CityGenerator.generate(seed_value, lattice)

## **`main` lays its city out on the settings the run was started on** (`RunConfig.city_sizes()`, `RunConfig.ground_rule()`),
## one lattice for the map, whose ground rule whoever moves on it asks, and for the rows; and hands the escape's
## building, which has no streets, the same rule.
func _test_a_boot_lays_its_city_out_on_the_runs_settings(t: TestRunner) -> void:
	var rule := GroundRule.new(0.643, 0.8)
	var asked := AskedStreets.new()
	var main := _instance(["--block", "10x13", "--up-the-screen", "0.643", "0.8"], Calls.new())
	main.use_city_maps(asked.ask)
	await _enter(t, main)
	t.check(asked.streets.size() == 1 and asked.streets[0].block_size() == Vector2i(10, 13)
			and asked.streets[0].ground_rule().same_as(rule),
			"the map is asked for on blocks of 10 by 13 under the rule --up-the-screen asked for")
	t.check(Boot.city(main).map().lattice() == asked.streets[0], "and the city stands on that map")
	for node: Node in _all(main, "EventInstance").slice(0, 1):
		t.check((node as EventInstance).row().lattice() == asked.streets[0], "its rows are written for the same streets")
	_shut(t, main)
	main = await _boot(t, ["--up-the-screen", "0.643", "0.8", "--start-escape", "--no-title"], Calls.new())
	var her := Boot.player(main)
	t.check(her.press_for(Vector2(1.0, 1.0)).is_equal_approx(rule.travel().heading_of_seen(Vector2(1.0, 1.0))),
			"and she walks the building under the rule")
	_shut(t, main)

## A refused setting of either kind ends the game before a map is asked for.
func _test_a_refused_setting_ends_the_game_before_anything_is_built(t: TestRunner) -> void:
	for words: Array in [["--block", "9x13"], ["--up-the-screen", "0.2", "1"]]:
		var calls := Calls.new()
		var main := _instance(words, calls)
		var asked := AskedStreets.new()
		main.use_city_maps(asked.ask)
		t.add_child(main)
		t.check(calls.quits.size() == 1 and asked.streets.is_empty(), "%s quits with no city asked for" % [words])
		main.free()

## **A page that asked for the walking trial hands over to it, and no other boot loads it** (`src/dev/walking_trial.gd`, which
## then waits at the tree's root for a start page): booted for real on the page's query, and on `?debug=1` alone.
## The hand-over ends the page's first start, so the start's line, asked for beside it, is never put up.
func _test_a_page_that_asked_for_the_walking_trial_hands_over_to_it(t: TestRunner) -> void:
	for asked: bool in [true, false]:
		var query := "?debug=1&trial=walking" if asked else "?debug=1"
		var page := StartTimesFake.new()
		var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE,
				RunConfig.parse(PackedStringArray(), query + "&starttimes=1", false),
				func(main: Boot.MainScript) -> void: main.use_start_times_page(page),
				false, MapCache.source())
		# It comes under the root once the boot's own frame is over.
		await t.get_tree().process_frame
		var trial := t.get_tree().root.get_node_or_null("WalkingTrial")
		t.check((trial != null) == asked, "'%s' has the trial at the tree's root: %s" % [query, asked])
		if trial:
			# At the end of the frame, since the trial waits for the same frame as this case.
			trial.queue_free()
			await t.get_tree().process_frame
		page.draw()
		t.check(page.asked.has("away") == asked and page.shown.size() == int(not asked),
				"'%s' puts up the start's line unless the trial takes the game (%s)" % [query, page.asked])
		booted.free_all()

## **`main` hands her `--step-rate`**: booted for real and started on day 3 with twice the rate both ways, and
## walked with the movement keys held, her pictures go by twice as fast for the ground she covers as her
## legs ask. Which way the two numbers count is `tests/test_pushing_figure.gd`'s.
func _test_a_step_rate_run_hands_her_the_rate(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE,
			["--day", "3", "--step-rate", "2", "2"], null, false, MapCache.source())
	await Boot.press_title_button(t, booted.main)
	var player := Boot.player(booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	# The game's own hand on her walks her through anything, so no wall by her door is in the way.
	player.lead(Vector2.RIGHT, Tuning.WALK_SPEED)
	for _tick in Engine.physics_ticks_per_second >> 1:
		await t.get_tree().physics_frame
	var advanced := 0
	var covered := 0.0
	var picture := -1
	var place := player.global_position
	var cycle := PushingFigure.MOTHERS_WALK_CYCLE
	for _tick in Engine.physics_ticks_per_second:
		await t.get_tree().physics_frame
		var source := player.pose(1.0).parent_source
		if source.contains("father"):
			cycle = PushingFigure.FATHERS_WALK_CYCLE
		var shown := source.get_slice("_", source.get_slice_count("_") - 1).to_int()
		if picture >= 0:
			advanced += posmod(shown - picture, PushingFigure.WALK_PICTURES)
			covered += player.global_position.distance_to(place)
		picture = shown
		place = player.global_position
	player.release()
	var rate := advanced / (covered / cycle * PushingFigure.WALK_PICTURES) if covered > 0.0 else 0.0
	t.check(covered > cycle and rate > 1.7 and rate < 2.3,
			"on --step-rate 2 2 she steps twice as quickly as her legs ask (%.2f times, over %.0f px)"
			% [rate, covered])
	booted.free_all()
	seat.end()

## **`main` hands the baby her world at every place it puts her in one** (`Baby.set_world()`): the
## escape builds the building first and the city when she walks out of the service door, with the
## same stroller rig, and so the same `Baby`, reparented between them, so a baby told her world once
## would go on asking the building about a street. Booted for real on the player's seed
## (4216201080) in the escape's building (`--start-escape`'s section), its briefs pressed through the
## viewport and walked out through the building's `exit_requested`; and booted straight onto the
## escape's street, and onto an ordinary day. Which world she was handed is read off what she
## answers, her decay rate (`Baby.decay_rate()`, what the halo and the caret read of her): walking,
## it is the walking decay times the ground's multiplier her world gives where she stands. What
## the baby does with the world she is handed is `tests/test_baby_world.gd`'s, and what the city
## answers for its ground and bodies the city's.
func _test_main_hands_the_baby_the_world_it_puts_her_in(t: TestRunner) -> void:
	var run := _a_run_on(DaySpec.Section.BUILDING)
	var home := Boot.home_playing(t, run)
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config([]),
			func(main: Boot.MainScript) -> void: main.use_sitting_home(home), false, MapCache.source())
	var main := booted.main
	var interior := Boot.interior(main)
	t.check(interior != null, "the boot stands in the building")
	var baby := Boot.baby(main)
	var player := Boot.player(main)
	# Where she stands is the building's ordinary ground, not the basement that gives nothing back,
	# so a baby handed no world, whose decay rate is zero, cannot pass.
	t.check(baby != null and interior != null and player != null
			and interior.decay_multiplier(player.global_position) > 0.0
			and _her_decay_is_from(interior, baby, player, player.global_position),
			"in the building she is handed the building")
	await Boot.press_continue(t, main)
	if interior:
		interior.exit_requested.emit()
	await Boot.press_continue(t, main)
	var city := Boot.city(main)
	t.check(city != null, "the service door has put her in the city")
	if city != null:
		t.check(Boot.baby(main) == baby, "and it is the same baby")
		t.check(_answers_from_the_city(city, baby, Boot.player(main)),
				"who is now handed the city, not the building")
	booted.free_all()
	home.free()
	await _boot_hands_the_baby_the_city(t, DaySpec.Section.CITY, "a boot straight onto the escape's street")
	await _boot_hands_the_baby_the_city(t, DaySpec.Section.NONE, "an ordinary day's boot")

## **`main` puts her down when the building says she came through a door**
## (`InteriorScene.arrived_through_a_door` to `Stroller.come_out_of_a_door()`): the building only announces the
## arrival, so a boot whose connection was missing would fade and leave her where she stood. Booted
## for real in the escape's building, her brief pressed, she is stood on a door's tile and real
## frames let the building's own ground fire the door and its fade run; she is then on the
## counterpart door's tile.
func _test_main_puts_her_down_when_the_building_says_she_came_through_a_door(t: TestRunner) -> void:
	var run := _a_run_on(DaySpec.Section.BUILDING)
	var home := Boot.home_playing(t, run)
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config([]),
			func(main: Boot.MainScript) -> void: main.use_sitting_home(home), false, MapCache.source())
	var interior := Boot.interior(booted.main)
	var player := Boot.player(booted.main)
	t.check(interior != null and player != null, "the boot stands her in the building")
	if interior != null and player != null:
		await Boot.press_continue(t, booted.main)
		var door := interior.map().door("hallway_second:left")
		var from := interior.map().tile_to_world(door.tile)
		var to := interior.map().tile_to_world(interior.map().door(door.target_door).tile)
		player.reset_at(from)
		# The fade is 0.35s each way; a margin of a second beyond both.
		for _frame in 100:
			await t.get_tree().physics_frame
		t.check(player.global_position.distance_to(to) < 1.0,
				"a door the building fires puts her on the counterpart door's tile (at %s, wanted %s)"
				% [player.global_position, to])
	booted.free_all()
	home.free()

## A fresh run on the player's seed, on day 1, in the escape's `section` (`DaySpec.Section.NONE` for
## an ordinary day): what a boot is handed to play.
func _a_run_on(section: int) -> RunState:
	var run := RunState.new()
	run.start_run(4216201080)
	run.header().set_day(1)
	run.facts().set_escape_section(section)
	return run

func _boot_hands_the_baby_the_city(t: TestRunner, section: int, what: String) -> void:
	var run := _a_run_on(section)
	var home := Boot.home_playing(t, run)
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config([]),
			func(main: Boot.MainScript) -> void: main.use_sitting_home(home), false, MapCache.source())
	var city := Boot.city(booted.main)
	var baby := Boot.baby(booted.main)
	t.check(city != null and baby != null
			and _answers_from_the_city(city, baby, Boot.player(booted.main)),
			"%s hands the baby the city" % what)
	booted.free_all()
	home.free()

## Whether `baby`, on the rig `player`, answers from `city`: stood on the nearest ground to her
## whose decay multiplier is neither the building's ordinary 1.0 nor its basement's 0.0, so no
## answer the building gives could pass, and walking, her decay rate is the city's there. She is
## put back as she was.
func _answers_from_the_city(city: City, baby: Baby, player: Stroller) -> bool:
	if player == null:
		return false
	var map := city.map()
	var her := map.world_to_tile(player.global_position)
	var best := Vector2.INF
	var nearest := INF
	for x in map.size_in_tiles().x:
		for y in map.size_in_tiles().y:
			var tile := Vector2i(x, y)
			var at := map.tile_to_world(tile)
			var multiplier := city.decay_multiplier(at)
			if is_equal_approx(multiplier, 1.0) or is_zero_approx(multiplier):
				continue
			var away := Vector2(tile - her).length()
			if away < nearest:
				nearest = away
				best = at
	return best != Vector2.INF and _her_decay_is_from(city, baby, player, best)

## Whether `baby`'s decay rate, with her rig `player` walking at `at`, is the walking decay times
## the ground's multiplier `world` gives there. Asked on the spot, with no frame passing; the rig is
## put back where it stood, as still as it was.
func _her_decay_is_from(world: WorldContext, baby: Baby, player: Stroller, at: Vector2) -> bool:
	var stood := player.global_position
	var still := player.velocity
	player.global_position = at
	player.velocity = Vector2(Tuning.WALK_SPEED, 0.0)
	var rate := baby.decay_rate()
	player.global_position = stood
	player.velocity = still
	return is_equal_approx(rate, Tuning.EXCITEMENT_DECAY_WALKING * world.decay_multiplier(at))

## **`main` tells the on-screen controls when a hold lets her out**, in every place it makes her:
## a boot's player is handed the connection from `Stroller.let_out_of_the_hold` to
## `TouchControls.stand_still_after_hold()`, so a heading a tap locked in is dropped when she is
## released. Each boot taps the controls (a press and a lift through the viewport, which locks a
## heading with no finger down), emits her release, and reads the controls' public seam, the `move_*`
## actions they hold. `tests/test_checkpoints.gd` makes this connection by hand to test the hold
## itself; this is the root's half of it.
func _test_main_connects_her_release_to_the_controls(t: TestRunner) -> void:
	await _boot_connects_her_release(t, DaySpec.Section.NONE, "an ordinary day's boot")
	await _boot_connects_her_release(t, DaySpec.Section.CITY, "a boot onto the escape's street")

func _boot_connects_her_release(t: TestRunner, section: int, what: String) -> void:
	var run := _a_run_on(section)
	var home := Boot.home_playing(t, run)
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config([]),
			func(main: Boot.MainScript) -> void: main.use_sitting_home(home), false, MapCache.source())
	var player := Boot.player(booted.main)
	var controls := Boot.touch_controls(booted.main)
	t.check(player != null and controls != null, "%s has her and the controls" % what)
	if player != null and controls != null:
		# The day stands behind its title and the escape behind its brief; each press is the
		# player's own.
		if controls.get_tree().paused and Boot.title(booted.main) != null \
				and Boot.title(booted.main).visible:
			await Boot.press_title(t, booted.main)
		if controls.get_tree().paused:
			await Boot.press_continue(t, booted.main)
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")
		Input.action_release(&"move_up")
		Input.action_release(&"move_down")
		var tap_at := controls.get_viewport().get_canvas_transform() \
				* (player.global_position + Vector2(-100.0, 0.0))
		UI.push(controls, UI.touch_at(tap_at, true, 7))
		UI.push(controls, UI.touch_at(tap_at, false, 7))
		t.check(Input.is_action_pressed(&"move_left"),
				"%s: a tap locks a heading west, with no finger down (paused %s, at %s)"
				% [what, controls.get_tree().paused, tap_at])
		player.let_out_of_the_hold.emit()
		t.check(not Input.is_action_pressed(&"move_left"),
				"%s: her release reaches the controls, which stand still" % what)
	Input.action_release(&"move_left")
	booted.free_all()
	home.free()

## **`main` binds the run's presentation choice to the rig before anything has drawn it**, on a
## day's way in and on the escape's (`--start-escape`): real boots of `main` for each family
## (`--parent`) whose stroller is caught the moment it enters the tree (`SceneTree.node_added`), and
## the rig that stands after the boot is the family the run chose. What a rig draws of the family it is
## handed is `tests/test_player_presentation.gd`'s.
func _test_main_binds_the_family_before_the_first_draw(t: TestRunner) -> void:
	for male: bool in [false, true]:
		var parent := "father" if male else "mother"
		var in_the_escape: Array[bool] = []
		var escape_seat := Seat.new(t)
		var escape: Boot.Booted = await _boot_catching_the_rig(t, escape_seat,
				["--parent", parent, "--start-escape"], in_the_escape)
		escape.free_all()
		escape_seat.end()
		var on_a_day: Array[bool] = []
		var seat := Seat.new(t)
		var booted: Boot.Booted = await _boot_catching_the_rig(t, seat, ["--parent", parent], on_a_day)
		var rig := Boot.player(booted.main)
		t.check(in_the_escape == [male] and on_a_day == [male] and rig != null
				and rig.pose(1.0).parent_source.contains("father") == male
				and seat.run.header().parent_is_father() == male,
				"ordinary and escape construction share a choice bound before the first draw")
		booted.free_all()
		seat.end()

## **`--tasks N` is in the run before its first dawn photographs the resistance**: a real boot of
## `main` on `--tasks 3` counts three tasks and the dawn's photograph holds them, so a lost day,
## which gives back what the dawn photographed, leaves three, where a count set after the dawn
## would differ from it and be given back as none.
func _test_the_first_dawn_holds_the_tasks_the_flag_gave(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--tasks", "3"], null, false,
			MapCache.source())
	var resistance := seat.run.resistance()
	t.check(resistance.progress() == 3 and not resistance.differs_from_dawn(),
			"a boot on --tasks 3 counts three tasks and the dawn holds them (%d)"
			% resistance.progress())
	booted.free_all()
	seat.end()

## A boot of `main` over `seat`'s run on `words`, with the family of every stroller that entered the
## tree during it, at the moment it entered, appended to `entered`.
func _boot_catching_the_rig(t: TestRunner, seat: Seat, words: Array, entered: Array[bool]) -> Boot.Booted:
	var catch := func(node: Node) -> void:
		if node is Stroller:
			entered.append((node as Stroller).pose(1.0).parent_source.contains("father"))
	t.get_tree().node_added.connect(catch)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, words, null, false, MapCache.source())
	t.get_tree().node_added.disconnect(catch)
	return booted

## `main` hands `--quit-when-still`'s watch the trace it hands every other writer
## (`StillWatch.use_trace()`, the session's): the line the watch writes as it fires reaches the
## recording run log the boot is handed (`tests/recording_log.gd`), which a trace nobody handed the
## watch would drop. Two things keep the boot steady: her physics is off (a bump only stores a push
## her own tick would apply) and the boot is invincible. What can still hold the watch is a red
## light in view, or an event's detention, which would not run out with her physics off; on this
## seed's doorstep none reaches her. A red light holds it until the light lets her go, by design,
## so she is moved past the watch's radius on every tick of one signal cycle (which arms it the
## tick the light lets her go) and then held still; the wait is bounded by one more cycle plus the
## hold and ends the moment the line is written, run at `_SCALE` times real time. Its picture's
## child is switched off the moment it arrives, as `tests/test_still_watch.gd` does, so a headless
## run does not quit.
func _test_the_still_watch_writes_into_the_boots_run_log(t: TestRunner) -> void:
	var run_log := RecordingLog.new()
	run_log.begin_run(SEED)
	var run := RunState.new()
	var home := Boot.home_playing(t, run)
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE,
			Boot.config(["--quit-when-still", "0.5", "--invincible"]),
			func(main: Boot.MainScript) -> void:
				main.use_sitting_home(home)
				main.use_run_log(run_log))
	var watch := booted.main.get_node_or_null("StillWatch") as StillWatch
	t.check(watch != null, "a --quit-when-still boot builds the watch")
	if watch:
		watch.child_entered_tree.connect(func(child: Node) -> void:
				if child is AutoScreenshot:
					child.set_process.call_deferred(false))
		var title := Boot.title(booted.main)
		if title and title.is_open():
			await Boot.press_title(t, booted.main)
		if t.get_tree().paused:
			await Boot.press_continue(t, booted.main)
		var her := Boot.player(booted.main)
		her.set_physics_process(false)
		await PhysicsTicks.pass_ticks(t, 2)
		# A red light in view holds the watch and re-anchors it on every tick, so a single move
		# while it is held never arms it. She is moved past the radius on every tick of one whole
		# signal cycle, which reaches the tick the light lets her go and arms the watch there, then
		# held still: it fires the first time she has stood still for the hold with the light
		# letting her go, within one more cycle, and the wait ends the moment the line is written.
		var cycle := PhysicsTicks.ticks_for(Tuning.signal_cycle_seconds(Lattices.across().period_px()), _SCALE)
		var step := Vector2(StillWatch.STILL_RADIUS + 50.0, 0.0)
		var bound := 2 * cycle + PhysicsTicks.ticks_for(0.5 + 1.0, _SCALE)
		await PhysicsTicks.pass_ticks(t, bound, func(ran: int) -> bool:
				if ran <= cycle:
					her.global_position += step if ran % 2 == 0 else -step
				return run_log.lines.any(func(line: String) -> bool:
						return line.contains("still quit-when-still")), _SCALE)
	t.check(run_log.lines.any(func(line: String) -> bool:
				return line.contains("still quit-when-still")),
			"and what the watch writes as it fires reaches the boot's run log (%s)"
			% [run_log.lines.slice(-3)])
	booted.free_all()
	run_log.free()
	home.free()

## A readout handed the world by hand: its label and layer, her, the baby and the day's clock, and
## the nodes to free. Built through the readout's own `setup()` and `watch()`, the way `main` does.
class ReadoutRig:
	var readout := DebugReadout.new()
	var label := Label.new()
	var layer := CanvasLayer.new()
	var stroller := Stroller.new()
	var baby := Baby.new()
	var day := DayController.new()
	## The run whose seed and day the readout names, made for this rig alone.
	var run := RunState.new()

	func _init(t: TestRunner, config: RunConfig) -> void:
		t.add_child(layer)
		layer.add_child(label)
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		stroller.add_child(camera)
		t.add_child(stroller)
		stroller.set_physics_process(false)
		baby.name = "Baby"
		baby.use_bus(EventBus)
		stroller.add_child(baby)
		baby.set_physics_process(false)
		t.add_child(day)
		day.set_process(false)
		readout.setup(config, label, layer, run.header(), null, Callable())
		readout.watch(stroller, baby, day)
		t.add_child(readout)

	## The frame graph the readout built on its layer, or null when it built none.
	func graph() -> FrameGraph:
		return layer.get_node_or_null("FrameGraph") as FrameGraph

	func free_all() -> void:
		readout.free()
		layer.free()
		day.free()
		stroller.free()

func run(t: TestRunner) -> void:
	await _test_a_boot_builds_its_city_on_the_map_it_is_handed(t)
	await _test_an_authored_scenes_map_wins_over_the_map_source(t)
	await _test_a_boot_gives_the_day_its_configured_length(t)
	await _test_a_boot_tells_the_start_times_its_two_moments(t)
	await _test_the_start_line_goes_however_the_first_start_is_left(t)
	await _test_a_charger_timing_run_hands_its_catalogue_to_the_events(t)
	await _test_a_boot_lays_its_city_out_on_the_runs_settings(t)
	await _test_a_refused_setting_ends_the_game_before_anything_is_built(t)
	await _test_a_page_that_asked_for_the_walking_trial_hands_over_to_it(t)
	await _test_a_step_rate_run_hands_her_the_rate(t)
	await _test_main_hands_the_baby_the_world_it_puts_her_in(t)
	await _test_main_puts_her_down_when_the_building_says_she_came_through_a_door(t)
	await _test_main_connects_her_release_to_the_controls(t)
	await _test_main_binds_the_family_before_the_first_draw(t)
	await _test_the_first_dawn_holds_the_tasks_the_flag_gave(t)
	await _test_the_still_watch_writes_into_the_boots_run_log(t)
	await _test_a_placed_player_keeps_room_limits(t)
	await _test_the_readout_is_not_assembled_outside_a_debug_build(t)
	await _test_the_readout_flag_shows_it_on_a_release_build(t)
	_test_the_debug_mode_note_only_exists_when_requested(t)
	_test_the_frame_graph_only_exists_when_requested(t)
	_test_graph_starts_on_under_spikes_or_layers_six(t)
	_test_key_six_resolves_to_the_frame_graph_layer(t)
	_test_key_six_toggles_the_graph_independent_of_four(t)
	_test_the_run_configuration_starts_the_graph(t)
	await _test_key_six_twice_empties_the_ring(t)
	await _test_the_title_hides_the_graph_and_keeps_its_ring(t)
	await _test_the_title_joystick_buttons_carry_l_and_r(t)
	await _test_a_left_joystick_press_on_the_title_sets_the_controls_mode(t)
	await _test_a_right_joystick_press_on_the_title_sets_the_controls_mode(t)
	await _test_the_title_choice_survives_the_handover_to_the_escape(t)
	await _test_a_sittings_own_run_crosses_the_reload_into_the_next_boot(t)
	await _test_focus_lost_during_the_opening_shot_opens_the_pause_when_it_ends(t)
	await _test_focus_lost_while_the_title_goes_to_black_opens_the_pause_when_the_shot_ends(t)
	await _test_a_skip_during_the_rise_leaves_no_cover_over_her_view(t)
	await _test_a_press_while_she_walks_out_cuts_the_walk_short(t)
	await _test_a_run_on_another_seed_opens_on_the_shot(t)
	await _test_the_shot_drives_cars_sits_squirrels_and_fades_into_play(t)
	await _test_a_car_is_in_view_for_most_of_the_pan_however_long_the_title_waits(t)
	await _test_the_shot_ends_on_her_view_and_lets_her_out_of_her_door(t)
	await _test_her_door_opens_and_shuts_on_a_day_that_opens_on_no_shot(t)
	await _test_a_session_on_one_booted_game(t)
	_test_the_unclamped_view_at_every_corner_is_painted(t)
	_test_the_overview_is_landscape_to_every_edge(t)
	_test_no_focus_pause_from_args(t)
	_test_no_focus_pause_from_query(t)
	await _test_return_ignores_input_for_half_a_second(t)
	await _test_return_window_always_ends(t)
	await _test_return_window_needs_a_departure(t)
	_test_return_window_is_off_under_the_override(t)
	_test_is_rig_from_args(t)
	_test_rig_quit_seconds_from(t)
	_save.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_SCRATCH_SAVE))

# ------------------------------------------------------------------ finding and booting ---

## **The view each frame draws, read off the viewport with the camera that draws it, and what stood
## at her door.** Each process frame starts after the frame's physics, and everything is read then,
## at one moment: the current camera, the canvas transform it has set (a camera made current or freed
## in the frame's physics sets or hands back the transform there and then) and the door. Each entry
## is `[camera name, world centre, she is through the door, door's picture, where she stands, the way she
## faces, how much of the HUD shows, ticks run]`, recorded until `done` answers
## true and `after` frames more.
func _drawn_frames(t: TestRunner, main: Node, done: Callable, after: int) -> Array[Array]:
	var frames: Array[Array] = []
	var left := after
	var limit := 30 * 60
	while left > 0 and limit > 0:
		limit -= 1
		await t.get_tree().process_frame
		var viewport := main.get_viewport()
		var centre := viewport.get_canvas_transform().affine_inverse() \
				* (viewport.get_visible_rect().size * 0.5)
		var current := viewport.get_camera_2d()
		var door := HomeDoorReads.door(Boot.city(main))
		frames.append([String(current.name) if current else "none", centre,
				Boot.player(main).global_position.y > Boot.city(main).home_door().doorway().end.y,
				door.get("picture") if door else &"",
				Boot.player(main).global_position, Boot.player(main).facing_direction(),
				(Boot.hud(main).get_node("Root") as Control).modulate.a, Engine.get_physics_frames()])
		if done.call():
			left -= 1
	return frames

## Each picture of a booted game as it is drawn, read after everything else in its process frame has run:
## `[her door stands open, how far in px her feet are past the foot of its wall, the day's start is held,
## anything of her is drawn over the doorway]`.
class DoorPictures extends Node:
	var _main: Node
	var _seen: Array[Array] = []

	func _init(main: Node) -> void:
		_main = main
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 1000

	func _process(_delta: float) -> void:
		var city := Boot.city(_main)
		var door := HomeDoorReads.door(city)
		var opening := _main.get_node_or_null("DoorOpening") as DoorOpening
		_seen.append([door != null and door.get("picture") == City.OPEN_DOOR_TEXTURE,
				Boot.player(_main).global_position.y - city.home_door().doorway().end.y,
				opening != null and opening.is_holding(),
				Boot.player(_main).draws_over(city.home_door().doorway())])

	func seen() -> Array[Array]:
		return _seen

## How far past the foot of the wall her feet are at the least once nothing of her is drawn over the doorway: her
## picture's height above the ground point it stands on.
const _CLEAR_OF_THE_DOOR := Stroller.FIGURE_HEIGHT - PushingFigure.PARENT_BELOW_THE_GROUND

## **Her door is not shut while her picture still stands before it** (the player: "in the clip where she walks out
## the door the door closes too early"): the first shut picture after an open one has her feet her own drawn
## height past the foot of the wall, or she would be drawn over a shut door, and nothing of her is over the
## doorway in it. Returns that picture's index, -1 when
## the door was never seen to shut.
func _check_the_door_waits_for_her_picture(t: TestRunner, seen: Array[Array], start: String) -> int:
	var opened := false
	for i in seen.size():
		if seen[i][0]:
			opened = true
		elif opened:
			t.check(not seen[i][3], "%s: nothing of her is over the doorway when the door is seen shut" % start)
			t.check((seen[i][1] as float) >= _CLEAR_OF_THE_DOOR,
					"%s: her door shuts only once her picture is past it (feet %.1f px past its foot, at least %.0f)"
					% [start, seen[i][1], _CLEAR_OF_THE_DOOR])
			return i
	t.check(false, "%s: her door is seen open and then shut" % start)
	return -1

## **The game walks her down out of her door and turns her to the way the route goes, and then the
## walk is hers**: she ends on the sidewalk below her door's column facing the route's first leg
## (`TutorialRoute.facing_from()`), the walk done and her given back. **And there she stays while nothing is pressed**:
## the crowd that went round her door goes on round her (`DoorstepHold`). Every tick of the second after is read, in
## which somebody stepping back into the lane she stands in would reach her.
func _check_the_game_walks_her_down_and_turns_her(t: TestRunner, main: Node, city: City) -> void:
	var player := Boot.player(main)
	var doorstep := city.map().doorstep_world_position()
	var route := city.streets().tutorial_route()
	var limit := 5 * 60
	while limit > 0 and not (player.global_position.y >= doorstep.y
			and player.facing_direction().is_equal_approx(route.facing_from(doorstep))):
		limit -= 1
		await t.get_tree().physics_frame
	t.check(limit > 0, "the walk out of the door ends on the sidewalk, facing the route's way")
	t.check(player.global_position.y < doorstep.y + 10.0 and absf(player.global_position.x - doorstep.x) < 1.0,
			"she stands on the sidewalk straight below her door (%s, doorstep %s)"
			% [player.global_position, doorstep])
	t.check(city.map().doorstep_tiles().all(func(tile: Vector2i) -> bool: return city.map().is_obstructed(tile)),
			"the crowd still goes round the ground she stands on, now that the walk is hers")
	var stood_at := player.global_position
	var moved_after := -1
	for tick in Engine.physics_ticks_per_second:
		await t.get_tree().physics_frame
		if moved_after < 0 and player.global_position != stood_at:
			moved_after = tick
	t.check(moved_after < 0 and not player.is_led(),
			"and nobody moves her while she stands there (from %s to %s, first after %d ticks)"
			% [stood_at, player.global_position, moved_after])
	t.check(player.facing_direction().is_equal_approx(route.facing_from(doorstep)),
			"facing the way the route goes (%s)" % player.facing_direction())

## **Her door opens at the start of a day with no shot in front of it** (inbox
## #2153 in misty-llama: "no, the door opening should happen every day."). Day 3 is started through the
## title (a `--day 3` boot), day 4 through the day's end and the summary's continue, the two ways a day
## starts at her door when no shot does, and the view each frame draws is read as day 1's is
## (`_drawn_frames()`): her door stands open with her still inside and the view already centred on the
## spot just below it, she walks out onto that spot facing south, the view still. That spot is close under the
## door, so she is still drawn over the doorway there and the door stands open into play; it shuts after her
## first steps away (`_check_the_door_shuts_as_she_steps_off_it()`). Days from the third on begin there, and
## day 3 is ended with the door open before day 4 begins.
func _test_her_door_opens_and_shuts_on_a_day_that_opens_on_no_shot(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE,
			["--seed", str(SEED), "--day", "3"], null, false, MapCache.source())
	var main := booted.main
	var city := Boot.city(main)
	var spot := city.map().stepping_out_position()
	await Boot.press_title_button(t, main)
	await _check_her_door_opens(t, main, city, spot, "day 3, from the title")
	await _check_the_door_shuts_as_she_steps_off_it(t, main, "day 3")
	# The day's end and the summary's continue start the next day the same way. This one is ended while she
	# still stands before her open door.
	Boot.day(main).day_finished.emit(GameEnums.DayResult.WON)
	await t.get_tree().physics_frame
	await Boot.press_continue_button(t, main)
	await _check_her_door_opens(t, main, city, spot, "day 4, from a summary's continue")
	Boot.day(main).day_finished.emit(GameEnums.DayResult.WON)
	await t.get_tree().physics_frame
	await Boot.press_continue_button(t, main)
	await _check_her_door_opens(t, main, city, spot, "day 5, after a day ended with the door open")
	booted.free_all()
	seat.end()

## **Play begins with her door open behind her; it stays open while she stands, and while she walks up to it,
## and shuts in the steps that take her picture off it.**
func _check_the_door_shuts_as_she_steps_off_it(t: TestRunner, main: Node, start: String) -> void:
	var pictures := DoorPictures.new(main)
	t.add_child(pictures)
	for _tick in 15:
		await t.get_tree().physics_frame
	Input.action_press(&"move_up")
	for _tick in 15:
		await t.get_tree().physics_frame
	Input.action_release(&"move_up")
	await t.get_tree().process_frame
	t.check(not pictures.seen().is_empty() and pictures.seen().all(func(picture: Array) -> bool: return picture[0]),
			"%s: the door stands open while she stands before it and walks up to it (%d pictures)"
			% [start, pictures.seen().size()])
	Input.action_press(&"move_down")
	var limit := 3 * Engine.physics_ticks_per_second
	while limit > 0 and pictures.seen().back()[0]:
		limit -= 1
		await t.get_tree().physics_frame
	Input.action_release(&"move_down")
	_check_the_door_waits_for_her_picture(t, pictures.seen(), start)
	pictures.free()

## One start of a day at her door, read frame by frame from where it is under way: see
## `_test_her_door_opens_and_shuts_on_a_day_that_opens_on_no_shot()`.
func _check_her_door_opens(t: TestRunner, main: Node, city: City, spot: Vector2,
		start: String) -> void:
	var opened := [false]
	var crowd := main.find_children("*", "Crowd", true, false)[0] as Crowd
	var clock: Array[float] = []
	var street: Array[Vector2] = []
	# Read on every physics tick of the beat, which the door's own length counts in: a loaded machine
	# draws few frames in that time and still runs every tick.
	var each_tick := func() -> void:
		var door := HomeDoorReads.door(city)
		var opening := main.get_node_or_null("DoorOpening") as DoorOpening
		if door and door.get("picture") == City.OPEN_DOOR_TEXTURE and opening != null and opening.is_holding():
			clock.append(Boot.day(main).seconds_left())
			# All of them together: any one may stand at a curb and let a car go by.
			street.append(crowd.agents().reduce(func(all: Vector2, agent: CrowdAgent) -> Vector2: return all + agent.position, Vector2.ZERO) as Vector2)
	t.get_tree().physics_frame.connect(each_tick)
	var frames := await _drawn_frames(t, main, func() -> bool:
			var door := HomeDoorReads.door(city)
			var picture: Variant = door.get("picture") if door else &""
			opened[0] = opened[0] or picture == City.OPEN_DOOR_TEXTURE
			return opened[0] and not (main.get_node("DoorOpening") as DoorOpening).is_holding(), 3)
	t.get_tree().physics_frame.disconnect(each_tick)
	var beat := frames.filter(func(frame: Array) -> bool:
			return frame[3] == City.OPEN_DOOR_TEXTURE and not frame[2])
	t.check(not beat.is_empty(), "%s: her door stands open with her still inside (%d frames)"
			% [start, beat.size()])
	t.check(beat.all(func(frame: Array) -> bool:
				return (frame[1] as Vector2).distance_to(spot) < 3.0),
			"%s: and the view is already centred on the spot just below it" % start)
	t.check(clock.size() > 3 and clock.all(func(left: float) -> bool: return left == clock[0]),
			"%s: the day's clock holds still while the door holds the start" % start)
	t.check(street.size() > 3 and street.any(func(at: Vector2) -> bool: return at != street[0]),
			"%s: and the street moves on behind it (its crowd is not frozen)" % start)
	var out := frames.filter(func(frame: Array) -> bool: return frame[2])
	t.check(not out.is_empty() and out.all(func(frame: Array) -> bool:
				return ((frame[5] as Vector2).is_equal_approx(Vector2.DOWN)
						and (frame[1] as Vector2).distance_to(frames[0][1] as Vector2) < 0.5)),
			"%s: she comes out facing south, the view still" % start)
	t.check(_longest_step(frames) < 12.0,
			"%s: walking the whole way, never put down at once (the longest step %.1f px a tick)" % [start, _longest_step(frames)])
	t.check(frames.back()[3] == City.OPEN_DOOR_TEXTURE and frames.back()[2],
			"%s: and play begins with the door open behind her, she still drawn over it" % start)
	t.check((frames.back()[4] as Vector2).distance_to(spot) < 3.0,
			"%s: and she stands on that spot (%s)" % [start, frames.back()[4]])

## The furthest she is moved in a tick between two frames of `frames` once she is out of the house: a loaded
## machine runs several ticks to a frame, so a frame's step is shared among them.
func _longest_step(frames: Array[Array]) -> float:
	var longest := 0.0
	for i in range(1, frames.size()):
		if frames[i][2]:
			longest = maxf(longest, (frames[i][4] as Vector2).distance_to(frames[i - 1][4] as Vector2)
					/ maxf(float((frames[i][7] as int) - (frames[i - 1][7] as int)), 1.0))
	return longest

## The index of the first of `frames` that is two frames and two ticks after the one at `from`.
func _at_rest(frames: Array[Array], from: int) -> int:
	var i := from + 2
	while i < frames.size() - 1 and (frames[i][7] as int) - (frames[from][7] as int) < 2:
		i += 1
	return i

## The index of the first frame no shot camera drew, after one it did; -1 with none.
func _hand_back_frame(frames: Array[Array]) -> int:
	for i in range(1, frames.size()):
		if frames[i - 1][0] == "ShotCamera" and frames[i][0] != "ShotCamera":
			return i
	return -1

## Every node under `root` that is a `type_name`: a script class by its `class_name` (the scene
## root of a screen is one), anything else by the engine's class.
func _all(root: Node, type_name: String) -> Array[Node]:
	var found: Array[Node] = []
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children())
		if node != root and _is_a(node, type_name):
			found.append(node)
	return found

func _is_a(node: Node, type_name: String) -> bool:
	var script: Script = node.get_script()
	while script:
		if script.get_global_name() == type_name \
				or script.resource_path.get_file().get_basename().to_pascal_case() == type_name:
			return true
		script = script.get_base_script()
	return node.is_class(type_name)

## The one node of `type_name` under `root`, or null.
func _one(root: Node, type_name: String) -> Node:
	var found := _all(root, type_name)
	return found[0] if found.size() == 1 else null

## What a boot is handed to count a reload or a quit that would otherwise take the runner's scene
## away: `reloads` and `quits` gain an entry each time `main` asks for one.
class Calls:
	var reloads: Array[int] = []
	var quits: Array[int] = []

	func reload() -> void:
		reloads.append(1)

	func quit() -> void:
		quits.append(1)

## The real `main.tscn`, configured on a debug build (so the flags in `words` answer), with the
## reload and the quit handed to `calls`, the suite's scratch save and the cache's city of `SEED`,
## not yet in the tree. `query` is the page's address, "" for none.
func _instance(words: Array, calls: Calls, query := "") -> Boot.MainScript:
	var all := PackedStringArray(["--no-save", "--no-telemetry", "--seed", str(SEED)])
	all.append_array(PackedStringArray(words))
	var main := MAIN_SCENE.instantiate() as Boot.MainScript
	main.configure(RunConfig.parse(all, query, true))
	main.use_save(_save)
	main.use_reload(calls.reload)
	main.use_quit(calls.quit)
	main.use_city_maps(MapCache.source())
	return main

## Puts a configured `main` in the tree and lets real frames pass until its boot has finished, so
## the run, the day and the title are built.
func _enter(t: TestRunner, main: Boot.MainScript) -> void:
	t.add_child(main)
	await Boot.until_booted(t, main, true)

## `home`, when given, stands for the tree's root the boot parks its sitting in before a reload and
## takes it from at boot (`main.use_sitting_home()`).
func _boot(t: TestRunner, words: Array, calls: Calls, home: Node = null) -> Boot.MainScript:
	var main := _instance(words, calls)
	if home:
		main.use_sitting_home(home)
	await _enter(t, main)
	return main

func _shut(t: TestRunner, main: Boot.MainScript) -> void:
	t.get_tree().paused = false
	main.free()

## A press on the title's button `button_name` ("Left", "Right", "Tap"), pushed through the viewport
## where the layout really draws it, and the frames the tap's acknowledgement takes.
func _press_on_the_title(t: TestRunner, main: Boot.MainScript, button_name: String) -> void:
	var title := _one(main, "TitleScreen")
	await UI.frames(t)
	UI.push(title, UI.touch_at(UI.centre(UI.button(title, button_name)), true))
	await UI.frames(t)
	await Boot.skip_the_opening_shot(main)

## What a player's keys on the title end up as: a run started by a key, in tap mode.
func _start_by_key(t: TestRunner, main: Boot.MainScript) -> void:
	(_one(main, "TitleScreen") as TitleScreen).start_requested.emit(
			ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)
	await UI.frames(t)
	await Boot.skip_the_opening_shot(main)

func _key(code: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	return event

func _config(words: Array, debug_build := true, query := "") -> RunConfig:
	return RunConfig.parse(PackedStringArray(words), query, debug_build)

# ------------------------------------------------------------------------- the camera ---

## The camera the player carries, the way a booted `main` hands it over to her. The boot camera
## stands on the doorstep before she exists and is freed once hers stands where it stood; the
## viewport's current camera is then hers, on her, with her normal smoothing, before any frame has
## smoothed it.
func _check_boot_camera_handoff(t: TestRunner, main: Boot.MainScript, interpolated: bool) -> void:
	var player := _one(main, "Stroller") as Stroller
	var camera: Camera2D = player.get_node("Camera2D")
	print("CAMERA_HANDOFF interpolated=%s player=%s screen=%s target=%s" % [interpolated,
			player.global_position, camera.get_screen_center_position(),
			camera.get_target_position()])
	t.check(main.get_node_or_null("BootCamera") == null,
			"the boot camera is gone once her own stands (interpolation %s)" % interpolated)
	t.check(camera.is_current() and camera.get_screen_center_position().is_equal_approx(
			player.global_position),
			"boot handoff starts on the placed player before any smoothing frame (interpolation %s)"
			% interpolated)
	t.check(camera.position_smoothing_enabled == (DisplayServer.get_name() != "headless"),
			"boot handoff leaves her camera as her own ready made it: eased where a screen draws")

func _test_a_placed_player_keeps_room_limits(t: TestRunner) -> void:
	var player: Stroller = STROLLER_SCENE.instantiate()
	t.add_child(player)
	player.set_physics_process(false)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.make_current()
	player.reset_at(Vector2(1800, 1400), Vector2.RIGHT)
	player.set_camera_limits(Rect2(1000, 1000, 1600, 1200))
	player.reset_at(Vector2(1500, 1500))
	camera.force_update_scroll()
	t.check(camera.limit_left == 1000 and camera.limit_bottom == 2200,
			"a placed interior player keeps the room's camera limits")
	player.reset_at(Vector2(1010, 1010))
	var held := player.view_place_of_the_tick()
	t.check(held.is_equal_approx(camera.get_screen_center_position()) and held.x > 1010.0 + 200.0,
			"set down beside the room's wall, the place the decisions read is the camera's own, kept inside its limits (%s)" % held)
	player.clear_camera_limits()
	t.check(camera.limit_left < 0 and camera.limit_right > 100000,
			"returning outdoors removes the interior's camera limits")
	player.free()
	await t.get_tree().process_frame

# ----------------------------------------------------------------------- the readout ---

## A release build never assembles the readout: not into the label, and not into a hidden one. A
## debug build still builds it, so the gate is not just "always empty". Real frames carry the
## readout's own `_process()`.
func _test_the_readout_is_not_assembled_outside_a_debug_build(t: TestRunner) -> void:
	var release := ReadoutRig.new(t, _config([], false))
	await UI.frames(t)
	t.check(release.label.text == "",
			"the release shape never assembles the readout, not even into a hidden label")
	t.check(not release.label.visible, "and the label it would have filled is hidden")
	release.free_all()

	var debug := ReadoutRig.new(t, _config([], true))
	await UI.frames(t)
	t.check("seed" in debug.label.text and "fps" in debug.label.text,
			"a debug build still builds the readout the rigs and tools/shot.sh read")
	debug.free_all()

## Each frame's own delta, recorded by a node put in the tree after the node whose waits it follows.
class DeltaTape extends Node:
	var deltas: Array[float] = []

	func _process(delta: float) -> void:
		deltas.append(delta)

## `?debug=1` (`--debug`) is read independently of the build, so a release build still assembles the
## readout the moment it holds. The text is re-set a few times a second, not every frame.
func _test_the_readout_flag_shows_it_on_a_release_build(t: TestRunner) -> void:
	var rig := ReadoutRig.new(t, _config(["--debug"], false))
	await UI.frames(t)
	t.check("seed" in rig.label.text and "fps" in rig.label.text,
			"?debug=1 on a release build assembles the same readout a debug build gets")

	# The interval, on real frames. Each frame the run's seed is moved on, so a rebuild always writes
	# a different text, and a `DeltaTape` after the readout in the tree records each frame's own
	# delta. The readout counts its wait down by that delta and rebuilds when it has run out, so from
	# its first rebuild on, a frame must have rebuilt exactly when the deltas since the last rebuild
	# (this frame's included) add up to `READOUT_INTERVAL`; whatever the frames' lengths are.
	var tape := DeltaTape.new()
	t.add_child(tape)
	var seen := rig.label.text
	var wait := -1.0
	var rebuilds := 0
	var rebuilt_when_not_due := 0
	var not_rebuilt_when_due := 0
	var frames := 0
	while rebuilds < 3 and frames < 3000:
		rig.run.header().use_seed(rig.run.header().run_seed() + 1)
		await t.get_tree().process_frame
		frames += 1
		# The signal comes before the frame's nodes are processed: what is read here is what the
		# frame before left, and the tape's last delta is that frame's.
		var rebuilt := rig.label.text != seen
		seen = rig.label.text
		if tape.deltas.is_empty():
			continue
		if wait < 0.0:
			if rebuilt:
				wait = DebugReadout.READOUT_INTERVAL
			continue
		wait -= tape.deltas.back()
		var due := wait <= 0.0
		if due:
			wait = DebugReadout.READOUT_INTERVAL
		rebuilds += 1 if due and rebuilt else 0
		rebuilt_when_not_due += 1 if rebuilt and not due else 0
		not_rebuilt_when_due += 1 if due and not rebuilt else 0
	t.check(rebuilds == 3, "the readout rebuilt three times within the frames watched (%d)" % rebuilds)
	t.check(rebuilt_when_not_due == 0,
			"no frame rebuilt the text before the interval's deltas had run out (%d did)"
			% rebuilt_when_not_due)
	t.check(not_rebuilt_when_due == 0, "and every frame that ran it out rebuilt it (%d did not)"
			% not_rebuilt_when_due)
	tape.free()
	rig.free_all()

	# Switching the layer back on rebuilds it at once: key 4 answers on a debug build alone.
	var debug := ReadoutRig.new(t, _config(["--debug"], true))
	await UI.frames(t)
	UI.push(debug.readout, _key(KEY_4))
	await UI.frames(t)
	UI.push(debug.readout, _key(KEY_4))
	debug.label.text = ""
	await UI.frames(t)
	t.check(debug.label.text != "", "switching the layer back on rebuilds it at once")
	debug.free_all()

## The note `?debug=1` adds exists only when the flag holds; an ordinary debug build without it gets
## none.
func _test_the_debug_mode_note_only_exists_when_requested(t: TestRunner) -> void:
	var plain := ReadoutRig.new(t, _config([], true))
	t.check(plain.readout.get_node_or_null("DebugModeNote") == null,
			"no note is built at all when the flag was not asked for")
	plain.free_all()

	var flagged := ReadoutRig.new(t, _config(["--debug"], false))
	var note := flagged.readout.get_node_or_null("DebugModeNote")
	t.check(note != null and note.get_parent() == flagged.readout,
			"the flag builds the note and parents it under the readout")
	flagged.free_all()

	# A released page's `?chargers=` the flag refuses (a radius factor under its least) plays the
	# shipped timing, and the note names the numbers played, so nobody judges the refused ones by
	# playing these.
	var refused := ReadoutRig.new(t, _config([], false, "?debug=1&chargers=1.5,0.5"))
	var shipped := EventCatalogue.shipped_charger_timing()
	var played := "chargers %.2fs x%.2f" % [shipped.warning(), shipped.notice(1.0)]
	var refused_note := refused.readout.get_node_or_null("DebugModeNote")
	var label: Label = refused_note.get_node_or_null("Note") if refused_note else null
	t.check(label != null and label.text.ends_with(played),
			"the note names the charger timing played, '%s' (got '%s')"
			% [played, label.text if label else "no note"])
	refused.free_all()

## A release build carrying neither flag never builds the graph; one carrying `?debug=1` gets it
## parented under the readout's own layer, **off by default**, unlike the readout it sits under
## *(2026-09-15, the player: "spike view should be independent of debug layer 4 it should be its
## own debug layer and turned off by default unless --spikes is set".)*
func _test_the_frame_graph_only_exists_when_requested(t: TestRunner) -> void:
	var none := ReadoutRig.new(t, _config([], false))
	t.check(none.graph() == null, "no graph is built at all when neither flag was asked for")
	none.free_all()

	var flagged := ReadoutRig.new(t, _config(["--debug"], false))
	var graph := flagged.graph()
	t.check(graph != null and graph.get_parent() == flagged.layer,
			"the flag builds the graph and parents it under the readout's own CanvasLayer")
	t.check(not flagged.readout.graph_on() and not graph.visible,
			"but it starts off, unlike the readout it sits under — neither --spikes nor --layers 6 was given")
	flagged.free_all()

## The boot policy with the command line taken out of it: `--spikes` alone starts the graph on,
## `--layers` naming 6 does the same, and neither leaves it off. Driven through the configuration
## the readout is handed.
func _test_graph_starts_on_under_spikes_or_layers_six(t: TestRunner) -> void:
	var cases := [
		[["--spikes"], true, "--spikes alone starts the graph on"],
		[["--layers", "6"], true, "--layers naming 6 starts it on the same way, without --spikes"],
		[[], false, "neither flag given leaves it off, the default"],
		[["--layers", "1,5"], false, "--layers naming other layers does not turn this one on"],
	]
	for row: Array in cases:
		var rig := ReadoutRig.new(t, _config(row[0]))
		t.check(rig.readout.graph_on() == row[1], row[2])
		rig.free_all()

## What a player reaches: the key. `6` is the spike view; a release, not a press, does nothing; an
## echo does nothing, a held key being one request.
func _test_key_six_resolves_to_the_frame_graph_layer(t: TestRunner) -> void:
	var rig := ReadoutRig.new(t, _config([]))
	UI.push(rig.readout, _key(KEY_6, false))
	t.check(not rig.readout.graph_on(), "a release, not a press, does nothing")
	UI.push(rig.readout, _key(KEY_6, true, true))
	t.check(not rig.readout.graph_on(),
			"an echo does nothing — a held key is one request, not a flood of them")
	UI.push(rig.readout, _key(KEY_6))
	t.check(rig.readout.graph_on() and rig.graph().visible, "6 is the spike view")
	rig.free_all()

## `6` toggles the graph's own switch and visibility, independent of `4` — *(2026-09-15, the
## player: "spike view should be independent of debug layer 4".)* Pressing `4` first proves the two
## do not share a switch; pressing `6` then proves it has one of its own.
func _test_key_six_toggles_the_graph_independent_of_four(t: TestRunner) -> void:
	var rig := ReadoutRig.new(t, _config([]))
	var graph := rig.graph()
	t.check(not graph.visible, "the graph starts off")
	UI.push(rig.readout, _key(KEY_4))
	t.check(not rig.label.visible and not graph.visible,
			"4 turns the readout off and leaves the graph exactly where it was")
	UI.push(rig.readout, _key(KEY_6))
	t.check(graph.visible, "6 turns the graph on")
	UI.push(rig.readout, _key(KEY_4))
	t.check(rig.label.visible and graph.visible,
			"4 turns the readout back on and still leaves the graph alone")
	UI.push(rig.readout, _key(KEY_6))
	t.check(not graph.visible, "6 turns the graph back off")
	rig.free_all()

## A readout handed `--spikes` or `--layers 6` builds the graph already on; one handed neither
## builds it off.
func _test_the_run_configuration_starts_the_graph(t: TestRunner) -> void:
	for case: Array in [[["--spikes"], true], [["--layers", "6"], true], [[], false]]:
		var rig := ReadoutRig.new(t, _config(case[0]))
		t.check(rig.graph().visible == case[1],
				"the graph starts %s for %s" % ["on" if case[1] else "off", str(case[0])])
		rig.free_all()

## Pressing `6` twice must leave the ring empty rather than merely hidden, so a graph turned back on
## fills from that moment instead of picking up a stale window. *(2026-09-15: "spike recording
## should only be on while the layer is on. that means toggling the layer twice will lead to a
## blank frame array".)* The ring is fed by the readout's own frames, and read as the bars' classes,
## one per frame it holds.
func _test_key_six_twice_empties_the_ring(t: TestRunner) -> void:
	var rig := ReadoutRig.new(t, _config([]))
	var graph := rig.graph()
	UI.push(rig.readout, _key(KEY_6))
	var frames := 10
	for i in frames:
		await rig.readout.get_tree().process_frame
	t.check(graph.classes().size() == frames,
			"the ring holds what the layer saw while it was on (%d of %d)"
			% [graph.classes().size(), frames])
	UI.push(rig.readout, _key(KEY_6))
	t.check(graph.classes().is_empty(), "turning the layer back off empties the ring")
	UI.push(rig.readout, _key(KEY_6))
	t.check(graph.classes().is_empty(),
			"and turning it back on again starts from empty, not from what the ring held before")
	rig.free_all()

## *(2026-09-15, the coordinator, relaying the player: "the graph must not draw over the title
## screen ... the independence the player asked for is from the 4 key, not from the title".)* The
## readout is told the title opens and closes (`open_the_title()`, `close_the_title()` and
## `show_for_the_walk()`, which `main` calls): the graph comes off with its ring kept, `4` does not
## move it while the title is open, and the walk brings it back with the ring as it was left.
func _test_the_title_hides_the_graph_and_keeps_its_ring(t: TestRunner) -> void:
	var rig := ReadoutRig.new(t, _config([]))
	var graph := rig.graph()
	UI.push(rig.readout, _key(KEY_6))
	for i in 2:
		graph.push(0.010)
	t.check(graph.visible and graph.classes().size() == 2,
			"the graph is on and holds two frames before the title opens")

	rig.readout.open_the_title()
	t.check(not graph.visible, "opening the title hides the graph")
	t.check(graph.classes().size() == 2,
			"but does not clear the ring — only a 6 toggle-off does that")

	UI.push(rig.readout, _key(KEY_4))
	t.check(not graph.visible, "4 does not move the graph while the title is open")

	rig.readout.close_the_title()
	rig.readout.show_for_the_walk()
	t.check(graph.visible, "closing the title shows the graph again")
	t.check(graph.classes().size() == 2, "with the ring exactly as it was left")

	UI.push(rig.readout, _key(KEY_4))
	t.check(graph.visible, "and 4 still does not move it once the title is closed again")
	rig.free_all()
	await t.get_tree().process_frame

# ---------------------------------------------------------------- the title and controls ---

## azure-puffin, #665: the title's two joystick buttons carry an "L" and an "R" so they read as
## different settings; the tap button carries no mark.
func _test_the_title_joystick_buttons_carry_l_and_r(t: TestRunner) -> void:
	var run := RunState.new()
	var title: TitleScreen = TITLE_SCREEN_SCENE.instantiate()
	title.use_run(run)
	t.add_child(title)
	var left := title.get_node("Root/Choice/LeftColumn/Left") as ModeButton
	var right := title.get_node("Root/Choice/RightColumn/Right") as ModeButton
	var tap := title.get_node("Root/Choice/TapColumn/Tap") as ModeButton
	t.check((left.get_node("Letter") as Label).text == "L", "the left joystick button says L")
	t.check((right.get_node("Letter") as Label).text == "R", "the right joystick button says R")
	t.check(not tap.has_node("Letter"), "the tap button carries no letter")
	t.check((left.get_node("Letter") as Label).mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"the letter never catches a press meant for its button")
	title.free()
	await t.get_tree().process_frame

## **A left joystick press on the title, on the boot the rig flags configure.** A real touch on the
## left joystick button, on a booted game, sets that mode on the one reader, the counter hears the
## choice, and the day begins. The boot is handed `--controls joystick-right`, which steers from the
## right with the joystick before any title answers; `--spikes`, under which the graph never draws
## over the title screen, so it is on and hidden behind it, `4` and `6` do not bring it out, and
## the walk shows it; and `--no-focus-pause` (which `--screenshot` implies), under which losing
## focus opens no pause. Also the boot's camera handoff, with interpolation on.
func _test_a_left_joystick_press_on_the_title_sets_the_controls_mode(t: TestRunner) -> void:
	var interpolated: bool = t.get_tree().physics_interpolation
	t.get_tree().physics_interpolation = true
	var calls := Calls.new()
	var seat := Seat.new(t)
	var main := await _boot(t, ["--controls", "joystick-right", "--spikes", "--no-focus-pause"], calls,
			seat.home)
	_check_boot_camera_handoff(t, main, true)
	var controls := _one(main, "TouchControls") as TouchControls
	t.check(controls.controls_mode() == ControlsMode.Mode.JOYSTICK
			and controls.run_button_center() == TouchControls.FOCUS_LEFT,
			"`--controls joystick-right` steers from the right with the joystick before any title answers")
	var readout := main.get_node("DebugReadout") as DebugReadout
	var graph := _one(main, "FrameGraph") as FrameGraph
	t.check(readout.graph_on() and not graph.visible,
			"under --spikes the graph is on and the title keeps it off the screen")
	UI.push(readout, _key(KEY_4))
	t.check(not graph.visible, "4 does not move the graph while the title is open")
	UI.push(readout, _key(KEY_6))
	UI.push(readout, _key(KEY_6))
	t.check(readout.graph_on() and not graph.visible, "nor does 6 draw it over the title")
	var chosen: Array = []
	var record := func(joystick: bool, by_key: bool) -> void: chosen.append([joystick, by_key])
	EventBus.controls_chosen.connect(record)
	var title := _one(main, "TitleScreen") as TitleScreen
	t.check(title.is_open(), "the boot opens on the title")
	await _press_on_the_title(t, main, "Left")
	EventBus.controls_chosen.disconnect(record)
	t.check(controls.controls_mode() == ControlsMode.Mode.JOYSTICK,
			"pressing the joystick button on the title screen sets that mode on the one control reader")
	t.check(controls.run_button_center() == TouchControls.FOCUS_RIGHT,
			"the left joystick button steers from the left, with Run on the right")
	t.check(chosen == [[true, false]], "and the counter hears which input began the run")
	t.check(not title.is_open(), "and the title is closed, the day begun")
	t.check(graph.visible, "closing the title shows the graph again")
	UI.push(readout, _key(KEY_4))
	t.check(graph.visible, "and 4 still does not move it once the title is closed again")

	# `--no-focus-pause` reaches `main` through the configuration: a played day loses focus and
	# nothing opens.
	var pause := _one(main, "PauseScreen") as PauseScreen
	t.get_tree().paused = false
	main.get_node("ReturnWindow").notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(), "--no-focus-pause turns off the notification's own pause")
	t.check(not t.get_tree().paused, "and the tree keeps running")
	t.get_tree().physics_interpolation = interpolated
	_shut(t, main)
	seat.end()

func _test_a_right_joystick_press_on_the_title_sets_the_controls_mode(t: TestRunner) -> void:
	var interpolated: bool = t.get_tree().physics_interpolation
	t.get_tree().physics_interpolation = false
	var calls := Calls.new()
	var seat := Seat.new(t)
	var main := await _boot(t, [], calls, seat.home)
	_check_boot_camera_handoff(t, main, false)
	await _press_on_the_title(t, main, "Right")
	var controls := _one(main, "TouchControls") as TouchControls
	t.check(controls.controls_mode() == ControlsMode.Mode.JOYSTICK,
			"the right joystick button sets the joystick too")
	t.check(controls.run_button_center() == TouchControls.FOCUS_LEFT,
			"and the right one steers from the right, with Run on the left")
	t.get_tree().physics_interpolation = interpolated
	_shut(t, main)
	seat.end()

## **A joystick-right player reaches the escape still joystick-right.** *(2026-10-10, the player:
## "permanently for the sitting".)* The day-14 hand-over reloads the scene and the escape's boot
## opens no title, so its fresh controls take the title's answer the sitting keeps rather than the
## rig's default. A first boot's right joystick press is that answer, and its won day 14's continue
## is the hand-over, which parks the sitting in a home of the test's own standing for the tree's
## root; the boot standing for the reload is handed only that home and takes the sitting from it.
func _test_the_title_choice_survives_the_handover_to_the_escape(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var home := seat.home
	var run := seat.run
	var first_calls := Calls.new()
	var first := await _boot(t, [], first_calls, home)
	await _press_on_the_title(t, first, "Right")
	_end_day_fourteen(first, run, false, true)
	var day_fourteen := _one(first, "DaySummary") as DaySummaryScript
	await UI.frames(t)
	UI.push(day_fourteen, UI.touch_at(UI.centre(UI.button(day_fourteen, "Continue")), true))
	await UI.frames(t)
	t.check(first_calls.reloads.size() == 1, "day 14's continue hands over with a reload")
	_shut(t, first)
	var sitting := home.get_node_or_null(NodePath(Sitting.NODE_NAME)) as Sitting
	t.check(sitting != null and sitting.controls_word() == "joystick-right",
			"and parks the sitting, keeping the title's answer, in its home")
	run.start_run(SEED)
	run.header().set_day(Tuning.RUN_LENGTH_DAYS)
	run.facts().set_escape_section(DaySpec.Section.CITY)
	var calls := Calls.new()
	var main := await _boot(t, [], calls, home)
	var controls := _one(main, "TouchControls") as TouchControls
	t.check(controls.controls_mode() == ControlsMode.Mode.JOYSTICK
			and controls.run_button_center() == TouchControls.FOCUS_LEFT,
			"the escape's controls keep the joystick, steering from the right with Run on the left")
	# A section's brief stands in front of the walk, and the walk's tick does not count behind it
	# even with the tree running.
	var summary := _one(main, "DaySummary") as DaySummaryScript
	t.check(summary.is_showing(), "a section's brief is up over the escape")
	run.header().set_play_ticks(0)
	main.get_tree().paused = false
	for i in 4:
		await main.get_tree().physics_frame
	t.check(run.header().play_ticks() == 0,
			"and a brief in front of the walk adds no tick, with the tree running behind it")
	_shut(t, main)
	seat.end()

## **A sitting's own run crosses the reload into the next boot, as in the game.** In play the run
## is the sitting's own (`Sitting.take_the_run()` makes it), and the reload carries it because the
## sitting is parked in its home and taken back. This sitting makes its run before it enters, and
## is parked in a home of the test's own standing for the tree's root.
## The first boot plays that run and day 14's hand-over reloads; the boot standing for the reload,
## handed only the home, opens on the escape the run was left in.
func _test_a_sittings_own_run_crosses_the_reload_into_the_next_boot(t: TestRunner) -> void:
	var home := Node.new()
	t.add_child(home)
	var sitting := Sitting.new()
	sitting.name = Sitting.NODE_NAME
	var run := sitting.take_the_run()
	home.add_child(sitting)
	var first_calls := Calls.new()
	var first := await _boot(t, [], first_calls, home)
	t.check(sitting.take_the_run() == run and run.header().run_seed() == SEED,
			"the first boot plays the run the sitting made, started on the run's seed")
	run.header().set_day(Tuning.RUN_LENGTH_DAYS)
	run.resistance().set_progress(Tuning.RESISTANCE_GOAL)
	run.resistance().record_the_sabotage()
	(_one(first, "DayController") as DayController).day_finished.emit(GameEnums.DayResult.WON)
	var day_fourteen := _one(first, "DaySummary") as DaySummaryScript
	await UI.frames(t)
	UI.push(day_fourteen, UI.touch_at(UI.centre(UI.button(day_fourteen, "Continue")), true))
	await UI.frames(t)
	t.check(first_calls.reloads.size() == 1
			and run.facts().escape_section() == DaySpec.Section.BUILDING,
			"its won day 14 leaves the run in the building and reloads")
	_shut(t, first)
	t.check(home.get_node_or_null(NodePath(Sitting.NODE_NAME)) == sitting
			and sitting.take_the_run() == run,
			"the sitting stays in its home, holding the same run")
	var main := await _boot(t, [], Calls.new(), home)
	t.check(_one(main, "InteriorScene") != null
			and (_one(main, "DaySummary") as DaySummaryScript).is_showing(),
			"the next boot plays that run: it opens on the building's brief, not a day's title")
	t.check(run.header().day() == Tuning.RUN_LENGTH_DAYS, "on day 14 still")
	_shut(t, main)
	home.free()

## **A window that loses focus while day 1's opening shot runs gets its pause when the shot ends.**
## The shot takes any key as its skip, so no pause opens over it (`main._pause_on_focus_lost()`); the
## loss is remembered, and once play begins the pause is up and the tree stopped, as it is for any
## day whose window is left. A window that kept its focus gets none. Booted on the suite's seed.
func _test_focus_lost_during_the_opening_shot_opens_the_pause_when_it_ends(t: TestRunner) -> void:
	for lost_focus: bool in [true, false]:
		var seat := Seat.new(t)
		var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED)], null, false,
				MapCache.source())
		var main := booted.main
		var pause := _one(main, "PauseScreen") as PauseScreen
		await Boot.press_title(t, main, "Tap", true)
		var shot_runs := false
		for found: Node in main.find_children("*", "OpeningShot", false, false):
			shot_runs = (found as OpeningShot).is_running()
		t.check(shot_runs, "the title's press starts the opening shot")
		if lost_focus:
			main.get_node("ReturnWindow").notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		t.check(not pause.is_open(), "no pause opens over the shot")
		await Boot.skip_the_opening_shot(main)
		await Boot.UI.frames(t)
		t.check(pause.is_open() == lost_focus,
				"when the shot ends the pause is %s (focus lost: %s)"
				% ["up" if lost_focus else "not up", lost_focus])
		booted.free_all()
		seat.end()

## **A window that loses focus in the 0.4 s the title takes to go to black gets its pause when the
## shot ends**, as one lost in the shot does: the press has been made and no shot runs yet, so the
## loss is remembered and no pause opens over the fade.
func _test_focus_lost_while_the_title_goes_to_black_opens_the_pause_when_the_shot_ends(
		t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED)], null, false,
			MapCache.source())
	var main := booted.main
	var pause := _one(main, "PauseScreen") as PauseScreen
	await Boot.press_title_button(t, main)
	t.check(Boot.a_fade_stands(main), "the title is going to black under the fade")
	main.get_node("ReturnWindow").notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(), "no pause opens over the fade")
	await Boot.wait_for_the_opening_shot(main)
	t.check(not pause.is_open(), "nor over the shot")
	await Boot.skip_the_opening_shot(main)
	await Boot.UI.frames(t)
	t.check(pause.is_open(), "the pause is up when the shot ends")
	booted.free_all()
	seat.end()

## **A skip during the park's rise from black leaves no cover over her view**, in the frame the key
## lands: the fade is told the shot is over (`main` hands it the shot it begins), so the tint does not
## stay over the normal picture for what is left of the rise.
func _test_a_skip_during_the_rise_leaves_no_cover_over_her_view(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED)], null, false,
			MapCache.source())
	var main := booted.main
	await Boot.press_title(t, main, "Tap", true)
	await Boot.UI.frames(t)
	t.check(Boot.morning_fade_cover(main) > 0.0, "the park is still coming up from black")
	await Boot.skip_the_opening_shot(main)
	t.check(Boot.morning_fade_cover(main) == 0.0, "the skip leaves no cover over her view")
	booted.free_all()
	seat.end()

## **A press while she is on her way out cuts the walk short**: she stands where play begins, clear of her door on
## day 1, and her door is shut, in the very next picture.
func _test_a_press_while_she_walks_out_cuts_the_walk_short(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED)], null, false,
			MapCache.source())
	var main := booted.main
	await Boot.press_title(t, main, "Tap", true)
	var pictures := DoorPictures.new(main)
	t.add_child(pictures)
	# The first press cuts the way back to her door, which opens; she is waited for until her feet are out of it
	# and her picture is not yet clear.
	Boot.press_a_key(main)
	var limit := 10 * Engine.physics_ticks_per_second
	while limit > 0 and (pictures.seen().is_empty() or (pictures.seen().back()[1] as float) < 0.0):
		limit -= 1
		await t.get_tree().physics_frame
	var doorway_foot := Boot.city(main).home_door().doorway().end.y
	t.check(not pictures.seen().is_empty() and pictures.seen().back()[0]
			and Boot.player(main).global_position.y - doorway_foot < _CLEAR_OF_THE_DOOR,
			"she is on her way through her open door (%.1f px past its foot)"
			% (Boot.player(main).global_position.y - doorway_foot))
	Boot.press_a_key(main)
	for _frame in 3:
		await t.get_tree().process_frame
	var last: Array = pictures.seen().back()
	t.check(not last[0] and (last[1] as float) >= _CLEAR_OF_THE_DOOR and not last[2],
			"cut short, she stands clear of her door, it is shut and play has begun (%.1f px past its foot)" % last[1])
	pictures.free()
	booted.free_all()
	seat.end()

## **A run plays its seed's own city, and day 1 opens on its opening shot on any seed**, since every
## generated city is laid round its tutorial route. The suite's city source is the cache of the
## generator's cities, and the run's city is drawn through it as the game draws it
## (`main._the_run_city()`), so this boots the game's own path on a second seed.
func _test_a_run_on_another_seed_opens_on_the_shot(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SECOND_SEED)], null,
			false, MapCache.source())
	var main := booted.main
	await Boot.press_title(t, main, "Tap", true)
	var shot_runs := false
	for found: Node in main.find_children("*", "OpeningShot", false, false):
		shot_runs = (found as OpeningShot).is_running()
	t.check(shot_runs, "the title's press starts the opening shot on the second seed")
	t.check(Boot.city(main).map().city_seed() == MapCache.of(SECOND_SEED).city_seed(),
			"the run plays the seed's own city (%d)" % Boot.city(main).map().city_seed())
	await Boot.skip_the_opening_shot(main)
	booted.free_all()
	seat.end()

## The room `figure` is given, as world ground.
func _room_of(figure: ParkFigure) -> Rect2:
	if figure.look().kind() == ParkPeople.Pose.SITTING:
		var drawn := ParkSeat.drawn(figure.look().way())
		return Rect2(figure.position + drawn.position, drawn.size)
	var room: Vector2 = ParkPeople.ROOM_FOR[figure.look().kind()]
	return Sprites.standing_rect(figure.position, room)

## **Day 1's opening shot has people on its way, drives cars on the pan and keeps them out of the home
## block's picture, sits the park's squirrels from its first frame, and fades into play** (inbox #2088 in
## freckled-owl; inbox #2566 in fluffy-koala for the people).
## Booted on the suite's seed, whose tutorial park has a group of squirrels, and played to its end
## on real physics frames: every frame the cars of the crowd are read against the picture the shot
## ends on and the one the shot's camera shows. Somebody walks in view on nearly every tick the camera
## travels: the crowd's box outruns its walkers, so the streets have their people only where the shot has
## asked the crowd to put them there. From the frame the home picture comes into view to
## the hand-over no car stands in both, no car appears or vanishes in view on the way (that cars are in view
## for most of it is the case below), and the
## cars in view at the last frame are the cars in view at the first of play; the squirrels are in
## the world and drawn on the first frame and as long as the park is in view, for show (`ShotEvents`), and out of
## it a few frames after the hand-over; the park comes up from the morning fade's black as the pan begins and the fade is gone
## before the hand-over, so no cover is over her first picture.
func _test_the_shot_drives_cars_sits_squirrels_and_fades_into_play(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED)], null, false,
			MapCache.source())
	var main := booted.main
	await Boot.press_title(t, main, "Tap", true)
	var city := Boot.city(main)
	var crowd := main.find_children("*", "Crowd", true, false)[0] as Crowd
	var events := main.find_children("*", "EventManager", true, false)[0] as EventManager
	var shot := main.find_children("*", "OpeningShot", false, false)[0] as OpeningShot
	var tutorial := city.streets().tutorial_route()
	var park := city.map().tile_rect_to_world(
			ClosurePlanner.calm_area_rect(city.map(), tutorial.park_block()))
	var squirrels := _squirrels_in(city, park)
	t.check(squirrels.size() == 1 and squirrels[0].is_inside_tree(),
			"the shot's first frame has the park's group of squirrels in the world (%d)"
			% squirrels.size())
	t.check(not events.instances().any(func(instance: EventInstance) -> bool: return instance.row_id() == "squirrels"),
			"and it is shown for the shot: the day's own group waits for her")
	# Read now: the group goes once the camera has left the park behind.
	var squirrels_at := squirrels[0].position if squirrels.size() == 1 else Vector2.INF
	var home := Rect2(Boot.player(main).camera().get_screen_center_position()
			- Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var fade := main.get_node_or_null("MorningFade") as MorningFade
	t.check(fade != null and (fade.get_node("Cover") as ColorRect).color.a >= 0.95
			and not Boot.title(main).visible,
			"the shot's first frame is under the fade's black, and the title is closed")
	var fade_cover := 1.0
	var squirrels_every_frame := true
	var in_home_picture := 0
	var home_in_view := false
	var appeared := 0
	var vanished := 0
	var before: Dictionary = {}
	var last_in_view: Dictionary = {}
	var way_ticks := 0
	var nobody_ticks := 0
	var looked_at := shot.camera().get_screen_center_position()
	# Twice the seconds the shot takes, so that a shot that never ends fails here and not at the runner.
	var limit := 30 * 30
	while is_instance_valid(shot) and shot.is_running() and limit > 0:
		limit -= 1
		await t.get_tree().physics_frame
		if not is_instance_valid(shot) or shot.camera() == null:
			break
		var view := Rect2(shot.camera().get_screen_center_position() - Tuning.VIEW_HALF_EXTENT,
				Tuning.VIEW_HALF_EXTENT * 2.0).grow(20.0)
		squirrels_every_frame = squirrels_every_frame \
				and (_squirrels_in(city, park).size() == 1 or not view.intersects(park))
		if shot.camera().get_screen_center_position() != looked_at:
			looked_at = shot.camera().get_screen_center_position()
			way_ticks += 1
			nobody_ticks += int(not crowd.agents().any(func(agent: CrowdAgent) -> bool:
					return agent.lane().kind() == CrowdAgent.Kind.WALKER and view.has_point(agent.position)))
		var now: Dictionary = {}
		for agent in crowd.agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			now[agent.get_instance_id()] = agent.position
			if not before.is_empty() and view.has_point(agent.position) \
					and (not before.has(agent.get_instance_id())
					or (before[agent.get_instance_id()] as Vector2).distance_to(agent.position) > 60.0):
				appeared += 1
		for id: int in before:
			if view.has_point(before[id] as Vector2) and not now.has(id):
				vanished += 1
		before = now
		home_in_view = home_in_view or view.intersects(home)
		last_in_view.clear()
		for id: int in now:
			if view.has_point(now[id] as Vector2):
				last_in_view[id] = now[id]
				if home_in_view and home.grow(20.0).has_point(now[id] as Vector2):
					in_home_picture += 1
		if is_instance_valid(fade):
			fade_cover = (fade.get_node("Cover") as ColorRect).color.a
	t.check(limit > 0 and home_in_view, "the shot ran to its end, and the home block came into view")
	t.check(way_ticks > 0 and nobody_ticks * 20 < way_ticks,
			"people are on the way: somebody walks in view on nearly every tick the camera travels (%d of %d with nobody)"
			% [nobody_ticks, way_ticks])
	t.check(in_home_picture == 0,
			"no car stands in the home block's picture from when it comes into view to the hand-over (%d car-frames)"
			% in_home_picture)
	t.check(appeared == 0 and vanished == 0,
			"no car appears or vanishes in view on the pan (%d appeared, %d vanished)"
			% [appeared, vanished])
	t.check(squirrels_every_frame, "the squirrels sit in the park on every frame of the shot that shows it")
	var overlaps := 0
	if squirrels_at != Vector2.INF:
		var group := Rect2(squirrels_at, Vector2.ZERO).grow(36.0 + EventPlan.AMBIENT_ROOM)
		for figure in city.park_people_within(park):
			if _room_of(figure).intersects(group):
				overlaps += 1
	t.check(overlaps == 0, "none of the park's people stands where the squirrels do (%d)" % overlaps)
	t.check(not is_instance_valid(fade) or fade.is_queued_for_deletion(),
			"the fade has lifted by the hand-over, and no cover is over her picture (%.3f)" % fade_cover)
	await t.get_tree().physics_frame
	var moved := 0.0
	var kept := true
	for id: int in last_in_view:
		var found := false
		for agent in crowd.agents():
			if agent.get_instance_id() == id:
				found = true
				moved = maxf(moved, (last_in_view[id] as Vector2).distance_to(agent.position))
		kept = kept and found
	t.check(kept and moved <= Tuning.CAR_SPEED.y / float(Engine.physics_ticks_per_second) * 2.0,
			"on the hand-over the cars in view are still there and drive on (%d of them, %.1f px at most)"
			% [last_in_view.size(), moved])
	for _frame in 8:
		await t.get_tree().physics_frame
	t.check(_squirrels_in(city, park).is_empty(),
			"a few frames after the hand-over the group is out of the world, as streaming has it by her")
	# Play on a few seconds, her first picture watched every frame:
	# the car-free start holds from the hand-over on, so no car, the pan's own least of all, drives into it.
	var in_her_picture := 0
	var her_picture := Rect2(Boot.player(main).camera().get_screen_center_position()
			- Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0).grow(20.0)
	for _frame in ceili(3.0 * float(Engine.physics_ticks_per_second)):
		await t.get_tree().physics_frame
		for agent in crowd.agents():
			if agent.lane().kind() == CrowdAgent.Kind.CAR and her_picture.has_point(agent.position):
				in_her_picture += 1
	t.check(in_her_picture == 0,
			"no car drives into her first picture in the few seconds after the hand-over (%d car-frames)"
			% in_her_picture)
	booted.free_all()
	seat.end()

## **A car is in view for most of the opening shot's pan, however long the title waited before its
## press**: where the day's own cars are when the shot begins decides which spots the pan's cars find
## free, so the share is read after each of `_TITLE_WAITS`.
##
## **The wait is the game's clock and not the machine's.** A boot and a title's fade take as many
## physics ticks as the wall clock gives them, so a crowd left running under them has driven a
## different way on every run: the crowd takes no tick from its making until the shot is put up, nor
## the city from the end of its boot, which is held still (`Boot.until_booted()`), and the wait is the
## crowd's own tick (`Crowd.step()`), asked for as many times as the wait has ticks. The crowd's box
## follows what the shot's camera shows (`CameraFocus`), which the engine draws between two ticks, so
## that camera is drawn on its ticks here. Every run then counts the same cars, whatever else the
## machine does. The engine gives the ticks faster than real time, a tick's length unchanged.
func _test_a_car_is_in_view_for_most_of_the_pan_however_long_the_title_waits(t: TestRunner) -> void:
	var ticks := Engine.physics_ticks_per_second
	var clock := Engine.time_scale
	var stands := func(node: Node) -> void:
		if node is Crowd:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	for wait in _TITLE_WAITS:
		var seat := Seat.new(t)
		t.get_tree().node_added.connect(stands)
		var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED)], null, true,
				MapCache.source())
		var main := booted.main
		t.get_tree().node_added.disconnect(stands)
		var city := Boot.city(main)
		var crowd := main.find_children("*", "Crowd", true, false)[0] as Crowd
		var runs := city.process_mode
		city.process_mode = Node.PROCESS_MODE_DISABLED
		for _tick in roundi(wait * float(ticks)):
			crowd.step(1.0 / float(ticks))
		main.child_entered_tree.connect(func(child: Node) -> void:
				if child is OpeningShot:
					city.process_mode = runs
					crowd.process_mode = Node.PROCESS_MODE_INHERIT)
		Engine.physics_ticks_per_second = roundi(float(ticks) * _PAN_SCALE)
		Engine.time_scale = clock * _PAN_SCALE
		await Boot.press_title(t, main, "Tap", true)
		var shot := main.find_children("*", "OpeningShot", false, false)[0] as OpeningShot
		# Set while the camera still rests on the park, so before anything has read it moving.
		shot.camera().physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var pan_ticks := 0
		var with_a_car := 0
		var at_once := 0
		var rest := shot.camera().get_screen_center_position()
		# The shortest the travel can be, straight to her door: fewer ticks counted would be a pan half read.
		var travel := rest.distance_to(Boot.city(main).map().stepping_out_position()) / OpeningShot.TRAVEL_SPEED
		while is_instance_valid(shot) and shot.is_running() and shot.camera() != null:
			var looks_at := shot.camera().get_screen_center_position()
			if looks_at != rest:
				var view := Rect2(looks_at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0).grow(20.0)
				var in_view := 0
				for agent in crowd.agents():
					if agent.lane().kind() == CrowdAgent.Kind.CAR and view.has_point(agent.position):
						in_view += 1
				pan_ticks += 1
				with_a_car += int(in_view > 0)
				at_once = maxi(at_once, in_view)
			await t.get_tree().physics_frame
		Engine.physics_ticks_per_second = ticks
		Engine.time_scale = clock
		var share := float(with_a_car) / float(maxi(pan_ticks, 1))
		t.check(pan_ticks >= roundi(travel * float(ticks)) - 2 and share >= 0.5,
				"a car is in view for most of the pan after %.1f s of title (%.2f of its %d ticks, up to %d at once)"
				% [wait, share, pan_ticks, at_once])
		booted.free_all()
		seat.end()

## The squirrels standing in `park` in `city`'s world, the day's own or shown for the shot alone.
func _squirrels_in(city: City, park: Rect2) -> Array[EventInstance]:
	var found: Array[EventInstance] = []
	for node: Node in city.get_node("Entities").get_children():
		var instance := node as EventInstance
		if instance != null and not instance.is_queued_for_deletion() and instance.row_id() == "squirrels" \
				and park.has_point(instance.position):
			found.append(instance)
	return found

## **Day 1's opening shot ends on her own view and lets her out of her door** (inbox #2078 and
## #2081 in dappled-otter: the view jumped as she appeared; the door is to open, she to appear, and
## the door to close again; inbox #2673: immediately after she appears; inbox #2742: the
## picture jumped as play began, she and the HUD appearing with it). The shot is played to its own end on the suite's seed, faster than real
## time, and every frame's view is read off the viewport with the camera that drew it
## (`_drawn_frames()`): the frame her camera draws first shows what the shot's camera drew last, to
## the pixel, and it is centred on where play begins, on the sidewalk below her door, no look-ahead ahead of
## her (inbox #2099 in tiny-swan). Her door opens while the view holds on it with her still inside, she walks
## out of it down onto the sidewalk and turns to the route's way before play is hers (inbox
## #2101 in tiny-swan), nothing else moving the picture the while, the door is shut behind her, and the HUD
## comes only after play has begun.
func _test_the_shot_ends_on_her_view_and_lets_her_out_of_her_door(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED)], null, false,
			MapCache.source())
	var main := booted.main
	await Boot.press_title(t, main, "Tap", true)
	var pictures := DoorPictures.new(main)
	t.add_child(pictures)
	# The park's people (inbox #2077 in dappled-otter): drawn in the shot's first frame, and the same
	# people, none added and none taken away, once it has handed her the view.
	var city := Boot.city(main)
	var whole := Rect2(Vector2.ZERO, city.map().world_size())
	var people := city.park_people_within(whole)
	var camera := main.get_viewport().get_camera_2d()
	var view := Rect2(camera.get_screen_center_position() - Tuning.VIEW_HALF_EXTENT,
			Tuning.VIEW_HALF_EXTENT * 2.0)
	var in_view := people.filter(func(figure: ParkFigure) -> bool:
			return view.has_point(figure.position))
	t.check(not in_view.is_empty() and in_view.all(func(figure: ParkFigure) -> bool:
				return figure.residence().is_resident()),
			"the shot's first frame shows the park's people, every one drawn (%d of %d in view)"
			% [in_view.size(), people.size()])
	var clock := Engine.time_scale
	Engine.time_scale = _SHOT_SCALE
	# A picture covers one tick at most, however loaded the machine: several would take her from the doorway to
	# where play begins between two pictures, and the door could not be seen to shut on her way.
	var steps := Engine.max_physics_steps_per_frame
	Engine.max_physics_steps_per_frame = 1
	var frames := await _drawn_frames(t, main, func() -> bool:
			return main.find_children("*", "OpeningShot", false, false).is_empty(), 3)
	Engine.max_physics_steps_per_frame = steps
	Engine.time_scale = clock
	var at := _hand_back_frame(frames)
	t.check(at > 0, "the shot's camera handed the view to hers (%d frames)" % frames.size())
	if at > 0:
		var last: Vector2 = frames[at - 1][1]
		var first: Vector2 = frames[at][1]
		print("[test_main] the shot's hand-back moves the view by %s" % (first - last))
		t.check(first.distance_to(last) < 0.5,
				"her camera's first frame shows the shot's last, to the pixel (moved by %s)"
				% (first - last))
		var door_spot := city.map().doorstep_world_position()
		t.check(first.distance_to(door_spot) < 3.0,
				"and that view is centred on where play begins, on the sidewalk below her door (%s, not %s)"
				% [first, door_spot])
		t.check((frames[at][4] as Vector2).distance_to(door_spot) < 3.0
				and (frames[at][5] as Vector2).is_equal_approx(city.streets().tutorial_route().facing_from(door_spot)),
				"she stands there, facing the route's way (%s, facing %s)" % [frames[at][4], frames[at][5]])
		var beat := frames.slice(0, at).filter(func(frame: Array) -> bool:
				return frame[3] == City.OPEN_DOOR_TEXTURE)
		t.check(not beat.is_empty() and not beat[0][2] and beat.all(func(frame: Array) -> bool:
					return frame[0] == "ShotCamera"),
				"her door opens while the shot's view holds on it, she still inside (%d frames)" % beat.size())
		# The picture still settles just after the camera has arrived: from two frames and two ticks after the
		# door is first seen open, since a fast machine draws several frames to a tick and a slow one runs several
		# ticks to a frame.
		var out := frames.slice(_at_rest(frames, frames.find(beat[0])) if not beat.is_empty() else at, at + 1)
		t.check(out.all(func(frame: Array) -> bool: return (frame[1] as Vector2).distance_to(last) < 0.5),
				"from there to play nothing moves the picture (%d frames)" % out.size())
		t.check(_longest_step(out) < 12.0,
				"and she walks the whole way out, never put down at once (the longest step %.1f px a tick)"
				% _longest_step(out))
		t.check(out.all(func(frame: Array) -> bool: return (frame[6] as float) < 0.02),
				"the HUD does not come with her, nor on play's first frame (%.2f)" % frames[at][6])
		t.check(frames.back()[3] == City.DOOR_TEXTURE, "and it is shut once the shot has gone")
		var shut := _check_the_door_waits_for_her_picture(t, pictures.seen(), "day 1")
		t.check(shut >= 0 and pictures.seen()[shut][2], "day 1: it shuts during her walk out, before play begins")
		await _check_the_game_walks_her_down_and_turns_her(t, main, city)
	t.check(city.park_people_within(whole) == people,
			"the same park people stand once the shot has gone, none added or taken away (%d)"
			% people.size())
	pictures.free()
	booted.free_all()
	seat.end()

## **A session on one booted game, in the order a session meets the screens.** The title opens once
## per boot, so the checks that start from it share one boot: what the boot builds, the title with
## the tree running behind it, a run started by a key, a played day (the walk's tick), the focus
## notifications over each screen, day 14's hand-over, and the ending's restart and quit wiring.
## The run is fresh and seeded, so the same city is played on every run of the suite.
func _test_a_session_on_one_booted_game(t: TestRunner) -> void:
	var saved_paused: bool = t.get_tree().paused
	# Day 14's hand-over parks the sitting in the seat's home rather than at the tree's root.
	var seat := Seat.new(t)
	var run := seat.run
	run.header().set_play_ticks(42)
	run.start_run(SEED)
	t.check(run.header().play_ticks() == 0, "start_run() zeroes the clock with the rest of the run")
	var calls := Calls.new()
	var main := _instance([], calls)
	main.use_sitting_home(seat.home)
	await _check_a_boot_builds_the_one_control_reader(t, main)
	await _check_the_title_then_a_key_starts_in_tap(t, main, run)
	await _check_play_seconds_only_advance_while_the_world_moves(t, main, run)
	await _check_focus_loss(t, main, run)
	await _check_a_lost_day_holds_its_beat_before_the_summary(t, main)
	await _check_a_won_day_fourteen_hands_over(t, main, calls, run)
	await _check_the_summary_and_pause_restart_signals_are_both_connected(t, main, calls, run)
	_shut(t, main)
	seat.end()
	t.get_tree().paused = saved_paused

## **One node goes into the tree, not a choice between two.** `TouchControls` is the whole of the
## pointer scheme regardless of which aiming mode is chosen — the boot builds the one node either
## way and hands it a starting mode from the configured `--controls` word. A run with no word gets
## `TAP`, and a boot that opens its title starts from the rig's default even when an earlier title
## answered. A boot with no `--start-escape` opens on the title of a day in the city.
func _check_a_boot_builds_the_one_control_reader(t: TestRunner, main: Boot.MainScript) -> void:
	t.check(_all(main, "TouchControls").is_empty(), "nothing is built before _ready() runs")
	await _enter(t, main)
	var readers := _all(main, "TouchControls")
	t.check(readers.size() == 1, "and the boot builds exactly one control reader")
	t.check((_one(main, "TitleScreen") as TitleScreen).is_open()
			and not (_one(main, "DaySummary") as DaySummaryScript).is_showing()
			and _one(main, "City") != null and _one(main, "InteriorScene") == null,
			"a boot with no --start-escape opens on the title of a day in the city, never on a "
			+ "section's brief, and never builds the interior scene at all")
	var controls := readers[0] as TouchControls
	t.check(controls.get_parent() is CanvasLayer and controls.get_parent().get_parent() == main,
			"parented under the layer it builds alongside it")
	t.check(controls.controls_mode() == ControlsMode.Mode.TAP,
			"and gives it TAP, with no --controls word, as a starting mode; the title asks again")
	t.check(_one(main, "ResistanceDirector") != null
			and not _one(main, "ResistanceDirector").is_processing(),
			"the resistance has no frame hook of its own, so its clock cannot run on a drawn "
			+ "frame's length")

## The title has nothing behind it to pause (the same reason the `pause` action itself does not open
## over it) and the walk's tick does not count behind it with the tree running; a key then begins
## the run in tap mode and the counter hears it as a key.
func _check_the_title_then_a_key_starts_in_tap(t: TestRunner, main: Boot.MainScript, run: RunState) -> void:
	var title := _one(main, "TitleScreen") as TitleScreen
	var pause := _one(main, "PauseScreen") as PauseScreen
	var window := main.get_node("ReturnWindow") as ReturnWindow
	var tree: SceneTree = t.get_tree()
	tree.paused = false
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(), "the title screen has nothing behind it to pause")
	t.check(not tree.paused, "so the tree keeps running")
	for i in 4:
		await tree.physics_frame
	t.check(title.is_open() and run.header().play_ticks() == 0,
			"the title screen does not advance the clock, even with the tree unpaused behind it")
	var chosen: Array = []
	var record := func(joystick: bool, by_key: bool) -> void: chosen.append([joystick, by_key])
	EventBus.controls_chosen.connect(record)
	await _start_by_key(t, main)
	EventBus.controls_chosen.disconnect(record)
	var controls := _one(main, "TouchControls") as TouchControls
	t.check(controls.controls_mode() == ControlsMode.Mode.TAP, "a key begins the run in tap mode")
	t.check(chosen == [[false, true]],
			"and the counter hears which input began each run, a key as a key")
	t.check(not title.is_open(), "and the title is closed, the day begun")

## `run.header().play_ticks()` has exactly one owner, `main`'s physics tick, which counts a tick
## only once a day is actually running, walking or returning, with the tree unpaused — and counts
## ticks, never a drawn frame's length, so a long frame adds no play time (inbox #866 in
## minty-dolphin) — and the same tick runs the day's countdown. Played with real physics frames; a
## lag spike is a real stall of the frame.
func _check_play_seconds_only_advance_while_the_world_moves(t: TestRunner, main: Boot.MainScript, run: RunState) -> void:
	var tree: SceneTree = t.get_tree()
	var day := _one(main, "DayController") as DayController
	var summary := _one(main, "DaySummary") as DaySummaryScript
	var pause := _one(main, "PauseScreen") as PauseScreen
	var tick := 1.0 / Engine.physics_ticks_per_second
	var stepped := [0]
	var count := func() -> void: stepped[0] += 1
	tree.physics_frame.connect(count)

	await tree.physics_frame
	var ticks_before: int = run.header().play_ticks()
	var time_before := day.seconds_left()
	stepped[0] = 0
	for i in 5:
		await tree.physics_frame
	t.check(run.header().play_ticks() - ticks_before == stepped[0] and stepped[0] >= 5,
			"a walking tick with the tree unpaused advances the clock by one tick (%d of %d)"
			% [run.header().play_ticks() - ticks_before, stepped[0]])
	t.check(is_equal_approx(run.header().play_seconds() - ticks_before * tick,
			stepped[0] * tick),
			"play seconds are the ticks, one physics tick each")
	t.check(absf((time_before - day.seconds_left()) - stepped[0] * tick) < 0.0001,
			"and the day's countdown by the same ticks (%.4f of %.4f)"
			% [time_before - day.seconds_left(), stepped[0] * tick])

	# A drawn frame a quarter second long, the lag spike a slow machine draws: the frame's own
	# length adds nothing. Only the ticks the engine steps count.
	await tree.physics_frame
	ticks_before = run.header().play_ticks()
	time_before = day.seconds_left()
	stepped[0] = 0
	OS.delay_msec(250)
	await tree.physics_frame
	await tree.physics_frame
	t.check(run.header().play_ticks() - ticks_before == stepped[0],
			"a long drawn frame adds no play time beyond the ticks that ran (%d of %d)"
			% [run.header().play_ticks() - ticks_before, stepped[0]])
	t.check(absf((time_before - day.seconds_left()) - stepped[0] * tick) < 0.0001,
			"and moves the day's countdown by those ticks alone (%.4f of %.4f)"
			% [time_before - day.seconds_left(), stepped[0] * tick])

	# The escape's countdown: a day on a hundredths clock is told the drawn frame's position inside
	# the tick, never moved by it.
	var escape_day := DayController.new()
	main.add_child(escape_day)
	escape_day.setup(run)
	escape_day.use_the_walk((_one(main, "City") as City).map(), _one(main, "Stroller"))
	escape_day.use_the_spec(DaySpec.for_section(DaySpec.Section.BUILDING, 180.0))
	escape_day.start(30.0)
	await tree.process_frame
	OS.delay_msec(250)
	await tree.process_frame
	await tree.process_frame
	t.check(is_equal_approx(escape_day.seconds_left(), 30.0),
			"and a long drawn frame moves the escape's countdown not at all (%.4f)"
			% escape_day.seconds_left())
	escape_day.free()

	# The pause screen: phase stays WALKING (a day in progress, Esc pressed), the tree pauses.
	ticks_before = run.header().play_ticks()
	time_before = day.seconds_left()
	var esc := InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	UI.push(main, esc)
	t.check(pause.is_open() and tree.paused, "Esc opens the pause screen and pauses the tree")
	for i in 4:
		await tree.physics_frame
	t.check(run.header().play_ticks() == ticks_before and day.seconds_left() == time_before,
			"a paused tick does not, nor does the day's countdown run")
	UI.dismiss(pause)

	# The day summary: the day ends for real, a short one running out, so the summary arrives in the
	# shape a real day-end tick arrives in (phase OVER, the tree paused).
	day.start(0.1)
	for i in 30:
		await tree.physics_frame
		if day.phase() == GameEnums.DayPhase.OVER:
			break
	await Boot.wait_out_the_loss_beat(t, main)
	await tree.physics_frame
	t.check(day.phase() == GameEnums.DayPhase.OVER and summary.is_showing(),
			"the day ran out and, once its beat has run, its summary is up")
	ticks_before = run.header().play_ticks()
	for i in 4:
		await tree.physics_frame
	t.check(run.header().play_ticks() == ticks_before,
			"the day summary (phase OVER, tree paused) does not advance it either")
	tree.paused = false
	for i in 4:
		await tree.physics_frame
	t.check(run.header().play_ticks() == ticks_before,
			"nor with the tree running behind it: the flow, not the pause, holds the walk")

	# Its continue starts the next day, and a walking tick afterwards counts again rather than the
	# clock having latched off.
	UI.push(summary, UI.touch_at(UI.centre(UI.button(summary, "Continue")), true))
	await UI.frames(t)
	await tree.physics_frame
	# The day it leads to is one of the first two, which the game walks her out of her door on: the
	# walk starts from the continue as it does from every other way a day begins.
	t.check(Boot.player(main).is_led(),
			"the summary's continue into a day that walks the tutorial has the game lead her out of her door")
	# Her door opens first and the day waits behind it: play begins as she steps out.
	await Boot.wait_out_her_door(t, main)
	ticks_before = run.header().play_ticks()
	for i in 3:
		await tree.physics_frame
	t.check(run.header().play_ticks() > ticks_before,
			"and a walking tick afterwards resumes rather than having latched off")
	tree.physics_frame.disconnect(count)

## Puts the screens a focus check leaves behind away: the pause closed, the summary dismissed, the
## tree running, and the viewport's input back on.
func _reset_the_screens(t: TestRunner, main: Boot.MainScript) -> void:
	UI.dismiss(_one(main, "PauseScreen") as PauseScreen)
	(_one(main, "DaySummary") as DaySummaryScript).dismiss()
	# The window's half second, which a focus check may have opened on the real clock, is left to
	# end on the window's own frame; the viewport it switched off is switched back on here, and
	# nothing reads the window's armed state.
	t.get_viewport().set_disable_input(false)
	t.get_tree().paused = false

## Losing focus on a played day, the summary and the ending over it, the pause already open. The
## engine's own notification goes to the return window, which is what the OS sends.
func _check_focus_loss(t: TestRunner, main: Boot.MainScript, run: RunState) -> void:
	var window := main.get_node("ReturnWindow") as ReturnWindow
	var pause := _one(main, "PauseScreen") as PauseScreen
	var summary := _one(main, "DaySummary") as DaySummaryScript

	# The heart of the milestone: losing focus during a played day reaches the same
	# `PauseScreen.open()` the `pause` action does.
	t.get_tree().paused = false
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(pause.is_open(), "losing focus opens the same pause screen the pause action does")
	t.check(t.get_tree().paused, "and pauses the tree behind it, exactly as that action leaves it")

	# The pause already open stays exactly as it was.
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(pause.is_open(), "the pause stays exactly as it was — open, not toggled")

	# The decided detail this milestone leaves open to overturn: getting focus back does not
	# resume — the player continues when they are back.
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	t.check(pause.is_open() and t.get_tree().paused,
			"getting focus back does not resume — the player continues when they are back")
	_reset_the_screens(t, main)

	# A phone sending the app away reaches the same call through the other notification
	# `ReturnWindow._notification()` listens for.
	window.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	t.check(pause.is_open(), "a phone sending the app away pauses a played day the same way")
	_reset_the_screens(t, main)

	# **Unlike `Esc`, which opens the pause over a won day's summary on purpose**, losing focus
	# does not choose to open a second screen over one already asking for the player's
	# attention.
	summary.show_summary(SummaryModel.day_over(run, UI.ended(GameEnums.DayResult.WON)),
			RunFlow.Mode.DAY_OVER)
	t.check(summary.is_showing(), "the day summary is up")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(),
			"focus loss does not open a second screen over the day summary, unlike the pause action")
	_reset_the_screens(t, main)

	# The ending is the same summary screen showing a different body, so the same `is_showing()`
	# guard covers it rather than a case of its own.
	summary.show_summary(SummaryModel.ending(run, GameEnums.Ending.GOOD), RunFlow.Mode.ENDING)
	t.check(summary.is_showing(), "the ending screen is up")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(), "focus loss does not open a second screen over the ending")
	_reset_the_screens(t, main)

## The beat a lost day holds on its cause, running under `main` (`LossHold`), or null when none runs.
static func _running_beat(main: Node) -> LossHold:
	for found: Node in main.find_children("*", "LossHold", false, false):
		var hold := found as LossHold
		if hold != null and hold.is_running():
			return hold
	return null

## The summary's continue pressed through the viewport, as a finger presses it, and the frames its
## acknowledgement takes, and her door's beat when the day it leads to starts at it.
func _continue_the_summary(t: TestRunner, main: Node) -> void:
	var summary := _one(main, "DaySummary") as DaySummaryScript
	UI.push(summary, UI.touch_at(UI.centre(UI.button(summary, "Continue")), true))
	await UI.frames(t)
	await Boot.wait_out_her_door(t, main)

## **A lost day raises its summary only once the beat on its cause has ended, and a win or a timeout
## raises it at once** (`main._show_the_day_over()`). A day lost to a car: the world stops, the beat
## runs and the summary is not up; the window losing focus inside the beat opens no pause, since the
## beat asks for her attention as the summary does (`main._pause_on_focus_lost()`); the beat runs out
## on real frames and the summary comes up, still with no pause over it. Then a day run out by its
## clock and a won day: each raises the summary in the call that ends it, with no beat.
func _check_a_lost_day_holds_its_beat_before_the_summary(t: TestRunner, main: Boot.MainScript) -> void:
	var tree: SceneTree = t.get_tree()
	var window := main.get_node("ReturnWindow") as ReturnWindow
	var pause := _one(main, "PauseScreen") as PauseScreen
	var summary := _one(main, "DaySummary") as DaySummaryScript
	var day := _one(main, "DayController") as DayController
	t.check(day.is_running() and not summary.is_showing(), "a day is being walked")
	EventBus.hard_fail_triggered.emit("car_strike")
	var hold := _running_beat(main)
	t.check(hold != null and tree.paused and not summary.is_showing(),
			"a lost day stops the world on a beat, with no summary yet")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(), "losing focus inside the beat opens no pause over it")
	var limit := ceili((LossHold.EASE_SECONDS + LossHold.HOLD_SECONDS) * Engine.physics_ticks_per_second
			* 2.0)
	var frames := 0
	while not summary.is_showing() and frames < limit:
		await tree.physics_frame
		frames += 1
	t.check(summary.is_showing() and _running_beat(main) == null,
			"the beat runs out on its own and the summary comes up (%d frames)" % frames)
	t.check(not pause.is_open(), "with no pause over it")
	t.get_viewport().set_disable_input(false)
	await _continue_the_summary(t, main)
	day = _one(main, "DayController") as DayController
	t.check(day.is_running() and not summary.is_showing(), "its continue walks the day again")

	await _a_loss_holds_its_beat_whole(t, main, "a hard fail",
			func() -> void: EventBus.hard_fail_triggered.emit("car_strike"), true)
	await _a_loss_holds_its_beat_whole(t, main, "a crying day", func() -> void:
			(_one(main, "DayController") as DayController).day_finished.emit(
					GameEnums.DayResult.LOST_CRYING))
	await _a_loss_holds_its_beat_whole(t, main, "a day run out by its clock", func() -> void:
			var running: DayController = _one(main, "DayController")
			running.tick(running.seconds_left()))
	day = _one(main, "DayController") as DayController
	day.day_finished.emit(GameEnums.DayResult.WON)
	t.check(summary.is_showing() and _running_beat(main) == null,
			"a won day raises its summary at once, with no beat")
	t.check(_grey_behind(main) == null, "and the world behind a won day's screen keeps its colour")
	UI.push(main, _esc())
	t.check(pause.is_open(), "and Esc over a won day's screen opens the pause")
	UI.dismiss(pause)
	await _continue_the_summary(t, main)

## **Every lost day holds its beat whole, and nothing skips it**: `lose` ends the day; a tap and a
## key press land in the beat's first moment (as a player steering to the last instant sends them),
## another well into its hold, Esc once, and the summary is still not up until the beat's length has
## passed; the sentence the beat shows is the summary's own title. The summary then comes up, and its
## continue answers.
func _a_loss_holds_its_beat_whole(t: TestRunner, main: Boot.MainScript, what: String,
		lose: Callable, has_a_cause := false) -> void:
	var tree: SceneTree = t.get_tree()
	var summary := _one(main, "DaySummary") as DaySummaryScript
	var pause := _one(main, "PauseScreen") as PauseScreen
	var day := _one(main, "DayController") as DayController
	t.check(day.is_running() and not summary.is_showing(), "%s: a day is being walked" % what)
	lose.call()
	var hold := _running_beat(main)
	t.check(hold != null and not summary.is_showing(),
			"%s: stops the world on a beat with no summary yet" % what)
	var reason := hold.find_child("LossReason", false, false) as LossReason if hold else null
	t.check(reason != null and _said(reason) != "", "%s: with its reason to be put up" % what)
	var sentence := _said(reason) if reason else ""
	var echoed := (reason.find_child("Sentence", false, false) as Label).get_global_rect() if reason \
			else Rect2()
	UI.push(main, UI.touch_at(Vector2(100.0, 100.0), true))
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.pressed = true
	UI.push(main, key)
	var ticks := float(Engine.physics_ticks_per_second)
	var total := int(ceil((LossHold.STILL_SECONDS + LossHold.EASE_SECONDS + LossHold.HOLD_SECONDS) * ticks))
	for _frame in total / 2:
		await tree.physics_frame
	UI.push(main, _esc())
	UI.push(main, UI.touch_at(Vector2(300.0, 200.0), true))
	for _frame in total / 2 - 8:
		await tree.physics_frame
	t.check(_running_beat(main) != null and not summary.is_showing() and not pause.is_open(),
			"%s: taps, a key and Esc leave the beat running to its end, the summary down, no pause" % what)
	t.check(reason != null and reason.visible, "%s: and its reason is up through the hold" % what)
	if not has_a_cause:
		# No one thing is framed: her thought bubble's cloud stands clear of the sentence.
		var camera := hold.find_child("LossCamera", false, false) as Camera2D
		var her := Boot.player(main).global_position
		var on_screen := main.get_viewport_rect().size * 0.5 + (her - camera.global_position) * camera.zoom.x
		var cloud := Rect2(on_screen + ThoughtBubble.CLOUD.position * camera.zoom.x,
				ThoughtBubble.CLOUD.size * camera.zoom.x)
		t.check(not cloud.intersects(echoed),
				"%s: her thought bubble (%s) stands clear of the sentence (%s)" % [what, cloud, echoed])
	var frames := 0
	while not summary.is_showing() and frames < 60:
		await tree.physics_frame
		frames += 1
	t.check(summary.is_showing() and _running_beat(main) == null,
			"%s: the summary comes up when the beat has run its length (%d frames)" % [what, frames])
	var title: Label = summary.get_node("Root/Center/Lines/Title")
	await tree.physics_frame
	await tree.physics_frame
	var shown := title.get_global_rect()
	t.check(absf(shown.position.y - echoed.position.y) <= 1.5
			and absf(shown.get_center().x - echoed.get_center().x) <= 1.5
			and absf(shown.size.x - echoed.size.x) <= 1.5,
			"%s: and it stood where the screen puts it, so the words do not move (beat %s, screen %s)"
			% [what, echoed, shown])
	var grey := _grey_behind(main)
	var edge := main.get_node(^"DangerEdge") as CanvasLayer
	t.check(grey != null and _drained_share(grey) == 1.0 and _vignette_share(grey) == 0.0,
			"%s: the world stays grey behind the screen, without the beat's vignette" % what)
	t.check(not edge.visible, "%s: with the screen-edge badges still down" % what)
	t.check(sentence != "" and title.text == sentence,
			"%s: the reason the beat showed is the screen's own words ('%s')" % [what, sentence])
	UI.push(main, _esc())
	t.check(t.get_viewport().is_input_handled() and not pause.is_open() and summary.is_showing(),
			"%s: Esc over the lost day's screen is taken and opens no pause" % what)
	if pause.is_open():
		UI.dismiss(pause)
	await _continue_the_summary(t, main)
	t.check(_grey_behind(main) == null and edge.visible,
			"%s: its continue gives the colour and the badges back" % what)

## The grey `main` keeps behind a loss's screen, or null: its own child, the beat's being its hold's.
static func _grey_behind(main: Node) -> LossDrain:
	return main.get_node_or_null(^"LossDrain") as LossDrain

static func _drained_share(grey: LossDrain) -> float:
	var material := (grey.get_node(^"Cover") as ColorRect).material as ShaderMaterial
	return float(material.get_shader_parameter(LossDrain.DRAINED))

static func _vignette_share(grey: LossDrain) -> float:
	var material := (grey.get_node(^"Cover") as ColorRect).material as ShaderMaterial
	var share: Variant = material.get_shader_parameter(LossDrain.VIGNETTE)
	return 0.0 if share == null else float(share)

## The Esc key going down, as the `pause` action is bound to it (by its physical key).
func _esc() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	return key

## The day begun, its day 14 set up as `kept_the_last_night` and `hard` say, and the day's end
## announced by the day itself: the day's signal, as its clock or its goal would send it.
func _end_day_fourteen(main: Boot.MainScript, run: RunState, hard: bool, sabotage_done: bool) -> void:
	run.facts().set_escape_section(DaySpec.Section.NONE)
	run.start_run(SEED)
	if hard:
		run.calendar().choose_mode(true)
	run.header().set_day(Tuning.RUN_LENGTH_DAYS)
	run.resistance().set_progress(Tuning.RESISTANCE_GOAL)
	GivenRun.sabotage(run, sabotage_done)
	# Below the cap (`Tuning.STARTING_NERVES`, 5) so a missing or doubled
	# `run.calendar().regain_a_nerve()` call in the hand-over branch would show up as a wrong
	# count rather than being masked by the cap `run.start_run()` already sets `nerves` to.
	run.header().set_nerves(3)
	(_one(main, "DayController") as DayController).day_finished.emit(GameEnums.DayResult.WON)

## **The last day ends by handing over, not by ending the run.** *(PLAYTEST-113: "the escape the
## building starts when the player has completed all tasks by the end of day 14".)* The escape is
## the good ending played rather than announced, so a won day 14 with every task complete must
## leave the run exactly where it is — no `ending`, no cleared save, day 14 still — and only
## record which section the run is now in. A run whose ending were set here could write no save at
## all (`GameSave.write()` refuses one), and the section checkpoints would have nothing to
## come back to.
##
## Driven through the day's own end signal on the booted game against its real city, day and
## summary, because the thing that has to hold is an *omission* — that
## `run.calendar().finish_day()` is not called — and an omission is only visible where the call
## would have been.
func _check_a_won_day_fourteen_hands_over(t: TestRunner, main: Boot.MainScript, calls: Calls, run: RunState) -> void:
	var reloads_before := calls.reloads.size()
	_end_day_fourteen(main, run, false, true)
	t.check(run.header().ending() == GameEnums.Ending.NONE,
			"a won day 14 with every task complete does not end the run")
	t.check(run.facts().escape_section() == DaySpec.Section.BUILDING,
			"it puts the run in the building, which is where the escape starts")
	t.check(run.header().day() == Tuning.RUN_LENGTH_DAYS, "and leaves the calendar alone")
	var summary := _one(main, "DaySummary") as DaySummaryScript
	t.check(calls.reloads.size() == reloads_before, "nothing has reloaded yet")
	await UI.frames(t)
	UI.push(summary, UI.touch_at(UI.centre(UI.button(summary, "Continue")), true))
	await UI.frames(t)
	t.check(calls.reloads.size() == reloads_before + 1,
			"so its continue reloads into the escape rather than ending the run")
	t.check(run.header().nerves() == 4,
			"day 14's win still gives a nerve back, and exactly once, through the direct call")

	# The same hand-over in a hard run gives nothing back.
	_end_day_fourteen(main, run, true, true)
	t.check(run.facts().escape_section() == DaySpec.Section.BUILDING,
			"a hard run's day 14 also hands over to the escape")
	t.check(run.header().nerves() == 3, "and its win gives a hard run no nerve back")

	# The other side of the same day: the legwork done and the last night skipped is still the
	# neutral ending it has always been, and must not reach the escape.
	run.facts().set_escape_section(DaySpec.Section.NONE)
	_end_day_fourteen(main, run, false, false)
	t.check(run.header().ending() == GameEnums.Ending.NEUTRAL,
			"a won day 14 without the last night still ends the run on the neutral ending")
	t.check(run.facts().escape_section() == DaySpec.Section.NONE, "and never reaches the escape")
	t.check(run.header().nerves() == 4,
			"and this path's win gains a nerve too, through the ordinary calendar's finish_day()")

## **Caught only by asking the connection, not by pressing the button.** The day summary's own
## restart button held, filled its bar, fired `restart_requested`, and reached nobody — a green
## `check.sh` and a green suite both passed the whole time, because both screens' *own* tests only
## ever check that they emit the signal, never that anything downstream is listening. The neutral
## ending day 14 just put on screen gets each screen's output signal emitted, and the reload and
## the quit it would take are counted: each reaches the one thing that means it.
func _check_the_summary_and_pause_restart_signals_are_both_connected(t: TestRunner, main: Boot.MainScript,
		calls: Calls, run: RunState) -> void:
	var summary := _one(main, "DaySummary") as DaySummaryScript
	var pause := _one(main, "PauseScreen") as PauseScreen
	var reloads := calls.reloads.size()
	t.check(summary.is_showing(), "the run's end is on screen")
	# The neutral day's own screen says the run is over; its continue puts the ending itself up.
	UI.push(summary, UI.touch_at(UI.centre(UI.button(summary, "Continue")), true))
	await UI.frames(t)
	t.check(summary.is_showing(), "and its continue shows the ending")
	t.check(_grey_behind(main) == null, "a won run's ending stands over colour")
	UI.push(main, _esc())
	t.check(pause.is_open(), "Esc over a won run's ending opens the pause")
	UI.dismiss(pause)
	summary.show_summary(SummaryModel.ending(run, GameEnums.Ending.BAD), RunFlow.Mode.ENDING)
	var grey := _grey_behind(main)
	t.check(grey != null and _drained_share(grey) == 1.0, "GAME OVER stands over a grey world")
	var dim := summary.get_node(^"Root/Dim") as ColorRect
	var over_a_loss := dim.color.a
	summary.show_summary(SummaryModel.ending(run, GameEnums.Ending.NEUTRAL), RunFlow.Mode.ENDING)
	var over_a_won_ending := dim.color.a
	summary.show_summary(SummaryModel.day_over(run, UI.ended(GameEnums.DayResult.WON)),
			RunFlow.Mode.DAY_OVER)
	var over_a_won_day := dim.color.a
	summary.show_summary(SummaryModel.day_over(run, UI.ended(GameEnums.DayResult.LOST_TIMEOUT)),
			RunFlow.Mode.DAY_OVER)
	t.check(dim.color.a < over_a_won_day and over_a_loss < over_a_won_ending,
			"a loss's screen lets more of the world through than a won one")
	summary.show_summary(SummaryModel.ending(run, GameEnums.Ending.BAD), RunFlow.Mode.ENDING)
	t.check(main.get_children().filter(func(node: Node) -> bool: return node is LossDrain).size() == 1,
			"and a second loss's screen over the first adds no second grey")
	summary.show_summary(SummaryModel.ending(run, GameEnums.Ending.NEUTRAL), RunFlow.Mode.ENDING)
	t.check(_grey_behind(main) == null, "a screen that tells of no loss put over it gives the colour back")
	summary.show_summary(SummaryModel.ending(run, GameEnums.Ending.BAD), RunFlow.Mode.ENDING)
	UI.push(main, _esc())
	t.check(t.get_viewport().is_input_handled() and not pause.is_open() and summary.is_showing(),
			"and over GAME OVER it is taken and opens no pause")
	if pause.is_open():
		UI.dismiss(pause)

	# Nothing of the walk counts behind the ending, with the tree running (the walk's tick,
	# `_check_play_seconds_only_advance_while_the_world_moves`).
	run.header().set_play_ticks(0)
	main.get_tree().paused = false
	for i in 3:
		await main.get_tree().physics_frame
	t.check(run.header().play_ticks() == 0, "the ending screen adds no tick, with the tree running")

	summary.continued.emit(RunFlow.Mode.ENDING)
	t.check(calls.reloads.size() == reloads + 1,
			"continuing from the summary still reaches the run loop, and an ended run starts over")
	for i in 3:
		await main.get_tree().physics_frame
	t.check(run.header().play_ticks() == 0, "a scene on its way out adds no tick either")
	summary.restart_requested.emit()
	t.check(calls.reloads.size() == reloads + 2,
			"the day summary's own restart button reaches the restart")
	pause.restart_requested.emit()
	t.check(calls.reloads.size() == reloads + 3,
			"and so does the pause screen's — the one that already worked")
	t.check(calls.quits.is_empty(), "no quit has been asked yet")
	pause.quit_requested.emit()
	t.check(calls.quits.size() == 1, "and the pause screen's quit still reaches somewhere")

# ------------------------------------------------------------------- the ground painted ---

func _ground_of(city: City) -> SceneryGround:
	return city.get_node("Ground") as SceneryGround

## The player's camera has no limits, so at each map corner the view is centered on her, the
## look-ahead is added toward the corner, and the ground has to be painted under all of it through
## the view-driven residency. Every corner's view reaches past the map (a check says so), so it is the ground outside
## it that is asked for. The view is led as far as a run may ask for, 491 px past the map to the sides, which is past
## the framed band of a block's longer side (`CityMap.outside_depth()`, 384 px): what lies out there is painted for
## whatever view asks, and the band frames only the cameras that show the whole city.
##
## Computed rather than driven through a real windowed `Camera2D`: engine-internal smoothing runs
## once a frame through the rendering server, which nothing in this synchronous headless suite
## steps. The check reads the actual static ground cells plus the independently drawn
## south-water cells rather than re-deriving what should be there.
func _test_the_unclamped_view_at_every_corner_is_painted(t: TestRunner) -> void:
	var run := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(SEED))
	var ground := _ground_of(city)

	var half := Tuning.VIEW_HALF_EXTENT
	var size := city.map().world_size()
	var corners := {
		"nw": Vector2(0.0, 0.0), "ne": Vector2(size.x, 0.0),
		"sw": Vector2(0.0, size.y), "se": Vector2(size.x, size.y),
	}
	var past_the_map := 0
	for name: String in corners:
		var toward: Vector2 = corners[name]
		var glance := Vector2(
				Stroller.longest_lead_for(Vector2.RIGHT if toward.x > size.x * 0.5 else Vector2.LEFT).x,
				Stroller.longest_lead_for(Vector2.DOWN if toward.y > size.y * 0.5 else Vector2.UP).y)
		var window := Rect2(toward + glance - half, half * 2.0)
		if not Rect2(Vector2.ZERO, size).encloses(window):
			past_the_map += 1
		city.prepare_scenery_in(window)
		var lo := city.map().world_to_tile(window.position)
		var hi := city.map().world_to_tile(window.end - Vector2.ONE)
		var unpainted := 0
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var cell := Vector2i(x, y)
				if GroundCells.source_id(ground, cell) < 0 and not GroundWater.at(ground, cell):
					unpainted += 1
		t.check(unpainted == 0,
				"corner %s: every cell the window can show is painted (%d unpainted of %d)"
				% [name, unpainted, (hi.x - lo.x + 1) * (hi.y - lo.y + 1)])

	t.check(past_the_map == corners.size(),
			"every corner's view reaches past the map, so the check is not vacuous (%d of %d)" % [past_the_map, corners.size()])
	city.free()

## The trailer overview grows the finite city by one authored landscape margin. Its added east and
## west columns are forest, while the north and south bands own their corners and the bridge's
## road carries on to any depth.
func _test_the_overview_is_landscape_to_every_edge(t: TestRunner) -> void:
	var run := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(SEED))

	var whole := Rect2i(Vector2i.ZERO, city.map().size_in_tiles())
	var bounds := city.map().tile_rect_to_world(whole).grow(512.0)
	var viewport := Vector2(
			ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
	# The zoom that fits all of the bounds in the window, as `ZoomOutCamera` ends its pull back on.
	var zoom := minf(viewport.x / bounds.size.x, viewport.y / bounds.size.y)
	var size := viewport / zoom
	var view := Rect2(bounds.get_center() - size / 2.0, size)
	var lo := city.map().world_to_tile(view.position)
	var hi := city.map().world_to_tile(view.end - Vector2.ONE)
	var middle_y := city.map().size_in_tiles().y / 2
	var south_spine_x := (city.map().main_road_corridor() * Lattices.up().period()
			+ Lattices.game().sidewalk())
	var keys := _ground_of(city).keys_in(view)

	t.check(keys.has(SceneryGround.key_for(lo)) and keys.has(SceneryGround.key_for(hi)),
			"overview residency covers both far landscape corners")
	t.check(city.scenery_ground_source(Vector2i(lo.x, middle_y)) == GroundTiles.FOREST \
			and city.scenery_ground_source(Vector2i(hi.x, middle_y)) == GroundTiles.FOREST,
			"overview's wide east and west columns remain forest")
	t.check(city.scenery_ground_source(lo) == GroundTiles.MOUNTAIN \
			and city.scenery_ground_source(Vector2i(hi.x, lo.y)) == GroundTiles.MOUNTAIN,
			"north owns both overview corners as mountain")
	t.check(city.scenery_ground_source(Vector2i(lo.x, hi.y)) == GroundTiles.WATER \
			and city.scenery_ground_source(hi) == GroundTiles.WATER,
			"south owns both overview corners as water")
	for depth: int in [city.map().outside_depth(), city.map().outside_depth() * 4]:
		t.check(city.scenery_ground_source(Vector2i(south_spine_x,
				city.map().size_in_tiles().y + depth)) != GroundTiles.WATER,
				"the southern bridge's road carries on %d tiles out, to the edge of any view" % depth)
	t.check(city.scenery_ground_source(Vector2i(south_spine_x - 2,
			city.map().size_in_tiles().y + city.map().outside_depth() * 4)) == GroundTiles.WATER,
			"the water either side of the bridge goes on too")

	city.free()

# ------------------------------------------------------------- focus pause ---

## `--no-focus-pause` is parsed from the command line and the page's query into the run's
## configuration, which is what `main` reads.
func _test_no_focus_pause_from_args(t: TestRunner) -> void:
	t.check(not _config([]).skips_the_focus_pause(),
			"no command-line modifier leaves focus loss pausing the game")
	t.check(_config(["--no-focus-pause"]).skips_the_focus_pause(),
			"--no-focus-pause turns it off directly")
	t.check(_config(["--screenshot", "out.png"]).skips_the_focus_pause(),
			"--screenshot implies it without being told to, since a rig's window opens unfocused")
	t.check(not _config(["--seed", "1"]).skips_the_focus_pause(),
			"an unrelated flag does not imply it")

func _test_no_focus_pause_from_query(t: TestRunner) -> void:
	t.check(not _config([], true, "").skips_the_focus_pause(),
			"an absent URL parameter leaves focus loss pausing the game")
	t.check(not _config([], true, "?nofocuspause=0").skips_the_focus_pause(),
			"nofocuspause=0 leaves it pausing")
	t.check(_config([], true, "?nofocuspause=1").skips_the_focus_pause(),
			"?nofocuspause=1 turns it off")
	t.check(_config([], true, "?seed=1&nofocuspause=1&day=2").skips_the_focus_pause(),
			"the parameter is found among other URL parameters")

# ---------------------------------------------------------------------- the return window ---

## A return window on the suite's viewport, measured on `clock`, in the tree.
func _window(t: TestRunner, clock: UI.FakeClock, no_focus_pause := false, rig := false) -> ReturnWindow:
	var window := ReturnWindow.new()
	window.use_clock(clock.read)
	# As under `main`, which runs always: the pause screen's pause does not stop its frames.
	window.process_mode = Node.PROCESS_MODE_ALWAYS
	t.add_child(window)
	window.setup(t.get_viewport(), no_focus_pause, rig)
	return window

## A full frame of the tree runs, so a window in it reads its clock and ends once its time
## is past.
func _a_frame_passes(t: TestRunner) -> void:
	await t.get_tree().process_frame
	await t.get_tree().process_frame

func _press_accept(t: TestRunner) -> void:
	var press := InputEventAction.new()
	press.action = &"ui_accept"
	press.pressed = true
	t.get_viewport().push_input(press)

## Inbox #534: for `ReturnWindow.IGNORED_MSEC` after `FOCUS_IN` or `RESUMED` the viewport delivers
## nothing, so the press that brings the page back cannot resume the pause screen or start the day
## brief. Real events are pushed through the suite's own viewport; the window is measured on a clock
## moved past its end rather than waited out.
func _test_return_ignores_input_for_half_a_second(t: TestRunner) -> void:
	var run := RunState.new()
	run.start_run(SEED)
	for what: int in [Node.NOTIFICATION_APPLICATION_FOCUS_IN, Node.NOTIFICATION_APPLICATION_RESUMED]:
		var clock := UI.FakeClock.new()
		var window := _window(t, clock)
		var pause: PauseScreen = PAUSE_SCREEN_SCENE.instantiate()
		pause.use_run(run)
		t.add_child(pause)
		var summary: DaySummaryScript = DAY_SUMMARY_SCENE.instantiate()
		t.add_child(summary)
		var paused_before: bool = t.get_tree().paused
		# The pause screen.
		pause.open()
		window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		window.notification(what)
		t.check(t.get_viewport().is_input_disabled(), "a return switches the viewport's input off")
		_press_accept(t)
		t.check(pause.is_open(), "a press inside the window does not resume the pause (%d)" % what)
		clock.now = float(ReturnWindow.IGNORED_MSEC) + 1.0
		await _a_frame_passes(t)
		t.check(not t.get_viewport().is_input_disabled(), "the window's end switches it back on")
		_press_accept(t)
		t.check(not pause.is_open(), "the same press after the window resumes")
		# The day brief.
		var starts := [0]
		summary.continued.connect(func(_raised_in: int) -> void: starts[0] += 1)
		summary.show_summary(SummaryModel.brief_for(run), RunFlow.Mode.BRIEF)
		window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		window.notification(what)
		_press_accept(t)
		t.check(starts[0] == 0, "a press inside the window does not start the day from the brief")
		clock.now += float(ReturnWindow.IGNORED_MSEC) + 1.0
		await _a_frame_passes(t)
		_press_accept(t)
		t.check(starts[0] == 1, "the same press after the window starts it")
		t.get_viewport().set_disable_input(false)
		t.get_tree().paused = paused_before
		summary.free()
		pause.free()
		window.free()
		await t.get_tree().process_frame

## Nothing can leave input off. A second trigger (the web's page events beside the engine's own)
## moves nothing; a frame landing inside the window leaves it running and a later frame still puts
## input back, read off the clock each frame; and a scene reload inside the window (leaving the
## tree) puts it back at once, because the root viewport outlives the scene.
func _test_return_window_always_ends(t: TestRunner) -> void:
	var clock := UI.FakeClock.new()
	var window := _window(t, clock)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	window.on_web_event("focus", "visible")
	await _a_frame_passes(t)
	t.check(t.get_viewport().is_input_disabled(), "a frame inside the window leaves it running")
	clock.now = float(ReturnWindow.IGNORED_MSEC) + 1.0
	await _a_frame_passes(t)
	t.check(not t.get_viewport().is_input_disabled(), "the first frame after it puts input back")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	t.check(t.get_viewport().is_input_disabled(), "a second return after a departure arms again")
	t.remove_child(window)
	t.check(not t.get_viewport().is_input_disabled(),
			"a scene reload inside the window does not leave the new scene deaf")
	window.free()

## The window opens on a return, not on the first focus at load: a focus-in with no loss before it
## does not arm (the v0.25.0 browser check's Space arrived inside it and was dropped), a loss then a
## focus-in does, and the web's `blur`/`visibilitychange`/`focus` decide the same way.
func _test_return_window_needs_a_departure(t: TestRunner) -> void:
	var clock := UI.FakeClock.new()
	var window := _window(t, clock)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	t.check(not t.get_viewport().is_input_disabled(),
			"a focus-in with no loss before it (the page's own focus at load) does not arm")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	t.check(t.get_viewport().is_input_disabled(), "a loss then a focus-in arms")
	clock.now += float(ReturnWindow.IGNORED_MSEC) + 1.0
	await _a_frame_passes(t)
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	t.check(not t.get_viewport().is_input_disabled(), "the departure is spent: a second focus-in does not arm")
	# The web path.
	window.on_web_event("focus", "visible")
	t.check(not t.get_viewport().is_input_disabled(), "web: a focus with no blur before it does not arm")
	window.on_web_event("blur", "visible")
	window.on_web_event("focus", "visible")
	t.check(t.get_viewport().is_input_disabled(), "web: a blur then a focus arms")
	clock.now += float(ReturnWindow.IGNORED_MSEC) + 1.0
	await _a_frame_passes(t)
	window.on_web_event("visibilitychange", "hidden")
	t.check(not t.get_viewport().is_input_disabled(), "web: the page going hidden does not arm")
	window.on_web_event("visibilitychange", "visible")
	t.check(t.get_viewport().is_input_disabled(), "web: hidden then visible arms")
	t.get_viewport().set_disable_input(false)
	window.free()

## A rig (`--no-focus-pause`, `--screenshot`) is never slowed by the window.
func _test_return_window_is_off_under_the_override(t: TestRunner) -> void:
	var clock := UI.FakeClock.new()
	var override := _window(t, clock, true, false)
	override.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	override.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	t.check(not t.get_viewport().is_input_disabled(),
			"under the override a return does not start the window")
	override.free()
	var rig := _window(t, clock, false, true)
	rig.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	rig.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	t.check(not t.get_viewport().is_input_disabled(), "nor does a rig run (--walk, --press ...)")
	rig.free()

# ------------------------------------------------------------------ a rig's own lockdown ---
## M195: the rig list, through the run's configuration — the same place `RigLock` and `main` read it.
## This is also the exact set `RigLock._input()`'s own gate (`shuts_out_real_input()`) and `RigLock.setup()`'s
## window-flag/`InputMap`-erasure both key off, so a case proven here holds for all three without a
## live window to check them against.
func _test_is_rig_from_args(t: TestRunner) -> void:
	t.check(not _config([]).runs_as_a_rig(), "no flags at all is a person, not a rig")
	t.check(not _config(["--seed", "1", "--day", "9"]).runs_as_a_rig(),
			"flags that only choose what she is looking at do not make it a rig")
	for flag: String in ["--screenshot", "--walk", "--flee", "--press", "--tap", "--route"]:
		t.check(_config([flag, "x"]).runs_as_a_rig(), "%s alone marks the run a rig" % flag)
	t.check(_config(["--seed", "1", "--walk", "north"]).runs_as_a_rig(),
			"a rig flag among others still counts")

## `rig_quit_seconds_from(after, day_length)` — the pure formula both `RigLock._process()`'s own
## timer and `tools/lib_dev_flags.sh`'s `rig_kill_after_seconds()` are built on (that one mirrors
## this exact arithmetic against the same `RIG_QUIT_SECONDS` marker block this file's constants
## come from — see `tests/test_cli_help.sh` for the shell side).
func _test_rig_quit_seconds_from(t: TestRunner) -> void:
	var margin := DevFlags.RIG_QUIT_MARGIN_SECONDS
	var ceiling := DevFlags.RIG_QUIT_CEILING_SECONDS
	t.check(is_equal_approx(DevFlags.rig_quit_seconds_from(25.0, 210.0), 25.0 + margin),
			"an --after value is the script length the margin is added to")
	t.check(is_equal_approx(DevFlags.rig_quit_seconds_from(-1.0, 210.0), 210.0 + margin),
			"no --after falls back to the day's own length")
	t.check(is_equal_approx(DevFlags.rig_quit_seconds_from(-1.0, 0.0), margin),
			"a day with no length still gets at least the margin, never less")
	t.check(is_equal_approx(DevFlags.rig_quit_seconds_from(-1.0, 5.0), 5.0 + margin),
			"and a very short day the margin on top of it")
	t.check(is_equal_approx(DevFlags.rig_quit_seconds_from(5000.0, 210.0), ceiling),
			"an outsized --after is clamped to the fixed ceiling rather than honoured outright")
	t.check(ceiling > 210.0 + margin,
			"the ceiling comfortably fits a whole ordinary day plus its own margin")


## The words a `LossReason` puts up, read off its label.
func _said(reason: LossReason) -> String:
	return (reason.find_child("Sentence", false, false) as Label).text
