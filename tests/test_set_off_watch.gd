extends RefCounted
## **`SetOffWatch`, the places that set a row off**, with its world, its streaming and its board
## faked: the masked man's plan on open ground, her standing where each case puts her and the
## camera's view about her (`VisibleView.around()`), the board recording each warning it is asked
## to put up and putting it up only where the place answers one (`WarningBoard.warn_first()`'s own
## rule), the streaming saying the plan may come and recording each one it is asked to bring in.
## The plan, the row and the view are plain data, built as they are.
##
## Two rules no other suite reaches. **Each step of hers onto the ground that sends the masked man puts up
## the badge of a fresh one, who comes once it has been up for his row's own time, and being put on it does
## not** (`EventPlan.come_whenever_she_steps_on()`): the
## stairwell's doors are a fade and a teleport that put her on it from the other side, and his fairness contract
## counts the badge's time and the set-off distance both (`EventDef.warning_time()`). **Nothing
## comes while the place it starts at is in her sight**: no warning goes up then, and a warning whose
## place has come into sight when it runs out is withdrawn and put up again.

## Where the masked man starts, and where the escape city's explosion stands.
const START := Vector2(1000.0, 1000.0)
## The ground whose step sends the masked man, a tile of another part of the building.
const GROUND := Rect2(Vector2(3200.0, 1000.0), Vector2(32.0, 32.0))
## At least as far, in px, as the middle of a street's further lane lies from the far edge of the sidewalk across
## from it, on either kind of street.
const STREET_WIDTH := 192.0
## Further from it than any place sets a row off.
const FURTHEST := 1500.0

## The world the watch asks what she can see: the camera's view about her, told by the case.
class FakeWorld extends EventWorld:
	var _view := VisibleView.new()

	## The view about her standing at `her`, as the camera's would be with her at its centre, or led `lead`
	## ahead of her with the drawn camera standing up to `margin` off it.
	func look_from(her: Vector2, lead := Vector2.ZERO, margin := 0.0) -> void:
		_view.look_from(her + lead, margin)

	## Overrides EventWorld.visible_view.
	func visible_view() -> VisibleView:
		return _view

## The streaming: every plan may come, and each one asked to come is recorded and comes.
class FakeStreaming extends EventStreaming:
	var _came: Array[EventPlan] = []
	var _let_go: Array[EventPlan] = []
	var _kept: Array[EventPlan] = []

	func _init() -> void:
		super(EventWorld.new(EventSurroundings.new().reading(Shipped.rows())), null,
				null)

	## Overrides EventStreaming.let_go_of_the_last.
	func let_go_of_the_last(plan: EventPlan, _her: Vector2) -> void:
		_let_go.append(plan)

	## Overrides EventStreaming.may_set_off.
	func may_set_off(_plan: EventPlan) -> bool:
		return true

	## Overrides EventStreaming.set_off.
	func set_off(plan: EventPlan) -> bool:
		_came.append(plan)
		return true

	## Overrides EventStreaming.keep_the_ground_for.
	func keep_the_ground_for(plan: EventPlan) -> void:
		_kept.append(plan)

	## Overrides EventStreaming.give_back_the_ground_for.
	func give_back_the_ground_for(plan: EventPlan) -> void:
		_kept.erase(plan)

	## The plans whose ground is kept for what they leave.
	func kept() -> Array[EventPlan]:
		return _kept

	## The plans asked to come, in order.
	func came() -> Array[EventPlan]:
		return _came

	## The plans whose last one it was asked to let go, in order.
	func let_go() -> Array[EventPlan]:
		return _let_go

