extends RefCounted
## **One source of each kind against a world that is only what this suite hands it**: the shared
## part every source keeps once (`ExcitementSource` — the ledger, the first landing, the netting),
## an event's source (`EventExcitement`) and a crowd body's (`CrowdExcitement`) each holding the
## rules that are only its own, and the door rule the world states once
## (`ExcitementSources.all_at()`).

func run(t: TestRunner) -> void:
	_test_the_ledger_is_a_sliding_sum_on_the_source_clock(t)
	_test_the_first_landing_is_told_once(t)
	_test_the_nets_sum_to_the_bar_rise(t)
	_test_an_event_caches_its_rate_on_its_age(t)
	_test_an_event_caret_reads_where_its_instance_says_she_is(t)
	_test_the_caret_strength_follows_her_place_and_motion(t)
	_test_a_muted_caret_answers_none_until_it_is_put_back(t)
	_test_the_raised_hand_alone_holds_the_doubled_caret_down(t)
	_test_an_outranked_source_projects_nothing(t)
	_test_a_sampled_source_leaves_the_series_its_gross_is_worked_from(t)
	_test_each_sample_asks_the_field_at_both_places_the_pair_will_stand(t)
	_test_a_source_in_reach_that_is_not_sampled_holds_its_present_rate(t)
	_test_a_source_that_lands_nothing_leaves_an_empty_series(t)
	_test_the_silent_distance_skip_answers_what_sampling_would(t)
	_test_a_flock_is_never_skipped_by_the_distance_of_its_node(t)
	_test_a_told_horizon_nets_the_shared_arithmetic(t)
	_test_no_caret_is_ever_lost(t)
	_test_a_crowd_body_is_never_cached(t)
	_test_a_crowd_body_jolt_widens_its_set(t)
	_test_a_held_door_is_the_whole_answer(t)

## A base source whose clock a test sets by hand.
class Clocked extends ExcitementSource:
	var now := 0.0

	## Overrides ExcitementSource.clock.
	func clock() -> float:
		return now

## A source on a course whose field depends on where each of the two stands, never only on how far
## apart they are, so a sample that holds either one still answers another number.
class Placed extends ExcitementSource:
	var its_velocity := Vector2.ZERO

	## Overrides ExcitementSource._projection_velocity.
	func _projection_velocity() -> Vector2:
		return its_velocity

	## Overrides ExcitementSource._projection_reach.
	func _projection_reach() -> float:
		return 1.0e6

	## Overrides ExcitementSource._projected_field.
	func _projected_field(its_place: Vector2, her_place: Vector2, _velocity: Vector2) -> float:
		return 1.0 + its_place.x * 0.001 + her_place.y * 0.002

## An event's source on a course the test sets, whatever its instance is doing, and at a rate no
## row carries, whatever phase it is in: the projection runs on the velocity and the rate it is
## handed, and a row quiet or still today is loud or moving a few seconds later.
class Coursed extends EventExcitement:
	var course := Vector2.ZERO
	var loud := 0.0

	## Overrides EventExcitement._projection_velocity.
	func _projection_velocity() -> Vector2:
		return course

	## Overrides EventExcitement._begin_the_projection.
	func _begin_the_projection(velocity: Vector2) -> void:
		super(velocity)
		_live_intensity = loud

## The same source with the silent-distance skip off, so every source in reach is sampled: what the
## skip has to answer as.
class Sampled extends Coursed:
	## Overrides EventExcitement._projection_silent_squared.
	func _projection_silent_squared() -> float:
		return INF

## A set of fixed pairs that holds her alone or not, as a test says.
class Fixed extends ExcitementSources:
	var pairs: Array = []
	var alone := false

	## Overrides ExcitementSources.sources_at.
	func sources_at(_at: Vector2) -> Array:
		return pairs

	## Overrides ExcitementSources.holds_her_alone.
	func holds_her_alone(_at: Vector2) -> bool:
		return alone

func _def(id: String, intensity: float, inner := 40.0, outer := 150.0) -> EventDef:
	var draft := EventDraft.new(id, Lattices.game())
	draft.field(FieldSpec.of(intensity, inner, outer))
	draft.warning(WarningSpec.lasting(0.0))
	return draft.build()

