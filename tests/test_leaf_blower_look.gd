extends RefCounted
## The man with the leaf blower as he is drawn (`LeafBlowerLook`): the leaves that lie ahead of him, and
## the ground they need.

const DrawnEvent := preload("res://tests/drawn_event.gd")

func run(t: TestRunner) -> void:
	_test_his_leaves_lie_within_the_ground_his_row_says(t)
	await _test_his_leaves_lie_under_everybody(t)

## What the plan builder keeps on one kind of ground is what the pictures of the leaves cover.
func _test_his_leaves_lie_within_the_ground_his_row_says(t: TestRunner) -> void:
	var look := Shipped.rows().by_id("leaf_blower").look()
	t.check(look.has_ground_ahead(), "the row says that something lies ahead of him")
	for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var ground := look.ground_ahead(way)
		t.check(LeafBlowerLook.box().grow(2.0).encloses(ground), "%s: %s is inside what is drawn" % [way, ground])
		t.check(ground.get_center().dot(way) > 0.0, "and lies ahead of him")

## His leaves are a node of their own under whoever stands, since nobody's legs are hidden by what has no body.
func _test_his_leaves_lie_under_everybody(t: TestRunner) -> void:
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("leaf_blower"), false)
	var heap := instance.get_node_or_null("Heap") as Node2D
	t.check(heap != null and heap.z_index < DrawLayer.Layer.ENTITIES - DrawLayer.Layer.GROUND, "his leaves lie under whoever stands")
	instance.queue_free()
