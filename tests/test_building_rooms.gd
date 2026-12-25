extends RefCounted
## The modelled rooms of the escape's building (`BuildingRooms`): what is under her and what is over her, and
## that the fire on the stairs lights and shows as it does. Where the fire stands is asked of the building's
## real plan, since what the last case holds is that the rails' rows lie on either side of it.

const _RED := Color(0.86, 0.34, 0.32)

## Where the hallway stands beside the stairwell, far enough off that neither's light reaches the other.
const _HALLWAY_AT := Vector2(4096.0, 0.0)

func run(t: TestRunner) -> void:
	_test_the_room_is_under_her_and_its_rails_over_her(t)
	_test_the_fire_lights_her_near_it_and_nowhere_else(t)
	_test_what_shines_keeps_its_own_color(t)
	_test_the_flames_stand_between_the_rails(t)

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

func _test_the_room_is_under_her_and_its_rails_over_her(t: TestRunner) -> void:
	for burning: bool in [false, true]:
		var world := WorldContext.new()
		_rooms_in(world, burning)
		var over := _on(world, DrawLayer.Layer.OVERHANGS)
		t.check(not _on(world, DrawLayer.Layer.BUILDINGS).is_empty() and not over.is_empty(),
				"a stairwell has its room under her and its rails over her")
		for sprite in over:
			t.check(sprite.name.contains("Rail") or sprite.name.contains("Sparks"),
					"nothing but rails and sparks is laid over her (%s)" % sprite.name)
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

func _test_the_flames_stand_between_the_rails(t: TestRunner) -> void:
	var map := InteriorMap.build()
	var origin := map.waypoint("stairwell_%s" % BuildingPlan.BURNING_SIDE) - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL
	var fire := map.tile_to_world(BuildingPlan.fire_tile(map)).y - map.tile_rect_to_world(Rect2i(origin, Vector2i.ONE)).position.y
	var world := WorldContext.new()
	_rooms_in(world, true)
	var asked := 0
	for sprite in _on(world, DrawLayer.Layer.OVERHANGS):
		if not sprite.name.contains("Rail"):
			continue
		asked += 1
		t.check((sprite.position.y < fire) == sprite.name.contains("Upper"),
				"the upper flight's rail sorts behind the flames and the lower one's before them (%s)" % sprite.name)
	t.check(asked == 4, "both rails and the light on each were asked (%d)" % asked)
	world.free()
