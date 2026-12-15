extends RefCounted
## The cost of drawing a hundred patrol cars that drive, against an empty road, per car.
static func go(tree: SceneTree) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var atlas := AtlasLibrary.new()
	atlas.acquire(EventPictures.ATLAS_GROUP)
	atlas.acquire(GroundShape.SHADOW_GROUP)
	var cars: Array[EventInstance] = []
	await _frames(tree, cars, 60)
	var empty := await _frames(tree, cars, 400)
	for i in 100:
		var at := Vector2(60.0 + 110.0 * (i % 10), 60.0 + 60.0 * (i / 10))
		var heading := Vector2.from_angle(deg_to_rad(45.0 * (i % 8)))
		var car := EventInstance.new()
		car.setup(Shipped.rows().by_id("police_patrol"), at,
				PackedVector2Array([at, at + heading * 4000.0]), heading,
				EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()) \
				.drawn_from(atlas).hearing(WhereSheIs.nowhere()) \
				.drawing_through(EventDrawer.new(atlas)))
		tree.root.add_child(car)
		cars.append(car)
	await _frames(tree, cars, 20)
	var full := await _frames(tree, cars, 400)
	print("FRAME empty %.0f us, hundred cars %.0f us, per car %.1f us" % [empty, full, (full - empty) / 100.0])
	tree.quit()

static func _frames(tree: SceneTree, cars: Array[EventInstance], count: int) -> float:
	var times: Array[float] = []
	for i in count:
		var from := Time.get_ticks_usec()
		for car in cars:
			car.step(1.0 / 240.0)
		await tree.process_frame
		times.append(float(Time.get_ticks_usec() - from))
	times.sort()
	return times[count / 2]
