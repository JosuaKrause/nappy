extends RefCounted
## What she can see (`VisibleView`), the one answer every "is it visible" question in the game asks
## *(feathery-lynx, inbox #581, the player: "use that everywhere where visibility is concerned -- for
## the other mode those rectangles *do* count"; "yes, everything should follow this (and treat it
## depending on the input mode)")*: the point test, where a thing is placed just out of
## sight, and that a portrait window presenting the game rotated changes none of it. What reads it —
## the badge, the placing, the sightings, a chalk mark's notice, the crews — is tested where each is.

func run(t: TestRunner) -> void:
	_test_a_point_under_a_covered_corner_is_out_of_sight_only_with_the_joystick(t)
	_test_all_of_a_box_is_in_sight_only_clear_of_the_covered_corners(t)
	_test_just_out_of_sight_is_the_edge_of_the_view_on_each_side(t)
	_test_just_out_of_sight_may_be_a_covered_corner(t)
	_test_just_out_of_sight_is_never_nearer_than_its_floor(t)
	_test_how_far_a_thing_goes_before_it_is_in_the_view(t)
	_test_the_view_is_about_the_centre_it_is_handed_and_follows_the_scheme(t)
	_test_a_tick_view_is_placed_against_with_the_drawn_cameras_margin(t)
	_test_a_rotated_window_shows_the_same_world_under_the_same_corners(t)
	await _test_the_badge_stays_up_for_a_thing_under_a_covered_corner(t)
	await _test_selected_controls_keep_the_badge_view_and_spawn_view_distinct(t)

## Whichever side the title chose, every consumer sees the painted footprint, while spawning stays
## outside the complete camera. The ground inward of the focal discs is visible. What the badge sees
## is read off the badge itself (`_badge_sees()`), on the edge's own frames.
func _test_selected_controls_keep_the_badge_view_and_spawn_view_distinct(t: TestRunner) -> void:
	var paused: bool = t.get_tree().paused
	t.get_tree().paused = false
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	var player := Node2D.new()
	# The controls find her the way they find the game's own stroller, by its group.
	player.add_to_group("player")
	t.add_child(player)
	player.global_position = Vector2(2000.0, 2000.0)
	var controls_scene: PackedScene = load("res://scenes/ui/touch_controls.tscn")
	var controls: TouchControls = controls_scene.instantiate()
	t.add_child(controls)
	var source := _Source.new(Shipped.rows(), EventSurroundings.new())
	source.use_controls(controls.covering())
	var edge := DangerEdge.new()
	edge.use_atlas(atlas)
	t.add_child(edge)
	edge.setup(source, player)
	var row := Shipped.rows().by_id("cyclist")
	var at := player.global_position
	for rotated: bool in [false, true]:
		controls.use_rotated(rotated)
		for side: ControlsMode.Side in [ControlsMode.Side.LEFT, ControlsMode.Side.RIGHT]:
			controls.set_mode(ControlsMode.Mode.JOYSTICK, side)
			var other := TouchControls.FOCUS_LEFT if side == ControlsMode.Side.RIGHT \
					else TouchControls.FOCUS_RIGHT
			t.check(controls.run_button_center() == other,
					"the title's side puts Run on the opposite focus, rotated=%s" % rotated)
			source.visible_view().look_from(player.global_position)
			for design: Vector2 in [Vector2(350.0, 620.0), Vector2(930.0, 620.0)]:
				at = player.global_position + (design - ScreenOrientation.DESIGN_SIZE * 0.5) * 0.5
				t.check(await _badge_sees(t, edge, source, row, at),
						"ground inward of either focal disc is visible to the badge")
			for design: Vector2 in [Vector2(160.0, 650.0), Vector2(1120.0, 650.0)]:
				at = player.global_position + (design - ScreenOrientation.DESIGN_SIZE * 0.5) * 0.5
				t.check(not await _badge_sees(t, edge, source, row, at),
						"both covered corners remain unseen on either side")
				var way := (at - player.global_position).normalized()
				var arrival := SpawnSiting.just_out_of_sight(
						SpawnSiting.seen_from(source.visible_view(), player.global_position),
						EventFootprints.footprint_of(row), player.global_position, way)
				var box := EventFootprints.footprint_of(row)
				t.check(not source.visible_view().camera_view().intersects(Rect2(arrival + box.position, box.size)),
						"the same covered bearing places the whole arrival outside the camera")
		controls.set_mode(ControlsMode.Mode.TAP)
		source.visible_view().look_from(player.global_position)
		t.check(await _badge_sees(t, edge, source, row, at)
				and controls.run_button_center() == Vector2.INF,
				"tap mode reveals the corner and removes the Run disc")
	controls.free()
	edge.free()
	source.free()
	player.free()
	atlas.release(&"events")
	t.get_tree().paused = paused

