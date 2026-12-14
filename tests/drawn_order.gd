extends RefCounted
## Which of two standing nodes the engine draws over the other, worked out from what it sorts by, for
## a suite with no picture to look at: the layer first (`z_index`, added up over the parents a node is
## relative to), and within one y-sorted layer the feet (`y`), a tie going to whichever was added later.

## The z `node` is drawn at: its own, plus its parents' while it is relative to them.
static func z_of(node: CanvasItem) -> int:
	var z := 0
	var at: Node = node
	while at is CanvasItem:
		var item: CanvasItem = at
		z += item.z_index
		if not item.z_as_relative:
			break
		at = at.get_parent()
	return z

## Whether `upper` is drawn over `lower`. At the same z the two are asked as what they sort as: the
## child of the y-sorted layer each is or stands on. Two that sort as one are drawn as the tree lists
## them, a child after its parent.
static func is_over(upper: Node2D, lower: Node2D) -> bool:
	if z_of(upper) != z_of(lower):
		return z_of(upper) > z_of(lower)
	var above := _sorted_as(upper)
	var below := _sorted_as(lower)
	if above == below:
		return upper.is_greater_than(lower)
	if not is_equal_approx(above.global_position.y, below.global_position.y):
		return above.global_position.y > below.global_position.y
	return above.is_greater_than(below)

## The node the engine sorts `node` as: itself, or the parent it stands on whose own parent is
## y-sorted.
static func _sorted_as(node: Node2D) -> Node2D:
	var at := node
	while at.get_parent() is Node2D and not (at.get_parent() as Node2D).y_sort_enabled:
		at = at.get_parent()
	return at
