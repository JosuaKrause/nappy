extends RefCounted
## The heat: what completing resistance tasks does to the city, and the contracts that keep the
## escalation from being a difficulty dial nobody checked.
##
## **The load-bearing test in here is the first one.** Every fairness contract in the game is
## asserted on load, from data — so a row that gets worse with the resistance and is only ever
## validated cold has its contract stated about precisely the harmless version of itself. Progress
## is a bounded integer, so the whole set of shapes exists and all of it is checkable.
##
## **No city and no day are built.** The row cases are asked of
## `EventCatalogue.heated()`'s rows and of `EventInstance`s set up on a hand-drawn
## path, with no world round them. **Why real `EventInstance`s are in a heat suite**: what heat
## promises about a patrol or a raid is how the instance made from the heated row behaves (it
## notices, stops, lets a man out, resumes from a stream), a guarantee between the catalogue's
## row and the instance that plays it, so a fake instance would answer nothing. What a hunting
## roadblock's guard does (the barrier staying, the catch at a man's reach, the post he sets off
## from) is `test_barrier_stays.gd`'s, and what a day planned at heat places is
## `test_events_scheduler.gd`'s.

const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_every_shape_of_every_row_is_fair(t)
	_test_a_row_that_answers_to_nothing_is_untouched(t)
	_test_heat_is_derived_once_and_kept(t)
	_test_the_ladder_has_a_top(t)
	_test_a_hunts_row_wakes_up_at_its_own_threshold(t)
	_test_the_raid_hunts_past_its_own_threshold(t)
	_test_the_roadblock_hunts_past_its_own_threshold(t)
	_test_the_patrol_presses_more_and_louder(t)
	_test_the_patrol_investigates_past_the_threshold(t)
	_test_it_patrols_while_it_waits(t)
	_test_a_patrol_that_never_notices_drives_off_its_route(t)
	_test_the_patrol_stops_once_it_notices(t)
	_test_a_hunting_van_lets_its_men_out_only_in_her_view(t)
	_test_a_van_that_saw_her_out_of_view_never_stops_past_its_notice(t)
	_test_a_van_lets_no_man_out_under_a_covered_corner(t)
	_test_a_parked_van_lets_its_men_out_beside_its_body(t)
	_test_a_van_stops_only_where_its_men_get_out_clear_of_her(t)
	_test_a_driving_van_stops_only_where_its_man_gets_out_clear_of_her(t)
	_test_a_taking_van_stops_only_where_a_passer_by_is_in_reach(t)
	_test_a_streamed_patrol_resumes_where_it_left_off(t)
	_test_a_streamed_patrol_mid_chase(t)
	_test_every_waiting_row_resumes_the_notice(t)

# ------------------------------------------------------------- the contracts ---

## Every row, at every level the resistance can reach, satisfies the contract it satisfies cold.
##
## `EventDef.validate()` pushes an error rather than returning quietly on the interesting failures,
## so a break here shows up twice — as a failed check and as the boot error `tools/check.sh` fails
## on. That is deliberate: this is the one property whose absence is invisible in play until the
## day somebody dies to an unfair event they could not have seen coming.
func _test_every_shape_of_every_row_is_fair(t: TestRunner) -> void:
	for def in CatalogueRows.every():
		for level in EventCatalogue.heat_levels():
			var hot := Shipped.rows().heated(def, level)
			t.check(hot.validate(), "'%s' is fair at heat %d" % [def.id(), level])
			t.check(hot.id() == def.id(), "heat does not change what '%s' is" % def.id())

## The rung that does not hunt never ends the day, and it is checked over the response rather
## than over the one row that carries it, so a second `PRESSES` row added later inherits the
## promise. Nor does the man it lets out end the day: his catch is a stop (inbox #669 in coral-lark, "it needs to
## give a substantial cost but not lethal directly"). (The patrol that carries it strikes as a car
## does at every heat, `EventDef.drives()`, which is not a rung — `tests/test_police_car.gd`.)
func _test_the_ladder_has_a_top(t: TestRunner) -> void:
	for def in CatalogueRows.every():
		if not def.answers_to_heat() or Shipped.is_on_the_lethal_rung(def):
			continue
		for level in EventCatalogue.heat_levels():
			t.check(not Shipped.rows().heated(def, level).ends_the_day(),
					"'%s' presses without ever ending the day (heat %d)" % [def.id(), level])

