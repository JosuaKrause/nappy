extends RefCounted
## What a roadblock's look stands in the street: the barrier's slices and each guard posted at it on
## a node of his own (`RoadblockLook`). Which of them is drawn
## over which is the engine's y-sort of the entity layer, which sorts every node at its own
## origin, so what this holds is where each node's origin is and that the picture is drawn on it:
## **a posted guard stands at his own feet**, never at the band's middle line, and is drawn at his
## node's origin, so whoever walks behind his feet is sorted behind him and whoever walks in front
## of them in front. It also holds what each guard is seen doing, from his post to his leaving; where he stands, his field and his chase are
## `tests/test_event_barrier_post.gd`'s and `tests/test_barrier_stays.gd`'s.
##
## Who the men are follows from the day, as for every pursuer on foot (`EventSurroundings.guards_walk_the_city()`): what they
## are seen doing is asked of the policeman and of the guardsman.
##
## The look is drawn through a recording drawer (`DrawnEvent`) on open ground (a barrier across the
## screen, a guard on each of its two sides) and on an east-west street (the barrier end-on, a
## guard beside it on each side), the two ways it lies.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const ModelledPictures := preload("res://tests/modelled_pictures.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const STEP := 1.0 / 60.0

## The last day of the policeman and the first of the guardsman, as the pursuer on foot is. *("policemen get switched to
## guardman on day 9", olive-hedgehog.)*
const DAYS: Array[int] = [8, 9]

static func _man_of(day: int) -> ModelledFigure:
	return ModelledFigure.policeman() if day < DAYS[1] else ModelledFigure.guard()

func run(t: TestRunner) -> void:
	await _test_each_posted_guard_sorts_at_his_own_feet_across_the_street(t)
	await _test_each_posted_guard_stands_level_with_the_barrier_along_the_street(t)
	await _test_each_posted_guard_is_drawn_at_the_origin_of_his_own_node(t)
	await _test_each_posted_guard_stands_over_the_shadow_of_the_way_he_faces(t)
	await _test_the_guard_who_sets_off_is_sorted_where_his_post_was(t)
	await _test_a_guard_runs_reaches_and_leaves_at_the_jog_with_his_partner(t)
	await _test_two_posted_guards_move_and_never_in_step(t)
	await _test_nobody_looks_aside_once_one_of_them_has_set_off(t)

func _atlas() -> AtlasLibrary:
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	atlas.acquire(BarrierKit.PAGE)
	return atlas

func _let_go_of(atlas: AtlasLibrary) -> void:
	atlas.release(&"events")
	atlas.release(BarrierKit.PAGE)

## The nodes standing beside `instance` that are a guard posted at it, by the side he stands on
## (`-1` for the one north or west of the barrier's middle, `1` for the other).
func _posted_guards(instance: EventInstance) -> Dictionary[int, Node2D]:
	var found: Dictionary[int, Node2D] = {}
	for sibling in instance.get_parent().get_children():
		if sibling is RoadblockLook.PostedGuard and not sibling.is_queued_for_deletion():
			var guard := sibling as Node2D
			var offset := guard.global_position - instance.body_position()
			found[-1 if offset.x + offset.y < 0.0 else 1] = guard
	return found

func _test_each_posted_guard_sorts_at_his_own_feet_across_the_street(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("roadblock"), false, atlas)
	var posted := _posted_guards(instance)
	var line := instance.body_position().y
	t.check(posted.size() == 2, "a cold roadblock has a guard posted on each side (%d)" % posted.size())
	for side: int in posted:
		var feet := instance.body_position() + EventFootprints.guard_post_offset(false, side)
		t.check(posted[side].global_position.is_equal_approx(feet),
				"the guard on side %d stands his node at his own feet" % side)
		t.check(posted[side].get_parent() == instance.get_parent(),
				"in the street the people stand in, so he sorts among them")
	if posted.size() == 2:
		# Somebody on the strip between the barrier's middle line and the south guard's feet is
		# behind him; somebody on the line is in front of the north guard, whose feet are north
		# of it.
		t.check(line + 10.0 < posted[1].global_position.y,
				"somebody behind the south guard's feet, off the line, sorts behind him")
		t.check(posted[-1].global_position.y < line,
				"somebody on the line sorts in front of the north guard")
	var slices := 0
	for sibling in instance.get_parent().get_children():
		slices += 1 if sibling is SpreadLook.Slice else 0
	t.check(slices > 0, "the barrier's own slices stand beside them (%d)" % slices)
	instance.free()
	_let_go_of(atlas)

