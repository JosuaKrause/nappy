extends RefCounted
## Measurement probe for the design caret-geometry (the record tall-otter, the caret's
## projection geometry): she walks a straight line at her walking pace, the premise the caret
## projects on, past or into a real `EventInstance` on open ground that moves as its row moves it
## (a paced beat, a run down her line, a wait and a charge, a flock going up, a driven route, a wreck
## standing). Not a suite: it prints rather than asserts, and runs only by name:
##
##     tools/test.sh probes/tall_otter_follow.gd
##
## Per tick one `ZF` line: the thing's present rate at her, the caret's gross, whole projected
## landing and net as the game works them out (the bar stepped through the thing's own series,
## the one source sharing the decay with nobody), whether its doubled caret is up, the bar, and the
## rim's net over the last five seconds. The bar is stepped here by the rule `Baby` steps it by
## (walking decay, awake, no noise of her own), since one source needs no world.
##
## **The caret is read from the source as the game draws it** (the halo's order: the gross asked, the
## series read, the horizon told with `set_expected_horizon()`, the caret asked with
## `expected_impact_at()`), and this probe's own figure of it (`ExcitementSource.net_landed()` over the same
## series) is kept beside it as a check: one `ZFCHECK|mismatches|<count>` line counts the ticks where the two
## differ by more than 0.05. **For the policeman the source's answer is the larger of the net and his whole stop**
## (`EventExcitement._expected_catch_at()`), so his net column carries his counted stop while he is about to stop
## her, and the check allows a tick where the source's answer is the larger of this probe's net and the row's
## `PursuitSpec.stop_excitement()` (her sensitivity 1.0); the probe keeps no copy of when he counts.
##
## **Its limits:** open ground with no walls and no crowd, one thing at a time, a calm bar at the start,
## walking pace only, and the bar stepped by a copy of `Baby`'s rule (walking decay, awake) because one source
## needs no world. The policeman is set up without his patrol car.
##
## **The policeman a patrol car lets out** is walked too (`_officer()`): the one pursuer whose catch does not
## end the day, so he never carries the doubled red caret. When he reaches her he stops her and his field lands
## `EventCatalogue.OFFICER_STOP_EXCITEMENT` points over `Tuning.OFFICER_STOP_SECONDS`. Nothing in the game
## holds her in place through a stop (`EventOfficer.stand_with_her()` holds him; the stop is a cost on the
## bar, `EventOfficer._stop_her_if_he_has_reached_her()`), so here she keeps walking at her pace through it. A tick
## in which `has_stopped_her()` holds carries an `s` in the phase column, and the walk goes on through it.
const STEP := 0.05
const DECAY := Tuning.EXCITEMENT_DECAY_WALKING
const LEAD := 700.0

## Ticks where the probe's own net of the caret differs from the source's `expected_impact_at()` by more than this.
const CHECK_TOLERANCE := 0.05

var _mismatches := 0

func run(t: TestRunner) -> void:
	_mismatches = 0
	var rows := Shipped.rows()
	_yeller(t, rows.by_id("homeless_yeller"))
	_loose_dog(t, rows.by_id("loose_dog"))
	_dog(t, rows.by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY + 2), "dogwaits")
	_dog_sent(t, rows.by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY))
	_flock(t, rows.by_id("pigeon_flock"))
	_wreck(t, rows.by_id("car_accident"))
	if OS.get_environment("ZZ_PATROL") == "1":
		_patrol(t, rows.by_id("police_patrol"))
	_officer(t, rows.man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(8)))
	print("ZFCHECK|mismatches|%d" % _mismatches)
	t.check(true, "a probe asserts nothing")

## The man shouting on his beat of eight tiles along x, her on the lane beside his line or the next,
## from either end, at every pairing of his shout's beat and his pacing.
func _yeller(t: TestRunner, def: EventDef) -> void:
	var beat := 8.0 * Tuning.TILE_SIZE
	var path := PackedVector2Array([Vector2.ZERO, Vector2(beat, 0.0)])
	for offset: float in [16.0, 32.0]:
		for from_the_left: bool in [true, false]:
			for i in 34:
				var age := float(i) * 2.5
				var her := Vector2(-LEAD, offset) if from_the_left else Vector2(beat + LEAD, offset)
				var velocity := Vector2(Tuning.WALK_SPEED if from_the_left else -Tuning.WALK_SPEED, 0.0)
				_walk(t, "yeller|off%.0f|%s|age%.1f" % [offset, "east" if from_the_left else "west", age],
						def, path[0], path, Vector2.RIGHT, def.telegraphs_for() + 0.05 + age, -1.0,
						her, velocity, (2.0 * LEAD + beat) / Tuning.WALK_SPEED)