func _test_the_ledger_is_a_sliding_sum_on_the_source_clock(t: TestRunner) -> void:
	var body := Node2D.new()
	var source := Clocked.new(body)
	source.accumulate_landed(10.0)
	source.now = 1.0
	source.accumulate_landed(5.0)
	t.close_to(source.landed(), 15.0, "everything inside the window is summed", 0.0001)
	source.now = ExcitementSource.WINDOW + 0.5
	t.close_to(source.landed(), 5.0, "the first landing has left the window on the source's clock",
			0.0001)
	t.close_to(source.landed_ever(), 15.0, "and what has ever landed is never pruned", 0.0001)
	source.accumulate_landed(0.0)
	t.close_to(source.landed_ever(), 15.0, "nothing lands for a share of zero", 0.0001)
	body.free()

func _test_the_first_landing_is_told_once(t: TestRunner) -> void:
	var body := Node2D.new()
	var source := ExcitementSource.new(body)
	var told := [0]
	source.when_it_first_lands(func() -> void: told[0] += 1)
	source.accumulate_landed(0.0)
	t.check(told[0] == 0, "a share of nothing is not a landing")
	source.accumulate_landed(2.0)
	source.accumulate_landed(3.0)
	t.check(told[0] == 1, "the first landing is told, and only once (%d)" % told[0])
	body.free()

## The relationship the halo's colours rest on: each source's net, summed, is the bar's own rise
## while the decay is under what landed, and every net is zero together once it is not.
func _test_the_nets_sum_to_the_bar_rise(t: TestRunner) -> void:
	var landed := [12.0, 5.0, 3.0]
	var total := 20.0
	for decay: float in [4.0, 19.0]:
		var nets := 0.0
		for points: float in landed:
			nets += ExcitementSource.net_landed(points, total, decay)
		t.close_to(nets, total - decay, "the nets sum to what landed less the decay (%.0f)" % decay,
				0.0001)
	var none := 0.0
	for points: float in landed:
		none += ExcitementSource.net_landed(points, total, 25.0)
	t.check(none == 0.0, "a decay past everything landed leaves every net at zero")

## An event caches the rate its field gives at an age and a point until the source is told to
## work it out again (`invalidate_contribution()`). The cache is keyed on the event's age, so it
## goes stale in play when a phase changes, a mast is silenced or the event is moved, each of which
## clears it. The silenced mast's case, the cache primed and then the rate asked again in the same
## tick, is held by `tests/test_masts.gd`, `_test_silencing_one_mast_works_for_the_rest_of_the_day`
## (`contribution_at() answers zero in the same tick, not the pre-silence cache`), so it is not
## held twice here. What this holds is the cache answering the same at the same age and point and
## a row whose field peaks higher being charged more.
func _test_an_event_caches_its_rate_on_its_age(t: TestRunner) -> void:
	var instance := EventInstance.new()
	instance.setup(_def("cached", 20.0), Vector2.ZERO)
	var source := instance.source()
	var at := Vector2(60.0, 0.0)
	var first := source.contribution_at(at)
	t.check(first > 0.0 and first == instance.field_at(at, -1.0, Vector2.INF),
			"an event's rate on open ground is its field (%.2f/s)" % first)
	t.check(source.contribution_at(at) == first,
			"asked again at the same age and point, the cached rate answers")
	t.check(source.contribution_at(Vector2(1000.0, 0.0)) == 0.0,
			"and a point past its reach is charged nothing")
	var stronger := EventInstance.new()
	stronger.setup(_def("cached_stronger", 40.0), Vector2.ZERO)
	t.check(stronger.source().contribution_at(at) > first,
			"a row whose field peaks higher is charged more at the same point")
	stronger.free()
	instance.free()

## A lost day's beat takes a source's caret down and puts it back (`mute_caret()`).
func _test_a_muted_caret_answers_none_until_it_is_put_back(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cyclist")
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, Vector2(2000.0, 0.0)]),
			Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	for _i in int(ceil(def.telegraphs_for() / 0.1)) + 1:
		instance.step(0.1)
	where.tell(instance.global_position + Vector2(def.lethal_reach() * 0.5, 0.0))
	t.check(instance.source().caret_strength() == 2, "the caret is up while she is in its way")
	instance.source().mute_caret(true)
	t.check(instance.source().caret_strength() == 0, "muted, it answers none")
	instance.source().mute_caret(false)
	t.check(instance.source().caret_strength() == 2, "and put back, it answers as it did")
	instance.free()