## **Whether the badge counts a cyclist standing at `at` as in sight**, read off the badge: one that
## arrives under a warning arrives with its badge already up (`BadgeModel`), and the edge takes the
## badge down on its first frame if any of the cyclist shows, by its own test of the cyclist's point
## and drawing against the view it is handed. So after the edge's own frames the badge is down
## exactly where the edge saw it. A fresh cyclist each time, so no earlier frame has seen it.
static func _badge_sees(t: TestRunner, edge: DangerEdge, source: _Source, row: EventDef, at: Vector2) -> bool:
	var bike := EventInstance.new()
	bike.setup(row, at)
	bike.restore(EventSave.new(row.telegraphs_for(), 0.0))
	bike.arrive_from_its_warning()
	source.live.append(bike)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	var badged := false
	for badge in edge.badges().announcing():
		badged = badged or badge.logged_name() == "cyclist"
	source.live.erase(bike)
	bike.free()
	return not badged

## The view's centre, and points well inside each bottom corner, at its bottom middle, and in the
## middle — the middle and the bottom middle seen in both schemes, the corners only in the tap one.
func _test_a_point_under_a_covered_corner_is_out_of_sight_only_with_the_joystick(t: TestRunner) -> void:
	var tap := VisibleView.around(Vector2.ZERO, null)
	var joystick := VisibleView.around(Vector2.ZERO, TouchCover.joystick())
	var view := tap.camera_view()
	var scale := view.size / ScreenOrientation.DESIGN_SIZE
	var in_left := view.position + TouchCover.joystick().left_corner().get_center() * scale
	var in_right := view.position + TouchCover.joystick().right_corner().get_center() * scale
	for point: Vector2 in [in_left, in_right]:
		t.check(tap.sees(point) and not joystick.sees(point),
				"%v, under a corner, is in sight in the tap scheme and not in the joystick one" % point)
	for point: Vector2 in [Vector2.ZERO, Vector2(0.0, view.end.y - 2.0)]:
		t.check(tap.sees(point) and joystick.sees(point),
				"%v, between the corners or in the middle, is in sight in both" % point)
	var outside := Vector2(view.end.x + 1.0, 0.0)
	t.check(not tap.sees(outside) and not joystick.sees(outside), "past the view is out of both")
	t.check(not VisibleView.new().sees(Vector2.ZERO),
			"and a view never looked through sees nothing")