## The loose dog, created as the game creates it (its telegraph spent, at the age that has it reach
## her loud), at the nearest it is ever created and further out, down her line.
func _loose_dog(t: TestRunner, def: EventDef) -> void:
	var path := PackedVector2Array([Vector2(-4000.0, 0.0), Vector2(4000.0, 0.0)])
	for offset: float in [0.0, 16.0, 32.0]:
		for lead: float in [Offscreen.min_boundary(), 320.0, 460.0, 700.0]:
			var her := path[0] + Vector2(lead, offset)
			_walk(t, "loosedog|off%.0f|lead%.0f" % [offset, lead], def, path[0], path, Vector2.RIGHT,
					0.0, EventSpawner.age_when_warned(def), her,
					Vector2(-Tuning.WALK_SPEED, 0.0), (lead + 400.0) / (def.speed() + Tuning.WALK_SPEED) + 6.0)

## The charging dog that waits for her, walked past and into, never running.
func _dog(t: TestRunner, def: EventDef, name: String) -> void:
	for offset: float in [0.0, 60.0, 120.0, 170.0]:
		_walk(t, "%s|off%.0f" % [name, offset], def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
				1.0, -1.0, Vector2(-500.0, offset), Vector2(Tuning.WALK_SPEED, 0.0), 16.0)

## The day's dog sent at her down her heading: created ahead of her with its approach still to run.
func _dog_sent(t: TestRunner, def: EventDef) -> void:
	for lead: float in [360.0, 460.0, 600.0]:
		for offset: float in [0.0, 24.0]:
			_walk(t, "dogsent|off%.0f|lead%.0f" % [offset, lead], def, Vector2(lead, offset),
					PackedVector2Array(), Vector2.LEFT, 0.0, -1.0, Vector2.ZERO,
					Vector2(Tuning.WALK_SPEED, 0.0), 16.0)

## The pigeon flock on the ground, walked through its middle and past it.
func _flock(t: TestRunner, def: EventDef) -> void:
	for offset: float in [0.0, 30.0, 60.0, 100.0, 140.0]:
		_walk(t, "flock|off%.0f" % offset, def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
				2.0, -1.0, Vector2(-LEAD, offset), Vector2(Tuning.WALK_SPEED, 0.0),
				2.0 * LEAD / Tuning.WALK_SPEED)

## The wreck that seals a street, lying across it along x on open ground: walked up to and through
## along the street (down y) on a sidewalk's two lanes and, for the field alone, through its middle.
func _wreck(t: TestRunner, def: EventDef) -> void:
	for offset: float in [0.0, 48.0, 80.0]:
		_walk(t, "wreck|x%.0f" % offset, def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT, 1.5,
				-1.0, Vector2(offset, -LEAD), Vector2(0.0, Tuning.WALK_SPEED),
				2.0 * LEAD / Tuning.WALK_SPEED)

## The patrol car on a straight route along x, met head on and walked beside the same way.
func _patrol(t: TestRunner, def: EventDef) -> void:
	var path := PackedVector2Array([Vector2(-3000.0, 0.0), Vector2(3000.0, 0.0)])
	for offset: float in [64.0, 96.0]:
		_walk(t, "patrol|off%.0f|meets" % offset, def, path[0], path, Vector2.RIGHT, 2.0, -1.0,
				Vector2(-3000.0 + 1200.0, offset), Vector2(-Tuning.WALK_SPEED, 0.0), 14.0)
		_walk(t, "patrol|off%.0f|beside" % offset, def, path[0], path, Vector2.RIGHT, 2.0, -1.0,
				Vector2(-3000.0 - 150.0, offset), Vector2(Tuning.WALK_SPEED, 0.0), 45.0)

