extends RefCounted
## **Whether a thought bubble ever goes up about a thing she does not see, on any day** (the entry grassy-kestrel, inbox
## #2578): every day of a run, each started by the real `DayDirector` (`DayStarts`), walked by somebody who does what a walk
## along a route never does: she turns round, turns off, stands, walks back and runs, at random, with the exclamation mark up
## now and then. At every thought the probe measures for itself how much of the thing is in the picture and where it stands,
## with none of the code that asked for the thought. She crosses streets at a slant too, which is where a thing she is leaving
## stands ahead of her still.
##
## Not a suite: it prints rather than asserts, and runs only by name, one Godot at a time:
##
##     KESTREL_SEEDS=1,2 tools/test.sh probes/grassy_kestrel_thoughts_on_every_day.gd
##
## `KESTREL_SEEDS` are the run seeds (1), `KESTREL_DAYS` the last day (14), `KESTREL_SECONDS` how long she walks each day (180).
##
## - `UP`: each thought about a thing as it goes up: the day, the second, the hint, its case and row, the share of the thing's
##   drawn box in the picture on that tick, how far off it is, the cosine of its bearing from her facing, how far it stands to
##   the side of the line she walks, and what she is doing.
## - `BLIND`: a stretch of ticks on which a thought about a thing stood with nothing of the thing in the picture, with its length.
## - `BAD`: an `UP` that breaks the rule: less than the whole box in the picture (less than half for a box longer than half the
##   picture), not drawn, behind her or beside her (a cosine under 0.3), or off her side of the street: with a carriageway between
##   her line and the nearest of its body (in a junction's box, more than half a lane past the line of her sidewalk's curb), more than
##   `BESIDE_THE_ROAD` to a side of her as she walks along the road, or on the side her heading leads her away from
##   (`Rule.leaves_the_side_of()`); for a guard at an alley, with her outside the alley's line.
## - `SUMMARY`: the counts of a seed.
##
## The thoughts are made to come often: a ledger that never runs out, and the walk begun again every `AFRESH` seconds, so a
## thing is named more than once.

const Rig := preload("res://tests/tutorial_walk_rig.gd")
const STEP := 0.1
const AFRESH := 15.0
## The picture's half size, and how far the drawn camera can stand off the tick's place at a run, in px: what a share is
## allowed to miss the whole by.
const HALF := Vector2(320.0, 180.0)
## The widest sidewalk, and half of its wider lane, in px.
const A_SIDEWALK := 80.0
const HALF_A_LANE := 20.0
## How far to a side of her a thing's body may lie as she walks straight along the road beside it, in px.
const BESIDE_THE_ROAD := 60.0
## The least lean of her heading off the street's line that leads her away from a thing: the sine of about 12 degrees.
const A_LEAN := 0.2

## Her as the game's bubble watch asks her, steered and alerted by the probe.
class _Walker extends Stroller:
	var facing := Vector2.DOWN
	var steers := false
	var alerted := 0.0

	## Overrides Stroller.facing_direction.
	func facing_direction() -> Vector2:
		return facing

	## Overrides Stroller.steering_direction.
	func steering_direction() -> Vector2:
		return facing if steers else Vector2.ZERO

	## Overrides Stroller.alert_level.
	func alert_level() -> Stroller.Alert:
		return Stroller.Alert.SOON if alerted > 0.0 else Stroller.Alert.NONE

## A ledger every hint always has a show left in.
class _Endless extends HintLedger:
	## Overrides HintLedger.has_shows_left.
	func has_shows_left(_id: StringName, _shows: int) -> bool:
		return true

## What a run's thoughts came to.
class _Tally extends RefCounted:
	var up := 0
	var bad := 0
	var blind := 0
	var longest := 0.0
	var ticks := 0
	var by: Dictionary[String, int] = {}