## **All of a box is in sight only inside the view and, with the joystick, clear of both corners it
## covers** (`sees_all()`, what a warning she has to see is held to): a 20px box wholly inside the
## camera's view, its one corner just over the top edge of each covered corner, is all in sight in
## the tap scheme and not in the joystick one; the same box 2px above that edge, and one in the
## middle, are all in sight in both; one sticking 1px past the view's side is in neither, though some
## of it is in sight.
func _test_all_of_a_box_is_in_sight_only_clear_of_the_covered_corners(t: TestRunner) -> void:
	var tap := VisibleView.around(Vector2.ZERO, null)
	var joystick := VisibleView.around(Vector2.ZERO, TouchCover.joystick())
	var view := tap.camera_view()
	var scale := view.size / ScreenOrientation.DESIGN_SIZE
	var left := TouchCover.joystick().left_corner()
	var right := TouchCover.joystick().right_corner()
	var left_top := view.position + Vector2(left.end.x, left.position.y) * scale
	var right_top := view.position + right.position * scale
	var box := Vector2(20.0, 20.0)
	var over_left := Rect2(left_top + Vector2(-10.0, -19.0), box)
	var over_right := Rect2(right_top + Vector2(-10.0, -19.0), box)
	for over: Rect2 in [over_left, over_right]:
		t.check(view.encloses(over) and tap.sees_all(over) and not joystick.sees_all(over),
				"a box 1px into a covered corner (%s) is all in sight in the tap scheme, not in the "
				% over + "joystick one")
		var above := Rect2(over.position - Vector2(0.0, 2.0), box)
		t.check(tap.sees_all(above) and joystick.sees_all(above),
				"and 2px above the corner it is all in sight in both (%s)" % above)
	var middle := Rect2(-box * 0.5, box)
	t.check(tap.sees_all(middle) and joystick.sees_all(middle), "a box in the middle is in both")
	var past := Rect2(Vector2(view.end.x - 19.0, 0.0), box)
	t.check(tap.sees_any(past) and not tap.sees_all(past) and not joystick.sees_all(past),
			"a box 1px past the view's side is partly in sight and not all of it, in either scheme")

## On the tap scheme's whole view a thing is placed where its drawn box has just left the view:
## straight up, its feet at the top edge (the box stands above them); straight down, the box's top at
## the bottom edge; across, half the box past the side.
func _test_just_out_of_sight_is_the_edge_of_the_view_on_each_side(t: TestRunner) -> void:
	var tap := VisibleView.around(Vector2.ZERO, null)
	var box := Rect2(-10.0, -30.0, 20.0, 30.0)
	var m := VisibleView.CLEAR_MARGIN
	t.close_to(tap.clear_of_sight(Vector2.ZERO, Vector2.UP, box), Tuning.VIEW_HALF_EXTENT.y + m,
			"straight up, its feet just past the top edge", 0.01)
	t.close_to(tap.clear_of_sight(Vector2.ZERO, Vector2.DOWN, box), Tuning.VIEW_HALF_EXTENT.y + 30.0 + m,
			"straight down, the top of the box just past the bottom edge", 0.01)
	t.close_to(tap.clear_of_sight(Vector2.ZERO, Vector2.RIGHT, box), Tuning.VIEW_HALF_EXTENT.x + 10.0 + m,
			"across, half the box past the side", 0.01)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2(1.0, -1.0).normalized(),
			Vector2(-2.0, 1.0).normalized()]:
		var d := tap.clear_of_sight(Vector2.ZERO, direction, box)
		var at := direction * d
		t.check(not tap.sees_any(Rect2(at + box.position, box.size)),
				"along %v the box placed %.0fpx out is wholly out of sight" % [direction, d])
		var nearer := direction * (d - VisibleView.CLEAR_MARGIN - 2.0)
		t.check(tap.sees_any(Rect2(nearer + box.position, box.size)),
				"and a couple of px nearer it is not, so it comes into sight at once")

## In the joystick scheme a way down into a bottom corner ends at the corner's edge, nearer than the
## view's own: the corner is out of sight, as the area says.
func _test_just_out_of_sight_may_be_a_covered_corner(t: TestRunner) -> void:
	var tap := VisibleView.around(Vector2.ZERO, null)
	var joystick := VisibleView.around(Vector2.ZERO, TouchCover.joystick())
	var box := Rect2(-6.0, -12.0, 12.0, 12.0)
	var way := Vector2(-1.0, 1.0).normalized()
	var with_corner := joystick.clear_of_sight(Vector2.ZERO, way, box)
	var without := tap.clear_of_sight(Vector2.ZERO, way, box)
	t.check(with_corner < without,
			"down and left, the corner is reached before the view's edge (%.0f against %.0f)"
			% [with_corner, without])
	var at := way * with_corner
	t.check(not joystick.sees_any(Rect2(at + box.position, box.size))
			and tap.sees_any(Rect2(at + box.position, box.size)),
			"and a thing placed there is under the corner: out of sight with the joystick only")
	t.close_to(joystick.clear_of_sight(Vector2.ZERO, Vector2.UP, box),
			tap.clear_of_sight(Vector2.ZERO, Vector2.UP, box),
			"straight up, away from the corners, the two schemes agree", 0.01)

