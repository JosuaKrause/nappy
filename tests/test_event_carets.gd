extends RefCounted
## The danger mark a live event carries on itself: the caret above it (`EventInstance`'s own
## drawing, asked of the recording drawer it is handed), and what decides it, the net the event's
## source projects for her (`expected_impact_at()`, `will_be_lethal()`) over the same field the
## present rate is. Which things get a mark and which do not: a stationary thing she stands in is
## unmarked, walking toward one earns a caret, the caret follows the pulse and agrees with the halo
## past its horizon, two sources share the decay the way the halo does, a cat dashing at her is
## unmarked, a pack of schoolchildren is marked as its projection says on her line and not across the
## street, the street chase running straight through a standing player is never red, a cyclist or a thing telegraphing on course is the doubled red and one passing wide is
## not, a caret is hollow while its thing is in its warning and filled once it starts, the man a
## patrol car lets out carries the amber caret from the moment he is about to stop her until he has (and
## none while she runs away from him, while the baby sleeps or while a door holds her), the mark
## still breathes, and a figure drawn as layers of its own carries it over them. The danger vocabulary's other half (the crowd's marks, the cue
## over the player, the screen edge and the pram) is `test_danger.gd`'s.
##
## Each event is a real `EventInstance` of its row, set up with no manager and no map and handed a
## recording drawer before `setup()`, as the spawner hands the real one: the mark is the event's own
## drawing and projection, so a stand-in would answer nothing.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

const STEP := 1.0 / 60.0

## The events' atlas page, held for the suite: an event in the tree is drawn on real frames, and the
## game hands each the library it draws from.
var _atlas := AtlasLibrary.new()

func run(t: TestRunner) -> void:
	_atlas.acquire(&"events")
	_atlas.acquire(SidewalkFilling.PAGE)
	_atlas.acquire(SidewalkPeople.PAGE)
	await _test_a_stationary_thing_she_stands_in_is_unmarked(t)
	_test_walking_toward_a_stationary_thing_earns_a_caret(t)
	_test_the_caret_matches_the_halo_after_the_horizon(t)
	_test_the_caret_follows_a_pulse_across_its_horizon(t)
	_test_two_sources_share_the_decay_the_way_the_halo_does(t)
	await _test_a_cat_dashing_at_her_is_unmarked(t)
	await _test_schoolchildren_are_marked_as_their_projection_says(t)
	await _test_the_street_chase_running_at_her_is_never_red(t)
	await _test_a_cyclist_on_course_is_red_one_passing_wide_is_not(t)
	await _test_a_telegraphing_lethal_thing_on_course_is_still_red(t)
	await _test_a_caret_is_hollow_while_its_thing_warns_and_filled_once_it_starts(t)
	await _test_the_man_a_patrol_car_lets_out_carries_the_amber_caret_before_his_stop(t)
	await _test_the_mark_still_breathes(t)
	await _test_a_figure_in_parts_carries_its_caret_over_them(t)
	await _test_a_caret_under_an_overhang_is_drawn_over_it(t)
	_atlas.release(SidewalkPeople.PAGE)
	_atlas.release(SidewalkFilling.PAGE)
	_atlas.release(&"events")

# ------------------------------------------------------------------- the mark ---