func _test_each_posted_guard_stands_level_with_the_barrier_along_the_street(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("roadblock"), true, atlas)
	var posted := _posted_guards(instance)
	t.check(posted.size() == 2, "a cold roadblock has a guard posted on each side (%d)" % posted.size())
	for side: int in posted:
		t.check(is_equal_approx(posted[side].global_position.y, instance.body_position().y),
				"the guard on side %d stands level with the barrier's middle" % side)
	instance.free()
	_let_go_of(atlas)

## Where his node stands is what he sorts by, and where the picture is drawn on it is what the
## player sees: a guard drawn away from his node's origin would be seen at one place and sorted at
## another.
func _test_each_posted_guard_is_drawn_at_the_origin_of_his_own_node(t: TestRunner) -> void:
	var atlas := _atlas()
	for vertical: bool in [false, true]:
		var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("roadblock"), vertical, atlas)
		var standing := 0
		var at_origin := 0
		for entry in DrawnEvent.shown(instance):
			if entry["canvas"] is RoadblockLook.PostedGuard and entry["kind"] == &"stand":
				standing += 1
				at_origin += 1 if entry["foot"] == _man_of(0).foot() else 0
		var how := "end-on" if vertical else "across"
		t.check(standing == 2, "%s: each of the two guards is drawn standing (%d)" % [how, standing])
		t.check(at_origin == standing, "%s: each is drawn with his feet at his node's origin (%d of %d)"
				% [how, at_origin, standing])
		instance.free()
	_let_go_of(atlas)

## Each faces out from his side of the barrier, in the picture his model has of that way, over the shadow rendered of it:
## the policeman's own west, and the guard's east mirrored.
func _test_each_posted_guard_stands_over_the_shadow_of_the_way_he_faces(t: TestRunner) -> void:
	for day in DAYS:
		await _each_faces_out_on(t, day)

func _each_faces_out_on(t: TestRunner, day: int) -> void:
	var atlas := _atlas()
	var police := day < DAYS[1]
	var word := "policeman" if police else "guard"
	var wanted := {false: {-1: ["north", "north", false], 1: ["south", "south", false]},
			true: {-1: ["west" if police else "east", "west", not police], 1: ["east", "east", false]}}
	for vertical: bool in wanted:
		var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("roadblock"), vertical, atlas, null, DrawnEvent.AT,
				Vector2.RIGHT, null, null, day)
		var posted := _posted_guards(instance)
		for side: int in wanted[vertical]:
			var his: Array = wanted[vertical][side]
			var drawn := DrawnEvent.shown(instance).filter(func(entry: Dictionary) -> bool:
					return entry["canvas"] == posted.get(side))
			var shadow := DrawnEvent.drawer_of(instance).shadow_of(posted.get(side)) as RecordingGroundShadow
			t.check(drawn.size() == 1 and drawn[0]["picture"] == "illustrated/%s/stand_%s" % [word, his[0]]
					and drawn[0]["mirrored"] == his[2],
					"side %d, %s: he stands facing out from it (%s)" % [side, "end-on" if vertical else "across", drawn])
			t.check(shadow != null and shadow.picture() == StringName("illustrated/long-shadows/%s_stand_%s" % [word, his[1]]),
					"over the shadow of him facing %s (%s)" % [his[1], shadow.picture() if shadow != null else &""])
			var guard: Node2D = posted.get(side)
			t.check(guard != null and shadow != null and EventFootprints.footprint_of(instance.row()).encloses(
					Rect2(guard.global_position - instance.global_position + shadow.picture_box().position,
							shadow.picture_box().size)),
					"and all of that shadow is in what a roadblock can put on the screen")
		instance.free()
	_let_go_of(atlas)

func _test_the_guard_who_sets_off_is_sorted_where_his_post_was(t: TestRunner) -> void:
	var atlas := _atlas()
	var where := WhereSheIs.nowhere()
	var row := Shipped.rows().heated(Shipped.rows().by_id("roadblock"), EventDef.HEAT_HUNTS_LEVEL)
	var instance := DrawnEvent.build(t, row, false, atlas, null, DrawnEvent.AT, Vector2.RIGHT, where)
	await DrawnEvent.frames(t)
	var before := _posted_guards(instance)
	var her := DrawnEvent.AT + Vector2(0.0, row.notice_within() - 10.0)
	var side := EventFootprints.guard_side_toward(false, her - instance.body_position())
	var his_post := before[side].global_position if before.has(side) else Vector2.INF
	where.tell(her)
	for tick in 3:
		instance.step(STEP)
	await DrawnEvent.frames(t)
	var after := _posted_guards(instance)
	t.check(before.size() == 2 and after.size() == 1 and not after.has(side),
			"the guard on her side is not posted once he has set off, the other still is")
	t.check(his_post != Vector2.INF and instance.global_position.distance_to(his_post) < 3.0,
			"and he stands, sorted, where his post was (%s from it)"
			% str(instance.global_position.distance_to(his_post)))
	instance.free()
	_let_go_of(atlas)