## The policeman a patrol car lets out, set up directly (no car) on open ground with no warm-up, so that he
## exists from the walk's first tick, stands with his hand raised for `Tuning.WARNING_ALONE_MAX` and then
## chases her. She walks straight on from the origin along +x for 16 s; he starts `ahead` of her along her
## line and `side` of it. A patrol car lets him out once she is within `EventDef.HEAT_INVESTIGATE_WITHIN`.
func _officer(t: TestRunner, def: EventDef) -> void:
	if def.ends_the_day():
		push_error("the policeman out of the patrol car is expected to stop her, not to end the day")
		return
	for ahead: float in [0.0, 80.0, 160.0]:
		for side: float in [48.0, 96.0, 144.0]:
			var at := Vector2(ahead, side)
			_walk(t, "officer|ahead%.0f|side%.0f" % [ahead, side], def, at, PackedVector2Array(),
					(Vector2.ZERO - at).normalized(), 0.0, -1.0, Vector2.ZERO,
					Vector2(Tuning.WALK_SPEED, 0.0), 16.0)

## One walk: the instance set up on open ground hearing where she is, in the tree so a flock has its
## birds, stepped `warm` seconds unseen (or restored `spent_age` old), then she walks from
## `her` at `velocity` for `seconds`, or until it is gone or has caught her.
func _walk(t: TestRunner, tag: String, def: EventDef, at: Vector2, path: PackedVector2Array,
		facing: Vector2, warm: float, spent_age: float, her: Vector2, velocity: Vector2,
		seconds: float) -> void:
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(def, at, path, facing,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	t.add_child(instance)
	instance.set_process(false)
	if spent_age >= 0.0:
		instance.restore(EventSave.aged(spent_age))
	for _i in int(ceil(warm / STEP)):
		instance.step(STEP)
	var source := instance.source()
	var window := int(round(Tuning.EXPECTED_IMPACT_HORIZON / STEP))
	var landed: Array[float] = []
	var taken: Array[float] = []
	var bar := 0.0
	var elapsed := 0.0
	while elapsed < seconds:
		where.tell(her, Vector2.INF, null, false)
		instance.step(STEP)
		her += velocity * STEP
		elapsed += STEP
		if instance.is_gone():
			print("ZFEND|%s|%.2f|gone" % [tag, elapsed])
			break
		var rate := source.contribution_at(her)
		var incoming := rate * STEP
		var given := minf(DECAY * STEP, bar + incoming)
		bar = clampf(bar + incoming - given, 0.0, Tuning.METER_MAX)
		landed.append(incoming)
		taken.append(given)
		var landed_in_window := 0.0
		var taken_in_window := 0.0
		for k in range(maxi(0, landed.size() - window), landed.size()):
			landed_in_window += landed[k]
			taken_in_window += taken[k]
		var rim := maxf(0.0, landed_in_window - taken_in_window)
		source.set_her_motion(velocity, DECAY, 1.0)
		var gross := source.expected_gross_at(her)
		var series := source.projected_series()
		var whole := 0.0
		var ahead := bar
		var given_back := 0.0
		for k in series.size():
			var arriving := series[k] * ExcitementSource.SAMPLE_STEP
			whole += arriving
			var back := minf(DECAY * ExcitementSource.SAMPLE_STEP, ahead + arriving)
			given_back += back
			ahead = clampf(ahead + arriving - back, 0.0, Tuning.METER_MAX)
		var own_net := ExcitementSource.net_landed(gross, whole, given_back)
		source.set_expected_horizon(whole, given_back)
		var net := source.expected_impact_at(her)
		var with_the_stop := own_net
		if def.pursues():
			with_the_stop = maxf(own_net, def.pursuit().stop_excitement())
		if absf(net - own_net) > CHECK_TOLERANCE and absf(net - with_the_stop) > CHECK_TOLERANCE:
			_mismatches += 1
		var phase := "W" if instance.is_waiting() else ("T" if instance.is_telegraphing() else "L")
		if instance.is_chasing():
			phase += "c"
		if instance.has_stopped_her():
			phase += "s"
		if instance.is_on_its_way_out():
			phase += "o"
		var course := instance.caret_velocity()
		print("ZF|%s|%.2f|%.2f|%.2f|%.2f|%.2f|%d|%.2f|%.2f|%.2f|%.0f|%s|%.1f|%.1f|%.1f|%.1f" % [
				tag, elapsed, rate, gross, whole, net, 1 if source.will_be_lethal(her) else 0, bar,
				rim, landed_in_window, instance.global_position.distance_to(her), phase,
				instance.global_position.x, instance.global_position.y, course.x, course.y])
		if instance.is_lethal_at(her):
			print("ZFEND|%s|%.2f|caught" % [tag, elapsed])
			break
	instance.free()