## The lethal rung: below its own threshold a `HUNTS` row is untouched, and at or above it, it
## pursues, keeps ending the day, and its derived numbers satisfy the pursuit contract measured from
## its own data — or, a row that hunts on foot (`HuntSpec.letting_out()`, the two vans), it lets
## its men out instead, never a pursuer itself and as lethal as it is cold, its men's stand-off
## inside its notice and their catch ending the day. Checked over the response rather than over the one row that carries it, the same
## shape `_test_the_ladder_has_a_top` uses, so a second `HUNTS` row added later inherits the promise
## without anybody having to remember to extend this loop.
func _test_a_hunts_row_wakes_up_at_its_own_threshold(t: TestRunner) -> void:
	var checked := 0
	for def in CatalogueRows.every():
		if not Shipped.is_on_the_lethal_rung(def):
			continue
		checked += 1
		for level in EventCatalogue.heat_levels():
			var hot := Shipped.rows().heated(def, level)
			var should_hunt := level >= EventDef.HEAT_HUNTS_LEVEL
			if Shipped.rows().heated(def, EventDef.HEAT_HUNTS_LEVEL).investigates():
				t.check(hot.investigates() == (should_hunt or def.investigates()) and not hot.pursues()
						and hot.ends_the_day() == def.ends_the_day(),
						"'%s' heat %d: it lets its men out at or past its own threshold (a van that takes a passer-by, from its first), never "
						% [def.id(), level] + "chasing her itself")
				var man := Shipped.rows().man_out_of(
						Shipped.rows().heated(def, EventDef.HEAT_HUNTS_LEVEL), DaySpec.for_day(10))
				t.check(man.ends_the_day(), "'%s': and its men's catch ends the day" % def.id())
				var reach := PursuitSpec.standoff(man.chase_speed(), man.standoff_reach())
				t.check(not should_hunt or (reach < hot.notice_within()
						and hot.notice_within() <= hot.heard_within()),
						"'%s' heat %d: its men's stand-off %.0f < its notice %.0f <= its field %.0f"
						% [def.id(), level, reach, hot.notice_within(), hot.heard_within()])
				continue
			t.check(hot.pursues() == should_hunt,
					"'%s' heat %d: it hunts iff at or past its own threshold" % [def.id(), level])
			# Population and intensity are `PRESSES`'s axes, never this one's — at every level,
			# not only below the threshold, since a `HUNTS` row has nothing else to move.
			t.check(hot.most_in_a_day() == def.most_in_a_day() and hot.peak() == def.peak(),
					"'%s' heat %d: hunting moves neither population nor intensity"
					% [def.id(), level])
			if not should_hunt:
				continue
			t.check(hot.ends_the_day(), "'%s' heat %d: the lethal rung stays lethal" % [def.id(), level])
			# The pursuit contract restated as the distances it is actually played over: the
			# stand-off she is owed, then the trigger, then the edge of the field as it reaches
			# ahead of him at his speed — each strictly inside the next, which is what
			# `Tuning.validate_pursuit` also checks at boot.
			var standoff := PursuitSpec.standoff(hot.chase_speed(), hot.core_within())
			var ahead := hot.heard_within() \
					* Field.scale(Field.eccentricity(hot.chase_speed()))
			t.check(standoff < hot.notice_within() and hot.notice_within() <= ahead,
					"'%s' heat %d: stand-off %.0f < trigger %.0f <= field ahead %.0f"
					% [def.id(), level, standoff, hot.notice_within(), ahead])
	t.check(checked > 0, "and there is a HUNTS row to check")

func _cold_raid() -> EventDef:
	return Shipped.rows().by_id("night_raid")

## The raid's own hot shape, named rather than left to the generic `HUNTS` loop above: untouched
## below `EventDef.HEAT_HUNTS_LEVEL`, then letting its men out past it, the van itself never chasing
## and never lethal, its men's catch ending the day (inbox #669 in coral-lark: "Van stops, men get out
## (Recommended)" · "Ends the day (M56)") — and still `SCRIPTED` for
## day 10 whatever the heat, since heat moves what a row does and never when it is allowed to
## appear.
##
## The pursuit numbers `EventCatalogue.heated()` writes in are not restated here: a
## check that read `HEAT_HUNTS_SPEED` back off the row it was just assigned to could only ever
## say somebody changed that constant. What the hot row has to *satisfy* is checked instead —
## `validate()` here, and the stand-off/trigger/field ordering in the generic `HUNTS` loop
## above.
func _test_the_raid_hunts_past_its_own_threshold(t: TestRunner) -> void:
	var cold := _cold_raid()
	t.check(Shipped.is_on_the_lethal_rung(cold),
			"the raid answers to the resistance, on the hunting rung")
	for level in EventCatalogue.heat_levels():
		var hot := Shipped.rows().heated(cold, level)
		t.check(hot.validate(), "the raid is fair at heat %d" % level)
		var same_days := true
		for kind: GameEnums.EventKind in GameEnums.EventKind.values():
			same_days = same_days and hot.is_of_kind(kind) == cold.is_of_kind(kind)
		for day in range(1, 15):
			same_days = same_days and hot.available_on(day) == cold.available_on(day)
		t.check(same_days, "heat %d: heat moves what the raid does and never when it appears" % level)
		t.check(hot.most_in_a_day() == cold.most_in_a_day() and hot.peak() == cold.peak(),
				"heat %d: hunting moves neither population nor intensity" % level)
		if level < EventDef.HEAT_HUNTS_LEVEL:
			t.check(not hot.investigates() and not hot.pursues() and not hot.ends_the_day()
					and hot.lasts_for() == cold.lasts_for(),
					"heat %d: below its own threshold the raid is untouched" % level)
			continue
		t.check(hot.investigates() and hot.lets_out() == 2 and not hot.pursues() and not hot.ends_the_day(),
				"heat %d: at or past its threshold the raid's van lets two men out, and never "
				% level + "chases or kills")

func _cold_roadblock() -> EventDef:
	return Shipped.rows().by_id("roadblock")

## The roadblock's own hot shape, named rather than left to the generic `HUNTS` loop above: below
## `EventDef.HEAT_HUNTS_LEVEL` it is the band it always was — untouched, still merely `costly` — and
## at or above it its guards leave the post: the row pursues (`EventDef.pursues()`) and
## `ends_the_day()` holds for the same body, and neither when it may appear nor its population
## nor its intensity moves, since heat sets what a row does and never when it is allowed to. The
## pursuit numbers themselves are left to `validate()` and to the generic loop's ordering check,
## for the reason given on the raid above.
func _test_the_roadblock_hunts_past_its_own_threshold(t: TestRunner) -> void:
	var cold := _cold_roadblock()
	t.check(Shipped.is_on_the_lethal_rung(cold),
			"the roadblock answers to the resistance, the lethal way")
	t.check(not cold.ends_the_day(), "cold, it is still only a closed street")
	for level in EventCatalogue.heat_levels():
		var hot := Shipped.rows().heated(cold, level)
		t.check(hot.validate(), "the roadblock is fair at heat %d" % level)
		t.check(hot.own_first_day() == cold.own_first_day(),
				"heat %d: hunting moves what it does, never when it may appear" % level)
		t.check(hot.most_in_a_day() == cold.most_in_a_day() and hot.peak() == cold.peak(),
				"heat %d: hunting moves neither its population nor its intensity" % level)
		if level < EventDef.HEAT_HUNTS_LEVEL:
			t.check(not hot.pursues() and not hot.ends_the_day(),
					"heat %d: below its own threshold the roadblock is still just a band" % level)
			continue
		t.check(hot.pursues() and hot.ends_the_day(),
				"heat %d: at or past its threshold its guards leave the post and it kills" % level)
		# **What kills is a man, at a man's reach**, and the band it stands at no longer has
		# anything to do with it. Asked as the two facts that make that true rather than as the
		# number: the catch is the same one the escape's masked man uses, and it is well inside
		# the reach the band's own body would have forced if the barrier were the killer — which
		# is exactly the arrangement this row used to be in.
		t.check(hot.lethal_reach() == Shipped.rows().by_id("masked_pursuer")
				.core_within(),
				"heat %d: it catches at a masked man's own reach (%.0fpx)"
				% [level, hot.lethal_reach()])
		t.check(hot.lethal_reach() < hot.obstructs_within() + Tuning.PLAYER_BODY_RADIUS,
				("heat %d: and well inside the %.0fpx the band's own body would have forced, "
						+ "which is only possible because the man leaves it behind")
				% [level, hot.obstructs_within() + Tuning.PLAYER_BODY_RADIUS])
		t.check(hot.pursuit().leaves_its_body_standing(),
				"heat %d: and the barrier he leaves stays where it was built" % level)
		t.check(hot.lethal_reach() <= hot.core_within(),
				"heat %d: the catch is inside the field's own core, so it is never silent" % level)

