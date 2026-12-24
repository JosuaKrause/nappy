extends RefCounted
## M108, "every living thing that moves has a stride" — the event half. `tests/test_event_views.gd`
## already pins each family's own five-view table and heading source; this suite pins the second
## frame every listed family gained beside it, and the alternation that picks between the two —
## `EventInstance._advance_gait()`, and the look's `EventLook.gait_is_stepping()`
## and `idle_is_stepping()`.
##
## **The look's queries are asked of a look made round a fake event** (`FakeEvent.look_for()`),
## its stride set to what a real dog walker answers at that ground (`WALK`, read off one walked on
## open ground, as `tests/test_event_redraw.gd` reads it). A real event is set up where the
## question is the event's own (whether its stride runs while it waits, is held in a conversation
## or covers ground) and where what it draws is the question, read off a recording drawer handed
## to it in its setup call.
##
## Consistent with `test_event_views.gd`, nothing here calls a `_draw_*` function directly —
## `Sprites.draw_standing()` inside them is only valid from an actual draw pass. What is tested
## instead is the query every `_draw_*` reads to choose a frame, which is exactly what the halo
## needs to agree with the body about — see `_test_gait_query_is_stable_within_a_tick`. The
## rendered evidence is `docs/evidence/m108-event-strides-2026-09-12/`, native and 3x sheets of
## every family's frame a beside frame b, and a burst capturing an actual flip in play.

const STEP := 1.0 / 60.0
const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const HoldingMan := preload("res://tests/holding_man.gd")
const DrawnBetweenTicks := preload("res://tests/drawn_between_ticks.gd")
const ModelledPictures := preload("res://tests/modelled_pictures.gd")

## What a real dog walker answers walking its route, read off one set up on open ground and walked
## eight and three-quarter pixels at a time (half a beat of its stride, `PI / 2 / GAIT_RATE` being
## a beat): the ground covered (x) and the stride's phase it reads (y), the first point the event
## standing still. Every point after the first is one it has set off to, so it is striding.
const WALK: PackedVector2Array = [
	Vector2(0.0, 0.0), Vector2(8.75, 0.7875), Vector2(17.5, 1.575), Vector2(26.25, 2.3625),
	Vector2(35.0, 3.15), Vector2(43.75, 3.9375), Vector2(52.5, 4.725), Vector2(61.25, 5.5125),
	Vector2(70.0, 0.0168), Vector2(78.75, 0.8043), Vector2(87.5, 1.5918),
	Vector2(96.25, 2.3793), Vector2(105.0, 3.1668), Vector2(113.75, 3.9543),
	Vector2(122.5, 4.7418), Vector2(131.25, 5.5293), Vector2(140.0, 0.0336),
]

## Every family that gained a stride this round, its "a" and "b" tables paired so the
## completeness, distinctness and "differs from a" checks below run once over the whole set.
## Neither `cafe_sitter` nor `busker` is here: their own idle-timer alternation is checked in its
## own section rather than folded into the distance-driven gait checks every entry here shares.
const GAIT_FAMILY_DICTS := {
	"protester": [EventPictures.PROTESTER_BY_VIEW, EventPictures.PROTESTER_BY_VIEW_B],
	"chatting_mother_walking":
			[EventPictures.CHATTING_MOTHER_WALKING_BY_VIEW, EventPictures.CHATTING_MOTHER_WALKING_BY_VIEW_B],
	"cat_running": [EventPictures.CAT_RUNNING_BY_VIEW, EventPictures.CAT_RUNNING_BY_VIEW_B],
	"cyclist": [EventPictures.CYCLIST_BY_VIEW, EventPictures.CYCLIST_BY_VIEW_B],
	"pelican_cyclist": [EventPictures.PELICAN_BY_VIEW, EventPictures.PELICAN_BY_VIEW_B],
	"mouse": [EventPictures.MOUSE_BY_VIEW, EventPictures.MOUSE_BY_VIEW_B],
	"held_passer_by_body": [EventPictures.HELD_PASSER_BY_BODY_BY_VIEW, EventPictures.HELD_PASSER_BY_BODY_BY_VIEW_B],
	"held_passer_by_trim": [EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW, EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW_B],
}

const IDLE_FAMILY_DICTS := {
	"cafe_sitter": [EventPictures.CAFE_SITTER_BY_VIEW, EventPictures.CAFE_SITTER_BY_VIEW_B],
	"busker": [EventPictures.BUSKER_BY_VIEW, EventPictures.BUSKER_BY_VIEW_B],
}