func _test_an_event_caret_reads_where_its_instance_says_she_is(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cyclist")
	var instance_where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, Vector2(2000.0, 0.0)]),
			Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(instance_where))
	for _i in int(ceil(def.telegraphs_for() / 0.1)) + 1:
		instance.step(0.1)
	# Nobody has said where she is yet, so the caret is asked of `Vector2.INF`: an answer cached
	# for this age against that must not be the one she is given once she is told.
	t.check(instance.source().caret_strength() == 0, "with nobody to aim at there is no caret")
	instance_where.tell(instance.global_position + Vector2(def.lethal_reach() * 0.5, 0.0))
	t.check(instance.source().caret_strength() == 2,
			"her place told to the instance by its manager is where the caret measures her from")
	instance_where.tell(instance.global_position + Vector2(0.0, def.heard_within() * 4.0))
	t.check(instance.source().caret_strength() == 0,
			"and the answer moves with her inside one tick, keyed on where she is")
	instance.free()

## **A man who warns by his raised hand alone carries no doubled caret while his hand is up**, though
## she stands inside his reach, and carries it from his first charging frame: the unmarked van's two
## men give the same warning, told apart once he is out by the one each looks at. The same man
## without the setting is doubled red through his raised hand, so the check tells the setting from the man's field.
func _test_the_raised_hand_alone_holds_the_doubled_caret_down(t: TestRunner) -> void:
	var van_man := Shipped.rows().man_out_of(Shipped.hunting_van(),
			DaySpec.for_day(Tuning.REGION_WALL_FIRST_DAY))
	var unsilenced_draft := van_man.redraft()
	unsilenced_draft.warning(WarningSpec.lasting(Tuning.WARNING_ALONE_MAX))
	var unsilenced := unsilenced_draft.build()
	var strengths := {}
	for label: String in ["alone", "marked"]:
		var def := van_man if label == "alone" else unsilenced
		var her := WhereSheIs.nowhere()
		var man := EventInstance.new()
		man.setup(def, Vector2(20.0, 0.0), PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(her))
		her.tell(Vector2.ZERO)
		man.step(0.1)
		var through_the_hand := man.is_standing_for_its_notice() and man.is_telegraphing()
		var standing := man.source().caret_strength()
		for _i in int(ceil(def.telegraphs_for() / 0.1)) + 1:
			her.tell(Vector2.ZERO)
			man.step(0.1)
		strengths[label] = [through_the_hand, standing, man.source().caret_strength()]
		man.free()
	t.check(strengths["alone"][0] and strengths["alone"][1] != 2 and strengths["alone"][2] == 2,
			"the man who warns by his hand alone is not doubled while it is up, and is once he charges (%s)"
			% [strengths["alone"]])
	t.check(strengths["marked"][1] == 2,
			"the same man without the setting is doubled through his raised hand (%s)" % [strengths["marked"]])

func _test_an_outranked_source_projects_nothing(t: TestRunner) -> void:
	var instance := EventInstance.new()
	var moving := _def("moving", 30.0).redraft()
	moving.route(RouteSpec.at(80.0))
	var def := moving.build()
	instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, Vector2(2000.0, 0.0)]))
	var her := Vector2(200.0, 0.0)
	var gross := instance.source().expected_gross_at(her)
	instance.source().set_outranked(true)
	t.check(gross > 0.0 and instance.source().expected_gross_at(her) == 0.0,
			"a source outranked by another projects nothing (%.2f before)" % gross)
	t.check(instance.source().projected_series().is_empty(),
			"and leaves an empty series: nothing is projected to land")
	instance.free()

## A moving event, 30 a second at its centre, heading along the x axis at 80 px/s, and the point a
## standing player meets it from.
func _moving_event(intensity := 30.0) -> EventInstance:
	var instance := EventInstance.new()
	var moving := _def("moving", intensity).redraft()
	moving.route(RouteSpec.at(80.0))
	instance.setup(moving.build(), Vector2.ZERO,
			PackedVector2Array([Vector2.ZERO, Vector2(2000.0, 0.0)]))
	return instance