# ------------------------------------------------------------- the derivation ---

## A row that answers to nothing is the *same object* at every level, not merely an equal one.
## Identity rather than equality because the cost of getting this wrong is not a wrong number, it
## is a second row built for every candidate placement of every day.
func _test_a_row_that_answers_to_nothing_is_untouched(t: TestRunner) -> void:
	var untouched := 0
	for def in CatalogueRows.every():
		if def.answers_to_heat():
			continue
		untouched += 1
		for level in EventCatalogue.heat_levels():
			t.check(Shipped.rows().heated(def, level) == def,
					"'%s' answers to nothing, so heat %d hands back the row itself"
					% [def.id(), level])
	t.check(untouched > 0, "most of the catalogue answers to nothing")

func _test_heat_is_derived_once_and_kept(t: TestRunner) -> void:
	for def in CatalogueRows.every():
		# Cold is always the row itself, whatever the row answers to: level zero is *no* heat
		# rather than a little of it.
		t.check(Shipped.rows().heated(def, 0) == def,
				"'%s' at heat 0 is the catalogue's own row" % def.id())
		if not def.answers_to_heat():
			continue
		t.check(Shipped.rows().heated(def, 1) == Shipped.rows().heated(def,
				1), "'%s' is derived once at a level and kept" % def.id())
		t.check(Shipped.rows().heated(def, 1) != def,
				"'%s' answers to heat, so heat gives back something else" % def.id())
		# Progress can reach five over the five tasks while four is what qualifies, so the top of
		# the ladder has to be a ceiling rather than a number the arithmetic runs past.
		t.check(Shipped.rows().heated(def, Tuning.RESISTANCE_GOAL + 1).peak()
						== Shipped.rows().heated(def, Tuning.RESISTANCE_GOAL).peak(),
				"'%s' cannot be heated past the goal" % def.id())

# ------------------------------------------------------------ the patrol presses ---
# `police_patrol` is the first row to actually carry `PRESSES` — everything above this line was
# checked against a catalogue where the loops had nothing to bite. These are stated as
# relationships wherever the design lets them be, per CLAUDE.md's own rule about numbers with a
# short shelf life, rather than as the literal figures Tuning's comments already carry.

func _cold_patrol() -> EventDef:
	return Shipped.rows().by_id("police_patrol")

## More of them, and louder, and monotonically so across every level the resistance can reach —
## not just cold vs. full heat, which would pass even if the ladder dipped in the middle.
func _test_the_patrol_presses_more_and_louder(t: TestRunner) -> void:
	var cold := _cold_patrol()
	t.check(cold.answers_to_heat() and not Shipped.is_on_the_lethal_rung(cold),
			"the patrol answers to the resistance, the way that never hunts")
	var last_population := cold.most_in_a_day()
	var last_intensity := cold.peak()
	for level in range(1, EventCatalogue.heat_levels()):
		var hot := Shipped.rows().heated(cold, level)
		t.check(hot.most_in_a_day() >= last_population,
				"the patrol's population never drops between heat %d and %d" % [level - 1, level])
		t.check(hot.peak() >= last_intensity,
				"and neither does what it costs to stand near it (heat %d)" % level)
		last_population = hot.most_in_a_day()
		last_intensity = hot.peak()
	var full := Shipped.rows().heated(cold, Tuning.RESISTANCE_GOAL)
	t.check(full.most_in_a_day() > cold.most_in_a_day(),
			"and at full heat there really are more of them (%d vs %d)"
			% [full.most_in_a_day(), cold.most_in_a_day()])
	t.check(full.peak() > cold.peak(),
			"and it really does cost more to stand near (%.1f vs %.1f)"
			% [full.peak(), cold.peak()])
	# The escalation moves population and intensity, deliberately not the radii: a wider field
	# would silently owe a longer telegraph than the row ships with. See M56's decision record.
	t.check(full.core_within() == cold.core_within() and full.heard_within() == cold.heard_within(),
			"the field itself does not widen — only what is inside it changes")

## It does not investigate below the threshold, and does at and above it — checked over every
## level rather than just the two ends, since a threshold is exactly the kind of thing an
## off-by-one hides in. **At no heat is the car itself a pursuer** (merry-stork: "an investigating
## police car should not leave the street"): the man it lets out is. It notices her only inside its
## own field, and further out than the man's own stand-off, so he usually gets out with room to
## hold his ground.
func _test_the_patrol_investigates_past_the_threshold(t: TestRunner) -> void:
	var cold := _cold_patrol()
	for level in EventCatalogue.heat_levels():
		var hot := Shipped.rows().heated(cold, level)
		var should_investigate := level >= EventDef.HEAT_INVESTIGATES_LEVEL
		t.check(hot.investigates() == should_investigate,
				"heat %d: the patrol investigates iff it is at or past the threshold" % level)
		t.check(not hot.pursues(), "heat %d: and the car itself never pursues her" % level)
		if should_investigate:
			for day: int in [8, 9]:
				var officer := Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(day))
				var standoff := PursuitSpec.standoff(officer.chase_speed(),
						officer.standoff_reach())
				t.check(standoff < hot.notice_within() and hot.notice_within() <= hot.heard_within(),
						"heat %d: the man's stand-off %.0f < its notice %.0f <= its field %.0f"
						% [level, standoff, hot.notice_within(), hot.heard_within()])

