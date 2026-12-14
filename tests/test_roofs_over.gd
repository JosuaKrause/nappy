extends RefCounted
## What a building's roof is drawn over and what is drawn over it (docs/CITY.md, "Rendering"), on one
## drawn building in a world: its walls stand in the buildings' layer, under every entity, and its
## roof stands among the y-sorted entities at the lot's south edge (`Building.RoofLayer`), so a figure
## with its feet north of that edge, beside the building or behind it, is under the roof and one in
## front of the wall is over the roof and the wall both; a shadow is under the roof, a mark that
## warns over it. The world is the real `WorldContext` as the host `test_draw_layers.gd` uses; the
## building draws through recording drawers (`tests/recording_roof_drawer.gd`,
## `tests/recording_front_drawer.gd`), since where its pictures land is `test_roof_entities.gd`'s.
## A figure is a bare node standing at its feet: the engine sorts a node by that point, and it
## is the only fact about a figure the order reads.

const RecordingRoofDrawer := preload("res://tests/recording_roof_drawer.gd")
const RecordingFrontDrawer := preload("res://tests/recording_front_drawer.gd")

## The lowest building there is: a lot two rows deep, one row of wall (32px) and one of roof.
const LOT := Vector2(96.0, 64.0)

func run(t: TestRunner) -> void:
	_test_the_walls_stay_under_the_entities_and_the_roof_stands_among_them(t)
	_test_the_roof_sorts_at_the_lots_south_edge(t)
	_test_a_shadow_is_under_the_roof(t)
	_test_a_warning_is_over_the_roof(t)
	_test_her_marks_and_the_thought_are_over_the_roof(t)

## A world with one building drawn in it, the roof handed the world's entity layer as the city hands
## it, and standing in view.
func _world_with_a_building(t: TestRunner) -> Dictionary:
	var world := WorldContext.new()
	t.add_child(world)
	var atlas := AtlasLibrary.new()
	var building := Building.new()
	building.equip(atlas, RecordingRoofDrawer.new(), RecordingFrontDrawer.new())
	building.position = Vector2(320.0, 320.0)
	building.stand_on(Rect2i(), LOT, 0, GameEnums.BlockPurpose.RESIDENTIAL, float(Building.TILE))
	var entities := world.layers().node(DrawLayer.Layer.ENTITIES)
	building.put_roof_in(entities)
	world.add_entity(building, DrawLayer.Layer.BUILDINGS)
	building.residence().set_resident(true)
	return {"world": world, "building": building, "entities": entities}

## The roof node standing in `entities`.
func _roof_in(entities: Node) -> Building.RoofLayer:
	for child in entities.get_children():
		if child is Building.RoofLayer:
			return child
	return null

## The z a node is drawn at: its own, plus its parents' while it is relative to them.
func _drawn_z(node: CanvasItem) -> int:
	var z := 0
	var at: Node = node
	while at is CanvasItem:
		var item: CanvasItem = at
		z += item.z_index
		if not item.z_as_relative:
			break
		at = at.get_parent()
	return z

func _test_the_walls_stay_under_the_entities_and_the_roof_stands_among_them(t: TestRunner) -> void:
	var fixture := _world_with_a_building(t)
	var world: WorldContext = fixture["world"]
	var building: Building = fixture["building"]
	var entities: Node2D = fixture["entities"]
	t.check(building.get_parent() == world.layers().node(DrawLayer.Layer.BUILDINGS)
			and _drawn_z(building) < _drawn_z(entities),
			"the building's walls stand in the buildings' layer, drawn under every entity")
	var roof := _roof_in(entities)
	t.check(roof != null and entities.y_sort_enabled and roof.get_parent() == entities,
			"the roof is a node of its own in the y-sorted entity layer")
	t.check(roof != null and _drawn_z(roof) == _drawn_z(entities),
			"and is drawn at the entities' depth, so it sorts among them")
	world.free()

## The lot's south edge is the roof's foot: a figure with its feet north of it sorts before the roof,
## under it, and one south of it after, over it.
func _test_the_roof_sorts_at_the_lots_south_edge(t: TestRunner) -> void:
	var fixture := _world_with_a_building(t)
	var world: WorldContext = fixture["world"]
	var building: Building = fixture["building"]
	var entities: Node2D = fixture["entities"]
	var roof := _roof_in(entities)
	t.check(roof != null and is_equal_approx(roof.global_position.y, building.position.y),
			"the roof's foot is the lot's south edge")
	if roof == null:
		world.free()
		return
	var edge := roof.global_position.y
	# Beside the wall, level with the roof, and at the north edge, 6px inside the lot she may step
	# into (`Building.NORTH_EDGE_INSET`).
	var beside_the_wall := edge - 10.0
	var beside_the_roof := edge - LOT.y * 0.75
	var inside_the_north_edge := edge - LOT.y + Building.NORTH_EDGE_INSET
	var behind := edge - LOT.y - 20.0
	for feet: float in [beside_the_wall, beside_the_roof, inside_the_north_edge, behind]:
		t.check(feet < edge, "a figure with its feet %dpx north of the south edge sorts under the roof"
				% roundi(edge - feet))
	# In front of the wall, her head (46px) reaching past the lowest building's wall into its roof.
	var in_front := edge + 4.0
	t.check(in_front > edge, "a figure in front of the wall sorts over the roof and the wall, head and all")
	world.free()

func _test_a_shadow_is_under_the_roof(t: TestRunner) -> void:
	var fixture := _world_with_a_building(t)
	var world: WorldContext = fixture["world"]
	var entities: Node2D = fixture["entities"]
	var roof := _roof_in(entities)
	var shadow := GroundShadow.new(AtlasLibrary.new())
	world.add_entity(shadow, DrawLayer.Layer.SHADOWS)
	t.check(roof != null and _drawn_z(shadow) < _drawn_z(roof),
			"a shadow is drawn under the roof, whatever the figure that casts it")
	world.free()

func _test_a_warning_is_over_the_roof(t: TestRunner) -> void:
	var fixture := _world_with_a_building(t)
	var world: WorldContext = fixture["world"]
	var entities: Node2D = fixture["entities"]
	var roof := _roof_in(entities)
	var warning := Node2D.new()
	world.add_entity(warning, DrawLayer.Layer.WARNING)
	t.check(roof != null and _drawn_z(warning) > _drawn_z(roof),
			"a figure standing for its warning is drawn over the roof")
	world.free()

## The marks that warn are nodes of her own on the warning layer, over her body and over every roof
## she stands beside.
func _test_her_marks_and_the_thought_are_over_the_roof(t: TestRunner) -> void:
	var fixture := _world_with_a_building(t)
	var world: WorldContext = fixture["world"]
	var entities: Node2D = fixture["entities"]
	var roof := _roof_in(entities)
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	var bubble := ThoughtBubble.new()
	bubble.name = "ThoughtBubble"
	rig.add_child(bubble)
	world.add_entity(rig)
	rig.set_physics_process(false)
	var marks := rig.get_node_or_null("Marks") as CanvasItem
	t.check(roof != null and marks != null and _drawn_z(marks) > _drawn_z(roof),
			"the exclamation mark and the baby's cue over her are drawn over the roof")
	t.check(roof != null and _drawn_z(bubble) > _drawn_z(roof),
			"the thought bubble over her is drawn over the roof")
	t.check(marks != null and _drawn_z(marks) > _drawn_z(rig),
			"and over her own body")
	world.free()