## **What the guard on her side is seen doing, frame after frame**: his hand raised at his post, running at
## her, reaching for her only once his event says he is at her, and, shaken off, leaving at the jog, with the
## guard of the far post leaving at the jog as well.
func _test_a_guard_runs_reaches_and_leaves_at_the_jog_with_his_partner(t: TestRunner) -> void:
	for day in DAYS:
		await _runs_reaches_and_leaves_on(t, day)

func _runs_reaches_and_leaves_on(t: TestRunner, day: int) -> void:
	var atlas := _atlas()
	var man := _man_of(day)
	var where := WhereSheIs.nowhere()
	var row := Shipped.rows().heated(Shipped.rows().by_id("roadblock"), EventDef.HEAT_HUNTS_LEVEL)
	var instance := DrawnEvent.build(t, row, false, atlas, null, DrawnEvent.AT, Vector2.RIGHT, where, null, day)
	await DrawnEvent.frames(t)
	where.tell(DrawnEvent.AT + Vector2(0.0, row.notice_within() - 10.0))
	instance.step(STEP)
	t.check(await _pose_drawn(t, instance, instance, man) == ModelledFigure.Pose.ALERT, "his hand is raised at his post")
	for tick in int((row.pursuit().warns_for() + 0.5) / STEP):
		instance.step(STEP)
	t.check(not instance.is_at_her() and await _pose_drawn(t, instance, instance, man) == ModelledFigure.Pose.RUNNING,
			"he runs at her, reaching for nothing")
	where.tell(instance.global_position + Vector2(0.0, row.standoff_reach() - 4.0))
	instance.step(STEP)
	t.check(instance.is_at_her() and await _pose_drawn(t, instance, instance, man) == ModelledFigure.Pose.LUNGING,
			"and within his lunge of her he reaches")
	for tick in int(10.0 / STEP):
		if instance.is_on_its_way_out():
			break
		where.tell(instance.global_position + Vector2(0.0, 300.0), Vector2.INF, null, true)
		instance.step(STEP)
	where.tell(where.at())
	await DrawnEvent.frames(t)
	var far := instance.get_parent().get_children().filter(func(node: Node) -> bool:
			return node is RoadblockLook.FarGuard)
	t.check(far.size() == 1
			and await _pose_drawn(t, instance, far[0] as Node2D, man) == ModelledFigure.Pose.JOGGING,
			"shaken off, the guard of the far post jogs away")
	instance.step(STEP)
	t.check(instance.is_on_its_way_out()
			and await _pose_drawn(t, instance, instance, man) == ModelledFigure.Pose.JOGGING,
			"and so does he, from his first step")
	instance.free()
	_let_go_of(atlas)

## The pose of the one picture of `man` `instance`'s look draws on `canvas`, or -1 where it is not one.
func _pose_drawn(t: TestRunner, instance: EventInstance, canvas: Node2D, man: ModelledFigure) -> int:
	await DrawnEvent.frames(t)
	var drawn := DrawnEvent.shown(instance).filter(func(entry: Dictionary) -> bool:
			return entry["canvas"] == canvas and entry["kind"] == &"stand")
	if drawn.size() != 1:
		return -1
	for pose: ModelledFigure.Pose in ModelledFigure.WORDS:
		if ModelledPictures.of(man, pose).has(drawn[0]["picture"]):
			return pose
	return -1

