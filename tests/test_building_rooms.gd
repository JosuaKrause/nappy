extends RefCounted
## The modelled rooms of the escape's building (`BuildingRooms`): what is under her and what sorts with her, and
## that the fire on the stairs lights and shows as it does. The last case stands the real fire in the real building:
## what is before what is made by three of them together, the rooms, the scene's sorting and the fire's own look, and the
## player asked for that order twice (inbox #2813 in spotted-otter, inbox #2828 in bouncy-bunny).

const BakedRegions := preload("res://tests/baked_regions.gd")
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
	_test_the_basement_lies_under_her(t)
	_test_every_vent_stands_on_a_grate_of_the_picture(t)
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

## All of the basement is under her, what lies on its floor among it, and the rat that sits there moves.
func _test_the_basement_lies_under_her(t: TestRunner) -> void:
	var world := WorldContext.new()
	var atlas := AtlasLibrary.new()
	atlas.acquire(BuildingRooms.GROUP)
	var rooms := BuildingRooms.new(world, atlas)
	rooms.lay_basement(Vector2.ZERO)
	var under := _on(world, DrawLayer.Layer.BUILDINGS)
	t.check(under.size() == 2 and _on(world, DrawLayer.Layer.ENTITIES).is_empty(),
			"the basement is its room and its rat, and nothing of it sorts with her (%d)" % under.size())
	var before := under.map(func(sprite: Sprite2D) -> Rect2: return (sprite.texture as AtlasTexture).region)
	rooms.go_on(0.5, Color.WHITE)
	var after := under.map(func(sprite: Sprite2D) -> Rect2: return (sprite.texture as AtlasTexture).region)
	t.check(before[0] == after[0] and before[1] != after[1], "the room stands still and the rat does not")
	rooms.take_down()
	rooms.go_on(0.5, Color.WHITE)
	t.check(under.all(func(sprite: Sprite2D) -> bool: return sprite.is_queued_for_deletion()), "and both go with the rooms")
	world.free()

## **Every vent the building places stands on a grate one sees**, and nowhere else on the walk lies one: the map says where a vent is
## and the room's picture where a grate is, so nothing but this holds the two together. A grate is known by its
## bars: from one pixel to the next it is light and dark in turn, as no other ground here is.
func _test_every_vent_stands_on_a_grate_of_the_picture(t: TestRunner) -> void:
	var map := InteriorMap.build()
	var picture := BakedRegions.picture(AtlasLibrary.new().page_image(BuildingRooms.GROUP), &"illustrated/escape-basement/basement")
	var world := WorldContext.new()
	var atlas := AtlasLibrary.new()
	atlas.acquire(BuildingRooms.GROUP)
	BuildingRooms.new(world, atlas).lay_basement(map.tile_to_world(map.waypoint("basement") - InteriorMap.BASEMENT_ENTRY_LOCAL)
			- Vector2.ONE * Tuning.TILE_SIZE * 0.5)
	var room := _on(world, DrawLayer.Layer.BUILDINGS)[0]
	var corner := room.position + room.offset
	var vents := map.vent_sites()
	for tile in map.basement_walk():
		var at := map.tile_to_world(tile)
		var middle := Vector2i(at - corner)
		var steps := 0.0
		for y in range(-9, 9):
			for x in range(-11, 10):
				var pixel := middle + Vector2i(x, y)
				steps += absf(picture.get_pixelv(pixel).get_luminance() - picture.get_pixelv(pixel + Vector2i.RIGHT).get_luminance())
		var step := steps / (18.0 * 21.0)
		t.check((step > 0.06) == vents.has(at),
				"a grate lies where a vent blows and nowhere else on the way out (%s: %.3f from pixel to pixel)" % [tile, step])
	world.free()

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
		_check_what_is_before_what(t, scene, fire, her)
		await _check_she_is_stopped_below_the_fire(t, scene, fire)
	t.check(her.self_modulate.r > 1.0, "she is lit beside it (%s)" % her.self_modulate)
	her.global_position = scene.start_world_position()
	scene.process_player(her, 0.0)
	t.check(her.self_modulate == Color.WHITE, "and not on her own floor")
	events.free()
	scene.free()

