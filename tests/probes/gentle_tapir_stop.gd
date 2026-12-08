extends RefCounted
## Measurement probe for the record gentle-tapir (the policeman a patrol car lets out carries the amber
## caret before his stop): the policeman is walked alone and one `GS` line is printed per walk, which says
## when he stops her, when his amber caret (`ExcitementSource.expected_impact_at()` at
## `Tuning.EXPECTED_IMPACT_POINTS` or more) is up and what his rim and the bar do over the stop. Not a suite:
## it prints rather than asserts, and runs only by name:
##
##     tools/test.sh probes/gentle_tapir_stop.gd
##
## **The walks.** Four grounds (the bar gives back `Tuning.EXCITEMENT_DECAY_WALKING` times 0.02 on a main
## road, 1.0 on an ordinary street, 1.5 in a precinct, 2.0 on calm ground) from a bar of 0 and of 30, and
## for each nine walks: he starts `ahead` of her along +x by 0, 80 and 160 px and `side` of her line by 48,
## 96 and 144 px, and she walks +x at `Tuning.WALK_SPEED` for 16 s. Then, on the ordinary street from a
## calm bar, 48, 96 and 144 px away: he behind her as she walks (`away`) and runs (`runaway`), ahead of
## her as she walks (`toward`), beside her as she stands (`still`, 8 s) and as she runs along +x
## (`runacross`); and the one walk with the baby asleep (`asleep`, `Baby.SLEEPING_SENSITIVITY`).
##
## **The caret is read from the source in the halo's order**: her motion told, the gross asked, the series read
## (times her sensitivity), the horizon told with `set_expected_horizon()` (the bar stepped through it by
## the rule `Baby` steps it by), then `expected_impact_at()` asked. The probe holds no copy of the rule
## under test. The rim is `tall_otter_follow.gd`'s: what landed in the last 5 s less the decay the bar took in
## them.
##
## **The line:** `GS|tag|stops her at|hand down at|first amber|amber ticks before the stop/ticks before the
## stop|amber ticks from the stop on|doubled red ticks|bar before the stop|bar at its top|rise|top rim|rim 30
## at|rim 40 at|top net before the stop`. A walk where he never stops her prints `-` in the stop columns and
## counts the whole walk as before the stop. The bar's top and the rise are read from the stop on.
##
## **Its limits:** open ground with no walls, no crowd, no patrol car and one source; the bar's decay is the
## walking decay times the ground's multiplier on every walk, the standing and the running ones included (in
## the game standing gives nothing back and running gives back half the walking rate); her own noise
## is not on the bar; she keeps walking (or standing, or running) through the stop, which in the game does not
## hold her either (`EventOfficer.stand_with_her()` holds him).
const STEP := 0.05
const GROUNDS: Array[float] = [0.02, 1.0, 1.5, 2.0]
const BARS: Array[float] = [0.0, 30.0]
const AHEADS: Array[float] = [0.0, 80.0, 160.0]
const SIDES: Array[float] = [48.0, 96.0, 144.0]
const DISTANCES: Array[float] = [48.0, 96.0, 144.0]

var _def: EventDef = null

func run(t: TestRunner) -> void:
	_def = Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(8))
	var walking := Vector2(Tuning.WALK_SPEED, 0.0)
	var running := Vector2(Tuning.RUN_SPEED, 0.0)
	var street := Tuning.EXCITEMENT_DECAY_WALKING
	for multiplier: float in GROUNDS:
		for bar: float in BARS:
			for ahead: float in AHEADS:
				for side: float in SIDES:
					_walk(t, "ground%.2f|bar%.0f|ahead%.0f|side%.0f" % [multiplier, bar, ahead, side],
							Vector2(ahead, side), walking, false, 1.0, street * multiplier, bar, 16.0)
	for d: float in DISTANCES:
		_walk(t, "away|%.0f" % d, Vector2(-d, 0.0), walking, false, 1.0, street, 0.0, 16.0)
		_walk(t, "runaway|%.0f" % d, Vector2(-d, 0.0), running, true, 1.0, street, 0.0, 16.0)
		_walk(t, "toward|%.0f" % d, Vector2(d + 80.0, 0.0), walking, false, 1.0, street, 0.0, 16.0)
		_walk(t, "still|%.0f" % d, Vector2(0.0, d), Vector2.ZERO, false, 1.0, street, 0.0, 8.0)
		_walk(t, "runacross|%.0f" % d, Vector2(0.0, d), running, true, 1.0, street, 0.0, 16.0)
	_walk(t, "asleep|ahead0|side96", Vector2(0.0, 96.0), walking, false, Baby.SLEEPING_SENSITIVITY,
			street, 0.0, 16.0)
	t.check(true, "a probe asserts nothing")