## The board: records each row it is asked to warn of, and the place answer it was handed, and puts
## the warning up only where that answers a place for her (`PendingWarning.put_up()`), as the real
## board does.
class FakeBoard extends WarningBoard:
	var _rows: Array[EventDef] = []
	var _wheres: Array[Callable] = []
	var _up: Array[PendingWarning] = []

	func _init() -> void:
		super(EventWorld.new(EventSurroundings.new().reading(Shipped.rows())))

	## Overrides WarningBoard.warn_first.
	func warn_first(def: EventDef, her: Vector2, where: Callable,
			arrive: Callable) -> PendingWarning:
		_rows.append(def)
		_wheres.append(where)
		var warning := PendingWarning.new(def, where, arrive)
		if not warning.put_up(her):
			return null
		_up.append(warning)
		return warning

	## The rows it was asked to warn of, in order.
	func rows() -> Array[EventDef]:
		return _rows

	## The place answer of the latest warning asked for.
	func last_where() -> Callable:
		return _wheres.back()

	## Forgets every warning and answer it holds, which hold the watch's own callables: a case's end.
	func forget() -> void:
		_rows.clear()
		_wheres.clear()
		_up.clear()

	## The latest warning it put up, null for none.
	func last_up() -> PendingWarning:
		return _up.back() if not _up.is_empty() else null

## One watch over one plan a place sets off, the masked man's unless the case names another row,
## with its fakes.
class Rig extends RefCounted:
	var plan: EventPlan
	var world := FakeWorld.new()
	var streaming := FakeStreaming.new()
	var board := FakeBoard.new()
	var watch: SetOffWatch

	func _init(row_id := "masked_pursuer") -> void:
		plan = EventPlan.new(Shipped.rows().by_id(row_id), START)
		if row_id == "masked_pursuer":
			plan.come_whenever_she_steps_on(GROUND)
		var walk := WalkEvents.new()
		walk.add(plan)
		watch = SetOffWatch.new(world, streaming, board, walk)

	## The case is over: the board lets go of the watch's callables, which hold the watch.
	func done() -> void:
		board.forget()
		watch.clear()

	## One tick with her standing at `her`, the camera's view about her, or led ahead of her
	## (`FakeWorld.look_from()`).
	func tick(her: Vector2, lead := Vector2.ZERO, margin := 0.0) -> void:
		world.look_from(her, lead, margin)
		watch.watch(her)

	## How far from the place she is set down, out from it along `way` (unit), when its badge first goes
	## up: a badge asks nothing of the step before.
	func comes_within(way: Vector2) -> float:
		var off := FURTHEST
		while off > 0.0 and board.rows().is_empty():
			off -= 5.0
			tick(START + way * off)
		done()
		return off

## Each case on a rig of its own, let go of when it is over.
func run(t: TestRunner) -> void:
	for case: Callable in [_test_a_step_onto_the_ground_sends_him,
			_test_each_further_step_onto_it_sends_a_fresh_one,
			_test_being_put_on_the_ground_sends_nobody,
			_test_standing_on_it_from_the_first_tick_sends_nobody,
			_test_near_his_start_off_the_ground_sends_nobody]:
		var rig := Rig.new()
		case.call(t, rig)
		rig.done()
	for case: Callable in [_test_walking_into_an_explosions_place_gives_its_badge_first,
			_test_a_door_into_an_explosions_place_gives_its_badge_first,
			_test_an_explosion_ahead_of_her_goes_off_however_far_her_view_leads,
			_test_an_explosion_waits_while_its_crater_would_be_in_sight,
			_test_a_warning_withdrawn_in_her_sight_is_put_up_again,
			_test_an_explosion_goes_off_under_nobodys_wheels,
			_test_running_into_an_explosions_place_still_brings_its_bang,
			_test_an_explosions_badge_waits_while_a_run_could_bring_it_into_sight]:
		var rig := Rig.new("finale_explosion")
		case.call(t, rig)
		rig.done()

## **The escape city's explosion is never set off at once**: it comes all at once, so the badge is
## the whole of its notice, and walking into its place puts its badge up for its own time first.
func _test_walking_into_an_explosions_place_gives_its_badge_first(t: TestRunner, rig: Rig) -> void:
	var within := rig.comes_within(Vector2.DOWN)
	rig.tick(START + Vector2(0.0, within + 10.0))
	t.check(rig.board.rows().is_empty(), "outside its place, nothing goes up")
	rig.tick(START + Vector2(0.0, within - 10.0))
	t.check(rig.board.rows().size() == 1
			and rig.board.rows()[0].warned_for() == rig.plan.row().warned_for()
			and rig.plan.row().warned_for() > 0.0,
			"walking in, its badge is up for its own %.2fs first" % rig.plan.row().warned_for())

