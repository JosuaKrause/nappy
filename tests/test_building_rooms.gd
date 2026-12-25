extends RefCounted
## The modelled rooms of the escape's building (`BuildingRooms`): what is under her and what sorts with her, and
## that the fire on the stairs lights and shows as it does. The last case stands the real fire in the real building:
## what is before what is made by three of them together, the rooms, the scene's sorting and the fire's own look, and the
## player asked for that order twice (inbox #2813 in spotted-otter, inbox #2828 in bouncy-bunny).

const BuildingEvents := preload("res://tests/building_events.gd")
const InteriorRig := preload("res://tests/interior_rig.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

const _RED := Color(0.86, 0.34, 0.32)

## Where the hallway stands beside the stairwell, far enough off that neither's light reaches the other.
const _HALLWAY_AT := Vector2(4096.0, 0.0)

func run(t: TestRunner) -> void:
	_test_the_room_is_under_her_and_its_rails_beside_her(t)
	_test_the_fire_lights_her_near_it_and_nowhere_else(t)
	_test_what_shines_keeps_its_own_color(t)
	await _test_the_fire_on_the_stairs(t)

func _rooms_in(world: WorldContext, burning: bool) -> BuildingRooms:
	var atlas := AtlasLibrary.new()
	atlas.acquire(BuildingRooms.GROUP)
	var rooms := BuildingRooms.new(world, atlas)
	rooms.lay_stairwell(Vector2.ZERO, burning)
	rooms.lay_hallway(_HALLWAY_AT, not burning)
	return rooms

func _on(world: WorldContext, layer: int) -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	for child in world.layers().node(layer).get_children():
		found.append(child as Sprite2D)
	return found

func _test_the_room_is_under_her_and_its_rails_beside_her(t: TestRunner) -> void:
	for burning: bool in [false, true]:
		var world := WorldContext.new()
		_rooms_in(world, burning)
		var standing := _on(world, DrawLayer.Layer.ENTITIES)
		t.check(not _on(world, DrawLayer.Layer.BUILDINGS).is_empty() and not standing.is_empty(),
				"a stairwell has its room under her and its rails standing beside her")
		for sprite in standing:
			t.check(sprite.name.contains("Rail") or sprite.name.contains("Sparks"),
					"nothing but rails and sparks sorts with her (%s)" % sprite.name)
		world.free()

func _test_the_fire_lights_her_near_it_and_nowhere_else(t: TestRunner) -> void:
	var world := WorldContext.new()
	var rooms := _rooms_in(world, true)
	var near := rooms.firelight_on(Vector2(272.0, 260.0), _RED)
	t.check(near.r > 1.0 and near.r * _RED.r > near.b * _RED.b, "before the fire she is lit, and warmly (%s)" % near)
	t.check(rooms.firelight_on(_HALLWAY_AT + Vector2(16.0, 60.0), _RED).r > 1.0
			and rooms.firelight_on(_HALLWAY_AT + Vector2(464.0, 60.0), _RED) == Color.WHITE,
			"she is lit at the hallway's end by the burning stairs and not at the other")
	t.check(rooms.firelight_on(Vector2(2000.0, 260.0), _RED) == Color.WHITE, "and in another part she is not")
	rooms.take_down()
	t.check(rooms.firelight_on(Vector2(272.0, 260.0), _RED) == Color.WHITE, "nor once the rooms are down")
	world.free()

func _test_what_shines_keeps_its_own_color(t: TestRunner) -> void:
	var seen := BuildingRooms.own_light(_RED) * _RED
	t.check(seen.is_equal_approx(Color(1.0, 1.0, 1.0)), "under the red light it shows its own color (%s)" % seen)

## **The fire as the building stands it**, the real event and its look over real frames in the building's own scene,
## seen by the engine's order: at the same height, in one y-sorted parent, by the feet.
func _test_the_fire_on_the_stairs(t: TestRunner) -> void:
	var scene := InteriorScene.new()
	t.add_child(scene)
	var drawer := RecordingEventDrawer.new(AtlasLibrary.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var events := BuildingEvents.events_in(t, scene, rng, InteriorRig.new().fresh_run(), null, drawer)
	var her := Node2D.new()
	scene.add_entity(her)
	var map := scene.map()
	var fire_tile := BuildingPlan.fire_tile(map)
	her.global_position = map.tile_to_world(map.waypoint("stairwell_%s:landing_first" % BuildingPlan.BURNING_SIDE))
	scene.process_player(her, 0.0)
	for frame in 4:
		await t.get_tree().process_frame
	var flames := drawer.draws.filter(func(entry: Dictionary) -> bool:
		return String(entry.picture).contains("escape-rooms/fire_"))
	t.check(not flames.is_empty(), "the fire on the stairs is drawn (%d)" % flames.size())
	if not flames.is_empty():
		var fire := flames.back().canvas as Node2D
		var worn: Color = flames.back().colour
		t.check((worn * scene.light_over_everything()).is_equal_approx(Color.WHITE),
				"its flames show their own colors under the stairwell's red light (%s)" % worn)
		_check_what_is_before_what(t, scene, fire, her, fire_tile)
	t.check(her.self_modulate.r > 1.0, "she is lit beside it (%s)" % her.self_modulate)
	her.global_position = scene.start_world_position()
	scene.process_player(her, 0.0)
	t.check(her.self_modulate == Color.WHITE, "and not on her own floor")
	events.free()
	scene.free()

## The upper flight's rail is behind the flames and the lower one's before them; whoever comes down to them is behind
## them, and whoever comes up from the lobby before them, wherever her body lets her stand.
func _check_what_is_before_what(t: TestRunner, scene: InteriorScene, fire: Node2D, her: Node2D, fire_tile: Vector2i) -> void:
	var upper := scene.find_child("StairwellBurningRailUpper", true, false) as Node2D
	var lower := scene.find_child("StairwellBurningRailLower", true, false) as Node2D
	t.check(_is_before(fire, upper), "the upper flight's rail and post are behind the flames")
	t.check(_is_before(lower, fire), "the lower flight's rail and post are before the flames")
	var map := scene.map()
	var reach := Shipped.rows().building_fire().obstructs_within() + Tuning.PLAYER_BODY_RADIUS
	var above := 0
	var below := 0
	for tile: Vector2i in map.stairwell_tiles("stairwell_%s" % BuildingPlan.BURNING_SIDE):
		for step: Vector2 in [Vector2.ZERO, Vector2(0.0, -15.0), Vector2(0.0, 15.0)]:
			her.global_position = map.tile_to_world(tile) + step
			if not map.is_walkable(tile) or her.global_position.distance_to(fire.global_position) < reach:
				continue
			if tile.y < fire_tile.y:
				above += 1
				if not _is_before(fire, her):
					t.check(false, "the flames are over her as she comes down to them (%s)" % tile)
			else:
				below += 1
				if not _is_before(her, fire):
					t.check(false, "she is seen before the flames as she comes up to them (%s)" % tile)
				if not _is_before(lower, her):
					t.check(false, "and behind the rail she walks along (%s)" % tile)
	t.check(above > 10 and below > 10, "she was asked from above and from below (%d, %d)" % [above, below])

## Whether the engine draws `top` over `under`: on one layer, in one parent that sorts by the feet.
static func _is_before(top: Node2D, under: Node2D) -> bool:
	var parent := top.get_parent() as Node2D
	if parent != under.get_parent() or not parent.y_sort_enabled or top.z_index != under.z_index:
		return false
	return top.global_position.y > under.global_position.y
