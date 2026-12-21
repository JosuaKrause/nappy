extends RefCounted
## Measurement probe for the design brisk-marmot's check that "PassersBy.nearest() is asked by at most one van and one
## man at a time" (its section 11.2): **how many unmarked vans are live at once, how many of them stand stopped, and how
## many of their men are out, under the director's own pacing** -- nothing forced, nothing sent by the probe. Not a
## suite: it prints rather than asserting, so it lives under `tests/probes/` and runs only by name:
##
##     tools/test.sh probes/brisk_marmot_van_pacing.gd      (prints PACING and EXCEEDS lines)
##
## **What it walks.** The cities and routes `walk_rows.gd` walks: `SEEDS` cities from `BASE` in steps of `CITY_STEP`, and
## on each of the van days `DAYS` the day's longest route out from the doorstep and home again at walking speed, a tick a
## thirtieth of a second. Unlike `walk_rows.gd`, which hands rows out and builds no instance, this is the game's own
## stack on each tick, as `m159_tick_sweep_events_cost.gd` builds it: the city's day (`City.start_day()`), the events' day
## (`EventManager.start_day()`: the dawn's plan, the director, the streaming), the crowd with its passers-by wired to the
## events, a real `Baby`, her view centred on her, and every tick the crowd's step, the events' step and the baby's. The
## director's own sitings place the vans; the probe only counts.
##
## **What it counts, every tick**: the unmarked vans live (an instance of the `abduction` row not gone), those stopped
## (`EventInstance.is_waiting()`: the van asks the crowd for a passer-by only while it is) and the men out (the man a van
## lets out, for her or for a passer-by). Printed per day, summed over the seeds, `PACING day seeds van_ticks
## most_vans most_stopped most_men ticks_with_two_vans ticks_with_two_stopped ticks_with_two_men`, and every tick on which
## a count first passes one on a city and day, `EXCEEDS day seed tick at vans stopped men`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RUN_SEED := 2
const STEP := 1.0 / 30.0
const SEEDS := 18
const BASE := 90210
const CITY_STEP := 31
const DAYS: Array[int] = [8, 10, 12, 14]
## A walk that is not over by then is stopped, so that a rig stuck against a closure does not run on.
const MOST_TICKS := 60000

## One day's tallies over the seeds.
class _Tally extends RefCounted:
	var seeds := 0
	var van_ticks := 0
	var most_vans := 0
	var most_stopped := 0
	var most_men := 0
	var two_vans := 0
	var two_stopped := 0
	var two_men := 0
	var ticks := 0

func run(t: TestRunner) -> void:
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	rig.set_physics_process(false)
	rig.set_process(false)
	var tallies := {}
	for day in DAYS:
		tallies[day] = _Tally.new()
	for i in SEEDS:
		var city_seed := BASE + i * CITY_STEP
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(city_seed, Lattices.game()))
		for day in DAYS:
			_walk_a_day(city, rig, city_seed, day, tallies[day])
		RunCity.events(city).stand_down()
		RunCity.crowd(city)._player = null
		RunCity.crowd(city).use_focus(null)
		city.free()
	for day in DAYS:
		var tally: _Tally = tallies[day]
		print("PACING %d %d %d %d %d %d %d %d %d (ticks %d)" % [day, tally.seeds, tally.van_ticks, tally.most_vans,
				tally.most_stopped, tally.most_men, tally.two_vans, tally.two_stopped, tally.two_men, tally.ticks])
	rig.free()
	t.check(true, "brisk_marmot_van_pacing probe ran")

func _walk_a_day(city: City, rig: Stroller, city_seed: int, day: int, tally: _Tally) -> void:
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	city.start_day(state, day, _rng("closures", city_seed, day))
	var route := _longest_route(RouteTree.for_day(city.map(), day, null))
	if route.size() < 2:
		return
	var path := route.duplicate()
	var back := route.duplicate()
	back.reverse()
	path.append_array(back)
	var start: Vector2 = path[0]
	var consumed: Array[String] = []
	var events := RunCity.events(city)
	events.use_view_focus(_HerView.new(rig))
	events.start_day(DaySpec.for_day(day), _rng("events", city_seed, day), consumed, start)
	events.stream_around(start)
	var crowd := RunCity.crowd(city)
	crowd.start_day(day, _rng("crowd", city_seed, day), start)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd._player = rig
	crowd.use_focus(StrollerFocus.new(rig))
	crowd.use_bus(EventBus)
	events.use_player(rig)
	rig.global_position = start
	rig.velocity = Vector2.ZERO
	rig._alert = Stroller.Alert.NONE
	rig._alert_left = 0.0
	var baby := Baby.new()
	baby.name = "Baby"
	baby.use_bus(EventBus)
	rig.add_child(baby)
	baby.set_physics_process(false)
	tally.seeds += 1
	var here := start
	var most_vans := 0
	var most_stopped := 0
	var most_men := 0
	var ticks := 0
	for k in range(1, path.size()):
		var toward: Vector2 = path[k] - here
		while toward.length() > Tuning.WALK_SPEED * STEP and ticks < MOST_TICKS:
			var going := toward.normalized()
			here += going * Tuning.WALK_SPEED * STEP
			rig.global_position = here
			rig.velocity = going * Tuning.WALK_SPEED
			crowd._physics_process(STEP)
			events._physics_process(STEP)
			baby._physics_process(STEP)
			here = rig.global_position
			toward = path[k] - here
			ticks += 1
			var vans := 0
			var stopped := 0
			var men := 0
			for instance: EventInstance in events.instances():
				if instance.is_gone():
					continue
				if instance.row_id() == "abduction":
					vans += 1
					stopped += int(instance.is_waiting())
				elif instance.is_after_a_passer_by() or instance.row().warns_by_the_raised_hand_alone():
					men += 1
			tally.van_ticks += int(vans > 0)
			tally.two_vans += int(vans > 1)
			tally.two_stopped += int(stopped > 1)
			tally.two_men += int(men > 1)
			if (vans > 1 and most_vans <= 1) or (stopped > 1 and most_stopped <= 1) or (men > 1 and most_men <= 1):
				print("EXCEEDS %d %d tick %d at (%d, %d) vans %d stopped %d men %d" % [day, city_seed, ticks,
						int(here.x), int(here.y), vans, stopped, men])
			most_vans = maxi(most_vans, vans)
			most_stopped = maxi(most_stopped, stopped)
			most_men = maxi(most_men, men)
	tally.ticks += ticks
	tally.most_vans = maxi(tally.most_vans, most_vans)
	tally.most_stopped = maxi(tally.most_stopped, most_stopped)
	tally.most_men = maxi(tally.most_men, most_men)
	baby.free()

## The day's longest route as the line she walks, out from the doorstep (`walk_rows.gd`'s own).
func _longest_route(tree: RouteTree) -> PackedVector2Array:
	var best: Array = []
	for branch in tree.branches():
		for route: Array in branch.routes:
			if route.size() > best.size():
				best = route
	var points := PackedVector2Array()
	for k in best.size():
		points.append(tree.cell_centre(best[best.size() - 1 - k]))
	return points

func _rng(stream: String, city_seed: int, day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("van-pacing:%s:%d:%d" % [stream, city_seed, day])
	return rng

## Her view centred on her (the game hands its camera's place of the tick, which this rig does not step).
class _HerView extends ViewFocus:
	var _her: Stroller

	func _init(her: Stroller) -> void:
		_her = her

	## Overrides ViewFocus.where.
	func where() -> Vector2:
		return _her.global_position
