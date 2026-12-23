extends RefCounted
## How much of the sleep meter one walk across a calm zone fills, walked by her own body in a real city with no
## events and nobody about: end to end of a strip, up and across, and corner to corner of a zone of four blocks.
## A probe, run by name after a change of her pace, the blocks, the streets or the calm rate:
##
##     tools/test.sh probes/downy_bunny_one_walk_across.gd
##
## `ZONE_SHAPE` (`1x2`, `2x1`, `2x2`; all three where unset) picks one. A line gives the city, the px she covered, the
## seconds and the points of 100. What stands in a park stops some lines, so it tries several beside each other
## (a strip) or the next city (corner to corner).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const FIRST_SEED := 1000
const SEED_STEP := 7919
const CITIES := 24
const WALKS_EACH := 2
## The most physics frames a walk may take, 20 s.
const MOST_FRAMES := 1200

func run(t: TestRunner) -> void:
	var asked := OS.get_environment("ZONE_SHAPE")
	for shape: Vector2i in Tuning.CALM_ZONE_SHAPES:
		if asked.is_empty() or asked == "%dx%d" % [shape.x, shape.y]:
			await _walk_zones_of(t, shape)
	t.check(true, "printed")

func _walk_zones_of(t: TestRunner, shape: Vector2i) -> void:
	var walked := 0
	for i in CITIES:
		if walked >= WALKS_EACH:
			return
		var city_seed := FIRST_SEED + i * SEED_STEP
		var map := CityGenerator.generate(city_seed, Lattices.game())
		for anchor: Vector2i in map.zone_anchors():
			if walked >= WALKS_EACH or map.lot_blocks(anchor).size != shape \
					or not Tile.is_calm(map.tile_at(map.lot_rect(anchor).position)):
				continue
			var city: City = RunCity.new_city(CITY_SCENE)
			t.add_child(city)
			RunCity.build(city, RunCity.started_run(2), map)
			if await _cross(t, city, map, map.tile_rect_to_world(map.lot_rect(anchor)), shape, city_seed):
				walked += 1
			city.free()

## Whether she got from one end of `ground` to the other, on one of the lines tried.
func _cross(t: TestRunner, city: City, map: CityMap, ground: Rect2, shape: Vector2i, city_seed: int) -> bool:
	var lines: Array[PackedVector2Array] = []
	if shape.x == shape.y:
		lines.append(PackedVector2Array([ground.position, ground.end]))
		lines.append(PackedVector2Array([Vector2(ground.end.x, ground.position.y), Vector2(ground.position.x, ground.end.y)]))
	else:
		for share: float in [0.1, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9]:
			if shape.y > shape.x:
				var x := lerpf(ground.position.x, ground.end.x, share)
				lines.append(PackedVector2Array([Vector2(x, ground.end.y), Vector2(x, ground.position.y)]))
			else:
				var y := lerpf(ground.position.y, ground.end.y, share)
				lines.append(PackedVector2Array([Vector2(ground.position.x, y), Vector2(ground.end.x, y)]))
	for line: PackedVector2Array in lines:
		var stroller: Stroller = STROLLER_SCENE.instantiate()
		var baby: Baby = stroller.get_node("Baby")
		baby.use_bus(EventBus)
		t.add_child(stroller)
		stroller.set_map(map)
		baby.set_world(city)
		baby.freeze_excitement()
		var way := line[1] - line[0]
		var heading := way.normalized()
		# A stride before the zone, so that she is at her walk when she comes onto the calm ground.
		stroller.global_position = line[0] - heading * 40.0
		stroller.use_a_steady_camera(true)
		var press := stroller.press_for(heading)
		TouchControls.set_axis(&"move_left", &"move_right", press.x)
		TouchControls.set_axis(&"move_up", &"move_down", press.y)
		var began := Engine.get_physics_frames()
		var entered := -1
		var filled_before := 0.0
		var covered := -40.0
		while Engine.get_physics_frames() - began < MOST_FRAMES and covered < way.length():
			await t.get_tree().physics_frame
			covered = (stroller.global_position - line[0]).dot(heading)
			if entered < 0 and covered >= 0.0:
				entered = Engine.get_physics_frames()
				filled_before = baby.sleepiness_level()
		var seconds := float(Engine.get_physics_frames() - entered) / Engine.physics_ticks_per_second
		var filled := baby.sleepiness_level() - filled_before
		TouchControls.set_axis(&"move_left", &"move_right", 0.0)
		TouchControls.set_axis(&"move_up", &"move_down", 0.0)
		stroller.free()
		if covered >= way.length():
			print("ACROSS %s seed %d %.0f px %.2f s filled %.1f of 100" % [shape, city_seed, way.length(), seconds, filled])
			return true
		print("STOPPED %s seed %d after %.0f of %.0f px" % [shape, city_seed, covered, way.length()])
	return false