const VIEWS: Array[String] = ["front", "back", "side", "front_diagonal", "back_diagonal"]

func run(t: TestRunner) -> void:
	_test_b_tables_are_complete(t)
	_test_b_tables_differ_from_a_per_view(t)
	_test_moving_instance_alternates_gait_frames(t)
	_test_waiting_robber_holds_frame_a(t)
	_test_chatting_mother_freezes_gait_when_talking(t)
	await _test_crouched_cat_never_reads_the_running_b_frame(t)
	_test_idle_families_alternate_on_time_without_moving(t)
	_test_idle_phase_offset_differs_by_siting(t)
	_test_gait_and_idle_phase_reset_on_setup(t)
	_test_gait_query_is_stable_within_a_tick(t)
	await _test_the_held_passer_by_steps_with_the_man_who_holds_them(t)
	await _test_a_man_who_walks_steps_between_two_ticks(t)

# ------------------------------------------------------------------- the tables ---

func _test_b_tables_are_complete(t: TestRunner) -> void:
	for name: String in GAIT_FAMILY_DICTS:
		var by_view_b: Dictionary = GAIT_FAMILY_DICTS[name][1]
		t.check(by_view_b.size() == 5, "%s carries exactly five b-frame views" % name)
		for view in VIEWS:
			t.check(by_view_b.has(view) and by_view_b[view] != null,
					"%s has a resolving b-frame %s view" % [name, view])
	for name: String in IDLE_FAMILY_DICTS:
		var by_view_b: Dictionary = IDLE_FAMILY_DICTS[name][1]
		t.check(by_view_b.size() == 5, "%s carries exactly five idle-frame views" % name)
		for view in VIEWS:
			t.check(by_view_b.has(view) and by_view_b[view] != null,
					"%s has a resolving idle-frame %s view" % [name, view])

## Every family with a b table draws something different from its own a frame at every view — the
## walker precedent's own "legs and shoes cross" (or the sitters' lean, or the busker's raised
## hand) has to actually be a different picture, not a second preload of the same source.
func _test_b_tables_differ_from_a_per_view(t: TestRunner) -> void:
	for name: String in GAIT_FAMILY_DICTS:
		var by_view: Dictionary = GAIT_FAMILY_DICTS[name][0]
		var by_view_b: Dictionary = GAIT_FAMILY_DICTS[name][1]
		for view in VIEWS:
			t.check(by_view[view] != by_view_b[view],
					"%s's %s view differs between frame a and frame b" % [name, view])
	for name: String in IDLE_FAMILY_DICTS:
		var by_view: Dictionary = IDLE_FAMILY_DICTS[name][0]
		var by_view_b: Dictionary = IDLE_FAMILY_DICTS[name][1]
		for view in VIEWS:
			t.check(by_view[view] != by_view_b[view],
					"%s's %s view differs between its two idle frames" % [name, view])

# ------------------------------------------------------------------- the gait ---

func _heading_for_sector(sector: int) -> Vector2:
	return Vector2.from_angle(deg_to_rad(sector * 45.0))

## A moving event alternates: starts on frame a before it has covered any ground, crosses into
## the mid-stride frame as it walks, and returns to the rest frame later in the same stride — the
## events' own two-frame stride, `sin(phase * 2.0) > 0.0`, read here through `gait_is_stepping()` rather than
## re-derived, exactly as a look with two frames reads it. The look is asked round a fake event
## walked through `WALK`.
func _test_moving_instance_alternates_gait_frames(t: TestRunner) -> void:
	var event := FakeEvent.new()
	var look := event.look_for(Shipped.rows().by_id("chatting_mother"))
	t.check(not look.gait_is_stepping(), "starts on frame a before it has moved at all")
	var saw_b := false
	var saw_a_again := false
	for point: Vector2 in WALK.slice(1):
		_walk_to(event, point)
		if look.gait_is_stepping():
			saw_b = true
		elif saw_b:
			saw_a_again = true
	t.check(saw_b, "crosses into the mid-stride frame as she walks")
	t.check(saw_a_again, "and back to the rest frame later in the same walk")
	event.free()

