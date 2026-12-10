class_name SunnyTapirSightTwo
extends RefCounted
## Measurement probe for the design tutorial-noise-bubbles (sunny-tapir's build 2, the thoughts that go up on
## sight). Not a suite: it prints rather than asserts, so it lives under `tests/probes/`, where the runner never
## discovers it, and runs only by name:
##
##     tools/test.sh probes/sunny_tapir_sight_two.gd
##
## It walks day 1's and day 2's tutorial route on the six seeds the plan's earlier probes walked
## (`tests/probes/curly_puffin_sight.gd`), bare and then with the crowd and its cars stepped beside the events,
## **with the real thought-bubble watchers of the city** (`SimulationBuilder`'s, in the order they win in) **driven by the real
## `HintWatch`** over a bubble that draws nothing, so what is printed is what the game would show: the same
## classes, the same ledger, the same second and fade. **The view's focus is told where the camera looks each tick,
## as the game tells it**: the dog walker's siting depends on it.
##
## Prints, per walk and in order, one line per moment of a bubble, the seconds being the walk's:
##
## - `UP`: the bubble goes up: its hint, its case and the thing's row, how far the thing stands from her.
## - `OBSOLETE`: the bubble's second begins (she does what it asks, or the thing is behind her).
## - `DOWN`: the bubble comes down, however it does.
## - `GIVEN_BACK`: a show is given back (replaced, or taken down before she could read it).
## - `SIGHT`: a thing's first sight, as a look of the probe's own sorts it: its case and row and how far it stands.
## - `VAN`: a delivery or repair van within ten tiles of her, each change of what the cross-the-street thought sees of it:
##   the tile she stands on and its `pavement_inward` (zero is a junction's corner square, which counts as already
##   crossing), whether the van is in her view, and whether a cross-the-street watcher of its own, asked each tick
##   beside the real ones, would ask: the arrival at the near side of the vans' street.
## - `SHOWS`: the walk's bubbles in turn, `hint/case/row` each with its up second and its stand.
##
## **Build 3's part, on top of that**: the real `HudLines` is fed what the HUD is (every report of the bubble, every
## frame, the walking lesson on day 1) and the rims are the halo's own selection (`ExcitementHalo._select_sources()`
## over the events' sources and, with the crowd, the crowd's), each source handed what lands on her as the baby
## hands it (`accumulate_landed()`, awake, her walking decay at its nominal rate), so a rim's strength is the one the
## game draws. Day 1 is walked three ways a seed (`Mode`): the route's line; the crossing walk (she crosses at the
## junction's crosswalk when the dog walker's thought goes up, walks the far sidewalk of his street and rejoins the
## line); and the crossing walk with a pass of the man shouting on the far side. Per walk it prints:
##
## - `GLOW`: when the glow's line goes up, about which thing and case, which text, how long her words had stood and
##   whether the two seconds or the thought's being obsolete released them, the seconds of rim drawn under its
##   three seconds, and the rim's strength (the share of full) at its first frame; `GLOWEND` when it ends.
## - `WANTED`: a thought that goes up while the glow's line stands, and whether it took the line.
## - `RIM`: each thing's rim, the first and last second it is drawn and its seconds in all (the dog walker's and the
##   man shouting's), and the seconds the dog walker's rim is drawn while she stands on a crosswalk.
## - `TEXT`: the longest unbroken stretch of text, the frames that held two texts, and the gap between the glow's
##   end and the way-to-the-park thought's going up.
## - `HELD` (once per walk's kind): the glow's line on every seed, never about a *not that way* or a harmless thing,
##   with at least a second of rim drawn under it.
##
## Compare with the plan's section 6 (`docs/evidence/sunny-tapir-glow-plans-2026-12-07/plan-final.md`) and the glow-line amendment's
## table of where the line lands.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const Rig := preload("res://tests/tutorial_walk_rig.gd")
const STEP := 0.1
const SEEDS: Array[int] = [4400, 5152, 71717, 4431, 5165, 71808]
## How the walk of day 1 goes: the route's line all the way; crossing at the dog walker's crosswalk and rejoining the
## line; and that crossing walk with the man shouting passed on the far side of his street.
enum Mode { LINE, CROSSING, CROSSING_AND_FAR_FROM_HIM }