## **A sampled source's series is what its gross is worked from**: `sample_count()` entries, whose sum
## times the step, less the present rate over the horizon, times her sensitivity, is the gross
## (floored at zero), so its whole landing is at least its gross.
func _test_a_sampled_source_leaves_the_series_its_gross_is_worked_from(t: TestRunner) -> void:
	var instance := _moving_event()
	var source := instance.source()
	var her := Vector2(200.0, 0.0)
	var sensitivity := 0.8
	source.set_her_motion(Vector2.ZERO, 6.0, sensitivity)
	var gross := source.expected_gross_at(her)
	var series := source.projected_series()
	t.check(gross > 0.0, "the moving event is projected to land something (%.2f)" % gross)
	t.check(series.size() == ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON),
			"its series has one entry for each sample of the horizon (%d)" % series.size())
	var landing := 0.0
	for rate: float in series:
		landing += rate * ExcitementSource.SAMPLE_STEP
	var present := source.contribution_at(her)
	t.close_to((landing - present * Tuning.EXPECTED_IMPACT_HORIZON) * sensitivity, gross,
			"the series' landing less the present rate over the horizon, scaled by her " +
			"sensitivity, is the gross", 1e-6)
	t.check(landing * sensitivity >= gross, "so its whole landing is at least its gross")
	instance.free()

## **Each sample asks the field where the source will be and where she will be**, both moved along
## their courses by the sample's time: the source from where it stands by its velocity, she from
## where she is by hers. A sample that held either one still would answer another number here.
func _test_each_sample_asks_the_field_at_both_places_the_pair_will_stand(t: TestRunner) -> void:
	var body := Node2D.new()
	body.position = Vector2(100.0, 50.0)
	var source := Placed.new(body)
	source.its_velocity = Vector2(80.0, -40.0)
	source.set_her_motion(Vector2(0.0, -60.0), 6.0, 1.0)
	source.expected_gross_at(Vector2(0.0, 300.0))
	var series := source.projected_series()
	t.check(series.size() == ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON),
			"the projection took a sample for each step of the horizon (%d)" % series.size())
	var worst := 0.0
	for i in series.size():
		var time := float(i + 1) * ExcitementSource.SAMPLE_STEP
		var its_place := Vector2(100.0, 50.0) + Vector2(80.0, -40.0) * time
		var her_place := Vector2(0.0, 300.0) + Vector2(0.0, -60.0) * time
		worst = maxf(worst, absf(series[i] - (1.0 + its_place.x * 0.001 + her_place.y * 0.002)))
	t.check(worst < 1e-4, "each sample is the field at the two places they stand at its time (%.6f off)"
			% worst)
	body.free()

## **Both bodies still beside a steady field**: the gross stays 0 (nothing changes), and the series
## holds the present rate at every sample, since the thing keeps landing on her.
func _test_a_source_in_reach_that_is_not_sampled_holds_its_present_rate(t: TestRunner) -> void:
	var instance := EventInstance.new()
	instance.setup(_def("steady", 3.0, 600.0, 800.0), Vector2.ZERO)
	var source := instance.source()
	var her := Vector2(100.0, 0.0)
	var present := source.contribution_at(her)
	t.check(present > 0.0 and source.expected_gross_at(her) == 0.0,
			"a still thing beside a still mother gains nothing above what lands now")
	var series := source.projected_series()
	var held := series.size() == ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON)
	for rate: float in series:
		held = held and rate == present
	t.check(held, "and its series holds the present rate (%.2f) at every sample" % present)
	instance.free()