## `alley_robbery`'s waiting posture never covers ground — `EventPursuit` only turns `_heading` toward
## her while `is_waiting()`, it does not move — so its stride is stopped for as long as it waits,
## whatever `_gait_phase` happens to be sitting on, and a look asked on a stopped stride holds
## frame a however far through a step its phase is.
func _test_waiting_robber_holds_frame_a(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("alley_robbery")
	var instance_where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(instance_where))
	# Well outside `EventDef.notice_within()`, so he stays `is_waiting()` for the whole run.
	instance_where.tell(Vector2(9999.0, 9999.0))
	for i in 120:
		instance.step(STEP)
		t.check(instance.is_waiting(), "still only waiting at tick %d" % i)
		t.check(not instance.gait_is_moving(), "a waiting robber's stride is stopped (tick %d)" % i)
	instance.free()
	var event := FakeEvent.new()
	event.waiting = true
	event.stride = WALK[1].y
	event.striding = false
	var look := event.look_for(def)
	t.check(not look.gait_is_stepping(),
			"a stopped stride holds frame a, whatever step its phase is on")
	event.free()

## `chatting_mother`'s pacing beat gets a stride; her conversation freezes `_process()` entirely
## (see that function's own `is_chatting()` branch), so the stride stops with it rather than
## continuing to alternate on whatever phase it had reached the moment she stopped; a look asked on
## a stopped stride holds frame a (`_test_waiting_robber_holds_frame_a()`).
func _test_chatting_mother_freezes_gait_when_talking(t: TestRunner) -> void:
	var route := PackedVector2Array([Vector2.ZERO, Vector2(400.0, 0.0)])
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("chatting_mother"), Vector2.ZERO, route,
			Vector2.RIGHT)
	for i in 60:
		instance.step(STEP)
	t.check(instance.gait_is_moving(), "she is striding on her beat before the conversation")
	instance.start_chat()
	t.check(instance.is_chatting(), "the conversation is running")
	for i in 30:
		instance.step(STEP)
		t.check(not instance.gait_is_moving(), "frozen mid-conversation holds still (tick %d)" % i)
	instance.free()

## The crouch is the telegraph, held still by construction (`holds_still()`) — it must
## never draw the running family's own b frame, whatever `gait_is_stepping()` says, since crouched
## has no second frame of its own at all. A cat the game would never see striding while it crouches
## is walked on by hand, as a scene recipe's held event is (`walk_on_by_hand()`, which advances the
## stride by the ground covered), until its stride is on a step, and drawn on real frames: the
## pictures it tells its drawer to stand are the crouched ones. The hand stays here: a crouching
## cat covers no ground under its manager's step, so no step the game takes puts its stride on a
## step, and the guard is for the state the game cannot reach.
func _test_crouched_cat_never_reads_the_running_b_frame(t: TestRunner) -> void:
	var instance: EventInstance = await DrawnEvent.stand(t,
			Shipped.rows().by_id("cat_dash"), false)
	t.check(instance.is_telegraphing(), "a cat starts in its crouch")
	instance.hold_by_hand()
	var walked := 0
	while not _on_a_step(instance, false) and walked < 600:
		instance.walk_on_by_hand(STEP)
		walked += 1
	t.check(_on_a_step(instance, false) and instance.is_telegraphing(),
			"the stride is on a step while it still crouches (walked %d ticks)" % walked)
	await DrawnEvent.frames(t)
	var crouched := EventPictures.CAT_CROUCHED_BY_VIEW.values()
	var running_b := EventPictures.CAT_RUNNING_BY_VIEW_B.values()
	var shown := DrawnEvent.shown(instance)
	t.check(not shown.is_empty(), "the cat is drawn")
	for entry in shown:
		t.check(entry.picture in crouched and not entry.picture in running_b,
				"it draws a crouched picture, never the running b frame (%s)" % entry.picture)
	t.check(EventPictures.CAT_CROUCHED_BY_VIEW["side"] != EventPictures.CAT_RUNNING_BY_VIEW_B["side"],
			"the crouch and the running b frame are not the same picture regardless")
	instance.free()

# ------------------------------------------------------------------- the idle timer ---