## **A thing going straight on comes into the view where the first of its box crosses an edge**
## (`comes_into_view_after()`): from above, once its feet are down to the top edge; from the side, once half its
## box is past it; at once where some of it is in the view already; and never where it goes the other way, goes
## by beside the view, or slants past a corner of it.
func _test_how_far_a_thing_goes_before_it_is_in_the_view(t: TestRunner) -> void:
	var view := VisibleView.around(Vector2.ZERO, null)
	var box := Rect2(-10.0, -30.0, 20.0, 30.0)
	var half := Tuning.VIEW_HALF_EXTENT
	t.close_to(view.comes_into_view_after(Vector2(0.0, -half.y - 50.0), Vector2.DOWN, box), 50.0,
			"from above, its feet reach the top edge", 0.01)
	t.close_to(view.comes_into_view_after(Vector2(half.x + 50.0, 0.0), Vector2.LEFT, box), 40.0,
			"from the side, half its box is nearer the edge than its feet", 0.01)
	t.close_to(view.comes_into_view_after(Vector2(half.x + 5.0, 0.0), Vector2.LEFT, box), 0.0,
			"in the view already, it has nowhere to go", 0.01)
	t.check(view.comes_into_view_after(Vector2(0.0, -half.y - 50.0), Vector2.UP, box) == INF,
			"going away it never comes into it")
	t.check(view.comes_into_view_after(Vector2(half.x + 20.0, -half.y - 50.0), Vector2.DOWN, box) == INF,
			"nor on a line beside it")
	var slant := Vector2(-1.0, 1.0).normalized()
	t.check(view.comes_into_view_after(Vector2(half.x + 20.0, half.y - 10.0), slant, box) < INF
			and view.comes_into_view_after(Vector2(half.x + 60.0, half.y - 10.0), slant, box) == INF,
			"on the slant it cuts a corner of the view or misses it")

## The floor holds whatever the corners allow: no direction, in either scheme, places a thing
## nearer than `Offscreen.min_boundary()` when asked for it, which is the worst case
## `EventDef.validate()` checks a row's field against.
func _test_just_out_of_sight_is_never_nearer_than_its_floor(t: TestRunner) -> void:
	var floor_px := Offscreen.min_boundary()
	for joystick: bool in [false, true]:
		var view := VisibleView.around(Vector2.ZERO, TouchCover.joystick() if joystick else null)
		var nearest := INF
		for step in 72:
			var direction := Vector2.RIGHT.rotated(TAU * step / 72.0)
			nearest = minf(nearest, view.clear_of_sight(Vector2.ZERO, direction, Rect2(), floor_px))
		t.check(nearest + 0.001 >= floor_px,
				"%s: the nearest place over every direction is %.0fpx, at least the %.0fpx floor"
				% ["joystick" if joystick else "tap", nearest, floor_px])

## `look_from()` lays the view about the centre it is handed, and reads the scheme of the controls it
## was handed: with no controls handed the scheme is the tap one.
func _test_the_view_is_about_the_centre_it_is_handed_and_follows_the_scheme(t: TestRunner) -> void:
	var body := Node2D.new()
	body.global_position = Vector2(500.0, 300.0)
	var centre := Vector2(540.0, 280.0)
	var view := VisibleView.new()
	view.look_from(centre)
	t.check(view.camera_view().get_center().is_equal_approx(centre) and _sees_the_corners(view),
			"the view is about the centre it is handed, in the tap scheme with no controls")
	# With the game's own controls handed in, the scheme they are in decides the corners.
	t.add_child(body)
	var controls_scene: PackedScene = load("res://scenes/ui/touch_controls.tscn")
	var controls: TouchControls = controls_scene.instantiate()
	t.add_child(controls)
	controls.set_mode(ControlsMode.Mode.JOYSTICK)
	var joystick_view := VisibleView.new()
	joystick_view.look_from(body.global_position)
	t.check(_sees_the_corners(joystick_view),
			"controls that were not handed in are not read from her tree")
	joystick_view.use_cover(controls.covering())
	joystick_view.look_from(body.global_position)
	t.check(not _sees_the_corners(joystick_view),
			"the controls in the joystick scheme turn the covered corners on")
	controls.set_mode(ControlsMode.Mode.TAP)
	joystick_view.look_from(body.global_position)
	t.check(_sees_the_corners(joystick_view),
			"and in the tap scheme off again, following the scheme")
	controls.free()
	body.free()