## **An explosion straight ahead of her goes off however far her view leads her**: walked or run at along the
## street's far sidewalk with the lead whole, at none of the growing lead (`--lead-grows 0`), the game's own and
## the longest a run may ask for, across the screen and up and down it. Set off no further than it is
## heard and run away from, it was in reach of her view on every tick of a street across the screen.
func _test_an_explosion_ahead_of_her_goes_off_however_far_her_view_leads(t: TestRunner, _rig: Rig) -> void:
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	for reach: float in [0.0, Tuning.CAMERA_LEAD_GROWS_ACROSS, Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST]:
		for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var growth := LeadGrowth.new(reach, Tuning.CAMERA_LEAD_GROWS_DOWN if reach > 0.0 else 0.0,
					Tuning.CAMERA_LEAD_GROWS_UP if reach > 0.0 else 0.0)
			growth.step(way, LeadGrowth.WHOLE_AFTER)
			var lead := Stroller.lead_for(way) + growth.offset()
			for speed: float in [Tuning.WALK_SPEED, Tuning.RUN_SPEED]:
				# From one start to the next the tick she crosses its distance on falls at another part of a step.
				for part: float in [0.0, 0.25, 0.5, 0.75]:
					var rig := Rig.new("finale_explosion")
					var went_off_at := _goes_off_at(rig, way, speed * tick, part, lead)
					t.check(went_off_at > EventCatalogue.FINALE_EXPLOSION_HEARD_WITHIN,
							"at %.0f, going %v at %.0f px/s, it goes off ahead of her, %.0f px from her"
							% [reach, way, speed, went_off_at])
					rig.done()

## How far ahead of her `rig`'s explosion goes off as she goes `way` at it, `step` px a tick, her view `lead`
## ahead of her, along the sidewalk furthest from the lane it lies in; 0 where she comes to it first.
func _goes_off_at(rig: Rig, way: Vector2, step: float, part: float, lead: Vector2) -> float:
	var aside := way.orthogonal() * STREET_WIDTH
	var ahead := FURTHEST - part * step
	while ahead > 0.0:
		var her := START - way * ahead + aside
		rig.tick(her, lead, VisibleView.margin_after(step))
		var up := rig.board.last_up()
		if up != null and up.tick(1.0 / float(Engine.physics_ticks_per_second), her):
			return ahead if rig.streaming.came() == [rig.plan] else 0.0
		ahead -= step
	return 0.0

## **Nothing it leaves comes into her view either**: with the explosion's own point just out of
## sight but the crater it would leave there reaching into her view, its place answers none; a
## crater's width further off, it answers the place (`EventFootprints.footprint_of()`).
func _test_an_explosion_waits_while_its_crater_would_be_in_sight(t: TestRunner, rig: Rig) -> void:
	var half_height := VisibleView.around(START, null).camera_view().size.y * 0.5
	var at_the_edge := START + Vector2(0.0, half_height + 8.0)
	rig.tick(at_the_edge)
	t.check(rig.board.rows().size() == 1, "inside its place, its warning is asked for")
	t.check(rig.board.last_where().call(at_the_edge) == Vector2.INF,
			"with its point out of sight and its crater reaching into her view, no place yet")
	var clear := START + Vector2(0.0, half_height + 120.0)
	rig.world.look_from(clear)
	t.check(rig.board.last_where().call(clear) == START,
			"with the crater wholly out of sight, it goes off where it stands")