## The upper flight's rail is behind the flames and the lower one's before them, and she, come down to the landing, behind them.
func _check_what_is_before_what(t: TestRunner, scene: InteriorScene, fire: Node2D, her: Node2D) -> void:
	var upper := scene.find_child("StairwellBurningRailUpper", true, false) as Node2D
	var lower := scene.find_child("StairwellBurningRailLower", true, false) as Node2D
	t.check(_is_before(fire, upper), "the upper flight's rail and post are behind the flames")
	t.check(_is_before(lower, fire), "the lower flight's rail and post are before the flames")
	t.check(_is_before(fire, her), "and she is behind them, come down to the landing")

## **Whoever comes up from the lobby is stopped below the lowest flame**: her real body, the real press held on real ticks,
## from the lobby's landing to where she can go no farther, whichever way she leans there. No flame of any picture of the
## loop is over her or behind her feet, and she can turn round and go down.
func _check_she_is_stopped_below_the_fire(t: TestRunner, scene: InteriorScene, fire: Node2D) -> void:
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var her: Stroller = packed.instantiate()
	her.use_carrying_rig()
	her.set_map(scene.map())
	scene.add_entity(her)
	her.reset_at(scene.map().tile_to_world(scene.map().waypoint("stairwell_%s:landing_lobby" % BuildingPlan.BURNING_SIDE)))
	var start := her.global_position
	var page := AtlasLibrary.new().page_image(BuildingRooms.GROUP)
	var flames: Array[Image] = []
	for picture in 8:
		flames.append(BakedRegions.picture(page, StringName("illustrated/escape-rooms/fire_%d" % picture)))
	for presses: Array in [["move_right"], ["move_right", "move_up"], ["move_right", "move_down"], ["move_up"]]:
		for action: String in presses:
			Input.action_press(action)
		var before := Vector2.INF
		var ticks := 0
		while ticks < 600 and (ticks < 30 or before.distance_to(her.global_position) > 0.05):
			before = her.global_position
			await PhysicsTicks.pass_ticks(t, 6)
			ticks += 6
		for action: String in presses:
			Input.action_release(action)
		var at := her.global_position - fire.global_position
		t.check(ticks < 600 and her.global_position.distance_to(start) > 4.0 * Tuning.TILE_SIZE,
				"she comes up toward the fire and is stopped, pressing %s (%s from it)" % [presses, at])
		t.check(_flames_over(flames, Rect2(at + Vector2(-_HER_HALF_WIDTH, -_HER_HEIGHT), Vector2(2.0 * _HER_HALF_WIDTH, _HER_HEIGHT + 3.0))) == 0,
				"no flame is over her or behind her feet there (%s)" % at)
	Input.action_press("move_left")
	await PhysicsTicks.pass_ticks(t, 60)
	Input.action_release("move_left")
	t.check(her.global_position.y > fire.global_position.y + 5.0 * Tuning.TILE_SIZE, "and she can turn round and go down (%s)" % her.global_position)
	her.free()

## How far to each side of her feet and how high over them she is drawn, both parents.
const _HER_HALF_WIDTH := 10.0
const _HER_HEIGHT := 46.0
## Where a picture of the flames begins, from the fire's own feet.
const _FLAMES_AT := Vector2(-89.0, -58.0)

## How many pixels of `flames` lie in `box`, which is counted from the fire's own feet.
static func _flames_over(flames: Array[Image], box: Rect2) -> int:
	var count := 0
	for picture in flames:
		var over := Rect2i(Rect2(box.position - _FLAMES_AT, box.size)).intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
		for y in range(over.position.y, over.end.y):
			for x in range(over.position.x, over.end.x):
				if picture.get_pixel(x, y).a > 0.0:
					count += 1
	return count

## Whether the engine draws `top` over `under`: on one layer, in one parent that sorts by the feet.
static func _is_before(top: Node2D, under: Node2D) -> bool:
	var parent := top.get_parent() as Node2D
	if parent != under.get_parent() or not parent.y_sort_enabled or top.z_index != under.z_index:
		return false
	return top.global_position.y > under.global_position.y
