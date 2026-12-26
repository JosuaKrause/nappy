extends RefCounted
## `WalkerDoorHold`: one checkpoint hut's one-at-a-time slot and the line waiting for it, over plain
## nodes standing for the walkers (the hold knows a walker by identity and nothing more). What the crowd
## does with a hut (queueing walkers by geometry, releasing on a recycle) is the crowd's
## (`tests/test_crowd_closures_a.gd`).

func run(t: TestRunner) -> void:
	_test_a_hut_takes_one_walker_at_a_time_in_order(t)
	_test_a_hut_emptied_with_somebody_inside_takes_the_next_walker(t)

func _a_walker() -> Node2D:
	return Node2D.new()

func _test_a_hut_takes_one_walker_at_a_time_in_order(t: TestRunner) -> void:
	var hold := WalkerDoorHold.new(Lattices.game())
	var first := _a_walker()
	var second := _a_walker()
	hold.join(first)
	hold.join(second)
	t.check(not hold.admit(second), "a walker that is not at the front of the line is not let in")
	t.check(hold.admit(first), "the one at the front is")
	t.check(not hold.admit(second), "and nobody else while somebody is inside")
	hold.release(first)
	t.check(hold.admit(second), "once the one inside has gone the next is let in")
	first.free()
	second.free()

## A day's whole crowd stops existing (`Crowd.clear()`) with somebody inside the hut and somebody waiting:
## the hut forgets them both, so the next day's first walker is let in rather than finding the hut
## occupied by somebody who is not there.
func _test_a_hut_emptied_with_somebody_inside_takes_the_next_walker(t: TestRunner) -> void:
	var hold := WalkerDoorHold.new(Lattices.game())
	var inside := _a_walker()
	var waiting := _a_walker()
	var next := _a_walker()
	hold.join(inside)
	hold.admit(inside)
	hold.join(waiting)
	t.check(hold.committed() == 2, "a hut with one inside and one waiting holds two")
	hold.empty()
	t.check(hold.committed() == 0, "emptied, it holds nobody")
	hold.join(next)
	t.check(hold.admit(next), "and it lets the next walker in")
	inside.free()
	waiting.free()
	next.free()