## Her as the game's bubble watch asks her: where she is, the way she walks, and nothing alerting her.
class _Walker extends Stroller:
	## Overrides Stroller.facing_direction.
	func facing_direction() -> Vector2:
		return velocity.normalized() if velocity != Vector2.ZERO else Vector2.DOWN

	## She steers where she walks.
	##
	## Overrides Stroller.steering_direction.
	func steering_direction() -> Vector2:
		return velocity.normalized()

	## Overrides Stroller.alert_level.
	func alert_level() -> Stroller.Alert:
		return Stroller.Alert.NONE

## A bubble that draws nothing.
class _Bubble extends ThoughtBubble:
	## Overrides ThoughtBubble._enter_tree.
	func _enter_tree() -> void:
		pass

	## Overrides ThoughtBubble._exit_tree.
	func _exit_tree() -> void:
		pass

	## Overrides ThoughtBubble.fade_to.
	func fade_to(_share: float) -> void:
		pass

	## Overrides ThoughtBubble.put_up.
	func put_up(_picture: HintPicture, _beside: HintSign) -> void:
		pass

	## Overrides ThoughtBubble.take_down.
	func take_down() -> void:
		pass

## Pictures that are one dummy for every hint.
class _Pictures extends HintPictures:
	func _init() -> void:
		super(null)

	## Overrides HintPictures.of.
	func of(_kind: HintKind.Kind, _subject: Array[StringName], _tints: Array[Color] = [],
			_direction := Vector2i.ZERO) -> HintPicture:
		return HintPicture.new(Vector2.ONE)

## Signs that are one dummy for every hint.
class _Signs extends HintSigns:
	## Overrides HintSigns.of.
	func of(_kind: HintKind.Kind, direction := Vector2i.ZERO) -> HintSign:
		return HintSign.new(&"ui/hint_sign_noise", direction)

func run(t: TestRunner) -> void:
	for crowd: bool in [false, true]:
		for day: int in [1, 2]:
			var modes: Array[Mode] = [Mode.LINE]
			if day == 1:
				modes = [Mode.LINE, Mode.CROSSING, Mode.CROSSING_AND_FAR_FROM_HIM]
			for mode in modes:
				var results: Array[Dictionary] = []
				for seed_value in SEEDS:
					results.append(Walk.new(t, seed_value, day, crowd, mode).walk())
				_say_what_held(day, crowd, mode, results)
	t.check(true, "a probe asserts nothing")

## What the walks of one kind held, as the amendment's section 10 states it.
static func _say_what_held(day: int, crowd: bool, mode: Mode, results: Array[Dictionary]) -> void:
	var said := 0
	var wrong_thing := 0
	var short_rim := 0
	var two := 0
	for result in results:
		if result.get("glow", false):
			said += 1
			if result.get("glow_case", "") in ["not_that_way", "fine_far", "fine_room", "fine_quiet", ""]:
				wrong_thing += 1
			if float(result.get("glow_rim", 0.0)) < 1.0:
				short_rim += 1
		two += int(result.get("two_texts", 0))
	print(("HELD day %d [%s] %s: glow's line on %d of %d seeds; about a not-that-way or harmless thing on %d; "
			+ "under 1.0 s of rim under it on %d; frames with two texts %d") % [day, "crowd" if crowd else "bare",
			Mode.keys()[mode], said, results.size(), wrong_thing, short_rim, two])