## A source out of reach for the whole horizon, and one her line passes beyond its silent distance,
## leave an empty series, as does one that is outranked (above).
func _test_a_source_that_lands_nothing_leaves_an_empty_series(t: TestRunner) -> void:
	var moving := _moving_event()
	moving.source().set_her_motion(Vector2.ZERO, 6.0, 1.0)
	t.check(moving.source().expected_gross_at(Vector2(200.0, 0.0)) > 0.0
			and not moving.source().projected_series().is_empty(),
			"asked where it is projected to land, it has a series")
	t.check(moving.source().expected_gross_at(Vector2(9000.0, 0.0)) == 0.0
			and moving.source().projected_series().is_empty(),
			"asked from beyond its reach for the whole horizon, the series is empty again")
	moving.free()
	var walker := CrowdAgent.new(CrowdAgent.Kind.WALKER)
	walker.mood().set_her_motion(Vector2(Tuning.WALK_SPEED, 0.0), 6.0, 1.0)
	var passing := Vector2(-200.0, 4.0 * Tuning.PEDESTRIAN_OUTER_RADIUS)
	t.check(walker.mood().expected_gross_at(passing) == 0.0
			and walker.mood().projected_series().is_empty(),
			"a line that passes beyond a crowd body's silent distance leaves an empty series")
	walker.free()

## **The skip by silent distance changes no answer**, for every row of the catalogue: a source that
## skips and one that samples every time, on the same instance, give the same gross and the same
## series, with the pair's closest approach in the horizon at, just inside and just outside the
## row's `EventDef.silent_beyond()`, and well inside it where the field is heard, at the start, the
## middle and the end of the five seconds, abeam of and ahead of its course, standing and fast, she
## still, walking and running. An empty series and one of zeros are one answer: the halo sums it. The
## same two sources are asked over and over, far and near by turns, as she is carried about.
func _test_the_silent_distance_skip_answers_what_sampling_would(t: TestRunner) -> void:
	var node := Vector2(300.0, -200.0)
	var courses: Array[Vector2] = [Vector2.ZERO, Vector2(90.0, 0.0), Vector2(0.0, -320.0)]
	var hers: Array[Vector2] = [Vector2.ZERO, Vector2(Tuning.WALK_SPEED, 0.0),
			Vector2(1.0, 1.0).normalized() * Tuning.RUN_SPEED]
	var shares: Array[float] = [1.02, 1.001, 0.999, 0.9, 0.75, 0.6, 0.45, 0.3, 0.0]
	var times: Array[float] = [ExcitementSource.SAMPLE_STEP, 2.5, Tuning.EXPECTED_IMPACT_HORIZON]
	var rows := 0
	var heard_rows := 0
	var skipped := 0
	var differed := PackedStringArray()
	for def: EventDef in CatalogueRows.every():
		if def.is_a_flock():
			continue
		rows += 1
		var instance := EventInstance.new()
		instance.setup(def, node, PackedVector2Array(), Vector2.RIGHT)
		var skipping := Coursed.new(instance)
		var sampling := Sampled.new(instance)
		for source: Coursed in [skipping, sampling]:
			source.use_row_and_where_she_is(def, WhereSheIs.nowhere())
			source.loud = maxf(maxf(def.peak(), def.field().core_rate()), 1.0) * 2.0
		var heard := false
		for course in courses:
			for her_velocity in hers:
				var closing := her_velocity - course
				if closing.is_zero_approx():
					continue
				for source: Coursed in [skipping, sampling]:
					source.course = course
					source.set_her_motion(her_velocity)
				var along := closing.normalized()
				for aside: Vector2 in [along.orthogonal(), -along.orthogonal(), -along, along]:
					for share in shares:
						for time in times:
							var her := node + aside * def.silent_beyond() * share - closing * time
							var gross := skipping.expected_gross_at(her)
							var series := skipping.projected_series()
							var full := sampling.expected_gross_at(her)
							var full_series := sampling.projected_series()
							heard = heard or full > 0.0
							if series.is_empty() and not full_series.is_empty():
								skipped += 1
							if gross != full or not _same_landing(series, full_series):
								differed.append("%s at %.3f of its silent distance" % [def.id(), share])
		if heard:
			heard_rows += 1
		instance.free()
	t.check(rows > 0 and heard_rows > rows / 2 and skipped > 0,
			"the sweep asked %d rows, %d of them heard, and left %d projections out"
			% [rows, heard_rows, skipped])
	t.check(differed.is_empty(),
			"skipped or sampled, the answer is the same (%d differed: %s)"
			% [differed.size(), ", ".join(differed.slice(0, 3))])

