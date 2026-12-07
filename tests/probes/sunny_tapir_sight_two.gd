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
## Compare with the plan's section 6 (`docs/todo/2026-12-06-sunny-tapir/plan.md`).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const Rig := preload("res://tests/tutorial_walk_rig.gd")
const STEP := 0.1
const SEEDS: Array[int] = [4400, 5152, 71717, 4431, 5165, 71808]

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
			for seed_value in SEEDS:
				Walk.new(t, seed_value, day, crowd).walk()
	t.check(true, "a probe asserts nothing")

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
	var _clock := 0.0
	var _lines: Array[String] = []
	var _shows: Array[String] = []
	var _standing := ""
	var _standing_from := 0.0
	var _player: _Walker
	var _events: EventManager
	var _cross: CrossStreetWatcher
	var _sights: SeenThings
	var _sighted := {}
	var _van_state := ""

	func _init(t: TestRunner, seed_value: int, day: int, crowd: bool) -> void:
		_t = t
		_seed = seed_value
		_day = day
		_crowd_on = crowd

	func _tag() -> String:
		return "day %d seed %d [%s]" % [_day, _seed, "crowd" if _crowd_on else "bare"]

	func walk() -> void:
		var run := RunCity.started_run(2)
		var city: City = RunCity.new_city(SunnyTapirSightTwo.CITY_SCENE)
		_t.add_child(city)
		var map := CityGenerator.generate(_seed)
		RunCity.build(city, run, map)
		var walks := TutorialWalks.on(city.map())
		var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
		var route := walks.route_for(DaySpec.TutorialWalk.FIRST if _day == 1 else DaySpec.TutorialWalk.SECOND)
		if first == null or route == null:
			print("BUBBLES %s: no route" % _tag())
			city.free()
			return
		if _day == 2:
			GivenRun.settled(run, 1, first.park_block())
		city.use_tutorial_walks(walks)
		var state := CityState.new()
		state.begin_day(city.map().plans_by_block(), _day)
		city.start_day(state, _day, SunnyTapirSightTwo._rng(_seed, "closures"))
		var consumed: Array[String] = []
		_events = RunCity.events(city)
		_events.start_day(DaySpec.for_day(_day), SunnyTapirSightTwo._rng(_seed, "events"), consumed)
		var crowd := RunCity.crowd(city)
		var path := SunnyTapirSightTwo.Rig._to_the_park(city, route)
		if path.size() < 2:
			print("BUBBLES %s: no path" % _tag())
			city.free()
			return
		print("WALKSCRIPT %s: %s" % [_tag(), _script_along(city.map().doorstep_world_position(), path)])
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
		var ledger := HintLedger.new()
		var watch := HintWatch.new()
		watch.name = "HintWatch"
		watch.use_bus(EventBus)
		watch.equip(RunTrace.new(_on_trace))
		watch.setup(ledger, builder._hint_watchers(city.map(), _events), SunnyTapirSightTwo._Pictures.new(),
				SunnyTapirSightTwo._Signs.new(), SunnyTapirSightTwo._Bubble.new())
		_t.add_child(watch)
		watch.set_physics_process(false)
		watch.use_player(_player)
		watch.begin_walk(route)
		_cross = CrossStreetWatcher.new(city.map(), _events, NearestCrossing.new(city.map()))
		_cross.begin_walk(route)
		_sights = SeenThings.new(_events, city.map(), NearestCrossing.new(city.map()))
		_sights.begin_walk(route)
		var up := _on_up
		var down := _on_down
		EventBus.thought_put_up.connect(up)
		EventBus.thought_taken_down.connect(down)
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
			_events.step_what_is_ahead(SunnyTapirSightTwo.STEP)
			_events.step_the_encounters(SunnyTapirSightTwo.STEP)
			if _crowd_on:
				crowd.step(SunnyTapirSightTwo.STEP)
			_clock += SunnyTapirSightTwo.STEP
			watch._physics_process(SunnyTapirSightTwo.STEP)
			_note_the_vans(city.map())
			_note_the_sights()
		SunnyTapirSightTwo.Rig._along(_player, path, tick, follow, Tuning.WALK_SPEED)
		EventBus.thought_put_up.disconnect(up)
		EventBus.thought_taken_down.disconnect(down)
		_close_standing()
		print("BUBBLES %s: %d lines, walked %.1f s" % [_tag(), _lines.size(), _clock])
		for line in _lines:
			print("  %s" % line)
		print("SHOWS %s: %s" % [_tag(), " | ".join(_shows)])
		watch.free()
		_player.free()
		city.free()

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

	func _on_down() -> void:
		_lines.append("%5.1f DOWN" % _clock)
		_close_standing()

	func _close_standing() -> void:
		if _standing != "":
			_shows.append("%s %.1f..%.1f" % [_standing, _standing_from, _clock])
		_standing = ""

	func _on_trace(_kind: String, text: String) -> void:
		if "obsolete after" in text:
			_lines.append("%5.1f OBSOLETE (%s)" % [_clock, text])
		elif "given back" in text:
			_lines.append("%5.1f GIVEN_BACK (%s)" % [_clock, text])