## What the probes judge a thought by, measured for itself.
class Rule extends RefCounted:
	## **Whether her heading leads her away from `event`** as she goes `along` its street from `here`, facing `facing`: it leans off the
	## street's line, and she is off every sidewalk already with the thing on the side she leans away from, or she comes over the
	## curb of the sidewalk she is on before she is abreast of the thing. A body that lies across the street is led away from nowhere.
	static func leaves_the_side_of(event: EventInstance, here: Vector2, facing: Vector2, along: Vector2, map: CityMap) -> bool:
		var across := facing - along * facing.dot(along)
		if across.length() < A_LEAN or facing.dot(along) <= 0.0:
			return false
		var slope := across.length() / facing.dot(along)
		across = across.normalized()
		var to_it := event.body_position() - here
		var half := half_across(event, across)
		if half > A_SIDEWALK:
			return false
		if map.tile_at(map.world_to_tile(here)) != GameEnums.TileType.SIDEWALK:
			return to_it.dot(across) + half < 0.0
		var px := 0.0
		while px < minf(slope * to_it.dot(along), A_SIDEWALK):
			if map.is_carriageway(map.world_to_tile(here + across * px)):
				return true
			px += 4.0
		return false

	## How far the solid body of `event` reaches from its middle along `across`, in px; nothing for one that is not solid.
	static func half_across(event: EventInstance, across: Vector2) -> float:
		var shape := event.ground_shape()
		if not event.is_solid() or shape == null or shape.is_rect():
			return 0.0
		var far := event.body_position() + across * 1000.0
		return (shape.nearest_to(far, event.body_position(), event.solid_axis()) - event.body_position()).dot(across)

func run(t: TestRunner) -> void:
	var seeds := OS.get_environment("KESTREL_SEEDS")
	for word in (seeds if seeds != "" else "1").split(","):
		_a_run(t, int(word))

func _a_run(t: TestRunner, seed_value: int) -> void:
	var last_day := int(OS.get_environment("KESTREL_DAYS")) if OS.get_environment("KESTREL_DAYS") != "" else Tuning.RUN_LENGTH_DAYS
	var tally := _Tally.new()
	var starts := DayStarts.of_the_run(t, seed_value)
	for day in range(1, last_day + 1):
		starts.start(day)
		_Day.new(t, seed_value, day, starts.city(), tally).walk()
		starts.touch_the_steps_on_offer()
		starts.settle()
		starts.run().calendar().finish_day(GameEnums.DayResult.WON)
	starts.stand_down()
	print("SUMMARY seed %d: %d thoughts about a thing over %d days and %.0f s of walking, %d break the rule, %d stood blind (the longest %.1f s): %s" % [
			seed_value, tally.up, last_day, tally.ticks * STEP, tally.bad, tally.blind, tally.longest, tally.by])
	t.check(true, "ran")