## Whether two series land the same: equal, or one empty and the other all zeros.
static func _same_landing(a: PackedFloat64Array, b: PackedFloat64Array) -> bool:
	if a.size() == b.size():
		return a == b
	for rate: float in (b if a.is_empty() else a):
		if rate != 0.0:
			return false
	return a.is_empty() or b.is_empty()

## A flock's birds charge from away from its node, so the node's silent distance says nothing of
## what she will walk into: one with a bird far past it is still projected.
func _test_a_flock_is_never_skipped_by_the_distance_of_its_node(t: TestRunner) -> void:
	var flock := EventInstance.new()
	flock.setup(Shipped.rows().by_id("pigeon_flock"), Vector2.ZERO)
	t.add_child(flock)
	flock.set_process(false)
	var bird := Vector2(flock.row().silent_beyond() * 1.2, 0.0)
	flock.birds()[0].place(bird)
	var source := flock.source()
	source.set_her_motion(Vector2(0.0, -Tuning.WALK_SPEED))
	source.expected_gross_at(bird + Vector2(0.0, Tuning.WALK_SPEED))
	var landing := 0.0
	for rate: float in source.projected_series():
		landing += rate
	t.check(landing > 0.0,
			"walking onto a bird far past its flock's silent distance, she is projected to hear it")
	flock.free()

## **Told a horizon, the net is the shared arithmetic exactly**: `net_landed()` of the gross, the
## total landing and the decay taken; untold, the gross less the whole nominal decay.
func _test_a_told_horizon_nets_the_shared_arithmetic(t: TestRunner) -> void:
	var told := _moving_event(60.0)
	var untold := _moving_event(60.0)
	var her := Vector2(200.0, 0.0)
	for instance: EventInstance in [told, untold]:
		instance.source().set_her_motion(Vector2.ZERO, 6.0, 1.0)
	var gross := told.source().expected_gross_at(her)
	t.check(gross > 30.0, "the event is projected to land over the nominal decay (%.1f)" % gross)
	told.source().set_expected_horizon(gross * 3.0, 7.0)
	t.check(told.source().expected_impact_at(her)
			== ExcitementSource.net_landed(gross, gross * 3.0, 7.0),
			"told a horizon, the net is net_landed of the gross, the total landing and the decay taken")
	t.check(untold.source().expected_impact_at(her)
			== maxf(gross - 6.0 * Tuning.EXPECTED_IMPACT_HORIZON, 0.0),
			"untold, the net is the gross less the whole nominal decay")
	told.free()
	untold.free()

## **No caret is ever lost**: a source told a horizon whose decay taken is at most the nominal decay
## and whose total landing is at least its gross never nets below the same source told the nominal
## decay and the gains' total (its own gross, alone). Held over a small table: the decay taken at the
## nominal, half of it and none, the landing at the gross and at twice it.
func _test_no_caret_is_ever_lost(t: TestRunner) -> void:
	var instance := _moving_event(60.0)
	var source := instance.source()
	var her := Vector2(200.0, 0.0)
	source.set_her_motion(Vector2.ZERO, 6.0, 1.0)
	var gross := source.expected_gross_at(her)
	var nominal := 6.0 * Tuning.EXPECTED_IMPACT_HORIZON
	source.set_expected_horizon(gross, nominal)
	var as_built := source.expected_impact_at(her)
	t.check(gross > nominal and as_built > 0.0, "the as-built net is above zero (%.1f)" % as_built)
	for taken: float in [nominal, nominal * 0.5, 0.0]:
		for landing: float in [gross, gross * 2.0]:
			source.set_expected_horizon(landing, taken)
			t.check(source.expected_impact_at(her) >= as_built - 1e-9,
					"told %.0f landing and %.1f decay taken, the net is not below the as-built"
					% [landing, taken])
	instance.free()


