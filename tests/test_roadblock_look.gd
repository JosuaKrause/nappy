extends RefCounted
## What a roadblock's look stands in the street: the barrier's slices and each guard posted at it on
## a node of his own (`RoadblockLook`). Which of them is drawn
## over which is the engine's y-sort of the entity layer, which sorts every node at its own
## origin, so what this holds is where each node's origin is and that the picture is drawn on it:
## **a posted guard stands at his own feet**, never at the band's middle line, and is drawn at his
## node's origin, so whoever walks behind his feet is sorted behind him and whoever walks in front
## of them in front; where he stands, his field and his chase are
## `tests/test_event_barrier_post.gd`'s and `tests/test_barrier_stays.gd`'s.
##
## The look is drawn through a recording drawer (`DrawnEvent`) on open ground (a barrier across the
## screen, a guard on each of its two sides) and on an east-west street (the barrier end-on, a
## guard beside it on each side), the two ways it lies.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	await _test_each_posted_guard_sorts_at_his_own_feet_across_the_street(t)
	await _test_each_posted_guard_stands_level_with_the_barrier_along_the_street(t)
	await _test_each_posted_guard_is_drawn_at_the_origin_of_his_own_node(t)
	await _test_the_guard_who_sets_off_is_sorted_where_his_post_was(t)

func _atlas() -> AtlasLibrary:
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	return atlas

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
	atlas.release(&"events")

func _test_each_posted_guard_stands_level_with_the_barrier_along_the_street(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("roadblock"), true, atlas)
	var posted := _posted_guards(instance)
	t.check(posted.size() == 2, "a cold roadblock has a guard posted on each side (%d)" % posted.size())
	for side: int in posted:
		t.check(is_equal_approx(posted[side].global_position.y, instance.body_position().y),
				"the guard on side %d stands level with the barrier's middle" % side)
	instance.free()
	atlas.release(&"events")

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
				at_origin += 1 if (entry["foot"] as Vector2).is_zero_approx() else 0
		var how := "end-on" if vertical else "across"
		t.check(standing == 2, "%s: each of the two guards is drawn standing (%d)" % [how, standing])
		t.check(at_origin == standing, "%s: each is drawn with his feet at his node's origin (%d of %d)"
				% [how, at_origin, standing])
		instance.free()
	atlas.release(&"events")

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
	atlas.release(&"events")