## Neither the café sitters nor the busker ever move — `EventCatalogue._cafe_tables()`
## and `_busker()` are both stationary rows — so their own alternation has to come from
## `idle_is_stepping()`'s timer rather than any distance covered, and it does actually flip both
## ways over a long enough run.
func _test_idle_families_alternate_on_time_without_moving(t: TestRunner) -> void:
	var periods := {
		"cafe_tables": EventPictures.SITTER_IDLE_PERIOD,
		"busker": EventPictures.BUSKER_STRUM_PERIOD,
	}
	for def_id: String in periods:
		var period: float = periods[def_id]
		var ticks := int(period / STEP) * 3 + 10
		var instance := EventInstance.new()
		instance.setup(Shipped.rows().by_id(def_id), Vector2.ZERO)
		var start := instance.global_position
		for i in ticks:
			instance.step(STEP)
		t.check(instance.global_position == start, "%s never moves" % def_id)
		instance.free()
		var event := FakeEvent.new()
		var look := event.look_for(Shipped.rows().by_id(def_id))
		var saw_true := false
		var saw_false := false
		for i in ticks:
			event.tick(STEP, 0.0)
			if look.idle_is_stepping(period):
				saw_true = true
			else:
				saw_false = true
		t.check(saw_true and saw_false, "%s's idle timer alternates over %d ticks" % [def_id, ticks])
		event.free()

## "A per-instance phase offset from the instance's own RNG stream so a row of sitters does not
## lean in unison": two cafés sited at different positions must draw different offsets.
func _test_idle_phase_offset_differs_by_siting(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cafe_tables")
	var a := EventInstance.new()
	a.setup(def, Vector2(0.0, 0.0))
	var b := EventInstance.new()
	b.setup(def, Vector2(517.0, 233.0))
	t.check(a.idle_offset() != b.idle_offset(),
			"two different sitings draw two different idle-phase offsets")
	a.free()
	b.free()

# ------------------------------------------------------------------- resets ---

## "A stride never starts mid-cycle": both `setup()` and `restore()` reset the gait phase to zero.
func _test_gait_and_idle_phase_reset_on_setup(t: TestRunner) -> void:
	var route := PackedVector2Array([Vector2.ZERO, Vector2(400.0, 0.0)])
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("dog_walker"), Vector2.ZERO, route,
			Vector2.RIGHT)
	for i in 40:
		instance.step(STEP)
	t.check(instance.gait_phase() != 0.0, "the phase has moved on from its starting value")
	instance.setup(Shipped.rows().by_id("dog_walker"), Vector2.ZERO, route,
			Vector2.RIGHT)
	t.check(instance.gait_phase() == 0.0 and not instance.gait_is_moving(),
			"a fresh setup() resets the phase rather than carrying it over")
	instance.restore(EventSave.new(5.0, 30.0))
	t.check(instance.gait_phase() == 0.0 and not instance.gait_is_moving(),
			"restore() resets the phase too, so a restored instance never starts mid-cycle")
	instance.free()

# ------------------------------------------------------------------- the halo ---

## "One lookup picks the frame for the whole draw, as the walker does": `gait_is_stepping()` is a
## pure read of state `_process()` already settled this tick, so the main draw and every halo ring
## calling it again within the same frame must all agree — exactly the property that keeps a
## walking entity's halo from showing a different frame than its own body.
func _test_gait_query_is_stable_within_a_tick(t: TestRunner) -> void:
	var event := FakeEvent.new()
	var look := event.look_for(Shipped.rows().by_id("chatting_mother"))
	_walk_to(event, WALK[5])
	var first := look.gait_is_stepping()
	for i in 5:
		t.check(look.gait_is_stepping() == first,
				"repeated calls within the same tick agree, the way a halo ring's own re-draw needs")
	event.free()

# ------------------------------------------------------------------- helpers ---

## `event` walked on to `point` (ground covered, the stride's phase there), striding as a real one
## is once it has set off.
static func _walk_to(event: FakeEvent, point: Vector2) -> void:
	event.tick(STEP, point.x - event.travelled)
	event.stride = point.y
	event.striding = point.x > 0.0

## Whether `instance`'s stride is on a step in the half of its turn `second_half` names: moving, and
## well inside the first quarter of that half's turn, where a stride is a step (`sin(phase * 2.0)`
## is positive on the first quarter of each half and negative on the second).
static func _on_a_step(instance: EventInstance, second_half: bool) -> bool:
	var turn := instance.gait_phase() - (PI if second_half else 0.0)
	return instance.gait_is_moving() and turn > 0.2 and turn < PI / 2.0 - 0.2

