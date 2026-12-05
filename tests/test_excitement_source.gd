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
	_test_a_crowd_body_is_never_cached(t)
	_test_a_crowd_body_jolt_widens_its_set(t)
	_test_a_held_door_is_the_whole_answer(t)
	_test_a_source_is_shown_small_as_the_thing_that_owns_it(t)

## A base source whose clock a test sets by hand.
class Clocked extends ExcitementSource:
	var now := 0.0

	## Overrides ExcitementSource.clock.
	func clock() -> float:
		return now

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
	var draft := EventDraft.new(id)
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
## men look alike until the one who comes for her charges. The same man without the setting is
## doubled red through his raised hand, so the check tells the setting from the man's field.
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

## **What a source is shown small as is its owner's picture**, for the thought bubble that names the
## thing under a caret: nothing for a base source, an event's own silhouette for its source and a
## crowd body's look for its body's.
func _test_a_source_is_shown_small_as_the_thing_that_owns_it(t: TestRunner) -> void:
	var body := Node2D.new()
	t.check(Clocked.new(body).silhouette().is_empty(), "a base source has no picture")
	body.free()
	var lorry := EventInstance.new()
	lorry.setup(Shipped.rows().by_id("reversing_lorry"), Vector2.ZERO)
	t.check(not lorry.source().silhouette().is_empty() and lorry.source().silhouette() == lorry.silhouette(),
			"an event's source is its instance's silhouette")
	lorry.free()
	var walker := CrowdAgent.new(CrowdAgent.Kind.WALKER)
	var car := CrowdAgent.new(CrowdAgent.Kind.CAR)
	t.check(walker.mood().silhouette() == walker.silhouette() and walker.silhouette().size() == 2,
			"a walker's source is its coat and trim")
	t.check(car.mood().silhouette() == car.silhouette() and car.silhouette().size() == 3,
			"a car's is its paint, trim and wheels")
	t.check(walker.mood().silhouette_tints() == walker.silhouette_tints()
			and walker.silhouette_tints()[0] == walker.clothing_colour(),
			"a crowd body's source answers the colours the street draws it in: its coat or paint first")
	walker.free()
	car.free()