## **Both held still, a stationary thing earns no caret** — neither its own field nor her own
## motion changes under the projection, which is the halo's job to report from the moment she is
## in reach at all. A source never told her motion (`set_her_motion()`) has her held still, so the
## test, which tells it none, is exactly this case. See `_test_walking_toward_a_stationary_thing_earns_a_
## caret` for the one PLAYTEST-115 overturned: the same café, her walking toward it.
func _test_a_stationary_thing_she_stands_in_is_unmarked(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cafe_tables")
	t.check(def != null and not def.moves(), "cafe_tables is a stationary row")
	if not def:
		return
	var where := WhereSheIs.nowhere()
	var instance := _instance(def, PackedVector2Array(), where)
	where.tell(instance.global_position)
	t.check((await _carets(t, instance)).is_empty(),
			"a café she is standing in front of carries no caret at all")
	instance.free()

## *(2026-09-20, overturning 2026-09-08's "I don't want a caret when walking into a car from the
## side": "caret communicates anticipated net gain. basically if I keep doing what I'm doing I
## very likely get that amount in net gain".)* The same stationary café as the test above, her
## position no longer held fixed: walking straight at it from outside its own field, at
## `Tuning.WALK_SPEED` and no decay given back, the projection now nets something, because in five
## seconds of carrying on she really is about to be inside it.
func _test_walking_toward_a_stationary_thing_earns_a_caret(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cafe_tables")
	if not def:
		return
	var instance := _instance(def)
	var approach := Vector2(-def.heard_within() - 30.0, 0.0)
	instance.source().set_her_motion(Vector2(Tuning.WALK_SPEED, 0.0), 0.0, 1.0)
	t.check(instance.source().expected_impact_at(approach) > 0.0,
			"walking straight at a stationary café five seconds out nets something, unlike " +
			"standing in front of it")
	instance.free()

## The test of done PLAYTEST-115 states directly: *"if I keep doing what I'm doing I very likely
## get that amount in net gain (so the halo will match roughly the caret if that happens)".* A
## single stationary, unpulsed source — no telegraph and no pulse to keep the comparison to the
## one thing under test, since the caret's own projection freezes the row's rate at the moment it
## is asked and a live pulse or telegraph evolving underneath the walk is a second variable this
## test does not want — a straight pass at a constant `Tuning.WALK_SPEED` for the whole horizon,
## exactly what the projection assumes. The suite plays the halo's frame (`_tell_the_horizon()`: ask
## every gross, read every series back, sum, step a reference bar through the sum, tell the horizon),
## then walks the pass at sixty steps a second stepping the same reference for what the bar gives
## back, and holds the halo's own backward arithmetic, `ExcitementSource.net_landed()` of what
## landed, of what everything landed and of the decay the reference bar gave back, to the caret
## within a few points of a hundred-point bar.
##
## **Three passes**, each a case the old accounting got wrong or the rule has to keep:
## an empty bar with the field met late, where a calm bar gives back only what has arrived and the
## whole 30 points of nominal decay would hide a caret that the rim then earns; a bar at 50, which
## has every point of the decay to give, where the caret is the gross less the whole 30; and the
## same late pass beside a second, wide field landing a steady 3 a second the whole way, where the
## decay is shared over everything that lands, so the newcomer's caret is what its rim then shows and
## the steady thing, whose gain above the present is nothing, carries none.
func _test_the_caret_matches_the_halo_after_the_horizon(t: TestRunner) -> void:
	var horizon := Tuning.EXPECTED_IMPACT_HORIZON
	var nominal := Tuning.EXCITEMENT_DECAY_WALKING * horizon
	# The late pass ends 75px short of the field's middle, the loaded one half the horizon's walk past it.
	var ground := Tuning.WALK_SPEED * horizon
	var late := -ground - 75.0
	var loaded_start := -ground * 0.5

	var calm := _the_pass(late, 0.0, false)
	var calm_gross: float = calm["gross"]
	var calm_caret: float = calm["caret"]
	t.check(calm_gross > 20.0,
			"pass 1: a pass that meets the field late still projects over 20 (%.1f)" % calm_gross)
	t.check(calm_gross - nominal < 3.0,
			"pass 1: the whole nominal decay would read the caret near nothing (%.1f)"
					% (calm_gross - nominal))
	var calm_rise: float = calm["rise"]
	t.check(calm_rise > 10.0, "pass 1: and the bar still rises by more than 10 (%.1f)" % calm_rise)
	var calm_rim: float = calm["rim"]
	t.close_to(calm_rim, calm_caret,
			"pass 1: on an empty bar the caret matches the halo's net after the horizon, within " +
			"a few points of a hundred-point bar", 3.0)

	var loaded := _the_pass(loaded_start, 50.0, false)
	var loaded_gross: float = loaded["gross"]
	var loaded_caret: float = loaded["caret"]
	var loaded_rim: float = loaded["rim"]
	t.close_to(loaded_gross - nominal, loaded_caret,
			"pass 2: a bar at 50 has the whole decay to give back, so the caret is the gross " +
			"less the whole 30", 1e-6)
	t.close_to(loaded_rim, loaded_caret,
			"pass 2: and matches the halo's net after the horizon", 3.0)

	var beside := _the_pass(late, 0.0, true)
	var beside_caret: float = beside["caret"]
	var beside_rim: float = beside["rim"]
	var steady_caret: float = beside["steady_caret"]
	t.close_to(beside_rim, beside_caret,
			"pass 3: beside a steady thing the newcomer's caret is the net its rim then shows, " +
			"the decay shared over everything that lands", 3.0)
	t.check(beside_caret < calm_caret,
			"pass 3: and below the caret it has alone, the steady thing sharing the decay")
	t.close_to(steady_caret, 0.0,
			"pass 3: the steady thing gains nothing above what lands now, so it carries no caret", 1e-9)

## Walks one pass of the suite's late-field row at `Tuning.WALK_SPEED` from `start_x` on a bar
## holding `bar`, beside a second wide flat field landing a steady 3 a second the whole way when
## `with_a_steady_thing`. Plays the halo's frame at the start and reads the newcomer's caret and
## gross, then walks the horizon at sixty steps a second, landing each field's share and stepping a
## reference bar. Answers the caret, the gross, the steady thing's caret, the rim's net after the
## walk and the bar's rise.
func _the_pass(start_x: float, bar: float, with_a_steady_thing: bool) -> Dictionary:
	var draft := EventDraft.new("caret_matches_halo", Lattices.game())
	draft.field(FieldSpec.of(30.0, 40.0, 200.0))
	draft.warning(WarningSpec.lasting(0.0))
	var newcomer := _instance(draft.build())
	newcomer.global_position = Vector2(0.0, 20.0)
	var steady: EventInstance = null
	var instances: Array[EventInstance] = [newcomer]
	if with_a_steady_thing:
		var steady_draft := EventDraft.new("caret_steady_beside", Lattices.game())
		steady_draft.field(FieldSpec.of(3.0, 800.0, 1000.0))
		steady_draft.warning(WarningSpec.lasting(0.0))
		steady = _instance(steady_draft.build())
		steady.global_position = Vector2(0.0, -20.0)
		instances.append(steady)
	var player_velocity := Vector2(Tuning.WALK_SPEED, 0.0)
	var decay := Tuning.EXCITEMENT_DECAY_WALKING
	var player_pos := Vector2(start_x, 0.0)
	var sources: Array[ExcitementSource] = []
	for instance in instances:
		instance.source().set_her_motion(player_velocity, decay, 1.0)
		sources.append(instance.source())
	var gross := newcomer.source().expected_gross_at(player_pos)
	_tell_the_horizon(sources, player_pos, bar, decay)
	var caret := newcomer.source().expected_impact_at(player_pos)
	var steady_caret := steady.source().expected_impact_at(player_pos) if steady else 0.0

	var held := bar
	var taken := 0.0
	for i in int(round(Tuning.EXPECTED_IMPACT_HORIZON / STEP)):
		var arriving := 0.0
		for instance in instances:
			instance.step(STEP)
		player_pos += player_velocity * STEP
		for instance in instances:
			var contribution := instance.source().contribution_at(player_pos)
			if contribution > 0.0:
				instance.source().accumulate_landed(contribution * STEP)
				arriving += contribution * STEP
		taken += minf(decay * STEP, held + arriving)
		held = clampf(held + arriving - decay * STEP, 0.0, Tuning.METER_MAX)
	var total_landed := 0.0
	for instance in instances:
		total_landed += instance.source().landed()
	var rim := ExcitementSource.net_landed(newcomer.source().landed(), total_landed, taken)
	var answer := {"caret": caret, "gross": gross, "steady_caret": steady_caret, "rim": rim,
			"rise": held - bar}
	for instance in instances:
		instance.free()
	return answer

## The halo's frame, played for `sources` at `at`: ask every gross, read every series back and
## add them entry by entry, step `_decay_given_back()` through the sum, and tell every source the
## horizon (what the halo does in `_pick_and_predict()`, with the sensitivity at 1).
func _tell_the_horizon(sources: Array[ExcitementSource], at: Vector2, bar: float,
		decay_rate: float) -> void:
	var series := PackedFloat64Array()
	series.resize(ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON))
	for source in sources:
		source.expected_gross_at(at)
		var projected := source.projected_series()
		for step in projected.size():
			series[step] += projected[step]
	var total_landing := 0.0
	for rate in series:
		total_landing += rate * ExcitementSource.SAMPLE_STEP
	var taken := _decay_given_back(bar, series, decay_rate)
	for source in sources:
		source.set_expected_horizon(total_landing, taken)

## The reference the baby's stepping is held against, written from the rule's own sentence and
## calling no `Baby`: the decay a bar holding `bar` gives back while `series` (points a second at
## each step of `ExcitementSource.SAMPLE_STEP`) lands on it, at `decay_rate` a second. Each step
## takes the decay, or what the bar holds once the step's points have arrived if that is less, and
## the bar then moves by the step's points less the decay, within `0..Tuning.METER_MAX`.
func _decay_given_back(bar: float, series: PackedFloat64Array, decay_rate: float) -> float:
	var step := ExcitementSource.SAMPLE_STEP
	var held := bar
	var taken := 0.0
	for rate in series:
		var arriving := rate * step
		taken += minf(decay_rate * step, held + arriving)
		held = clampf(held + arriving - decay_rate * step, 0.0, Tuning.METER_MAX)
	return taken

## The two faults `TODO.md`'s "the caret follows a pulse across its horizon" opened against:
## `homeless_yeller`'s pulse (5s) and `busker`'s (7s) both turn over inside
## `Tuning.EXPECTED_IMPACT_HORIZON` (5s), so freezing "as it stands now" for the whole projection
## could read anywhere from a quarter to the full peak of the beat depending on which instant the
## caret happens to be asked on. `EventInstance._pulse_mean_multiplier()` projects the envelope's
## own mean over the horizon instead, from this instant's own phase.
##
## **One starting phase is the wrong thing to check the mean against.** A single pass's own real
## outcome is dominated by whichever beat happens to land on its *closest approach* — walked by
## hand across a whole period, `homeless_yeller`'s own net after the horizon ranges from about 3 to
## about 20 points depending only on where in the beat she happens to start, because the field's
## own falloff weights the moment closest to her far more than the moments either side of it. The
## projected mean was never a promise about that one instant; it is a promise about what the
## *average* pass nets, which is the only thing "if I keep doing what I'm doing" can honestly mean
## for a rate that will not sit still. So this checks four passes, their starting phases spread
## evenly across one whole period, against the average of what each actually landed — the
## correlation between beat and closest approach cancels over a full period and what is left is the
## mean the projection is actually for.
##
## **`homeless_yeller`'s own pulse period equals the horizon exactly**, so a cosine integrated over
## any whole number of its own periods is zero however it is entered — every one of the four phases
## projects the identical flat mean (`0.625` of the field's peak, `def.peak()`), checked directly rather than only
## through its own later average. `busker`'s 7s pulse against the same 5s horizon does not share
## that coincidence, so its four phases are expected to differ from each other.
##
## Both are asked half again as loud as their rows (`_louder()`): a pass at her walk has to land more than the
## whole decay of the horizon at every phase, or there is no gain left whose mean could be compared.
func _test_the_caret_follows_a_pulse_across_its_horizon(t: TestRunner) -> void:
	var horizon := Tuning.EXPECTED_IMPACT_HORIZON
	var phases := 4
	for id: String in ["homeless_yeller", "busker"]:
		var def := _louder(id)
		t.check(def != null and def.pulses_every() > 0.0, "%s pulses" % id)
		if not def:
			continue
		var carets: Array[float] = []
		var reals: Array[float] = []
		for phase_i in phases:
			var start_age := def.pulses_every() * float(phase_i) / float(phases)
			var instance := _instance(def)
			# Past the row's own telegraph first — `_caret_intensity_over_horizon()` already reads
			# the live, undamped rate through the telegraph (`_test_a_cyclist_on_course_is_red_one_
			# passing_wide_is_not` holds that promise elsewhere), but the real walk below has no
			# such exemption: catching a still-telegraphing row for real genuinely nets 15% of it,
			# which is a second variable this test does not want mixed into the pulse comparison.
			_advance(instance, def.telegraphs_for() + start_age)
			var player_velocity := Vector2(Tuning.WALK_SPEED, 0.0)
			var decay := Tuning.EXCITEMENT_DECAY_WALKING
			var lead := player_velocity.length() * horizon * 0.5
			var player_pos := Vector2(-lead, 20.0)
			instance.source().set_her_motion(player_velocity, decay, 1.0)
			var caret_now := instance.source().expected_impact_at(player_pos)
			t.check(caret_now > 0.0,
					"%s at phase %.2fs still projects a positive net gain" % [id, start_age])
			carets.append(caret_now)

			var steps := int(round(horizon / STEP))
			for i in steps:
				instance.step(STEP)
				player_pos += player_velocity * STEP
				var contribution := instance.source().contribution_at(player_pos)
				if contribution > 0.0:
					instance.source().accumulate_landed(contribution * STEP)
			var landed := instance.source().landed()
			reals.append(ExcitementSource.net_landed(landed, landed, decay * horizon))
			instance.free()

		var caret_average := 0.0
		for caret in carets:
			caret_average += caret
		caret_average /= carets.size()
		var real_average := 0.0
		for real in reals:
			real_average += real
		real_average /= reals.size()
		# The unpulsed test's own 3.0 (a single pass, no pulse to average away) plus a point for the
		# residual bias four samples still carry — `busker`'s own average is off by about 1.8 to 2.2
		# points at four to twelve phases, well short of converging to zero, since the falloff's own
		# weighting is not perfectly even across a period.
		var message := ("%s, averaged over four evenly spaced starting phases: the halo after " +
				"the horizon roughly matches the mean-projected caret (caret avg %.2f, halo avg " +
				"%.2f)") % [id, caret_average, real_average]
		t.close_to(real_average, caret_average, message, 4.0)
		if id == "homeless_yeller":
			for caret in carets:
				t.close_to(caret, caret_average,
						"homeless_yeller's pulse period equals the horizon, so every starting " +
						"phase projects the identical mean, whatever beat the caret happened to " +
						"be asked on", 0.1)

## PLAYTEST-115: "with two sources near her every caret reads low" when each nets the whole of her
## decay against itself rather than sharing it the way the halo does. Two identical stationary
## fields straddling her line, both worth a mark on the same pass — no pulse, no telegraph, so the
## only thing under test is the sharing.
##
## **The unshared sum is the regression this replaces.** `expected_impact_at()` with neither
## instance told the frame's horizon (`set_expected_horizon()` never called, its `-1.0`
## default) still nets the whole projected decay against each source alone; summing the two
## double-counts the decay the bar can only actually take once, which is exactly the "reads
## low" the player named.
##
## **The shared sum is checked directly against what the two actually land.** `expected_gross_at()`
## gathered over both sources first, their series read back and the horizon told with
## `set_expected_horizon()`, is the same once-a-frame shape `ExcitementHalo._process()` runs, on a bar
## holding 50 so that it stays off its floor and the decay taken is the nominal 30 (`_tell_the_horizon()`); summing `ExcitementSource.net_landed()`'s own
## arithmetic across every source reproduces the total gross less the whole decay exactly (its own
## doc proves this for the backward-looking halo), so the sum of the two shared carets is checked
## against `total_landed − decay` after the walk rather than against each source's own halo in
## isolation.
func _test_two_sources_share_the_decay_the_way_the_halo_does(t: TestRunner) -> void:
	var horizon := Tuning.EXPECTED_IMPACT_HORIZON

	var draft_a := EventDraft.new("share_decay_a", Lattices.game())
	draft_a.field(FieldSpec.of(30.0, 40.0, 200.0))
	draft_a.warning(WarningSpec.lasting(0.0))
	var def_a := draft_a.build()
	var draft_b := EventDraft.new("share_decay_b", Lattices.game())
	draft_b.field(FieldSpec.of(30.0, 40.0, 200.0))
	draft_b.warning(WarningSpec.lasting(0.0))
	var def_b := draft_b.build()

	var a := _instance(def_a)
	a.global_position = Vector2(0.0, 20.0)
	var b := _instance(def_b)
	b.global_position = Vector2(0.0, -20.0)

	var player_velocity := Vector2(Tuning.WALK_SPEED, 0.0)
	var decay := Tuning.EXCITEMENT_DECAY_WALKING
	var lead := player_velocity.length() * horizon * 0.5
	var player_pos := Vector2(-lead, 0.0)
	a.source().set_her_motion(player_velocity, decay, 1.0)
	b.source().set_her_motion(player_velocity, decay, 1.0)

	var solo_sum := a.source().expected_impact_at(player_pos) + b.source().expected_impact_at(player_pos)

	var sources: Array[ExcitementSource] = [a.source(), b.source()]
	_tell_the_horizon(sources, player_pos, 50.0, decay)
	var shared_sum := a.source().expected_impact_at(player_pos) + b.source().expected_impact_at(player_pos)
	t.check(shared_sum > solo_sum,
			("sharing the decay reads higher in total than each netting the whole of it (%.1f " +
					"solo vs %.1f shared)") % [solo_sum, shared_sum])

	var steps := int(round(horizon / STEP))
	for i in steps:
		a.step(STEP)
		b.step(STEP)
		player_pos += player_velocity * STEP
		var contribution_a := a.source().contribution_at(player_pos)
		if contribution_a > 0.0:
			a.source().accumulate_landed(contribution_a * STEP)
		var contribution_b := b.source().contribution_at(player_pos)
		if contribution_b > 0.0:
			b.source().accumulate_landed(contribution_b * STEP)
	var total_landed := a.source().landed() + b.source().landed()
	var actual_net := maxf(total_landed - decay * horizon, 0.0)
	t.close_to(actual_net, shared_sum,
			"the two shared carets sum to roughly what the bar actually nets from both sources " +
			"over the same horizon, within a few points of a hundred-point bar", 6.0)
	a.free()
	b.free()

## *(2026-09-08, the player, opening the milestone that replaced the old catalogue-wide rule:
## "carets shouldn't be chosen by source value but by expected impact value" — and, confirming the
## consequence of it: "a cat's dash on a standing player lands about 30 and is not marked".)* A cat
## driving straight at a standing player still lands under `Tuning.EXPECTED_IMPACT_POINTS`.
func _test_a_cat_dashing_at_her_is_unmarked(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cat_dash")
	t.check(def != null, "cat_dash is in the catalogue")
	if not def:
		return
	var where := WhereSheIs.nowhere()
	var instance := _instance(def, PackedVector2Array([Vector2.ZERO, Vector2(1000.0, 0.0)]), where)
	# One frame past the telegraph is enough to turn the crouch into a heading — `cat_dash` is
	# `holds_still()`, so `travel_velocity()` is zero until then.
	_advance(instance, def.telegraphs_for() + STEP)
	where.tell(Vector2(def.heard_within(), 0.0))
	t.check((await _carets(t, instance)).is_empty(),
			"a cat driving straight at a standing player still lands under the line")
	instance.free()

## **A pack of schoolchildren carries the amber caret only as its projection says**, the cue the
## design gives it (minty-hedgehog 13; it has no badge): coming down her line at a standing player,
## from where a row sent down her line is created (`Offscreen.min_boundary()`), its caret is
## drawn exactly when what it projects reaches `Tuning.EXPECTED_IMPACT_POINTS`, and it projects more
## there than on the far sidewalk's nearer lane, three tiles across, where it carries no caret at all.
func _test_schoolchildren_are_marked_as_their_projection_says(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("schoolchildren")
	var impacts: Array[float] = []
	var marked: Array[bool] = []
	var across := float(Lattices.across().road_end() - 1) * Tuning.TILE_SIZE
	for offset: float in [0.0, across]:
		var where := WhereSheIs.nowhere()
		var instance := _instance(def, PackedVector2Array([Vector2.ZERO, Vector2(2000.0, 0.0)]), where)
		instance.arrive_from_its_warning()
		instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
		_advance(instance, STEP)
		var her := instance.global_position + Vector2(Offscreen.min_boundary(), offset)
		where.tell(her)
		impacts.append(instance.source().expected_impact_at(her))
		marked.append(not (await _carets(t, instance)).is_empty())
		instance.free()
	t.check(impacts[0] > impacts[1] and impacts[0] > 0.0,
			"on her line the pack projects more (%.1f) than on the far sidewalk (%.1f)" % impacts)
	t.check(marked[0] == (impacts[0] >= Tuning.EXPECTED_IMPACT_POINTS),
			"on her line its caret is drawn exactly as its projection says (%.1f against %.0f: %s)"
			% [impacts[0], Tuning.EXPECTED_IMPACT_POINTS, "marked" if marked[0] else "unmarked"])
	t.check(not marked[1], "and on the far sidewalk it carries no caret at all")

## **The robber and the policeman running straight at a standing player are never marked red**
## *(minty-hedgehog 13: "not lethal")*: from where a row sent down her line is created
## (`Offscreen.min_boundary()`) until the pair is past her, nothing about it reaches a radius
## that ends the day (`will_be_lethal()`), no frame draws a chevron in the lethal colour, and the
## amber caret it may carry is drawn exactly as its projection says, over the robber, where its field
## stands.
func _test_the_street_chase_running_at_her_is_never_red(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("street_chase")
	var where := WhereSheIs.nowhere()
	var instance := _instance(def, PackedVector2Array([Vector2.ZERO, Vector2(2000.0, 0.0)]), where)
	instance.arrive_from_its_warning()
	instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
	_advance(instance, STEP)
	var her := instance.global_position + Vector2(Offscreen.min_boundary(), 0.0)
	where.tell(her)
	var lethal := false
	var red := false
	var as_projected := true
	var frames := 0
	while instance.global_position.x < her.x + def.heard_within() and frames < 400:
		lethal = lethal or instance.source().will_be_lethal(her)
		var carets := await _carets(t, instance)
		red = red or carets.any(func(each: Dictionary) -> bool:
				return each["colour"] == Palette.MARK_LETHAL)
		as_projected = as_projected and (carets.is_empty()
				== (instance.source().expected_impact_at(her) < Tuning.EXPECTED_IMPACT_POINTS))
		_advance(instance, STEP * 6.0)
		frames += 1
	instance.free()
	t.check(frames > 10, "the pair ran from where it is made to past her (%d frames)" % frames)
	t.check(not lethal, "nothing about the pair ever reaches a radius that ends the day")
	t.check(not red, "and no frame draws a chevron in the lethal colour")
	t.check(as_projected, "its caret is drawn exactly as its projection says, every frame")

## Where the world has something hanging over the street (`Overhangs`, the city edge's tunnel front), the caret over an
## event under it is drawn on a node of its own on the warning layer, and elsewhere on the event itself. Wholly in the dark
## there it is drawn nowhere.
func _test_a_caret_under_an_overhang_is_drawn_over_it(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cyclist")
	if not def:
		return
	var route := PackedVector2Array([Vector2.ZERO, Vector2(1000.0, 0.0)])
	var everywhere := Rect2(-2000.0, -2000.0, 4000.0, 4000.0)
	for case: Array in [[true, false], [false, false], [true, true]]:
		var hung_over: bool = case[0]
		var in_the_dark: bool = case[1]
		var world := WorldContext.new()
		t.add_child(world)
		if hung_over:
			world.overhangs().add(everywhere, everywhere if in_the_dark else Rect2())
		var where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(def, Vector2.ZERO, route, Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()) \
				.drawn_from(_atlas).drawn_in(world).hearing(where) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new(_atlas))))
		_advance(instance, def.telegraphs_for() + STEP)
		where.tell(instance.global_position + Vector2(def.heard_within(), 0.0))
		t.add_child(instance)
		await t.get_tree().process_frame
		await t.get_tree().process_frame
		var carets := await _carets(t, instance)
		var marks := instance.get_children().filter(func(child: Node) -> bool: return child is MarkNode)
		if in_the_dark:
			t.check(instance.source().caret_strength() > 0 and carets.is_empty(),
					"with nothing of it to be seen no caret is drawn anywhere (%d)" % carets.size())
		elif hung_over:
			var reference := Node2D.new()
			DrawLayer.draw_on(reference, DrawLayer.Layer.WARNING)
			t.check(marks.size() == 1 and (marks[0] as MarkNode).z_index == reference.z_index
					and not (marks[0] as MarkNode).z_as_relative, "under an overhang the caret is on the warning layer")
			t.check(not carets.is_empty() and carets.all(func(each: Dictionary) -> bool:
					return each["canvas"] == marks[0]), "and is drawn there, not on the event (%d)" % carets.size())
			reference.free()
		else:
			t.check(marks.is_empty() and not carets.is_empty() and carets.all(func(each: Dictionary) -> bool:
					return each["canvas"] == instance), "and elsewhere the event draws it itself (%d)" % carets.size())
		instance.free()
		world.free()

## The doubled caret's own question, on the row the vocabulary keeps the doubling for: a hard-fail
## row on a course that reaches her lethal radius is red, and the same row on a course that misses
## it — however loud its field still reads along the way — carries nothing at all.
func _test_a_cyclist_on_course_is_red_one_passing_wide_is_not(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cyclist")
	t.check(def != null and def.ends_the_day(), "cyclist is a hard-fail row")
	if not def:
		return
	var route := PackedVector2Array([Vector2.ZERO, Vector2(1000.0, 0.0)])

	# `cyclist` is not `holds_still()`, so it is already riding its route through the
	# whole telegraph — the player is placed relative to wherever it actually is once the
	# telegraph clears rather than at a fixed point its own approach may have already ridden past.
	# (A telegraphing cyclist is its own scenario below — `caret_strength()` no longer needs the
	# telegraph to be over to read red.)
	var on_course_where := WhereSheIs.nowhere()
	var on_course := _instance(def, route, on_course_where)
	_advance(on_course, def.telegraphs_for() + STEP)
	on_course_where.tell(on_course.global_position + Vector2(def.heard_within(), 0.0))
	t.check(_is_the_doubled_red(await _carets(t, on_course)),
			"a cyclist whose line reaches her lethal radius is the doubled red caret")
	on_course.free()

	var wide := _instance(def, route)
	_advance(wide, def.telegraphs_for() + STEP)
	# 60px off its own line, inside the outer radius (90) so its field still reads along the way,
	# but past the inner radius (33) it would have to cross to end the day.
	var her := wide.global_position + Vector2(0.0, 60.0)
	t.check(not wide.source().will_be_lethal(her),
			"the same cyclist passing 60px wide of her own line never reaches her lethal radius")
	wide.free()

## **A telegraph is not an alibi.** `is_lethal_at()` refuses the whole of a telegraph because it
## answers *is this lethal right now*; `will_be_lethal()` answers a different question — is this
## row's own course, once the telegraph clears, one that ends her day — and a lethal row
## riding straight at her through the telegraph has to read red for the whole of it, or the
## doubled caret only ever appears in the fraction of a second the telegraph has left. Three
## scenarios, one for each way a lethal row can be *not yet arrived* and still owe her the mark:
## a mobile row already riding its route, a pursuer that has noticed her and is holding its
## stand-off, and a pursuer that has not noticed anything yet.
func _test_a_telegraphing_lethal_thing_on_course_is_still_red(t: TestRunner) -> void:
	var cyclist_def := Shipped.rows().by_id("cyclist")
	if cyclist_def:
		# No `_advance()` at all: still inside its own 2.0s telegraph, and already moving —
		# `cyclist` is not `holds_still()`, so `_caret_velocity()` reads its route speed
		# from age zero.
		var cyclist_where := WhereSheIs.nowhere()
		var cyclist := _instance(cyclist_def,
				PackedVector2Array([Vector2.ZERO, Vector2(1000.0, 0.0)]), cyclist_where)
		t.check(cyclist.is_telegraphing(), "the cyclist is still telegraphing at age zero")
		cyclist_where.tell(cyclist.global_position + Vector2(cyclist_def.heard_within(), 0.0))
		t.check(_is_the_doubled_red(await _carets(t, cyclist)),
				"a telegraphing cyclist on a course that reaches her lethal radius is already " +
						"the doubled red caret")
		t.check((await _carets(t, cyclist))[0]["size"].x < EventPictures.MARK_WIDTH,
				"and the swell still reads the telegraph's own damping — the flash and the " +
						"hollow form, not the colour, are what say this has not happened yet")
		cyclist.free()

	var dog_def := Shipped.rows().by_id("charging_dog")
	if dog_def:
		t.check(dog_def.ends_the_day() and dog_def.pursues() and dog_def.notice_within() <= 0.0,
				"charging_dog is a hard-fail pursuer sited already noticing her")
		var dog_where := WhereSheIs.nowhere()
		var dog := _instance(dog_def, PackedVector2Array(), dog_where)
		t.check(dog.is_telegraphing() and not dog.is_waiting(),
				"the day-3 dog has already noticed her and is still telegraphing its charge")
		dog_where.tell(dog.global_position + Vector2(60.0, 0.0))
		t.check(_is_the_doubled_red(await _carets(t, dog)),
				"a noticed dog holding its stand-off through the telegraph is already the " +
						"doubled red caret")
		dog.free()

	var robber_def := Shipped.rows().by_id("alley_robbery")
	if robber_def:
		t.check(robber_def.notice_within() > 0.0, "alley_robbery waits for a trigger")
		var robber_where := WhereSheIs.nowhere()
		var robber := _instance(robber_def, PackedVector2Array(), robber_where)
		t.check(robber.is_waiting(), "and nobody has come near it yet")
		robber_where.tell(robber.global_position + Vector2(1000.0, 1000.0))
		t.check((await _carets(t, robber)).is_empty(),
				"a waiting robber in an alley she is not in carries no mark at all")
		robber.free()

## **The phase is told by the caret's shape as well as by its flash**: everything the game tells the
## player reaches them through two channels (inbox #1976 in dotted-heron). While its thing is still
## in its warning the caret is drawn hollow, and on the first tick past the warning the same caret is
## filled, in the same colour and with as many chevrons. A cyclist on a course that reaches her is
## the doubled red from age zero, so its warning is two hollow chevrons, the lower one drawn last so
## that the upper one's tip does not land in its middle.
func _test_a_caret_is_hollow_while_its_thing_warns_and_filled_once_it_starts(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cyclist")
	if not def:
		return
	var where := WhereSheIs.nowhere()
	var cyclist := _instance(def, PackedVector2Array([Vector2.ZERO, Vector2(4000.0, 0.0)]), where)
	where.tell(cyclist.global_position + Vector2(def.heard_within(), 0.0))
	var warning := await _carets(t, cyclist)
	t.check(cyclist.is_telegraphing() and _is_the_doubled_red(warning)
			and warning.all(_is_hollow),
			"a cyclist on course, still in its warning, is two hollow red chevrons")
	if warning.size() == 2:
		var first: Vector2 = warning[0]["foot"]
		var second: Vector2 = warning[1]["foot"]
		t.check(second.y > first.y,
				"and the lower of the two is drawn last, over the upper one's tip")
	var ticks := 0
	while cyclist.is_telegraphing() and ticks < 600:
		cyclist.step(STEP)
		ticks += 1
	where.tell(cyclist.global_position + Vector2(def.heard_within(), 0.0))
	var live := await _carets(t, cyclist)
	t.check(not cyclist.is_telegraphing() and _is_the_doubled_red(live)
			and not live.any(_is_hollow),
			"on the first tick past its warning the same caret is filled: the same red, the "
					+ "same two chevrons")
	cyclist.free()

## **The man a patrol car lets out carries the amber caret from the moment he is about to stop her
## until he has**: his catch is a stop, a cost of `EventCatalogue.OFFICER_STOP_EXCITEMENT` points that
## lands in a second and that no projection of his field holds, so his net never reaches the amber
## line and his caret counts the stop whole (`EventExcitement._expected_catch_at()`). He is the shipped
## row (`EventCatalogue.man_out_of()`), a real instance hearing a `WhereSheIs` told before every
## step, sited facing the way the spawner sites him; she starts at the origin and the suite tells the
## source her motion as the halo does. Seven cases: she walks past, she stands, the baby sleeps, she runs
## straight away, she walks straight away, and a district door holds her.
func _test_the_man_a_patrol_car_lets_out_carries_the_amber_caret_before_his_stop(
		t: TestRunner) -> void:
	var def := Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(8))
	t.check(def.pursuit().stop_excitement() >= Tuning.EXPECTED_IMPACT_POINTS,
			("his stop (%.1f) is at least the amber line (%.1f): his caret counts the stop whole, so a "
			+ "stop tuned under the line loses it. Decide the caret or the number; this check is not "
			+ "to be changed to fit") % [def.pursuit().stop_excitement(), Tuning.EXPECTED_IMPACT_POINTS])

	var past := await _walk_the_man(t, def, Vector2(0.0, 96.0), Vector2(Tuning.WALK_SPEED, 0.0), true)
	var hand: Array[int] = past["hand"]
	var before: Array[int] = past["before"]
	var after: Array[int] = past["after"]
	t.check(past["stopped"] and not hand.is_empty() and hand.all(_is_amber),
			"1. she walks past: his caret is amber on every tick of his raised hand (%s)" % [_counted(hand)])
	t.check(not before.is_empty() and before.all(_is_amber),
			"1. and on every tick until he has stopped her, never the doubled red (%s)" % [_counted(before)])
	t.check(not after.is_empty() and after.all(func(s: int) -> bool: return s == 0),
			"1. and none from the tick he has stopped her, through his walk back (%s)" % [_counted(after)])
	var hollow: Array[Dictionary] = past["drawn_in_his_hand"]
	var filled: Array[Dictionary] = past["drawn_running"]
	t.check(hollow.size() == 1 and hollow[0]["colour"] == Palette.MARK_COSTLY and _is_hollow(hollow[0]),
			"1. drawn, one amber caret, hollow, on a frame with his hand up (%d drawn)" % hollow.size())
	t.check(filled.size() == 1 and filled[0]["colour"] == Palette.MARK_COSTLY
			and not _is_hollow(filled[0]),
			"1. and one amber caret, filled, on a frame while he runs (%d drawn)" % filled.size())

	var still := await _walk_the_man(t, def, Vector2(0.0, 96.0), Vector2.ZERO)
	var still_before := _until_the_stop(still)
	t.check(still["stopped"] and not still_before.is_empty() and still_before.all(_is_amber),
			"1b. she stands: amber on every tick until he has stopped her (%s)" % [_counted(still_before)])

	var asleep := await _walk_the_man(t, def, Vector2(0.0, 96.0), Vector2(Tuning.WALK_SPEED, 0.0),
			false, Baby.SLEEPING_SENSITIVITY)
	var asleep_before := _until_the_stop(asleep)
	t.check(asleep["stopped"] and not asleep_before.is_empty()
			and asleep_before.all(func(s: int) -> bool: return s == 0),
			("2. the baby asleep: no caret before the stop, his stop counted at her sensitivity, which "
			+ "is under the line (%s)") % [_counted(asleep_before)])

	var runaway := await _walk_the_man(t, def, Vector2(-100.0, 0.0), Vector2(Tuning.RUN_SPEED, 0.0),
			false, 1.0, true)
	var runaway_before := _until_the_stop(runaway)
	t.check(not runaway["stopped"] and not runaway_before.is_empty()
			and runaway_before.all(func(s: int) -> bool: return s == 0),
			"3. she runs straight away from him: no caret on any tick and he never stops her (%s)"
			% [_counted(runaway_before)])

	var away := await _walk_the_man(t, def, Vector2(-60.0, 0.0), Vector2(Tuning.WALK_SPEED, 0.0))
	var away_before := _until_the_stop(away)
	t.check(away["stopped"] and not away_before.is_empty() and away_before.all(_is_amber),
			("4. she walks straight away from him and he closes: amber on every tick until he has "
			+ "stopped her (%s)") % [_counted(away_before)])

	await _the_man_held_at_a_door(t, def)

## The strengths of a walk (`_walk_the_man()`) from the man's first tick until he has stopped her.
func _until_the_stop(walk: Dictionary) -> Array[int]:
	var strengths: Array[int] = []
	strengths.append_array(walk["hand"] as Array[int])
	strengths.append_array(walk["before"] as Array[int])
	return strengths

## What a list of caret strengths holds, for a failure's message: how many ticks, and how many were
## the amber caret (1), the doubled red (2) and none (0).
func _counted(strengths: Array[int]) -> String:
	return "%d ticks: %d amber, %d doubled red, %d none" % [strengths.size(),
			strengths.count(1), strengths.count(2), strengths.count(0)]

## Whether a caret strength is the amber one (1), not the doubled red (2) and not none.
func _is_amber(strength: int) -> bool:
	return strength == 1

## Case 5 of the man's caret: she stands 96 px from him, held at a district door from the first tick
## through his raised hand, where he does not stop her: no caret on any tick of his hand, and the
## tick after the hold is lifted the caret is amber.
func _the_man_held_at_a_door(t: TestRunner, def: EventDef) -> void:
	var where := WhereSheIs.nowhere()
	var man := _instance(def, PackedVector2Array(), where, Vector2.RIGHT, Vector2(0.0, 96.0))
	var held: Array[int] = []
	while man.age() < def.telegraphs_for() - 2.0 * STEP:
		held.append(_the_man_ticks(man, where, Vector2.ZERO, Vector2.ZERO, false, 1.0, true))
	var hand_up := man.is_telegraphing()
	var lifted := _the_man_ticks(man, where, Vector2.ZERO, Vector2.ZERO, false, 1.0, false)
	t.check(hand_up and not held.is_empty() and held.all(func(s: int) -> bool: return s == 0),
			"5. held at a door: no caret on any tick of his raised hand (%s)" % [_counted(held)])
	t.check(lifted == 1, "5. and amber on the next tick once the hold is lifted (%d)" % lifted)
	man.free()

## One walk of the man `def` from `him` (her at the origin, going at `velocity`, told running when
## `runs`, the baby's sensitivity `sensitivity`), up to twelve seconds, or until he has stopped her and
## walked away. Answers the caret's strength tick by tick in three lists: `hand` while his hand is up,
## `before` from then until he stops her, `after` from the tick he has stopped her (`stopped` says he
## did); with `draws`, the carets drawn on the first tick and on the first tick he runs, in
## `drawn_in_his_hand` and `drawn_running`.
func _walk_the_man(t: TestRunner, def: EventDef, him: Vector2, velocity: Vector2, draws := false,
		sensitivity := 1.0, runs := false) -> Dictionary:
	var where := WhereSheIs.nowhere()
	var man := _instance(def, PackedVector2Array(), where, Vector2.RIGHT, him)
	if draws:
		t.add_child(man)
	var hand: Array[int] = []
	var before: Array[int] = []
	var after: Array[int] = []
	var in_his_hand: Array[Dictionary] = []
	var while_he_runs: Array[Dictionary] = []
	var stopped := false
	var her := Vector2.ZERO
	for _i in int(round(12.0 / STEP)):
		var strength := _the_man_ticks(man, where, her, velocity, runs, sensitivity, false)
		her += velocity * STEP
		if man.is_gone() or after.size() > int(round(2.0 / STEP)):
			break
		if man.has_stopped_her():
			stopped = true
			after.append(strength)
		elif man.is_telegraphing():
			hand.append(strength)
			if draws and in_his_hand.is_empty():
				in_his_hand = await _carets(t, man)
		else:
			before.append(strength)
			if draws and while_he_runs.is_empty():
				while_he_runs = await _carets(t, man)
	man.free()
	return {"hand": hand, "before": before, "after": after, "stopped": stopped,
			"drawn_in_his_hand": in_his_hand, "drawn_running": while_he_runs}

## One tick of the man's walk, the order the game plays it: the word on where she is told (`held` for a
## district door's hold), the source told her motion as the halo tells it, the man stepped, and the
## caret asked. `her` is where she stands when this tick begins. Answers the caret's strength.
func _the_man_ticks(man: EventInstance, where: WhereSheIs, her: Vector2, velocity: Vector2,
		runs: bool, sensitivity: float, held: bool) -> int:
	where.tell(her, Vector2.INF, null, runs, sensitivity >= 1.0, held)
	var decay := Tuning.EXCITEMENT_DECAY_WALKING
	if runs:
		decay = Baby.EXCITEMENT_DECAY_RUNNING
	elif velocity.is_zero_approx():
		decay = Baby.EXCITEMENT_DECAY_IDLE
	man.source().set_her_motion(velocity, decay, sensitivity)
	man.step(STEP)
	return man.source().caret_strength()

## Whether a caret the recording drawer holds was drawn hollow.
func _is_hollow(entry: Dictionary) -> bool:
	return entry["hollow"] == true

## The one property the ring had that a symbol does not get for free. Without it a pulsing event
## stops being something to time a pass through and becomes something that hurts at random. Asked of the
## yeller half again as loud (`_louder()`), who is above the caret's line for his whole beat.
func _test_the_mark_still_breathes(t: TestRunner) -> void:
	var def := _louder("homeless_yeller")
	t.check(def != null and def.pulses_every() > 0.0, "the yeller pulses")
	if not def:
		return
	var where := WhereSheIs.nowhere()
	var instance := _instance(def, PackedVector2Array(), where)
	_advance(instance, def.telegraphs_for() + 0.1)

	var lowest := INF
	var highest := 0.0
	var approach := Vector2(-def.heard_within() - 30.0, 0.0)
	for i in int(round(def.pulses_every() / STEP)):
		instance.step(STEP)
		where.tell(approach)
		instance.source().set_her_motion(Vector2(Tuning.WALK_SPEED, 0.0), 0.0, 1.0)
		var carets := await _carets(t, instance)
		var width: float = carets[0]["size"].x if not carets.is_empty() else 0.0
		lowest = minf(lowest, width)
		highest = maxf(highest, width)
	t.check(highest > lowest * 1.2,
			"the mark has a real swing between beats (%.2f to %.2f px wide)" % [lowest, highest])
	t.check(lowest > 0.0, "and never shrinks to nothing, which would read as flickering")
	t.check(highest <= EventPictures.MARK_WIDTH,
			"and never overstates what the event is emitting")
	instance.free()

## **A figure drawn as layers of its own carries its caret over them** (`FigureLook`): the
## busker's layers are children of his event and are painted after its own canvas, so a caret
## drawn there would be under his head as the chevron shrinks between beats. Walked toward until
## he earns a caret, sited facing east and facing west (the mirrored view): every chevron is drawn
## on a child of the event that comes after his layers in the tree, the order the engine paints
## siblings in, and none on the event's own canvas. The busker is half again as loud as his row (`_louder()`),
## since where the caret goes is the question and not whether his noise earns one.
func _test_a_figure_in_parts_carries_its_caret_over_them(t: TestRunner) -> void:
	var def := _louder("busker")
	for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		var where := WhereSheIs.nowhere()
		var instance := _instance(def, PackedVector2Array(), where, heading)
		_advance(instance, def.telegraphs_for() + 0.1)
		var approach := Vector2(-def.heard_within() - 30.0, 0.0)
		var carets: Array[Dictionary] = []
		for i in int(round(def.pulses_every() / STEP)):
			instance.step(STEP)
			where.tell(approach)
			instance.source().set_her_motion(Vector2(Tuning.WALK_SPEED, 0.0), 0.0, 1.0)
			carets = await _carets(t, instance)
			if not carets.is_empty():
				break
		var parts_at := -1
		for child in instance.get_children():
			if child is EventScenery:
				parts_at = child.get_index()
		t.check(parts_at >= 0 and not carets.is_empty(),
				"the busker facing %s stands as layers and earns a caret walked toward" % heading)
		var over := carets.all(func(entry: Dictionary) -> bool:
				var canvas := entry["canvas"] as Node
				return canvas != instance and canvas.get_parent() == instance \
						and canvas.get_index() > parts_at)
		var on_the_event := DrawnEvent.drawer_of(instance).shown_on(instance) \
				.filter(func(entry: Dictionary) -> bool: return entry["kind"] == &"caret")
		t.check(over and on_the_event.is_empty(),
				"and its caret is drawn over his layers, never under them on the event (%d over, %d under)"
						% [carets.size() if over else 0, on_the_event.size()])
		# Taken out of the tree and put back, as an event never is in play today: the layers and the caret's node come
		# back with it.
		t.remove_child(instance)
		t.add_child(instance)
		var back := await _carets(t, instance)
		t.check(not back.is_empty() and back.all(func(entry: Dictionary) -> bool:
				return (entry["canvas"] as Node).get_parent() == instance and (entry["canvas"] as Node).get_index() > parts_at),
				"and back in the tree his caret is over his layers as before (%d)" % back.size())
		instance.free()

## The danger carets `instance` asks its drawer for, drawn in a real frame: it is put in the tree,
## asked to redraw, and what the recording drawer it was handed before `setup()` (`_instance()`)
## holds for that draw is read back. One entry for a costly mark, two stacked for a lethal one
## (`colour`, and `size.x` its width), none when no mark is wanted.
func _carets(t: TestRunner, instance: EventInstance) -> Array[Dictionary]:
	var drawer := DrawnEvent.drawer_of(instance)
	if not instance.is_inside_tree():
		t.add_child(instance)
	instance.queue_redraw()
	await t.get_tree().process_frame
	var found: Array[Dictionary] = []
	for entry in drawer.shown():
		if entry["kind"] == &"caret":
			found.append(entry)
	return found

## Whether `carets` are the doubled red: two chevrons, both the lethal colour.
func _is_the_doubled_red(carets: Array[Dictionary]) -> bool:
	return carets.size() == 2 and carets.all(func(each: Dictionary) -> bool:
			return each["colour"] == Palette.MARK_LETHAL)

## The row `id` half again as loud, everything else its own: for a case about the caret of something loud
## enough to earn one, which no row's loudness may decide.
func _louder(id: String) -> EventDef:
	var row := Shipped.rows().by_id(id)
	var draft := row.redraft()
	draft.field(row.field().at_peak(row.peak() * 1.5))
	return draft.build()

## `def` live at the origin along `route`, handed a recording drawer before `setup()`, as its
## manager's spawner hands the real one, so `_carets()` reads what its look draws. `where` is the
## word on where she is it hears, which the manager tells in the game: a test that puts her
## somewhere tells it.
func _instance(def: EventDef, route := PackedVector2Array(),
		where: WhereSheIs = null, heading := Vector2.RIGHT, at := Vector2.ZERO) -> EventInstance:
	var instance := EventInstance.new()
	var surroundings := EventSurroundings.new().reading(Shipped.rows()) \
			.drawn_from(_atlas) \
			.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new(_atlas)))
	if where != null:
		surroundings.hearing(where)
	instance.setup(def, at, route, heading, surroundings)
	return instance

func _advance(instance: EventInstance, seconds: float) -> void:
	for i in int(round(seconds / STEP)):
		instance.step(STEP)