## A waiting pursuer with a route runs it rather than standing at attention. Sited far from her so
## it is never noticed, a heated patrol has to actually cover ground along its path while
## `is_waiting()` stays true — the whole character of "mobile, unhurried, along a corridor" the
## row's own docstring claims, which a pursuer that merely stood still waiting would have thrown
## away the moment it started answering to heat.
func _test_it_patrols_while_it_waits(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(_cold_patrol(), Tuning.RESISTANCE_GOAL)
	t.check(hot.investigates() and hot.moves(), "the fully heated patrol is a mobile investigator")
	var path := PackedVector2Array([Vector2.ZERO, Vector2(4000.0, 0.0)])
	var instance_where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(hot, path[0], path, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(instance_where))
	t.add_child(instance)
	instance.set_process(false)
	# Nowhere near her own trigger radius, so nothing here is about noticing.
	var far := Vector2(200000.0, 200000.0)
	instance_where.tell(far)
	var start := instance.position
	for i in int(round(3.0 / STEP)):
		instance_where.tell(far)
		instance.step(STEP)
	t.check(instance.is_waiting(), "three seconds later it still has not noticed her")
	t.check(instance.position.distance_to(start) > 150.0,
			"and it has actually walked its route, not stood still (%.0fpx moved)"
			% instance.position.distance_to(start))
	instance.free()

## `_has_expired()` returns false for the whole time a pursuer is waiting, so a heated patrol that
## never notices her has to live until it drives off the end of its own route — the same "mobile
## row that reaches the end of a route it does not pace" rule every other mobile event already
## follows, arrived at through a different door. A 300px path, so it runs out in about four
## seconds.
func _test_a_patrol_that_never_notices_drives_off_its_route(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(_cold_patrol(), Tuning.RESISTANCE_GOAL)
	var path := PackedVector2Array([Vector2.ZERO, Vector2(300.0, 0.0)])
	var instance_where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(hot, path[0], path, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(instance_where))
	t.add_child(instance)
	instance.set_process(false)
	var far := Vector2(200000.0, 200000.0)
	instance_where.tell(far)
	var elapsed := 0.0
	while elapsed < 10.0 and not instance.is_on_its_way_out() and not instance.is_gone():
		instance_where.tell(far)
		instance.step(STEP)
		elapsed += STEP
	t.check(instance.is_waiting(), "it never noticed her, the whole way down its route")
	t.check(instance.is_on_its_way_out() or instance.is_gone(),
			"and it still leaves once it drives off the end, exactly as a plain mobile row would")
	instance.free()

## Once she comes inside `EventDef.notice_within()` along a clear line it stops where it is on
## its road and owes the man it lets out — it never moves toward her; it stands while he is out,
## still while he walks back after giving up, and once he is back in it drives on along its
## route the way it was going, never turned round.
func _test_the_patrol_stops_once_it_notices(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(_cold_patrol(), Tuning.RESISTANCE_GOAL)
	var path := PackedVector2Array([Vector2.ZERO, Vector2(4000.0, 0.0)])
	var instance_where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(hot, path[0], path, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(instance_where))
	t.add_child(instance)
	instance.set_process(false)
	var her := Vector2(hot.notice_within() - 10.0, -40.0)
	instance_where.tell(her)
	instance.step(STEP)
	t.check(not instance.is_waiting(), "she is inside its reach, so it notices her")
	t.check(instance.officers_owed() == 1, "and owes the man it lets out")
	var stopped_at := instance.position
	var officer_where := WhereSheIs.nowhere()
	var officer := EventInstance.new()
	var out := Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(6))
	officer.setup(out, instance.where_its_officer_may_get_out(out, 0, 1)[0], PackedVector2Array(),
			Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(officer_where))
	instance.let_out(officer)
	for i in int(round(3.0 / STEP)):
		instance_where.tell(her)
		instance.step(STEP)
	t.check(instance.position == stopped_at and not instance.is_on_its_way_out(),
			"it stands where it stopped while he is after her")
	var ahead := instance.global_position + instance.facing_now() * 30.0
	t.check(not instance.is_lethal_at(ahead), "and a standing car strikes nobody just ahead of it")
	officer.give_up_the_chase()
	t.check(officer.is_on_its_way_out() and not officer.is_gone(), "he gives up and walks back")
	instance_where.tell(her)
	instance.step(STEP)
	t.check(instance.position == stopped_at, "and the car waits for him")
	var walked := 0
	while not officer.is_gone() and walked < 600:
		officer_where.tell(her)
		officer.step(STEP)
		walked += 1
	t.check(officer.is_gone(), "he is back in at its door")
	var heading := instance.facing_now()
	# She steps back from its lane, so nothing holds it.
	her = Vector2(hot.notice_within() - 10.0, -120.0)
	for i in int(round(1.0 / STEP)):
		instance_where.tell(her)
		instance.step(STEP)
	t.check(not instance.is_on_its_way_out() and instance.position.x > stopped_at.x + 30.0,
			"once he is back in, it drives on along its route (%.0fpx)"
			% (instance.position.x - stopped_at.x))
	t.check(instance.facing_now().is_equal_approx(heading),
			"the way it was going, never turned round (%s)" % instance.facing_now())
	officer.free()
	instance.free()

## **A vehicle lets its men out only where they would stand whole in her view**
## (`EventInstance._would_stand_in_her_view()`, which `EventInvestigation` asks before it stops;
## velvet-marten #699, #705; bouncy-owl #1774): a man let out is a charger already in the world, who
## warns her in her view with his hand raised and carries no badge, so he never gets out unseen. The
## fully heated unmarked van, parked, with her straight below it inside its notice along a clear
## line: with the camera's view about her, the van and its doors are past the view's top edge and it
## does not stop for her; with a view that holds the van, both its doors and her, it does, and owes
## its men.
func _test_a_hunting_van_lets_its_men_out_only_in_her_view(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("abduction"),
			Tuning.RESISTANCE_GOAL)
	t.check(hot.investigates() and hot.lets_out() > 0, "the fully heated van lets its man out")
	var instance_where := WhereSheIs.nowhere()
	var instance := _parked_van(t, hot, instance_where)
	var her := Vector2(0.0, hot.notice_within() - 10.0)
	var about_her := VisibleView.around(her, null)
	for i in int(round(1.0 / STEP)):
		instance_where.tell(her, Vector2.INF, about_her)
		instance.step(STEP)
	t.check(instance.is_waiting() and instance.officers_owed() == 0,
			"inside its notice %.0fpx below it, but out of her view, it does not stop for her"
			% her.y)
	var holding_it := VisibleView.new()
	holding_it.look(Rect2(Vector2(-Tuning.VIEW_HALF_EXTENT.x, her.y - 300.0),
			Tuning.VIEW_HALF_EXTENT * 2.0), null)
	instance_where.tell(her, Vector2.INF, holding_it)
	instance.step(STEP)
	t.check(not instance.is_waiting() and instance.officers_owed() == hot.lets_out(),
			"with it and its doors in her view, it stops for her and owes its man")
	instance.free()

## **A vehicle that noticed her out of her view never stops later once she is past its notice**
## (`EventInvestigation`; merry-stork: it stops if close to her; bouncy-owl #1774: an on-screen
## charger warns her when she comes too close). The fully heated unmarked van, parked, notices her
## 215px straight below it with the view about her, which leaves it out, so it does not stop. She
## walks off to 322px, past its 225px notice, and the view now holds the van, both its doors and her:
## it still does not stop and owes no men. Back inside its notice under the same view, it stops.
func _test_a_van_that_saw_her_out_of_view_never_stops_past_its_notice(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("abduction"),
			Tuning.RESISTANCE_GOAL)
	var instance_where := WhereSheIs.nowhere()
	var instance := _parked_van(t, hot, instance_where)
	var her := Vector2(0.0, 215.0)
	t.check(her.length() <= hot.notice_within(), "215px is inside its notice (%.0fpx)"
			% hot.notice_within())
	for i in int(round(1.0 / STEP)):
		instance_where.tell(her, Vector2.INF, VisibleView.around(her, null))
		instance.step(STEP)
	t.check(instance.is_waiting() and instance.officers_owed() == 0,
			"it notices her out of her view and does not stop")
	her = Vector2(290.0, 140.0)
	var holding_it := VisibleView.new()
	holding_it.look(Rect2(Vector2(-150.0, -140.0), Tuning.VIEW_HALF_EXTENT * 2.0), null)
	t.check(her.length() > hot.notice_within() and holding_it.sees(her),
			"she walks off to %.0fpx, past its notice, with it in her view" % her.length())
	for i in int(round(1.0 / STEP)):
		instance_where.tell(her, Vector2.INF, holding_it)
		instance.step(STEP)
	t.check(instance.is_waiting() and instance.officers_owed() == 0,
			"past its notice it does not stop, though she now sees it and its doors")
	her = Vector2(150.0, 140.0)
	instance_where.tell(her, Vector2.INF, holding_it)
	instance.step(STEP)
	t.check(not instance.is_waiting() and instance.officers_owed() == hot.lets_out(),
			"back inside its notice (%.0fpx) under the same view, it stops and owes its man"
			% her.length())
	instance.free()

## **A vehicle lets no man out under a corner the joystick's controls cover**
## (`EventInstance._would_stand_in_her_view()`, asking `VisibleView.sees_all()`; inbox #581 in
## feathery-lynx: those corners are not in sight; bouncy-owl #1774: an on-screen charger warns in
## her view). The fully heated unmarked van, parked, with her walking up and to the right inside its
## notice along a clear line, the camera's view led by her walk as `Stroller` leads it, and the van
## at that view's bottom left: the van and every place its men may get out inside the view, and the
## lower door's men 10px into the bottom-left corner. In the joystick scheme, whose steering ring or
## Run disc covers that corner, it does not stop for her; in the tap scheme, under the same view, it
## stops and owes its two men.
func _test_a_van_lets_no_man_out_under_a_covered_corner(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("abduction"),
			Tuning.RESISTANCE_GOAL)
	var man := Shipped.rows().man_out_of(Shipped.hunting_van(), DaySpec.for_day(10))
	var cover := TouchCover.joystick()
	var corner_width := cover.left_corner().end.x * Tuning.VIEW_HALF_EXTENT.x * 2.0 \
			/ cover.design_box().x
	var heading := Vector2(1.0, -1.0).normalized()
	var lead := Vector2(heading.x, heading.y * Stroller.OBLIQUE_Y) * Stroller.CAMERA_LOOK_AHEAD
	for joystick: bool in [true, false]:
		var instance_where := WhereSheIs.nowhere()
		var instance := _parked_van(t, hot, instance_where)
		var box := instance.drawn_box()
		var whole := Rect2(instance.global_position + box.position, box.size)
		var lowest := Rect2()
		for i in hot.lets_out():
			for feet: Vector2 in instance.where_its_officer_may_get_out(man, i, hot.lets_out()):
				var hand := EventFootprints.raised_hand_rect(feet)
				whole = whole.merge(hand)
				if hand.end.y > lowest.end.y:
					lowest = hand
		var camera := Rect2(Vector2(lowest.position.x + 10.0 - corner_width,
				whole.end.y + 2.0 - Tuning.VIEW_HALF_EXTENT.y * 2.0), Tuning.VIEW_HALF_EXTENT * 2.0)
		var her := camera.get_center() - lead
		var seen := VisibleView.new()
		seen.look(camera, cover if joystick else null)
		t.check(camera.encloses(whole) and seen.sees(her)
				and her.distance_to(instance.global_position) < hot.notice_within(),
				"the van and its men's places are inside the camera's view, and she stands in sight "
				+ "%.0fpx from it, inside its notice" % her.distance_to(instance.global_position))
		for i in int(round(1.0 / STEP)):
			instance_where.tell(her, Vector2.INF, seen)
			instance.step(STEP)
		if joystick:
			t.check(instance.is_waiting() and instance.officers_owed() == 0,
					"with a man's place under the corner the joystick covers, it does not stop")
		else:
			t.check(not instance.is_waiting() and instance.officers_owed() == hot.lets_out(),
					"in the tap scheme, under the same view, it stops and owes its man")
		instance.free()

## **Every place a parked vehicle's men may get out is ground outside its body** (`solid_box()`), clear of them, and no two
## of them stand in each other, on both kinds of street, both sidewalks and with her on either side: across the screen the
## first is before its sliding door on her side, and on a street running up behind its back doors.
func _test_a_parked_van_lets_its_men_out_beside_its_body(t: TestRunner) -> void:
	var asked := 0
	var map := StreetMap.full()
	for row in CatalogueRows.every():
		var hot := Shipped.rows().heated(row, Tuning.RESISTANCE_GOAL)
		if hot.lets_out() == 0 or not hot.body().is_a_vehicle():
			continue
		asked += 1
		var man := Shipped.rows().man_out_of(hot, DaySpec.for_day(10))
		var reach := man.ground_shape().reach()
		for horizontal: bool in [true, false]:
			for high: bool in [false, true]:
				for beside: float in [-1.0, 1.0]:
					var street := Rect2i()
					for segment in map.street_network().segments():
						if segment.horizontal == horizontal and not street.has_area():
							street = segment.tile_rect()
					var tile := street.get_center()
					if horizontal:
						tile.y = street.end.y - 1 if high else street.position.y
					else:
						tile.x = street.end.x - 1 if high else street.position.x
					var where := WhereSheIs.nowhere()
					var van := EventInstance.new()
					van.setup(hot, map.tile_to_world(tile), PackedVector2Array(),
							PlanBuilder.unplanned_heading(map, hot, map.tile_to_world(tile)),
							EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(map))
					t.add_child(van)
					van.set_process(false)
					var side := (Vector2.DOWN if horizontal else Vector2.RIGHT) * beside
					where.tell(van.global_position + side * 150.0)
					var body := van.solid_box()
					var name := "'%s' on tile %s, her %s of it" % [row.id(), tile, side]
					var places: Array[PackedVector2Array] = []
					for i in hot.lets_out():
						places.append(van.where_its_officer_may_get_out(man, i, hot.lets_out()))
						for feet in places[i]:
							t.check(feet.distance_to(feet.clamp(body.position, body.end)) >= reach,
									"%s: man %d stands clear of its body at %s (%s)" % [name, i, feet, body])
					for at in places[0].size():
						t.check(places.size() < 2 or places[0][at].distance_to(places[1][at]) >= 2.0 * reach,
								"%s: the two stand side by side" % name)
					var first := places[0][0] - van.global_position
					t.check(first.dot(side) > 0.0 if horizontal else first.y * van.facing_now().y < 0.0,
							"%s: he comes out of the door on her side, or of the back (%s)" % [name, first])
					van.free()
	t.check(asked > 0, "some parked vehicle lets men out (%d)" % asked)

## **The unmarked van does not stop for her while a place its men may get out is nearer her than their
## least gap**, and stops on the first frame none is, whichever side of it she walks away on
## (`EventInvestigation`, `PursuitSpec.least_gap_beside_her()`): a man who comes for her is never put
## down too near for her to answer his raised hand. The fully heated van, parked, with her inside its
## notice along a clear line and the van and every door in her view, starting nearer its doors than the
## gap and walking off at her walk, below it, above it and ahead of its nose. The night raid's van, whose
## men keep no gap, stops for her at once from the same spot.
func _test_a_van_stops_only_where_its_men_get_out_clear_of_her(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("abduction"), Tuning.RESISTANCE_GOAL)
	var man := Shipped.rows().man_out_of(hot, DaySpec.for_day(10))
	var gap := man.gets_out_no_nearer_than()
	var stride := Tuning.WALK_SPEED * STEP
	for direction: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT]:
		var instance_where := WhereSheIs.nowhere()
		var instance := _parked_van(t, hot, instance_where)
		var view := VisibleView.new()
		view.look(Rect2(direction * 100.0 - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		var her := direction * 60.0
		var nearest := INF
		for i in int(round(1.0 / STEP)):
			instance_where.tell(her, Vector2.INF, view)
			instance.step(STEP)
		t.check(her.length() <= hot.notice_within() and instance.is_waiting(),
				"%s: %.0fpx from it, inside its notice and in view, but with its doors nearer her than %.0fpx, it does not stop"
				% [direction, her.length(), gap])
		while instance.is_waiting() and her.length() < hot.notice_within():
			her += direction * stride
			instance_where.tell(her, Vector2.INF, view)
			instance.step(STEP)
		nearest = INF
		for i in hot.lets_out():
			for feet: Vector2 in instance.where_its_officer_may_get_out(man, i, hot.lets_out()):
				nearest = minf(nearest, feet.distance_to(her))
		t.check(not instance.is_waiting() and instance.officers_owed() == hot.lets_out(),
				"%s: walking off, it stops and owes its men once she is %.0fpx from every place" % [direction, nearest])
		t.check(nearest >= gap and nearest < gap + 2.0 * stride,
				"%s: on the first frame no place is nearer her than %.0fpx (nearest %.1fpx)"
				% [direction, gap, nearest])
		instance.free()
	var raid := Shipped.rows().heated(Shipped.rows().by_id("night_raid"), EventDef.HEAT_HUNTS_LEVEL)
	var raid_where := WhereSheIs.nowhere()
	var raid_van := EventInstance.new()
	raid_van.setup(raid, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(raid_where))
	t.add_child(raid_van)
	raid_van.set_process(false)
	raid_van.lets_out_as(Shipped.rows().man_out_of(raid, DaySpec.for_day(10)))
	var raid_view := VisibleView.new()   # wide enough for the raid's larger picture and doors
	raid_view.look(Rect2(Vector2.DOWN * 100.0 - Tuning.VIEW_HALF_EXTENT * 2.0, Tuning.VIEW_HALF_EXTENT * 4.0), null)
	raid_where.tell(Vector2.DOWN * 60.0, Vector2.INF, raid_view)
	raid_van.step(STEP)
	t.check(not raid_van.is_waiting() and raid_van.officers_owed() == raid.lets_out(),
			"the raid's van, whose men keep no gap, stops for her at once from 60px")
	raid_van.free()

## **The van that drives stops only where its man gets out clear of her too**: driven along a lane past
## her at three distances from it, in her view, the van stops on the frame no place its man may get out
## is nearer her than his least gap, never before.
func _test_a_driving_van_stops_only_where_its_man_gets_out_clear_of_her(t: TestRunner) -> void:
	var van := Shipped.rows().by_id("abduction")
	var man := Shipped.rows().man_out_of(van, DaySpec.for_day(10))
	var gap := man.gets_out_no_nearer_than()
	var path := PackedVector2Array([Vector2(-600.0, 0.0), Vector2(600.0, 0.0)])
	var stopped_somewhere := 0
	for beside: float in [60.0, 130.0, 190.0]:
		var her := Vector2(0.0, beside)
		var instance_where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(instance_where)
		# Somebody stands wherever the van asks, so the gap is the one thing that holds it.
		surroundings.passers_by().use(
				func(to: Vector2, _within: float, _inside: Rect2) -> Vector2: return to,
				func(at: Vector2, _within: float) -> Vector2: return at,
				func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.RED))
		instance.setup(van, path[0], path, Vector2.RIGHT, surroundings)
		t.add_child(instance)
		instance.set_process(false)
		instance.lets_out_as(man)
		var view := VisibleView.new()
		view.look(Rect2(Vector2(-1000.0, -600.0), Vector2(2000.0, 1200.0)), null)
		var worst := INF
		for i in int(round(40.0 / STEP)):
			instance_where.tell(her, Vector2.INF, view)
			instance.step(STEP)
			if not instance.is_waiting() and instance.officers_owed() > 0:
				for feet: Vector2 in instance.where_its_officer_may_get_out(man, 0, van.lets_out()):
					worst = minf(worst, feet.distance_to(her))
				break
		if worst < INF:
			stopped_somewhere += 1
			t.check(worst >= gap,
					"%.0fpx from its lane: it stops with its man's place %.0fpx from her, no nearer than %.0fpx"
					% [beside, worst, gap])
		instance.free()
	t.check(stopped_somewhere > 0, "the van stopped for her at some distance from its lane (%d of 3)" % stopped_somewhere)

## **A van that takes a passer-by stops only where one is in reach of where its man gets out**
## (`EventInvestigation`, `TakeSpec.stops_within()`): driven past her with the crowd answering nobody it never
## stops, and with somebody it stops on the first frame the crowd says so, the other conditions held; a van whose
## man comes for her stops without asking the crowd. The crowd here is the answer a `PassersBy` is handed.
func _test_a_taking_van_stops_only_where_a_passer_by_is_in_reach(t: TestRunner) -> void:
	var van := Shipped.rows().by_id("abduction")
	var man := Shipped.rows().man_out_of(van, DaySpec.for_day(10))
	var in_reach := {"somebody": false}
	var stopped_at := _drive_a_van_past_her(t, van, man, in_reach, 40.0)
	t.check(stopped_at == INF, "with nobody in reach the van drives on by and never stops for her")
	in_reach["somebody"] = true
	var stop_x := _drive_a_van_past_her(t, van, man, in_reach, 40.0)
	t.check(stop_x < INF, "with somebody in reach it stops for her")
	# The same van, nobody in reach until it is well past where it stopped: still within its notice, in
	# her view and clear of her, it stops on the frame the crowd first has somebody.
	var late := _drive_a_van_past_her(t, van, man, in_reach, 40.0, stop_x + 30.0)
	t.check(late >= stop_x + 30.0 and late < stop_x + 30.0 + 1.0,
			"it stops on the first frame somebody is in reach once the rest holds (%.1f, asked at %.1f)"
			% [late, stop_x + 30.0])
	var hunting := Shipped.rows().heated(van, Tuning.RESISTANCE_GOAL)
	var hunter := Shipped.rows().man_out_of(hunting, DaySpec.for_day(10))
	in_reach["somebody"] = false
	t.check(_drive_a_van_past_her(t, hunting, hunter, in_reach, 40.0) < INF,
			"a van whose man comes for her stops with nobody in reach")

## Drives the van `row` along a lane 130px from her, in her view, for `seconds`, handing it the man `man`
## and a crowd that has somebody in reach of wherever it is asked once `in_reach["somebody"]` is true and, if
## `from_x` is given, the van is at least that far along. Answers where it was when it stopped for her, or
## `INF` if it never did.
func _drive_a_van_past_her(t: TestRunner, row: EventDef, man: EventDef, in_reach: Dictionary,
		seconds: float, from_x := -INF) -> float:
	var path := PackedVector2Array([Vector2(-600.0, 0.0), Vector2(600.0, 0.0)])
	var her := Vector2(0.0, 130.0)
	var where := WhereSheIs.nowhere()
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where)
	var van := EventInstance.new()
	var asked_at := [-INF]
	surroundings.passers_by().use(
			func(to: Vector2, _within: float, _inside: Rect2) -> Vector2:
				return to if in_reach["somebody"] and asked_at[0] >= from_x else Vector2.INF,
			func(at: Vector2, _within: float) -> Vector2: return at,
			func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.RED))
	van.setup(row, path[0], path, Vector2.RIGHT, surroundings)
	t.add_child(van)
	van.set_process(false)
	van.lets_out_as(man)
	var view := VisibleView.new()
	view.look(Rect2(Vector2(-1000.0, -600.0), Vector2(2000.0, 1200.0)), null)
	var stopped := INF
	for i in int(round(seconds / STEP)):
		where.tell(her, Vector2.INF, view)
		asked_at[0] = van.global_position.x
		van.step(STEP)
		if not van.is_waiting() and van.officers_owed() > 0:
			stopped = van.global_position.x
			break
	van.free()
	return stopped