func _test_a_crowd_body_is_never_cached(t: TestRunner) -> void:
	var walker := CrowdAgent.new(CrowdAgent.Kind.WALKER)
	var at := Vector2(Tuning.PEDESTRIAN_INNER_RADIUS * 0.5, 0.0)
	var before := walker.mood().contribution_at(at)
	walker.position = Vector2(-Tuning.PEDESTRIAN_OUTER_RADIUS * 3.0, 0.0)
	t.check(before > 0.0 and walker.mood().contribution_at(at) == 0.0,
			"a body moved from outside its own frame answers from where it is, its clock unmoved")
	walker.position = Vector2.ZERO
	walker.mood().startle(30.0, 1.0, 45.0, Tuning.CAR_HORN_OUTER_RADIUS)
	t.check(walker.mood().contribution_at(at) > before,
			"and a startle shows on the same frame it happens")
	walker.free()

func _test_a_crowd_body_jolt_widens_its_set(t: TestRunner) -> void:
	var crowd := Crowd.new()
	var narrow := crowd.sources().silent_beyond()
	var car := CrowdAgent.new(CrowdAgent.Kind.CAR)
	car.mood().hear_in(crowd.sources())
	car.mood().startle(30.0, 1.0, 45.0, 900.0)
	t.check(crowd.sources().silent_beyond() >= 900.0 / (1.0 - Tuning.FIELD_ECCENTRICITY_MAX)
			and crowd.sources().silent_beyond() > narrow,
			"a jolt wider than any body's field widens what its crowd's sweep skips beyond")
	car.free()
	crowd.free()

func _test_a_held_door_is_the_whole_answer(t: TestRunner) -> void:
	var world := WorldContext.new()
	var door_body := Node2D.new()
	var street_body := Node2D.new()
	var door := Fixed.new()
	door.pairs = [[ExcitementSource.new(door_body), 7.0]]
	var street := Fixed.new()
	street.pairs = [[ExcitementSource.new(street_body), 3.0]]
	var sets: Array[ExcitementSources] = [door, street]
	world.use_excitement_sources(sets)
	t.close_to(_total_at_the_origin(world), 10.0,
			"with nobody held, every set's pairs are summed", 0.0001)
	t.check(world.excitement_sources_at(Vector2.ZERO).size() == 2
			and world.excitement_sources_at(Vector2.ZERO)[0] == door.pairs[0],
			"in the sets' own order")
	door.alone = true
	t.close_to(_total_at_the_origin(world), 7.0,
			"inside a held door its toll is the whole answer", 0.0001)
	var swapped: Array[ExcitementSources] = [street, door]
	world.use_excitement_sources(swapped)
	t.close_to(_total_at_the_origin(world), 7.0,
			"whichever order the sets are handed in", 0.0001)
	door_body.free()
	street_body.free()
	world.free()

## What the meter would be charged at the origin: every pair the world answers, summed.
func _total_at_the_origin(world: WorldContext) -> float:
	var total := 0.0
	for pair: Array in world.excitement_sources_at(Vector2.ZERO):
		total += pair[1]
	return total

## The caret's own 0/1/2 strength follows where she is and how she moves: a loose dog that ends
## the day on contact (a copy of its row with lethal set) is amber when she is far off and
## closing on it, doubled red with her on it, and nothing with her away and still.
func _test_the_caret_strength_follows_her_place_and_motion(t: TestRunner) -> void:
	var def := _made_lethal(Shipped.rows().by_id("loose_dog"))
	var her := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(def, Vector2(300.0, 300.0), PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(her))
	var here := instance.global_position
	var states := [
		[Vector2(400.0, 0.0), Vector2.ZERO, 0],
		[Vector2(150.0, 0.0), Vector2(-100.0, 0.0), 1],
		[Vector2.ZERO, Vector2.ZERO, 2],
		[Vector2(400.0, 0.0), Vector2.ZERO, 0],
	]
	var strengths := []
	for state: Array in states:
		her.tell(here + state[0])
		instance.source().set_her_motion(state[1])
		strengths.append(instance.source().caret_strength())
	t.check(strengths == [0, 1, 2, 0],
			"she is far off, closing, on it and far off again (%s)" % [strengths])
	instance.free()

## A copy of `def` that ends the day at its core, the catalogue's own row left as it is, since
## every suite shares it: made the way the game makes a derived row (`EventDef.at_heat()`,
## `as_warned_first()`), a redraft, which shares the row's body value.
static func _made_lethal(def: EventDef) -> EventDef:
	var draft := def.redraft()
	draft.lethal(LethalSpec.at_its_core())
	return draft.build()