static func _rng(seed_value: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("noisewalk:%d:%s" % [seed_value, stream])
	return rng

class Walk:
	extends RefCounted
	var _t: TestRunner
	var _seed: int
	var _day: int
	var _crowd_on: bool
	var _mode: SunnyTapirSightTwo.Mode
	var _clock := 0.0
	var _lines: Array[String] = []
	var _shows: Array[String] = []
	var _standing := ""
	var _standing_from := 0.0
	var _player: _Walker
	var _events: EventManager
	var _crowd: Crowd
	var _map: CityMap
	var _cross: CrossStreetWatcher
	var _sights: SeenThings
	var _sighted := {}
	var _van_state := ""
	## Her way: the waypoints left to walk and the one she walks to.
	var _path: Array[Vector2] = []
	var _index := 0
	var _crossed_at_the_dog_walker := false
	var _passed_the_man_far := false
	## What the HUD holds, fed as it is: the real lines over the run's ledger.
	var _hud: HudLines
	var _ledger: HintLedger
	## The rims: which bodies' rims are drawn (instance id), each one's share of full strength, and the ticks it has
	## been drawn, the first and last second it was drawn.
	var _drawn := {}
	var _strength := {}
	var _rim_ticks := {}
	var _rim_first := {}
	var _rim_last := {}
	var _rim_on_a_crosswalk := {}
	var _decay_history: Array = []
	var _rows := {}
	## The standing thought, as the last report said: its hint, case, thing and the second it went up, and the second
	## it was obsolete, when it was.
	var _thought_hint := &""
	var _thought_case := &""
	var _thought_thing := 0
	var _thought_from := 0.0
	var _obsolete_at := -1.0
	var _words_on_the_line_for := 0.0
	## The glow's line: whether it stands, the second it went up and its report.
	var _glow_standing := false
	var _glow_was_up := false
	var _glow_from := 0.0
	var _glow_thing := 0
	var _glow_ticks_of_rim := 0
	var _glow_end := -1.0
	var _glow_report := {}
	var _park_up := -1.0
	var _two_texts := 0
	var _stretch_from := -1.0
	var _longest := 0.0
	var _longest_from := 0.0
	var _stretches: Array[String] = []
	## Where she stood every half second, for `WALKTRAIL`.
	var _trail: Array[Vector2] = []
	var _trail_every := 0.0

	func _init(t: TestRunner, seed_value: int, day: int, crowd: bool, mode: SunnyTapirSightTwo.Mode) -> void:
		_t = t
		_seed = seed_value
		_day = day
		_crowd_on = crowd
		_mode = mode

	func _tag() -> String:
		return "day %d seed %d [%s] %s" % [_day, _seed, "crowd" if _crowd_on else "bare",
				SunnyTapirSightTwo.Mode.keys()[_mode]]

	## Walks and answers what the amendment's checks read: `glow`, `glow_case`, `glow_rim` (seconds of rim drawn
	## under the line) and `two_texts`.
	func walk() -> Dictionary:
		var run := RunCity.started_run(2)
		var city: City = RunCity.new_city(SunnyTapirSightTwo.CITY_SCENE)
		_t.add_child(city)
		var map := CityGenerator.generate(_seed)
		RunCity.build(city, run, map)
		_map = city.map()
		var walks := TutorialWalks.on(city.map())
		var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
		var route := walks.route_for(DaySpec.TutorialWalk.FIRST if _day == 1 else DaySpec.TutorialWalk.SECOND)
		if first == null or route == null:
			print("BUBBLES %s: no route" % _tag())
			city.free()
			return {}
		if _day == 2:
			GivenRun.settled(run, 1, first.park_block())
		city.use_tutorial_walks(walks)
		var state := CityState.new()
		state.begin_day(city.map().plans_by_block(), _day)
		city.start_day(state, _day, SunnyTapirSightTwo._rng(_seed, "closures"))
		var consumed: Array[String] = []
		_events = RunCity.events(city)
		_events.start_day(DaySpec.for_day(_day), SunnyTapirSightTwo._rng(_seed, "events"), consumed)
		_crowd = RunCity.crowd(city)
		_path = SunnyTapirSightTwo.Rig._to_the_park(city, route)
		if _path.size() < 2:
			print("BUBBLES %s: no path" % _tag())
			city.free()
			return {}
		print("WALKSCRIPT %s: %s" % [_tag(), _script_along(city.map().doorstep_world_position(), _path)])
		_player = _Walker.new()
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		camera.enabled = false
		_player.add_child(camera)
		_t.add_child(_player)
		_player.set_physics_process(false)
		_events.use_player(_player)
		var focus := FakeViewFocus.new()
		_events.use_view_focus(focus)
		_player.global_position = city.map().doorstep_world_position()
		var builder := SimulationBuilder.new(Shipped.rows())
		_ledger = HintLedger.new()
		_hud = HudLines.new(_ledger)
		_hud.begin_day()
		if _day == 1:
			_hud.say(Texts.WALKING_LESSON % Texts.RUN_TAP, 7.0)
		var watch := HintWatch.new()
		watch.name = "HintWatch"
		watch.use_bus(EventBus)
		watch.equip(RunTrace.new(_on_trace))
		watch.setup(_ledger, builder._hint_watchers(city.map(), _events), SunnyTapirSightTwo._Pictures.new(),
				SunnyTapirSightTwo._Signs.new(), SunnyTapirSightTwo._Bubble.new())
		_t.add_child(watch)
		watch.set_physics_process(false)
		watch.use_player(_player)
		watch.begin_walk(route)
		_cross = CrossStreetWatcher.new(city.map(), _events, NearestCrossing.new(city.map()))
		_cross.begin_walk(route)
		_sights = SeenThings.new(_events, city.map(), NearestCrossing.new(city.map()),
				OpenStreet.new(city.map(), WayBack.new(city.map())))
		_sights.begin_walk(route)
		var up := _on_up
		var down := _on_down
		var leaving := _on_leaving
		var obsolete := _on_obsolete
		EventBus.thought_put_up.connect(up)
		EventBus.thought_taken_down.connect(down)
		EventBus.thought_leaving.connect(leaving)
		EventBus.thought_obsolete.connect(obsolete)
		var follow := SunnyTapirSightTwo.Rig.FollowCamera.new(camera, SunnyTapirSightTwo.Rig.AS_IN_PLAY,
				SunnyTapirSightTwo.Rig._smoothing_speed())
		var last_centre := [Vector2.INF]
		var last_travel := [0.0]
		var tick := func() -> void:
			var looked_from := Stroller.view_centre_of(_player)
			var travel: float = 0.0 if last_centre[0] == Vector2.INF else looked_from.distance_to(last_centre[0])
			last_centre[0] = looked_from
			var per_tick: float = travel / (SunnyTapirSightTwo.STEP * float(Engine.physics_ticks_per_second))
			focus.move_to(looked_from, VisibleView.margin_after(per_tick, per_tick - float(last_travel[0])))
			last_travel[0] = per_tick
			# As the game's tick does first (`EventManager._tick_the_events()`): the finished are retired and
			# what repeats comes back, so no finished thing's ledger stays in the total a rim's net is shared over.
			_events.step_the_repeats(SunnyTapirSightTwo.STEP)
			_events.step_what_is_ahead(SunnyTapirSightTwo.STEP)
			_events.step_the_encounters(SunnyTapirSightTwo.STEP)
			if _crowd_on:
				_crowd.step(SunnyTapirSightTwo.STEP)
			_clock += SunnyTapirSightTwo.STEP
			watch._physics_process(SunnyTapirSightTwo.STEP)
			_trail_every += SunnyTapirSightTwo.STEP
			if _trail_every >= 0.5:
				_trail_every = 0.0
				_trail.append(_player.global_position)
			_note_the_vans(city.map())
			_note_the_sights()
			_step_the_rims()
			_step_the_hud()
		_march(tick, follow.carry)
		EventBus.thought_put_up.disconnect(up)
		EventBus.thought_taken_down.disconnect(down)
		EventBus.thought_leaving.disconnect(leaving)
		EventBus.thought_obsolete.disconnect(obsolete)
		_close_standing()
		_close_the_stretch()
		print("WALKTRAIL %s: %s" % [_tag(), _script_along(city.map().doorstep_world_position(), _trail)])
		print("BUBBLES %s: %d lines, walked %.1f s" % [_tag(), _lines.size(), _clock])
		for line in _lines:
			print("  %s" % line)
		print("SHOWS %s: %s" % [_tag(), " | ".join(_shows)])
		var result := _report()
		watch.free()
		_player.free()
		city.free()
		return result

	## Walks the waypoints of `_path`, which a rerouting (`_cross_the_street()`) replaces in the middle of a step.
	func _march(tick: Callable, carry: Callable) -> void:
		_index = 0
		while _index < _path.size():
			var point := _path[_index]
			if _player.global_position.distance_to(point) <= 1.0:
				_index += 1
				continue
			var toward := point - _player.global_position
			var stride := minf(toward.length(), Tuning.WALK_SPEED * SunnyTapirSightTwo.STEP)
			_player.velocity = toward.normalized() * Tuning.WALK_SPEED
			tick.call()
			carry.call(_player, toward.normalized(), stride, SunnyTapirSightTwo.STEP)

	## The walk of `path` from `from` as a `--walk` script (`README.md`'s dev flags): a leg is its seconds at
	## the bearing it runs, degrees clockwise from north, so a still of a first sight can be taken in the game
	## with `tools/shot.sh`, the walk's own seconds the wait.
	func _script_along(from: Vector2, path: Array[Vector2]) -> String:
		var steps: Array[String] = []
		var at := from
		for point in path:
			var leg := point - at
			if leg.length() > 1.0:
				var bearing := fposmod(rad_to_deg(atan2(leg.x, -leg.y)), 360.0)
				steps.append("%.2f@%.1f@" % [leg.length() / Tuning.WALK_SPEED, bearing])
			at = point
		return "".join(steps)

	# ---------------------------------------------------------------- crossing ---

	## Puts her on the far sidewalk of the street she walks along, from here to the corner it ends at, and back on
	## the line there: through the street's crosswalk first when `by_a_crosswalk` (the nearest stripes laid across
	## it, within ten tiles, walked to along her own sidewalk), straight across otherwise.
	func _cross_the_street(by_a_crosswalk: bool) -> void:
		var here := _player.global_position
		var toward := _path[_index] - here
		if toward.length() < 2.0 and _index + 1 < _path.size():
			toward = _path[_index + 1] - here
		var street := FarSidewalk.new(_map, here, toward)
		if not street.has_a_far_side():
			_lines.append("%5.1f CROSS no far side here" % _clock)
			return
		var axis := Vector2(signf(toward.x), 0.0) if absf(toward.x) > absf(toward.y) \
				else Vector2(0.0, signf(toward.y))
		var far := street.farthest_far_lane_from(here) - here
		var across := far - axis * far.dot(axis)
		var to_the_far_middle := across.normalized() * (across.length() - 0.5 * FarSidewalk.LANE)
		var corner_at := _path.size() - 1
		for j in range(_index, _path.size() - 1):
			var leg := _path[j + 1] - _path[j]
			if absf(leg.dot(axis)) < 0.5 * leg.length():
				corner_at = j
				break
		var corner := _path[corner_at]
		var waypoints: Array[Vector2] = []
		var where := 0.0
		if by_a_crosswalk:
			var best := INF
			var here_tile := _map.world_to_tile(here)
			for dy in range(-NearestCrossing.SEARCH_TILES, NearestCrossing.SEARCH_TILES + 1):
				for dx in range(-NearestCrossing.SEARCH_TILES, NearestCrossing.SEARCH_TILES + 1):
					var tile := here_tile + Vector2i(dx, dy)
					if not _map.is_crossing(tile):
						continue
					var offset := _map.tile_to_world(tile) - here
					var along := offset.dot(axis)
					var out := absf(offset.dot(to_the_far_middle.normalized()))
					# Stripes laid across her street run from her sidewalk to the far one.
					if out >= FarSidewalk.LANE and out <= to_the_far_middle.length() and absf(along) < best:
						best = absf(along)
						where = along
			if best == INF:
				_lines.append("%5.1f CROSS no crosswalk within ten tiles" % _clock)
				return
		waypoints.append(here + axis * where)
		waypoints.append(here + axis * where + to_the_far_middle)
		waypoints.append(corner + to_the_far_middle)
		waypoints.append(corner)
		for j in range(corner_at + 1, _path.size()):
			waypoints.append(_path[j])
		_path = waypoints
		_index = 0
		_lines.append("%5.1f CROSS %s" % [_clock, "by the crosswalk" if by_a_crosswalk else "straight across"])

	# --------------------------------------------------------------- the rims ---

	## The halo's own selection over the sources, each handed what lands on her as the baby hands it, and the rims it
	## would light told to the lines. A source's rim share is what `ExcitementHalo._magnitude_for()` reads off its net.
	func _step_the_rims() -> void:
		var here := _player.global_position
		var candidates: Array = []
		_events.excitement_sources().every_source(candidates)
		if _crowd_on:
			_crowd.sources().every_source(candidates)
		var step := SunnyTapirSightTwo.STEP
		var total := 0.0
		for source: ExcitementSource in candidates:
			var contribution := source.contribution_at(here)
			if contribution > 0.0:
				source.accumulate_landed(contribution * step)
		for source: ExcitementSource in candidates:
			total += source.landed()
		_decay_history.append([_clock, Tuning.EXCITEMENT_DECAY_WALKING * step])
		var decay := 0.0
		var kept: Array = []
		for entry: Array in _decay_history:
			var when: float = entry[0]
			if when >= _clock - ExcitementSource.WINDOW:
				kept.append(entry)
				var points: float = entry[1]
				decay += points
		_decay_history = kept
		var lit := {}
		for source: ExcitementSource in ExcitementHalo._select_sources(candidates, here):
			var id := source.body().get_instance_id()
			var net := ExcitementSource.net_landed(source.landed(), total, decay)
			lit[id] = true
			_strength[id] = ExcitementHalo._magnitude_for(net) / EntityHalo.MAX_ALPHA
			_rows[id] = (source.body() as EventInstance).row_id() if source.body() is EventInstance else "crowd"
		for id: int in lit:
			_rim_ticks[id] = int(_rim_ticks.get(id, 0)) + 1
			_rim_last[id] = _clock
			if not _rim_first.has(id):
				_rim_first[id] = _clock
			if _map.is_crossing(_map.world_to_tile(here)):
				_rim_on_a_crosswalk[id] = int(_rim_on_a_crosswalk.get(id, 0)) + 1
			if not _drawn.has(id):
				_hud.rim_is_drawn(id, true)
		for id: int in _drawn:
			if not lit.has(id):
				_hud.rim_is_drawn(id, false)
		_drawn = lit

	# ------------------------------------------------------------------ the hud ---

	## One frame of the lines, and the text the player would read in it: never two, how long it runs unbroken, and the
	## glow's line's coming and going.
	func _step_the_hud() -> void:
		if _hud.words_line() != "":
			_words_on_the_line_for += SunnyTapirSightTwo.STEP
		_hud.step(SunnyTapirSightTwo.STEP)
		var teaching := _hud.teaching_line()
		var words := _hud.words_line()
		if teaching != "" and words != "":
			_two_texts += 1
		if teaching != "" or words != "":
			if _stretch_from < 0.0:
				_stretch_from = _clock
		else:
			_close_the_stretch()
		var has_the_glow := _hud.shows_the_glow()
		var had_the_glow := _glow_was_up
		_glow_was_up = has_the_glow
		if has_the_glow and not had_the_glow:
			_the_glow_goes_up(teaching)
		elif had_the_glow and not has_the_glow:
			_the_glow_ends()
		elif has_the_glow and _drawn.has(_glow_thing):
			_glow_ticks_of_rim += 1

	func _close_the_stretch() -> void:
		if _stretch_from < 0.0:
			return
		var length := _clock - _stretch_from
		_stretches.append("%.1f..%.1f" % [_stretch_from, _clock])
		if length > _longest:
			_longest = length
			_longest_from = _stretch_from
		_stretch_from = -1.0

	func _the_glow_goes_up(text: String) -> void:
		_glow_standing = true
		_glow_from = _clock
		_glow_thing = _thought_thing
		_glow_ticks_of_rim = 1 if _drawn.has(_glow_thing) else 0
		var released := "its thought was obsolete (at %.1f)" % _obsolete_at if _obsolete_at >= 0.0 \
				else "the two seconds"
		var row: String = _rows.get(_glow_thing, "?")
		_glow_report = {"at": _clock, "row": row, "case": String(_thought_case), "text": text.replace("\n", " "),
				"words_stood": _words_on_the_line_for, "released_by": released,
				"strength": float(_strength.get(_glow_thing, 0.0))}
		_lines.append("%5.1f GLOW %s/%s \"%s\": her words had stood %.1f s, released by %s; the rim's share of full at the first frame %.2f" % [
				_clock, _thought_case, row, text.replace("\n", " "), _words_on_the_line_for, released,
				float(_strength.get(_glow_thing, 0.0))])

	func _the_glow_ends() -> void:
		_glow_standing = false
		_glow_end = _clock
		var seconds := float(_glow_ticks_of_rim) * SunnyTapirSightTwo.STEP
		_glow_report["rim_under"] = seconds
		_lines.append("%5.1f GLOWEND after %.1f s, %.1f s of rim drawn under it" % [_clock, _clock - _glow_from, seconds])

	## What a walk answers and prints beside its lines.
	func _report() -> Dictionary:
		var result := {"two_texts": _two_texts}
		if not _glow_report.is_empty():
			result["glow"] = true
			result["glow_case"] = _glow_report["case"]
			result["glow_rim"] = float(_glow_report.get("rim_under", float(_glow_ticks_of_rim) * SunnyTapirSightTwo.STEP))
		for id: int in _rim_first:
			var row: String = _rows.get(id, "?")
			if row == "crowd":
				continue
			var on_a_crosswalk := float(_rim_on_a_crosswalk.get(id, 0)) * SunnyTapirSightTwo.STEP
			print("RIM %s: %s drawn %.1f..%.1f, %.1f s in all, %.1f s of them on a crosswalk" % [_tag(), row,
					float(_rim_first[id]), float(_rim_last[id]), float(_rim_ticks[id]) * SunnyTapirSightTwo.STEP,
					on_a_crosswalk])
		var gap := "no glow" if _glow_end < 0.0 else ("no park thought after" if _park_up < _glow_end
				else "%.1f s" % (_park_up - _glow_end))
		print("TEXT %s: longest unbroken stretch %.1f s from %.1f; frames holding two texts %d; the gap between the glow's end and the park's thought: %s" % [
				_tag(), _longest, _longest_from, _two_texts, gap])
		if not _glow_report.is_empty():
			print("GLOWLINE %s: at %.1f s about %s/%s, text \"%s\", words stood %.1f s (%s), %.1f s of rim under it, rim share at first frame %.2f" % [
					_tag(), float(_glow_report["at"]), _glow_report["row"], _glow_report["case"], _glow_report["text"],
					float(_glow_report["words_stood"]), _glow_report["released_by"], float(result["glow_rim"]),
					float(_glow_report["strength"])])
		else:
			print("GLOWLINE %s: never said" % _tag())
		return result

	# ---------------------------------------------------------------- sights etc ---

	## Notes each thing at its first sight, as a look of the probe's own sorts it: the walk's second, its row, its
	## case and how far it stands from her. The thought's own second is the `UP` line.
	func _note_the_sights() -> void:
		var cases: Array[SeenCase.Kind] = []
		cases.append_array(SeenCase.to_avoid())
		cases.append_array(SeenCase.harmless())
		_sights.look(HintFrame.new(_player.global_position, _player.facing_direction(), SunnyTapirSightTwo.STEP, true))
		while true:
			var thing := _sights.nearest(cases)
			if thing == null:
				break
			_sights.spend(thing)
			if not _sighted.has(thing.id()):
				_sighted[thing.id()] = true
				_lines.append("%5.1f SIGHT %s/%s, %.0f px away" % [_clock, SeenCase.id_of(thing.case()), thing.row(),
						thing.distance()])

	## Notes what the cross-the-street thought sees of the nearest van within ten tiles, when it changes.
	func _note_the_vans(map: CityMap) -> void:
		var nearest: EventInstance = null
		for instance in _events.instances():
			if instance.is_gone() or not instance.row_id().ends_with("_van") or instance.row_id().contains("ice_cream"):
				continue
			var gap := _player.global_position.distance_to(instance.body_position())
			if gap <= 10.0 * Tuning.TILE_SIZE and (nearest == null
					or gap < _player.global_position.distance_to(nearest.body_position())):
				nearest = instance
		if nearest == null:
			return
		var here := _player.global_position
		var asks := _cross.asks(HintFrame.new(here, _player.facing_direction(), SunnyTapirSightTwo.STEP, true))
		var inward := map.pavement_inward(map.world_to_tile(here))
		var state := "%s tile %s inward %s in view %s asks %s" % [nearest.row_id(), map.world_to_tile(here), inward,
				_events.sees(nearest.global_position), asks]
		if state != _van_state:
			_van_state = state
			_lines.append("%5.1f VAN %s, %.0f px away" % [_clock, state, here.distance_to(nearest.body_position())])

	func _on_up(hint: StringName, direction: Vector2i, about: StringName, thing: int) -> void:
		_close_standing()
		var instance := instance_from_id(thing) as EventInstance
		var row := instance.row_id() if instance != null else "-"
		var gap := _player.global_position.distance_to(instance.body_position()) if instance != null else 0.0
		_standing = "%s/%s/%s" % [hint, about if about != &"" else "-", row]
		_standing_from = _clock
		_lines.append("%5.1f UP %s dir %s, %.0f px away" % [_clock, _standing, direction, gap])
		var had_the_glow := _hud.shows_the_glow()
		var same := hint == _thought_hint and about == _thought_case and thing == _thought_thing
		_hud.the_thought_stands(hint, direction, about, thing)
		if not same:
			_thought_hint = hint
			_thought_case = about
			_thought_thing = thing
			_thought_from = _clock
			_obsolete_at = -1.0
			_words_on_the_line_for = 0.0
		if had_the_glow and not same:
			_lines.append("%5.1f WANTED the glow's line: %s/%s, which %s" % [_clock, hint, about,
					"took the line" if not _hud.shows_the_glow() else "waits for it to end"])
		if hint == &"way_to_park" and _park_up < 0.0:
			_park_up = _clock
		if hint == &"walk_wide" and about == &"cross" and row == "dog_walker" and not _crossed_at_the_dog_walker \
				and _mode != SunnyTapirSightTwo.Mode.LINE:
			_crossed_at_the_dog_walker = true
			_cross_the_street(true)
		if hint == &"walk_wide" and row == "homeless_yeller" and not _passed_the_man_far \
				and _mode == SunnyTapirSightTwo.Mode.CROSSING_AND_FAR_FROM_HIM:
			_passed_the_man_far = true
			_cross_the_street(false)

	func _on_down() -> void:
		_lines.append("%5.1f DOWN" % _clock)
		_close_standing()
		_hud.the_thought_is_down()
		_thought_hint = &""
		_thought_case = &""
		_thought_thing = 0
		_words_on_the_line_for = 0.0

	func _on_leaving(seconds: float) -> void:
		_hud.the_cloud_is_leaving(seconds)

	func _on_obsolete() -> void:
		_hud.the_thought_is_obsolete()
		_obsolete_at = _clock

	func _close_standing() -> void:
		if _standing != "":
			_shows.append("%s %.1f..%.1f" % [_standing, _standing_from, _clock])
		_standing = ""

	func _on_trace(_kind: String, text: String) -> void:
		if "obsolete after" in text:
			_lines.append("%5.1f OBSOLETE (%s)" % [_clock, text])
		elif "given back" in text:
			_lines.append("%5.1f GIVEN_BACK (%s)" % [_clock, text])