## **It waits while an army truck has yet to drive over its place**, and goes up once the truck is past; from its badge on the
## hole counts as there, until the badge comes down again.
func _test_an_explosion_goes_off_under_nobodys_wheels(t: TestRunner, rig: Rig) -> void:
	var her := START + Vector2(0.0, 1000.0)
	var truck := EventInstance.new()
	var from := START - Vector2(300.0, 0.0)
	truck.setup(Shipped.rows().by_id("military_convoy"), from, PackedVector2Array([from, START + Vector2(600.0, 0.0)]),
			Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()))
	rig.world.take_in(truck)
	rig.tick(her)
	t.check(rig.board.rows().is_empty() and truck.drives_over(START, 16.0) and not truck.drives_over(START + Vector2(0.0, 64.0), 16.0),
			"with a truck still to come over it, no badge goes up; the lane beside is nobody's")
	truck.move_to(START + Vector2(40.0, 0.0))
	t.check(truck.drives_over(START, 16.0), "nor while the truck is on it")
	rig.world.let_go(truck)
	truck.free()
	rig.tick(her)
	t.check(rig.board.rows().size() == 1 and rig.streaming.kept() == [rig.plan], "then it does, and its hole counts as there")
	var up := rig.board.last_up()
	rig.world.look_from(START)
	up.tick(100.0, START)
	up.ask_again()
	t.check(rig.streaming.kept().is_empty(), "and no longer once the badge has come down")

## **A runner heading straight at an explosion along the screen's long axis still gets its bang**:
## from where its place sets it off, running the whole of its badge leaves the place and its crater
## out of her sight, so the badge runs out into the explosion going off rather than being withdrawn
## (minty-dolphin #852).
func _test_running_into_an_explosions_place_still_brings_its_bang(t: TestRunner, rig: Rig) -> void:
	var within := rig.comes_within(Vector2.RIGHT)
	var badge := rig.plan.row().warned_for()
	rig.tick(START + Vector2(within + 10.0, 0.0))
	rig.tick(START + Vector2(within - 10.0, 0.0))
	var up := rig.board.last_up()
	t.check(up != null, "running into its place, its badge goes up")
	if up == null:
		return
	var ran_to := START + Vector2(within - 10.0 - Tuning.RUN_SPEED * badge, 0.0)
	rig.world.look_from(ran_to)
	t.check(up.tick(badge + 0.01, ran_to) and not up.was_withdrawn()
			and rig.streaming.came() == [rig.plan],
			"run %.0fpx on through its %.1fs badge, it goes off (%.0fpx from her)"
			% [Tuning.RUN_SPEED * badge, badge, ran_to.distance_to(START)])

## **Its badge never goes up where it could come down with nothing after it**: arriving 450px from
## it, out of her sight but where a run for the whole badge would bring it into view, as a door
## could put her, nothing goes up; from twice as far, it does.
func _test_an_explosions_badge_waits_while_a_run_could_bring_it_into_sight(t: TestRunner,
		rig: Rig) -> void:
	var near := START + Vector2(450.0, 0.0)
	rig.tick(near)
	t.check(rig.board.rows().size() == 1 and rig.board.last_up() == null,
			"450px off along her street, out of sight, no badge goes up yet")
	rig.world.look_from(near)
	t.check(rig.board.last_where().call(near) == START,
			"though the place itself is out of her sight there")
	var far := START + Vector2(900.0, 0.0)
	rig.tick(far)
	t.check(rig.board.last_up() != null, "900px off, its badge goes up")

## Her step onto the ground from beside it puts his warning up on the tick she takes it, however far off his
## start is, and he comes from there when his badge has run.
func _test_a_step_onto_the_ground_sends_him(t: TestRunner, rig: Rig) -> void:
	var beside := GROUND.get_center() - Vector2(20.0, 0.0)
	rig.tick(beside)
	t.check(rig.board.rows().is_empty(), "beside the ground, nothing goes up")
	rig.tick(GROUND.get_center())
	t.check(rig.board.rows().size() == 1, "her step onto it puts his warning up on that tick")
	if rig.board.rows().size() != 1:
		return
	t.check(rig.board.last_where().call(GROUND.get_center()) == START, "it points at his start")
	var alone := rig.plan.row().warned_for()
	t.check(not rig.board.last_up().tick(alone * 0.5, GROUND.get_center()) and rig.streaming.came().is_empty(),
			"half his badge's time in, he is not there yet")
	t.check(rig.board.last_up().tick(alone, GROUND.get_center()) and rig.streaming.came() == [rig.plan],
			"and when it has run, he comes")

