extends RefCounted
## What a building is drawn over and what is drawn over it (docs/CITY.md, "Rendering"), on one
## building in a world: it stands whole, walls and roof, among the y-sorted entities at the lot's
## south edge, so a figure with its feet north of that edge, beside the building or behind it, is
## under it, one in front of the wall is over it, a shadow is under it and a mark that warns over it.
## The world is the real `WorldContext`, the host `test_draw_layers.gd` uses; the building draws
## through recording drawers (`tests/recording_roof_drawer.gd`, `tests/recording_front_drawer.gd`),
## the roof's units stood by the real one too, since where its pictures land is
## `test_roof_entities.gd`'s. A figure is a bare node standing at its feet: the engine sorts a
## node by that point, and it is the only fact about a figure the order reads
## (`tests/drawn_order.gd`). That the city stands its buildings so is `test_city_buildings.gd`'s.

const DrawnOrder := preload("res://tests/drawn_order.gd")
const RecordingRoofDrawer := preload("res://tests/recording_roof_drawer.gd")
const RecordingFrontDrawer := preload("res://tests/recording_front_drawer.gd")

## A lot with one row of wall (32px, the lowest there is) and a roof deep enough to carry units.
const LOT := Vector2(256.0, 256.0)
const FOOT := Vector2(320.0, 320.0)

func run(t: TestRunner) -> void:
	_test_a_figure_beside_or_behind_is_under_it_and_one_in_front_over_it(t)
	_test_what_stands_on_the_roof_sorts_with_the_building(t)
	_test_a_shadow_is_under_the_building(t)
	_test_a_warning_is_over_the_building(t)
	_test_her_marks_and_the_thought_are_over_the_building(t)

## A world with one building standing in it and in view, added as the city adds it, after `first`:
## a figure's place in the order must not rest on having been added later.
func _world_with_a_building(t: TestRunner, first: Array[Node2D] = []) -> Dictionary:
	var world := WorldContext.new()
	t.add_child(world)
	for node in first:
		world.add_entity(node)
	var atlas := AtlasLibrary.new()
	var building := Building.new(FrontGrid.new())
	var roof := RecordingRoofDrawer.new()
	roof.real = RoofDrawer.new(atlas)
	building.equip(atlas, roof, RecordingFrontDrawer.new())
	building.position = FOOT
	building.stand_on(Rect2i(), LOT, 0, GameEnums.BlockPurpose.RESIDENTIAL, float(Building.TILE))
	world.add_entity(building)
	building.residence().set_resident(true)
	return {"world": world, "building": building}

func _figure_at(feet: Vector2) -> Node2D:
	var figure := Node2D.new()
	figure.position = feet
	return figure

func _test_a_figure_beside_or_behind_is_under_it_and_one_in_front_over_it(t: TestRunner) -> void:
	var beside := FOOT + Vector2(LOT.x * 0.5 + 16.0, 0.0)
	var under: Dictionary[String, Node2D] = {
		"beside the wall": _figure_at(beside + Vector2(0.0, -10.0)),
		"beside the roof": _figure_at(beside + Vector2(0.0, -LOT.y * 0.75)),
		"behind the building": _figure_at(FOOT + Vector2(0.0, -LOT.y - 8.0)),
	}
	# Her head (46px) reaches past the lowest wall into the roof.
	var in_front := _figure_at(FOOT + Vector2(0.0, 8.0))
	var first: Array[Node2D] = [in_front]
	var fixture := _world_with_a_building(t, first)
	var world: WorldContext = fixture["world"]
	var building: Building = fixture["building"]
	for where in under:
		world.add_entity(under[where])
		t.check(DrawnOrder.is_over(building, under[where]),
				"a figure %s is under its wall and its roof" % where)
	t.check(DrawnOrder.is_over(in_front, building),
			"a figure in front of the wall is over the wall and the roof, head and all")
	# A man in a doorway, or a door, stands with his feet on the very edge and is added after the city.
	var on_the_edge := _figure_at(FOOT)
	world.add_entity(on_the_edge)
	t.check(DrawnOrder.is_over(on_the_edge, building),
			"and so is one whose feet are on the edge itself, in a doorway")
	world.free()