## The fully heated unmarked van `hot`, parked at the origin facing right, hearing where she is from
## `where`, and handed the man it lets out the way `EventsAhead.let_the_officers_out()` hands
## him: day 10's, out of a hunting van.
func _parked_van(t: TestRunner, hot: EventDef, where: WhereSheIs) -> EventInstance:
	var instance := EventInstance.new()
	instance.setup(hot, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	t.add_child(instance)
	instance.set_process(false)
	instance.lets_out_as(Shipped.rows().man_out_of(Shipped.hunting_van(), DaySpec.for_day(10)))
	return instance

## `EventInstance.restore()` restores age and distance travelled so a streamed-out event picks up
## where it left off rather than rewinding — checked here because a heated patrol is the first
## row that moves and is also a pursuer, and `restore()`'s own "if the row moves and
## path.size() > 1: route.advance(0.0)" line does not know or care whether the def pursues.
func _test_a_streamed_patrol_resumes_where_it_left_off(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(_cold_patrol(), Tuning.RESISTANCE_GOAL)
	var path := PackedVector2Array([Vector2.ZERO, Vector2(4000.0, 0.0)])

	var first_where := WhereSheIs.nowhere()
	var first := EventInstance.new()
	first.setup(hot, path[0], path, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(first_where))
	t.add_child(first)
	first.set_process(false)
	var far := Vector2(200000.0, 200000.0)
	for i in int(round(3.0 / STEP)):
		first_where.tell(far)
		first.step(STEP)
	t.check(first.is_waiting(), "streamed out mid-patrol, still unnoticed")
	var age := first.age()
	var travelled := first.path_travelled()
	var position_before := first.position
	first.free()

	# A fresh instance, exactly as `EventStreaming.stream_in` builds one.
	var second := EventInstance.new()
	second.setup(hot, path[0], path)
	t.add_child(second)
	second.restore(EventSave.new(age, travelled))
	t.check(second.is_waiting(), "streamed back in, it is still only patrolling")
	t.close_to(second.position.x, position_before.x,
			"and it resumes where it left off rather than restarting its beat", 1.0)
	second.free()

## The other half of the same question, mid-chase rather than mid-patrol. `restore()` restores
## `age`, the travelled distance and the notice (`save()`), so a patrol streamed out after
## it has noticed her comes back still chasing rather than `is_waiting()` again, having
## forgotten why it was coming. Checked against the notice's start (`save().noticed_at()`) as well as
## `is_waiting()`, so the fix is that the notice keeps the start it had, not only that the flag agrees —
## a restored notice that disagreed with the restored `age` would still read `not is_waiting()`
## while timing the telegraph and the duration from the wrong moment. `alley_robbery` has waited
## for her (`EventDef.waits_for_her()`) the same way since the mechanic was built, just never in
## a position to be streamed out mid-chase, since a stationary pursuer's field never moves far
## enough from where the day planted it — see `_test_every_waiting_row_resumes_the_notice` for
## the same restore checked against that row rather than only the patrol that surfaced the gap.
func _test_a_streamed_patrol_mid_chase(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(_cold_patrol(), Tuning.RESISTANCE_GOAL)
	var path := PackedVector2Array([Vector2.ZERO, Vector2(4000.0, 0.0)])

	var first_where := WhereSheIs.nowhere()
	var first := EventInstance.new()
	first.setup(hot, path[0], path, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(first_where))
	t.add_child(first)
	first.set_process(false)
	var her := Vector2(hot.notice_within() - 10.0, 0.0)
	first_where.tell(her)
	first.step(STEP)
	t.check(not first.is_waiting(), "she is inside the trigger, so it notices her")
	for i in int(round(1.0 / STEP)):
		first_where.tell(her)
		first.step(STEP)
	t.check(not first.is_waiting(), "and a second later it has still stopped, not patrolling")
	var age := first.age()
	var travelled := first.path_travelled()
	var noticed_at := first.save().noticed_at()
	first.free()

	var second_where := WhereSheIs.nowhere()
	var second := EventInstance.new()
	second.setup(hot, path[0], path, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(second_where))
	t.add_child(second)
	second.restore(EventSave.new(age, travelled, noticed_at))
	t.check(not second.is_waiting(),
			"streamed back in after it stopped, it has still noticed her — its notice is carried over")
	t.close_to(second.save().noticed_at(), noticed_at,
			"and the notice keeps the start it had rather than restarting at the restore", 0.001)
	t.check(second.officers_owed() == 0, "and it does not let a second man out")
	var resumed_at := second.position
	her = Vector2(hot.notice_within() - 10.0, -120.0)
	for i in int(round(1.0 / STEP)):
		second_where.tell(her)
		second.step(STEP)
	t.check(not second.is_on_its_way_out() and second.position.x > resumed_at.x + 30.0,
			"with nobody of its own out, it drives on along its route (%.0fpx)"
			% (second.position.x - resumed_at.x))
	second.free()

## `restore()`'s restored notice is not particular to the heated patrol that surfaced the gap —
## `alley_robbery` waits for her the same way, cold (`EventDef.waits_for_her()`), with no heat
## level needed to reach it, and this is the same restore checked against that row instead.
func _test_every_waiting_row_resumes_the_notice(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("alley_robbery")
	t.check(def.notice_within() > 0.0, "'alley_robbery' is a waiting pursuer, cold")

	var first_where := WhereSheIs.nowhere()
	var first := EventInstance.new()
	first.setup(def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(first_where))
	t.add_child(first)
	first.set_process(false)
	var her := Vector2(def.notice_within() - 10.0, 0.0)
	first_where.tell(her)
	first.step(STEP)
	t.check(not first.is_waiting(), "she is inside the trigger, so he notices her")
	var age := first.age()
	var travelled := first.path_travelled()
	var noticed_at := first.save().noticed_at()
	first.free()

	var second := EventInstance.new()
	second.setup(def, Vector2.ZERO)
	t.add_child(second)
	second.restore(EventSave.new(age, travelled, noticed_at))
	t.check(not second.is_waiting(),
			"'alley_robbery' streamed back in mid-chase is still chasing, not waiting in the hood")
	second.free()