## Standing on the ground sends no second one, and stepping off and onto it again does, the last one let
## go first, so nobody waits him out by going back through the door.
func _test_each_further_step_onto_it_sends_a_fresh_one(t: TestRunner, rig: Rig) -> void:
	var beside := GROUND.get_center() - Vector2(20.0, 0.0)
	for step in 2:
		rig.tick(beside)
		rig.tick(GROUND.get_center())
		var up := rig.board.last_up()
		t.check(up != null and up.tick(rig.plan.row().warned_for() + 0.01, GROUND.get_center()), "step %d brings him" % step)
		rig.tick(GROUND.get_center() + Vector2(1.0, 0.0))
	t.check(rig.board.rows().size() == 2 and rig.streaming.came().size() == 2,
			"two steps onto it, two of him (%d)" % rig.streaming.came().size())
	t.check(rig.streaming.let_go().size() == 2, "and each step lets the one before go")

## A jump of more than a tile onto the ground, as the door from the other side makes, is no step.
func _test_being_put_on_the_ground_sends_nobody(t: TestRunner, rig: Rig) -> void:
	rig.tick(START + Vector2(0.0, 900.0))
	rig.tick(GROUND.get_center())
	rig.tick(GROUND.get_center() + Vector2(1.0, 0.0))
	t.check(rig.board.rows().is_empty(), "carried onto it through the door, she sends nobody")

## On the ground on the first tick the watch sees is no step either.
func _test_standing_on_it_from_the_first_tick_sends_nobody(t: TestRunner, rig: Rig) -> void:
	rig.tick(GROUND.get_center())
	t.check(rig.board.rows().is_empty(), "on it from the first tick, she sends nobody")

## How near she comes to where he starts is not what sends him: the distance his row states is the
## warning he owes, and only the step brings him.
func _test_near_his_start_off_the_ground_sends_nobody(t: TestRunner, rig: Rig) -> void:
	var within := rig.plan.row().sets_off_within()
	rig.tick(START + Vector2(0.0, within + 10.0))
	rig.tick(START + Vector2(0.0, within - 10.0))
	t.check(rig.board.rows().is_empty(), "walking within %.0fpx of his start, she sends nobody" % within)

## A jump of more than a tile into an explosion's place, as a door's teleport makes, gives its badge its
## own time as walking in does.
func _test_a_door_into_an_explosions_place_gives_its_badge_first(t: TestRunner, rig: Rig) -> void:
	rig.tick(START + Vector2(2000.0, 0.0))
	rig.tick(START + Vector2(1000.0, 0.0))
	t.check(rig.board.rows().size() == 1
			and rig.board.rows()[0].warned_for() == rig.plan.row().warned_for(),
			"through a door, its warning is the row's own %.2fs first" % rig.plan.row().warned_for())
	rig.tick(START + Vector2(1000.0, 0.0))
	t.check(rig.board.rows().size() == 1, "and once it is up, no second one beside it")

## An explosion's badge runs out, and as long again, with its place come into her sight: the warning is
## withdrawn and nothing comes, and the board's withdrawal (`PendingWarning.ask_again()`, which `WarningBoard.run()`
## calls) lets the watch put it up again; run out with the place out of her sight, it goes off. The
## warning is ticked as the board ticks it.
func _test_a_warning_withdrawn_in_her_sight_is_put_up_again(t: TestRunner, rig: Rig) -> void:
	var away := START + Vector2(1000.0, 0.0)
	var near := START + Vector2(0.0, 150.0)
	var row_time := rig.plan.row().warned_for()
	rig.tick(away)
	var up := rig.board.last_up()
	t.check(up != null, "out of her sight, its badge is up")
	if up == null:
		return
	rig.world.look_from(near)
	t.check(up.tick(row_time * 2.0 + 0.1, near) and up.was_withdrawn(),
			"run out with its place in her sight, it is withdrawn")
	t.check(rig.streaming.came().is_empty(), "and it does not go off")
	up.ask_again()
	rig.tick(away)
	var again := rig.board.last_up()
	t.check(rig.board.rows().size() == 2 and again != up, "withdrawn, it is put up again")
	t.check(again.tick(row_time + 0.1, away) and not again.was_withdrawn()
			and rig.streaming.came() == [rig.plan],
			"run out with its place out of her sight, it goes off")
