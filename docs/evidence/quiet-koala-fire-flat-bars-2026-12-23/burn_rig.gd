extends Node
## A capture rig: stands the house north of the recipe's fire point burnt, as the day after a fire does.
## It is no part of the game: it runs as an autoload named in the worktree's `override.cfg` for one capture.

var _said := false


func _process(_delta: float) -> void:
	for node: Node in get_tree().root.find_children("*", "", true, false):
		var city := node as City
		if city == null or city.fronts() == null:
			continue
		var way_in := city.fronts().way_in_behind(Vector2(2896.0, 3762.0))
		if way_in == Vector2.INF:
			continue
		for child: Node in get_tree().root.find_children("*", "", true, false):
			var building := child as Building
			if building == null:
				continue
			var door := building.position + building.way_in_local_point(2896.0 - building.position.x)
			if way_in.distance_to(door) < 0.5:
				building.show_condition(Building.Condition.BURNT)
				if not _said:
					_said = true
					print("[BurnRig] burnt ", building.lot_rect())