func _test_what_stands_on_the_roof_sorts_with_the_building(t: TestRunner) -> void:
	var behind := _figure_at(FOOT + Vector2(0.0, -LOT.y - 8.0))
	var in_front := _figure_at(FOOT + Vector2(0.0, 8.0))
	var first: Array[Node2D] = [in_front]
	var fixture := _world_with_a_building(t, first)
	var world: WorldContext = fixture["world"]
	var building: Building = fixture["building"]
	world.add_entity(behind)
	var stack := Node2D.new()
	building.stand_on_roof(stack, Vector2(0.0, -LOT.y * 0.5))
	var standing: Array[Node2D] = [stack]
	for child in building.get_children():
		if child is Building.RoofObject:
			standing.append(child)
	t.check(standing.size() > 1, "the roof carries units to ask (%d)" % (standing.size() - 1))
	t.check(standing.all(func(unit: Node2D) -> bool: return DrawnOrder.is_over(unit, building)),
			"whatever stands on the roof is drawn over the roof")
	t.check(standing.all(func(unit: Node2D) -> bool: return DrawnOrder.is_over(unit, behind)),
			"and over a figure behind the building")
	t.check(standing.all(func(unit: Node2D) -> bool: return DrawnOrder.is_over(in_front, unit)),
			"and under one in front of it, wherever on the roof its own foot is")
	world.free()

func _test_a_shadow_is_under_the_building(t: TestRunner) -> void:
	var fixture := _world_with_a_building(t)
	var world: WorldContext = fixture["world"]
	# A shadow rides its figure, here one in front of the wall, and lies on a layer of its own.
	var figure := _figure_at(FOOT + Vector2(0.0, 8.0))
	world.add_entity(figure)
	var shadow := GroundShadow.new(AtlasLibrary.new())
	figure.add_child(shadow)
	var building: Building = fixture["building"]
	t.check(DrawnOrder.is_over(building, shadow),
			"a shadow is drawn under the building, whatever figure casts it")
	world.free()

func _test_a_warning_is_over_the_building(t: TestRunner) -> void:
	var fixture := _world_with_a_building(t)
	var world: WorldContext = fixture["world"]
	var building: Building = fixture["building"]
	var warning := _figure_at(FOOT + Vector2(0.0, -LOT.y - 8.0))
	world.add_entity(warning, DrawLayer.Layer.WARNING)
	t.check(DrawnOrder.is_over(warning, building),
			"a figure standing for its warning behind the building is drawn over it")
	world.free()

## The marks that warn are nodes of her own on the warning layer, over her body and over every
## building she stands beside.
func _test_her_marks_and_the_thought_are_over_the_building(t: TestRunner) -> void:
	var fixture := _world_with_a_building(t)
	var world: WorldContext = fixture["world"]
	var building: Building = fixture["building"]
	var rig := Stroller.new()
	rig.position = FOOT + Vector2(LOT.x * 0.5 + 16.0, -10.0)
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	var bubble := ThoughtBubble.new()
	bubble.name = "ThoughtBubble"
	rig.add_child(bubble)
	world.add_entity(rig)
	rig.set_physics_process(false)
	var marks := rig.get_node_or_null("Marks") as Node2D
	t.check(DrawnOrder.is_over(building, rig), "she stands beside the building, under its edge")
	t.check(marks != null and DrawnOrder.is_over(marks, building),
			"the exclamation mark and the baby's cue over her are drawn over the building")
	t.check(DrawnOrder.is_over(bubble, building),
			"the thought bubble over her is drawn over the building")
	t.check(marks != null and DrawnOrder.is_over(marks, rig), "and over her own body")
	world.free()