## **A view told from a tick's place carries the margin the drawn camera can stand off it**: what a
## thing is placed out of sight of is the view grown by it (`placement_view()`) while what she sees
## (`sees()`) is the camera's view as told. The margin follows how far the camera travelled
## (`margin_after()`), none when none is told, and a view a rig chose has none either; a view never told has no area
## to grow.
func _test_a_tick_view_is_placed_against_with_the_drawn_cameras_margin(t: TestRunner) -> void:
	var centre := Vector2(540.0, 280.0)
	var margin := VisibleView.margin_after(5.6)
	var told := VisibleView.new()
	told.look_from(centre, margin)
	t.check(told.placement_view().is_equal_approx(told.camera_view().grow(margin)),
			"a view told from the tick's place is placed against grown by the margin it was told on every side")
	var edge := told.camera_view().end.x
	t.check(not told.sees(Vector2(edge + 5.0, centre.y))
			and told.placement_view().has_point(Vector2(edge + 5.0, centre.y)),
			"a point just past its edge is not in sight but is on what placement avoids")
	t.check(VisibleView.margin_after(10.0) > VisibleView.margin_after(5.0) and VisibleView.margin_after(0.0) > 0.0,
			"the margin grows with the camera's travel and a camera at rest keeps a floor")
	var plain := VisibleView.new()
	plain.look_from(centre)
	t.check(plain.placement_view().is_equal_approx(plain.camera_view()),
			"a view told no margin is placed against as it is")
	var chosen := VisibleView.around(centre, null)
	t.check(chosen.placement_view().is_equal_approx(chosen.camera_view()),
			"a view a rig chose is placed against as it is")
	t.check(not VisibleView.new().placement_view().has_area(), "and a view never told has no area")

## Whether `view` sees the middle of both corners the joystick's controls cover, laid onto its world
## view as `look()` lays them: true in the tap scheme, false in the joystick's.
static func _sees_the_corners(view: VisibleView) -> bool:
	var scale := view.camera_view().size / ScreenOrientation.DESIGN_SIZE
	var cover := TouchCover.joystick()
	var origin := view.camera_view().position
	return view.sees(origin + cover.left_corner().get_center() * scale) \
			and view.sees(origin + cover.right_corner().get_center() * scale)