## One walk: the policeman set up on open ground at `at`, facing her, in the tree with no warm-up, hearing
## where she is; she starts at the origin and goes at `velocity` for `seconds` or until he is gone.
func _walk(t: TestRunner, tag: String, at: Vector2, velocity: Vector2, runs: bool, sensitivity: float,
		decay: float, bar_at_start: float, seconds: float) -> void:
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(_def, at, PackedVector2Array(), (Vector2.ZERO - at).normalized(),
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	t.add_child(instance)
	instance.set_process(false)
	var source := instance.source()
	var window := int(round(Tuning.EXPECTED_IMPACT_HORIZON / STEP))
	var landed: Array[float] = []
	var taken: Array[float] = []
	var bar := bar_at_start
	var her := Vector2.ZERO
	var elapsed := 0.0
	var stopped_at := -1.0
	var hand_down_at := -1.0
	var first_amber := -1.0
	var amber_before := 0
	var ticks_before := 0
	var amber_after := 0
	var red := 0
	var bar_before := bar_at_start
	var bar_top := 0.0
	var top_rim := 0.0
	var rim_30 := -1.0
	var rim_40 := -1.0
	var top_net := 0.0
	while elapsed < seconds:
		where.tell(her, Vector2.INF, null, runs, sensitivity >= 1.0)
		instance.step(STEP)
		her += velocity * STEP
		elapsed += STEP
		if instance.is_gone():
			break
		var incoming := source.contribution_at(her) * sensitivity * STEP
		var given := minf(decay * STEP, bar + incoming)
		var bar_was := bar
		bar = clampf(bar + incoming - given, 0.0, Tuning.METER_MAX)
		landed.append(incoming)
		taken.append(given)
		var landed_in_window := 0.0
		var taken_in_window := 0.0
		for k in range(maxi(0, landed.size() - window), landed.size()):
			landed_in_window += landed[k]
			taken_in_window += taken[k]
		var rim := maxf(0.0, landed_in_window - taken_in_window)
		source.set_her_motion(velocity, decay, sensitivity)
		source.expected_gross_at(her)
		var series := source.projected_series()
		var whole := 0.0
		var ahead := bar
		var given_back := 0.0
		for k in series.size():
			var arriving := series[k] * sensitivity * ExcitementSource.SAMPLE_STEP
			whole += arriving
			var back := minf(decay * ExcitementSource.SAMPLE_STEP, ahead + arriving)
			given_back += back
			ahead = clampf(ahead + arriving - back, 0.0, Tuning.METER_MAX)
		source.set_expected_horizon(whole, given_back)
		var net := source.expected_impact_at(her)
		var amber := net >= Tuning.EXPECTED_IMPACT_POINTS
		if hand_down_at < 0.0 and not instance.is_telegraphing():
			hand_down_at = elapsed
		if stopped_at < 0.0 and instance.has_stopped_her():
			stopped_at = elapsed
			bar_before = bar_was
		if stopped_at < 0.0:
			ticks_before += 1
			if amber:
				amber_before += 1
			top_net = maxf(top_net, net)
		else:
			bar_top = maxf(bar_top, bar)
			if amber:
				amber_after += 1
		if amber and first_amber < 0.0:
			first_amber = elapsed
		if source.will_be_lethal(her):
			red += 1
		top_rim = maxf(top_rim, rim)
		if rim_30 < 0.0 and rim >= 30.0:
			rim_30 = elapsed
		if rim_40 < 0.0 and rim >= 40.0:
			rim_40 = elapsed
	var stopped := stopped_at >= 0.0
	print("GS|%s|%s|%s|%s|%d/%d|%d|%d|%s|%s|%s|%.1f|%s|%s|%.1f" % [tag, _time(stopped_at),
			_time(hand_down_at), _time(first_amber), amber_before, ticks_before, amber_after, red,
			("%.1f" % bar_before) if stopped else "-", ("%.1f" % bar_top) if stopped else "-",
			("%.1f" % (bar_top - bar_before)) if stopped else "-", top_rim, _time(rim_30),
			_time(rim_40), top_net])
	instance.free()

## A time in seconds as the line prints it, or `-` where it never came.
func _time(seconds: float) -> String:
	return "%.2f" % seconds if seconds >= 0.0 else "-"