## **The held passer-by changes frame when the man who holds them does**: both alternate on the ground he
## covers walking back (`EventLook.gait_is_stepping()`), so the pair is never drawn with one at rest and
## the other mid-stride, and over a walk of a few strides each frame is seen. A real man who has taken a
## walker, walked on by hand and drawn over real frames through a recording drawer, read off the
## pictures it was told to stand.
func _test_the_held_passer_by_steps_with_the_man_who_holds_them(t: TestRunner) -> void:
	for day: int in [Tuning.REGION_WALL_FIRST_DAY - 1, Tuning.REGION_WALL_FIRST_DAY]:
		var row := HoldingMan.row_on(day)
		var drawer := RecordingEventDrawer.new()
		var man := HoldingMan.holding(row, Color("6b7a8c"), drawer)
		var figure := EventPictures.modelled(row.picture())[0]
		var gripping := ModelledPictures.of(figure, ModelledFigure.Pose.HOLDING)
		# Drawn where his last tick put him: between two ticks is the test after this one's.
		man.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		t.add_child(man)
		var together := true
		var man_steps := 0
		var man_rests := 0
		var sampled := 0
		for sample in 60:
			for i in 6:
				man.step(STEP)
			if man.is_gone() or not man.is_holding_someone():
				break
			man.queue_redraw()
			await t.get_tree().process_frame
			var man_frame := ""
			var held_frame := ""
			for drawn in drawer.shown():
				var picture: String = drawn["picture"]
				if gripping.has(picture):
					man_frame = "b" if figure.is_passing(ModelledFigure.Pose.HOLDING,
							man.path_travelled()) else "a"
				elif picture.begins_with("events/held_passer_by_") and picture.ends_with("_body_b"):
					held_frame = "b"
				elif picture.begins_with("events/held_passer_by_") and picture.ends_with("_body"):
					held_frame = "a"
			sampled += 1
			together = together and man_frame != "" and man_frame == held_frame
			man_steps += 1 if man_frame == "b" else 0
			man_rests += 1 if man_frame == "a" else 0
		t.check(sampled > 10, "the man walked back holding them long enough to be sampled (%d, day %d)" % [sampled, day])
		t.check(together, "the passer-by is in the frame of the stride the man is in, at every sample (day %d)" % day)
		t.check(man_steps > 0 and man_rests > 0,
				"and both frames were drawn over the walk (%d mid-stride, %d at rest)" % [man_steps, man_rests])
		man.free()

## **A man who walks is drawn in every frame between two ticks, on the ground of the picture that shows**
## (`ModelledFigure.off_his_ground()`), so that his foot stays where it was put down: a real man walking a
## passer-by back, his picture and where he is put down read off the recording drawer.
func _test_a_man_who_walks_steps_between_two_ticks(t: TestRunner) -> void:
	var row := HoldingMan.row_on(Tuning.REGION_WALL_FIRST_DAY)
	var drawer := RecordingEventDrawer.new()
	var man := HoldingMan.holding(row, Color("6b7a8c"), drawer)
	var figure := EventPictures.modelled(row.picture())[0]
	var holding := ModelledFigure.Pose.HOLDING
	t.add_child(man)
	# On his way back and turned toward it.
	for i in 6:
		man.step(STEP)
	var sector := EightDirection.nearest(man.facing_now())
	var pictures := {}
	var seen := {"wanted": "", "foot": Vector2.ZERO, "from": 0, "missed": 0, "frames": 0}
	var watch := DrawnBetweenTicks.new(man, man.step, func(fraction: float) -> void:
		if seen["wanted"] != "":
			var here := drawer.draws.slice(int(seen["from"])).filter(func(drawn: Dictionary) -> bool:
				return drawn["picture"] == seen["wanted"] and (drawn["foot"] as Vector2).is_equal_approx(
						seen["foot"]))
			seen["missed"] += 1 if here.is_empty() else 0
			seen["frames"] += 1
		seen["from"] = drawer.draws.size()
		var ground := man.path_travelled() - man.covered_in_the_last_tick() * (1.0 - fraction)
		seen["wanted"] = figure.picture(holding, sector, ground)
		seen["foot"] = figure.off_his_ground(holding, sector, ground) + figure.foot()
		pictures[seen["wanted"]] = true)
	await watch.watch(t, 6)
	t.check(man.is_holding_someone() and EightDirection.nearest(man.facing_now()) == sector,
			"he walks them back all the while, one way")
	t.check(watch.apart_within_a_tick() > 0.4 and pictures.size() > 4,
			"frames are drawn well apart within one tick (%.2f of it, %d pictures)"
			% [watch.apart_within_a_tick(), pictures.size()])
	t.check(seen["missed"] == 0, "each is in the picture of the ground he is drawn on, put down where it belongs "
			+ "(%d of %d are not)" % [seen["missed"], seen["frames"]])
	watch.free()
	man.free()