## *(PLAYTEST-71 era rotation, `ScreenOrientation`: a portrait touch window presents the game turned
## a quarter.)* The world goes through the camera, turned, and the controls through their layer,
## turned the same way, so every world point lands at the same place in the 1280x720 design box the
## controls are authored in either way — which is why `VisibleView` asks its question of the world
## box and needs no rotation of its own. Built from the camera's canvas transform at zoom 2, turned
## and not, and `ScreenOrientation.to_design_space()`, the turn `DangerEdge` draws through.
func _test_a_rotated_window_shows_the_same_world_under_the_same_corners(t: TestRunner) -> void:
	var centre := Vector2(812.0, -233.0)
	var zoom := ScreenOrientation.DESIGN_SIZE / (Tuning.VIEW_HALF_EXTENT * 2.0)
	var flat := Transform2D(0.0, zoom, 0.0, ScreenOrientation.DESIGN_SIZE * 0.5) \
			* Transform2D(0.0, -centre)
	# The game's own turn of the camera (`ScreenOrientation.apply_to_camera()`, what
	# `main._apply_orientation()` calls): a camera turned by r turns the view by -r, about the middle
	# of the swapped box `ScreenOrientation.content_scale_size()` presents.
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	ScreenOrientation.apply_to_camera(camera, true)
	var presented := Vector2(ScreenOrientation.content_scale_size(true))
	var turned := Transform2D(-camera.rotation, zoom, 0.0, presented * 0.5) \
			* Transform2D(0.0, -centre)
	camera.free()
	var joystick := VisibleView.around(centre, TouchCover.joystick())
	var left := TouchCover.joystick().left_corner()
	var right := TouchCover.joystick().right_corner()
	var design_box := Rect2(Vector2.ZERO, ScreenOrientation.DESIGN_SIZE)
	var agreed := 0
	var points := 0
	for gx in range(-12, 13):
		for gy in range(-8, 9):
			var world := centre + Vector2(gx * 30.0, gy * 25.0)
			var on_flat := flat * world
			var on_turned := ScreenOrientation.to_design_space(turned * world, true)
			points += 1
			var in_sight := design_box.has_point(on_turned) and not left.has_point(on_turned) \
					and not right.has_point(on_turned)
			if on_turned.is_equal_approx(on_flat) and in_sight == joystick.sees(world):
				agreed += 1
	t.check(agreed == points,
			"every point lands at the same design-box place turned or not, and is in sight under the "
			+ "turned controls exactly when the view says it is (%d of %d)" % [agreed, points])

## The day's events for `DangerEdge.setup()`, holding the live instances a test hands it. Its view
## is the manager's own (`visible_view()`, the controls handed by `use_controls()`), which the test
## looks through in place of the manager's tick.
class _Source extends EventManager:
	var live: Array[EventInstance] = []

	## Overrides EventManager.instances.
	func instances() -> Array[EventInstance]:
		return live

## **The badge stays up for a thing under a corner the joystick's controls cover** (dappled-swan's
## warnings-and-placement): a cyclist riding at her inside the left corner's rectangle is out of
## sight in the joystick scheme, so `DangerEdge` keeps its badge; in the tap scheme it is in sight,
## and there is none.
func _test_the_badge_stays_up_for_a_thing_under_a_covered_corner(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	var her := Vector2(2000.0, 2000.0)
	var corner := TouchCover.joystick().left_corner().get_center() - ScreenOrientation.DESIGN_SIZE * 0.5
	var start := her + corner * 0.5
	for joystick: bool in [true, false]:
		var source := _Source.new(Shipped.rows(), EventSurroundings.new())
		var player := Node2D.new()
		t.add_child(player)
		player.global_position = her
		var bike_where := WhereSheIs.nowhere()
		var bike := EventInstance.new()
		bike.setup(Shipped.rows().by_id("cyclist"), start, PackedVector2Array([start,
				her]), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(bike_where))
		bike.restore(EventSave.new(Shipped.rows().by_id("cyclist").telegraphs_for(),
				0.0))
		bike.arrive_from_its_warning()
		source.live.append(bike)
		source.visible_view().look(VisibleView.around(her, null).camera_view(), TouchCover.joystick() if joystick else null)
		var edge := DangerEdge.new()
		edge.use_atlas(atlas)
		edge.setup(source, player)
		t.add_child(edge)
		# Six of the edge's own frames, the cyclist stepped a sixtieth of a second before each, as
		# far as it ever rode here: still under the corner.
		var step := 1.0 / 60.0
		for i in 6:
			bike_where.tell(her)
			bike.step(step)
			await t.get_tree().process_frame
		var badged := false
		for badge in edge.badges().announcing():
			badged = badged or badge.logged_name() == "cyclist"
		t.check(badged == joystick, "%s scheme: a cyclist under the left corner %s"
				% ["joystick" if joystick else "tap", "keeps its badge" if joystick else "has none"])
		edge.free()
		bike.free()
		player.free()
		source.free()
	atlas.release(&"events")