## **The men at a barrier are no statues** (inbox #2880, said of them), **and two who stand at one barrier are not in step**:
## neither is seen in one picture for longer than a breath, and most changes of the one fall where the other has none. Where
## they stand is where they stood.
func _test_two_posted_guards_move_and_never_in_step(t: TestRunner) -> void:
	for day in DAYS:
		var atlas := _atlas()
		var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("roadblock"), true, atlas, null, DrawnEvent.AT,
				Vector2.RIGHT, null, null, day)
		var posted := _posted_guards(instance)
		var stood := {}
		var shows := {}
		var changed_at := {-1: [], 1: []}
		var moved := 0
		for side: int in posted:
			stood[side] = posted[side].global_position
		# Six ticks to a frame drawn: a tenth of a second, 30 seconds of it.
		for frame in 300:
			for tick in 6:
				instance.step(STEP)
			await t.get_tree().process_frame
			for entry in DrawnEvent.shown(instance):
				for side: int in posted:
					if entry["canvas"] == posted[side] and entry["picture"] != shows.get(side, ""):
						shows[side] = entry["picture"]
						(changed_at[side] as Array).append(frame)
			for side: int in posted:
				moved += int(posted[side].global_position != stood[side])
		var together := 0
		for frame: int in changed_at[-1]:
			together += int((changed_at[1] as Array).has(frame))
		var fewest := mini((changed_at[-1] as Array).size(), (changed_at[1] as Array).size())
		t.check(fewest > 10, "day %d: each of the two moves while he stands (%s)" % [day, changed_at])
		t.check(2 * together < fewest, "day %d: and they are not in step (%d of %d changes together)" % [day, together, fewest])
		t.check(moved == 0, "day %d: and neither leaves his place" % day)
		instance.free()
		_let_go_of(atlas)

## The one picture of a man that `canvas` shows of `instance`, or "" where it shows none or several.
func _man_drawn_on(instance: EventInstance, canvas: Node2D) -> String:
	var drawn := DrawnEvent.shown(instance).filter(func(entry: Dictionary) -> bool:
			return entry["canvas"] == canvas and entry["kind"] == &"stand")
	return drawn[0]["picture"] if drawn.size() == 1 else ""

## **A head turned aside beside somebody who is after her would say something**, so once one of the two has set off the one
## who stays at his post looks nowhere but ahead: a head he had turned is brought back in the frame his partner sets off,
## and stays there for as long as the partner is after her, while he still breathes and shifts his weight.
func _test_nobody_looks_aside_once_one_of_them_has_set_off(t: TestRunner) -> void:
	for day in DAYS:
		await _heads_stay_ahead_on(t, day)

func _heads_stay_ahead_on(t: TestRunner, day: int) -> void:
	var atlas := _atlas()
	var where := WhereSheIs.nowhere()
	var row := Shipped.rows().heated(Shipped.rows().by_id("roadblock"), EventDef.HEAT_HUNTS_LEVEL)
	var instance := DrawnEvent.build(t, row, false, atlas, null, DrawnEvent.AT, Vector2.RIGHT, where, null, day)
	await DrawnEvent.frames(t)
	var her := DrawnEvent.AT + Vector2(0.0, row.notice_within() - 10.0)
	var side := EventFootprints.guard_side_toward(false, her - instance.body_position())
	var partner: Node2D = _posted_guards(instance).get(-side)
	t.check(partner != null, "day %d: a guard is posted at the far side of her" % day)
	if partner == null:
		instance.free()
		_let_go_of(atlas)
		return
	# Watched until the one who is going to stay is seen with his head turned.
	var turned := false
	for frame in 600:
		turned = _man_drawn_on(instance, partner).contains("_looks_")
		if turned:
			break
		for tick in 6:
			instance.step(STEP)
		await t.get_tree().process_frame
	t.check(turned, "day %d: with nobody set off, the man at the far post looks aside now and then" % day)
	where.tell(her)
	instance.step(STEP)
	await t.get_tree().process_frame
	var after := _man_drawn_on(instance, partner)
	t.check(instance.is_telegraphing() and after != "" and not after.contains("_looks_"),
			"day %d: and looks ahead in the frame his partner sets off (%s)" % [day, after])
	# Where she is through his warning, and then led round ahead of him, so that he stays after her for twenty seconds.
	for tick in int((row.pursuit().warns_for() + 0.1) / STEP):
		instance.step(STEP)
	var seen := {}
	for frame in 200:
		for tick in 6:
			where.tell(instance.global_position + Vector2.from_angle((frame * 6 + tick) * STEP) * 150.0)
			instance.step(STEP)
		await t.get_tree().process_frame
		seen[_man_drawn_on(instance, partner)] = true
	var aside := seen.keys().filter(func(picture: String) -> bool: return picture.contains("_looks_"))
	t.check(not instance.is_waiting() and not instance.is_on_its_way_out() and seen.size() > 1 and not seen.has(""),
			"day %d: while his partner is after her the one who stays stands, and moves (%s)" % [day, seen.keys()])
	t.check(aside.is_empty(), "day %d: and never looks aside (%s)" % [day, aside])
	instance.free()
	_let_go_of(atlas)