class _Day:
	extends RefCounted
	var _t: TestRunner
	var _seed: int
	var _day: int
	var _city: City
	var _map: CityMap
	var _events: EventManager
	var _tally: _Tally
	var _player: _Walker
	var _rng := RandomNumberGenerator.new()
	var _clock := 0.0
	var _doing := "walks"
	var _doing_for := 0.0
	var _picture := Rect2()
	## The thing of the standing thought, by instance id (0 for a thought about none), and its hint and case.
	var _thing := 0
	var _what := ""
	## The hint of the standing thought, empty for none: the same hint reported again is the same thought with another arrow.
	var _hint := &""
	var _blind := 0.0

	func _init(t: TestRunner, seed_value: int, day: int, city: City, tally: _Tally) -> void:
		_t = t
		_seed = seed_value
		_day = day
		_city = city
		_map = city.map()
		_events = RunCity.events(city)
		_tally = tally
		_rng.seed = hash("%d:%d:kestrel" % [seed_value, day])

	func walk() -> void:
		var length := float(OS.get_environment("KESTREL_SECONDS")) if OS.get_environment("KESTREL_SECONDS") != "" else 180.0
		var route: TutorialRoute = null
		if _day <= 2:
			route = TutorialWalks.on(_map).route_for(DaySpec.TutorialWalk.FIRST if _day == 1 else DaySpec.TutorialWalk.SECOND)
		_player = _Walker.new()
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		camera.enabled = false
		_player.add_child(camera)
		_t.add_child(_player)
		_player.set_physics_process(false)
		_player.global_position = _map.doorstep_world_position()
		var focus := FakeViewFocus.new()
		_events.use_player(_player)
		_events.use_view_focus(focus)
		var watch := HintWatch.new()
		watch.use_bus(EventBus)
		watch.setup(_Endless.new(), SimulationBuilder.new(Shipped.rows())._hint_watchers(_map, _events),
				WalkThoughtsBySeed._Pictures.new(), WalkThoughtsBySeed._Signs.new(), WalkThoughtsBySeed._Bubble.new())
		_t.add_child(watch)
		watch.set_physics_process(false)
		watch.use_player(_player)
		watch.begin_walk(route)
		EventBus.thought_put_up.connect(_on_up)
		EventBus.thought_taken_down.connect(_on_down)
		var follow := Rig.FollowCamera.new(camera, Rig.AS_IN_PLAY, Rig._smoothing_speed())
		var last_centre := Vector2.INF
		var last_travel := 0.0
		var afresh := 0.0
		while _clock < length:
			_choose()
			var centre := Stroller.view_centre_of(_player)
			var travel := 0.0 if last_centre == Vector2.INF else centre.distance_to(last_centre)
			last_centre = centre
			var per_tick := travel / (STEP * float(Engine.physics_ticks_per_second))
			focus.move_to(centre, VisibleView.margin_after(per_tick, per_tick - last_travel))
			last_travel = per_tick
			_picture = Rect2(centre - HALF, HALF * 2.0)
			_events.step_the_repeats(STEP)
			_events.step_what_is_ahead(STEP)
			_events.step_the_encounters(STEP)
			watch._physics_process(STEP)
			_judge_what_stands()
			_clock += STEP
			_tally.ticks += 1
			afresh += STEP
			if afresh >= AFRESH:
				afresh = 0.0
				watch.begin_walk(route)
			if _player.steers:
				follow.carry(_player, _player.facing, _pace() * STEP, STEP)
			else:
				follow.carry(_player, _player.facing, 0.0, STEP)
		EventBus.thought_put_up.disconnect(_on_up)
		EventBus.thought_taken_down.disconnect(_on_down)
		_close_the_blind()
		watch.free()
		_events.use_player(null)
		_player.free()

	func _pace() -> float:
		return Tuning.RUN_SPEED if _doing == "runs" else Tuning.WALK_SPEED

	## What she does next: on the way she goes most of the time, else round, off to a side, standing or running; off the
	## walkable ground, whatever way is open.
	func _choose() -> void:
		_player.alerted = maxf(0.0, _player.alerted - STEP)
		_doing_for -= STEP
		if _doing_for <= 0.0:
			if absf(_player.facing.x) > 0.1 and absf(_player.facing.y) > 0.1:
				_player.facing = Vector2(signf(_player.facing.x), 0.0) if _rng.randf() < 0.5 else Vector2(0.0, signf(_player.facing.y))
			var roll := _rng.randf()
			var side := Vector2(-_player.facing.y, _player.facing.x) * (1.0 if _rng.randf() < 0.5 else -1.0)
			_doing_for = _rng.randf_range(0.6, 7.0)
			_doing = "walks"
			if roll < 0.12:
				_doing = "stands"
				_doing_for = _rng.randf_range(0.5, 3.0)
			elif roll < 0.24:
				_player.facing = -_player.facing
				_doing = "walks back"
			elif roll < 0.44:
				_player.facing = side
				_doing = "turns off"
			elif roll < 0.58:
				_doing = "runs"
			elif roll < 0.66:
				_doing = "turns and stands"
				_player.facing = side if _rng.randf() < 0.5 else -_player.facing
				_doing_for = _rng.randf_range(0.5, 2.0)
			elif roll < 0.86:
				_player.facing = (_player.facing + side).normalized()
				_doing = "walks at a slant"
				_doing_for = _rng.randf_range(0.5, 3.0)
			if _rng.randf() < 0.1:
				_player.alerted = _rng.randf_range(0.5, 2.5)
		_player.steers = _doing != "stands" and _doing != "turns and stands"
		if _player.steers and not _open(_player.facing):
			var ways: Array[Vector2] = []
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				if way != -_player.facing and _open(way):
					ways.append(way)
			_player.facing = -_player.facing if ways.is_empty() else ways[_rng.randi_range(0, ways.size() - 1)]
			_player.steers = _open(_player.facing)

	func _open(way: Vector2) -> bool:
		var tile := _map.world_to_tile(_player.global_position + way * Tuning.TILE_SIZE * 0.6)
		return _map.is_walkable(tile) and _map.is_walkable(_map.world_to_tile(_player.global_position + way * Tuning.TILE_SIZE * 0.3))

	func _share(event: EventInstance) -> float:
		var box := event.drawn_rect()
		if not box.has_area():
			return 0.0
		return box.intersection(_picture).get_area() / box.get_area()

	func _on_up(hint: StringName, _direction: Vector2i, about: StringName, thing: int, _called: StringName) -> void:
		var again := hint == _hint and thing == _thing
		_hint = hint
		if again:
			return
		if thing == 0:
			_close_the_blind()
			_thing = 0
			if hint == &"cross_street":
				_judge_a_shut_sidewalk()
			return
		_close_the_blind()
		_thing = thing
		_what = "%s/%s" % [hint, about]
		var event := instance_from_id(thing) as EventInstance
		var to_it := event.body_position() - _player.global_position
		var side := absf(to_it.dot(Vector2(-_player.facing.y, _player.facing.x)))
		var cosine := to_it.normalized().dot(_player.facing)
		var box := event.drawn_rect()
		var needs := 0.5 if box.size.x > HALF.x or box.size.y > HALF.y else 0.999
		var share := _share(event)
		var bad := share < needs or not event.is_visible_in_tree() or cosine < 0.3 or not _is_on_her_side(event)
		if bad:
			print("SEEN at %v by her at %v facing %v on %s, body reaching %.0f, solid %s" % [event.body_position(), _player.global_position,
					_player.facing, GameEnums.TileType.keys()[_map.tile_at(_map.world_to_tile(_player.global_position))], event.solid_reach(),
					event.is_solid()])
		_say("BAD" if bad else "UP", "%s/%s/%s" % [hint, about, event.row_id()], share, to_it.length(), cosine, side)

	## Whether no carriageway of the street she walks lies between her line and the nearest of the event's body and her heading does
	## not lead her away from it (`Rule.leaves_the_side_of()`); for a guard at an alley, whether she is in line with it. In a junction's
	## box, whose ground is all carriageway or corner (a man paces across it, over the line of her sidewalk and back), it is whether he
	## stands within the line of her sidewalk or half a lane past its curb. With her on the road it is the sidewalk her heading leads her onto,
	## and straight along the road the one within a lane of her.
	## At a diagonal in a junction's box either street is the one she goes down.
	func _is_on_her_side(event: EventInstance) -> bool:
		for along in _down_her_street():
			if _is_on_her_side_down(event, along):
				return true
		return false

	func _is_on_her_side_down(event: EventInstance, along: Vector2) -> bool:
		var facing := _player.facing
		var here := _player.global_position
		var across := Vector2(-along.y, along.x)
		var to_it := event.body_position() - here
		var offset := to_it.dot(across)
		var left := maxf(0.0, absf(offset) - Rule.half_across(event, across))
		if _map.alley_at(_map.world_to_tile(event.body_position())).has_area():
			return left < 40.0
		if Rule.leaves_the_side_of(event, here, facing, along, _map):
			return false
		var on_the_road := _map.is_carriageway(_map.world_to_tile(here))
		var abreast := here + along * to_it.dot(along)
		if _map.junction_box_at(_map.world_to_tile(abreast)) != SeenThings.NO_BOX and not on_the_road:
			return left < _to_the_curb(across * signf(offset)) + HALF_A_LANE
		if on_the_road and (left < BESIDE_THE_ROAD or _map.junction_box_at(_map.world_to_tile(here)) == SeenThings.NO_BOX):
			return left < BESIDE_THE_ROAD
		var px := 0.0
		while px < left - 4.0:
			if _map.is_carriageway(_map.world_to_tile(abreast + across * signf(offset) * px)):
				return false
			px += 8.0
		return true

	## The ways she may be going down a street: down the one she stands on, a diagonal included; in a junction's box, the larger part
	## of her heading, and both parts of a diagonal.
	func _down_her_street() -> Array[Vector2]:
		var facing := _player.facing
		var runs := Vector2(_map.street_runs_along(_map.world_to_tile(_player.global_position)))
		if runs != Vector2.ZERO and absf(facing.dot(runs)) > 0.7:
			return [runs * signf(facing.dot(runs))]
		var ways: Array[Vector2] = []
		if absf(facing.x) > 0.7:
			ways.append(Vector2(signf(facing.x), 0.0))
		if absf(facing.y) > 0.7:
			ways.append(Vector2(0.0, signf(facing.y)))
		return ways

	## How far it is from her to the edge of her sidewalk going `toward`, in px; a sidewalk's width where she stands on none.
	func _to_the_curb(toward: Vector2) -> float:
		var px := 0.0
		while px < A_SIDEWALK:
			var tile := _map.world_to_tile(_player.global_position + toward * px)
			if _map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
				return px if px > 0.0 else A_SIDEWALK
			px += 2.0
		return A_SIDEWALK

	## The body that shuts the sidewalk is one she sees half of, ahead of her: the best seen of the solid ones there.
	func _judge_a_shut_sidewalk() -> void:
		var best := 0.0
		var said := "nothing"
		var at := Vector2.ZERO
		var near: Array[String] = []
		for event in _events.instances():
			var to_it := event.body_position() - _player.global_position
			if event.is_solid() and to_it.length() < 300.0:
				near.append("%s %v %.2f" % [event.row_id(), to_it.round(), _share(event)])
			if not event.is_solid() or to_it.length() > 420.0 or to_it.normalized().dot(_player.facing) < 0.3 \
					or not event.is_visible_in_tree() or not _is_straight_on(event):
				continue
			if _share(event) > best:
				best = _share(event)
				said = event.row_id()
				at = to_it
		if best < 0.499:
			print("NEAR facing %v: %s" % [_player.facing, ", ".join(near)])
		_say("BAD" if best < 0.499 else "UP", "cross_street/-/%s" % said, best, at.length(),
				at.normalized().dot(_player.facing), absf(at.dot(Vector2(-_player.facing.y, _player.facing.x))))

	## Whether `event` stands within a sidewalk's width of the line down her street from where she stands, and her heading does not lead
	## her away from it.
	func _is_straight_on(event: EventInstance) -> bool:
		var here := _player.global_position
		for along in _down_her_street():
			if absf((event.body_position() - here).dot(along.orthogonal())) <= 64.0 \
					and not Rule.leaves_the_side_of(event, here, _player.facing, along, _map):
				return true
		return false

	func _say(verdict: String, what: String, share: float, gap: float, cosine: float, side: float) -> void:
		_tally.up += 1
		_tally.by[what] = _tally.by.get(what, 0) + 1
		if verdict == "BAD":
			_tally.bad += 1
		print("%s seed %d day %d %.1f %s share %.3f gap %.0f facing %.2f side %.0f, she %s at %s" % [verdict, _seed, _day, _clock, what,
				share, gap, cosine, side, _doing, _map.world_to_tile(_player.global_position)])

	func _on_down() -> void:
		_close_the_blind()
		_thing = 0
		_hint = &""

	func _judge_what_stands() -> void:
		if _thing == 0 or _player.alerted > 0.0:
			return
		var event := instance_from_id(_thing) as EventInstance
		if event == null or _share(event) <= 0.0:
			_blind += STEP

	func _close_the_blind() -> void:
		if _blind > 0.0:
			_tally.blind += 1
			_tally.longest = maxf(_tally.longest, _blind)
			print("BLIND seed %d day %d %.1f %s stood %.1f s with nothing of its thing in the picture" % [_seed, _day, _clock,
					_what, _blind])
		_blind = 0.0
