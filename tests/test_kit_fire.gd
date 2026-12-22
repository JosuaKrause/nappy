extends RefCounted
## `KitFire`, the table of the fire in a new front's openings, against the pictures it names and against the parts of
## `CityKit` they burn in: every loop has its pictures on the family's page and every picture is some loop's, each lies
## where the script that made it says, the fire fills the opening of the part it belongs to, and the two things the
## player found wrong with the first fire stay away: a light with a hard edge at the end of its bay, and a loop that
## does not move.
##
## It reads the folder, the region table and the pictures, and builds no game object. `CityKit` is a table of values and
## is asked as it is.

const FOLDER := "res://art/illustrated/front-fire"
const GROUP := &"front_fire"
## How far a color moves for an eye to see it, and in how many pixels of a loop's smallest opening it has to.
const SEEN := 24
const MOVING := 40
## The most alpha, of 255, a light may still have where its bay ends.
const FADED := 6

func run(t: TestRunner) -> void:
	var loops := _every_loop()
	_test_loops_and_pictures_are_the_same_set(t, loops)
	_test_the_table_has_the_scripts_numbers(t, loops)
	_test_the_fire_fills_its_opening(t)
	_test_the_bars_stand_before_the_window(t)
	_test_every_loop_moves(t, loops)
	_test_the_light_is_gone_where_its_bay_ends(t)
	_test_a_flame_comes_out_of_the_window(t)

func _every_loop() -> Dictionary[String, KitFire.Loop]:
	var loops: Dictionary[String, KitFire.Loop] = {
		"door": KitFire.door(), "shop": KitFire.shop(), "porch": KitFire.porch(), "roof": KitFire.roof(),
		"bars": KitFire.bars(),
	}
	for tall: bool in [false, true]:
		for flame: KitFire.Flame in KitFire.Flame.values():
			var loop := KitFire.window(tall, flame)
			loops[String(loop.picture(0)).get_file().trim_suffix("_0")] = loop
	return loops

## The parts that burn, each with the loops that burn in it.
func _what_burns() -> Array[Array]:
	var burns: Array[Array] = [[CityKit.door(CityKit.Door.BURNT), KitFire.door()],
			[CityKit.burnt_shop(), KitFire.shop()], [CityKit.portico(true), KitFire.porch()]]
	for flame: KitFire.Flame in KitFire.Flame.values():
		burns.append([CityKit.window(CityKit.WindowLook.BURNT, false), KitFire.window(false, flame)])
		burns.append([CityKit.window(CityKit.WindowLook.TALL_BURNT, false), KitFire.window(true, flame)])
	return burns

func _image(loop: KitFire.Loop, frame: int) -> Image:
	var name := String(loop.picture(frame)).get_file()
	var image := Image.load_from_file("%s/%s.png" % [FOLDER, name])
	image.convert(Image.FORMAT_RGBA8)
	return image

## The alpha of a picture at a place measured from its ground point, 0 where the picture has ended.
func _alpha_at(image: Image, loop: KitFire.Loop, place: Vector2) -> int:
	var at := Vector2i((place + loop.ground_point()).floor())
	return image.get_pixelv(at).a8 if Rect2i(Vector2i.ZERO, image.get_size()).has_point(at) else 0

func _test_loops_and_pictures_are_the_same_set(t: TestRunner, loops: Dictionary[String, KitFire.Loop]) -> void:
	var named: Dictionary[String, bool] = {}
	var unbaked: Array[String] = []
	for name in loops:
		for frame in loops[name].frames():
			var picture := loops[name].picture(frame)
			named[String(picture).get_file()] = true
			if not AtlasTable.baked().has_region(picture) or AtlasTable.baked().group_of(picture) != GROUP:
				unbaked.append(picture)
		t.check(loops[name].picture(loops[name].frames()) == loops[name].picture(0),
				"%s goes on into its first picture" % name)
	t.check(unbaked.is_empty(), "every loop's pictures are baked on the family's page (%s)"
			% ", ".join(unbaked.slice(0, 5)))
	var nobodys: Array[String] = []
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() == "png" and not named.has(file.get_basename()):
			nobodys.append(file)
	t.check(nobodys.is_empty(), "every picture of the family is a loop's (%s)" % ", ".join(nobodys.slice(0, 5)))

func _test_the_table_has_the_scripts_numbers(t: TestRunner, loops: Dictionary[String, KitFire.Loop]) -> void:
	var json := JSON.new()
	var read := json.parse(FileAccess.get_file_as_string(FOLDER + "/places.json"))
	var places: Dictionary = json.data if read == OK else {}
	t.check(places.size() == loops.size(), "the script made as many loops as the table has (%d)" % places.size())
	for name in loops:
		var place: Dictionary = places.get(name, {})
		var point: Array = place.get("ground_point", [INF, INF])
		var canvas: Array = place.get("canvas", [0, 0])
		t.check(loops[name].ground_point() == Vector2(float(point[0]), float(point[1])),
				"%s lies where its script put it, at %s" % [name, point])
		for frame in loops[name].frames():
			t.check(_image(loops[name], frame).get_size() == Vector2i(int(canvas[0]), int(canvas[1])),
					"%s has one canvas for all its pictures" % name)

## Where one sees into the house nothing of the whole part under the fire shows.
func _test_the_fire_fills_its_opening(t: TestRunner) -> void:
	for pair in _what_burns():
		var part: CityKit.Part = pair[0]
		var loop: KitFire.Loop = pair[1]
		var bare := 0
		for frame in loop.frames():
			var image := _image(loop, frame)
			for hole in part.openings():
				for y in range(int(hole.position.y), int(hole.end.y)):
					for x in range(int(hole.position.x), int(hole.end.x)):
						bare += int(_alpha_at(image, loop, Vector2(x, y)) < 250)
		t.check(not part.openings().is_empty() and bare == 0,
				"%s covers the opening of %s (%d px bare)" % [loop.picture(0), part.picture(), bare])

func _test_the_bars_stand_before_the_window(t: TestRunner) -> void:
	var bars := KitFire.bars()
	var image := _image(bars, 0)
	var stands := Rect2(-bars.ground_point(), image.get_size())
	var hole := CityKit.window(CityKit.WindowLook.BURNT_UNDER_THE_LEDGE, true).openings()[0]
	t.check(hole.grow(3.0).encloses(stands) and stands.get_center().distance_to(hole.get_center()) < 3.0,
			"the bars %s stand before the window's opening %s" % [stands, hole])
	var open := 0
	for y in image.get_height():
		for x in image.get_width():
			open += int(image.get_pixel(x, y).a8 == 0)
	t.check(open > stands.get_area() * 0.3, "the fire is seen between the bars (%d px)" % open)

func _test_every_loop_moves(t: TestRunner, loops: Dictionary[String, KitFire.Loop]) -> void:
	for name in loops:
		if loops[name].frames() == 1:
			continue
		var least := 1 << 30
		for frame in loops[name].frames():
			var one := _image(loops[name], frame).get_data()
			var next := _image(loops[name], frame + 1).get_data()
			var moved := 0
			for at in range(0, one.size(), 4):
				moved += int(absi(one[at] - next[at]) > SEEN or absi(one[at + 1] - next[at + 1]) > SEEN)
			least = mini(least, moved)
		t.check(least > MOVING, "%s moves from each picture to the next (%d px)" % [name, least])

func _test_the_light_is_gone_where_its_bay_ends(t: TestRunner) -> void:
	for tall: bool in [false, true]:
		var loop := KitFire.window(tall, KitFire.Flame.INSIDE)
		for frame in loop.frames():
			var image := _image(loop, frame)
			var most := 0
			for y in image.get_height():
				most = maxi(most, maxi(image.get_pixel(0, y).a8, image.get_pixel(image.get_width() - 1, y).a8))
			for x in image.get_width():
				most = maxi(most, image.get_pixel(x, image.get_height() - 1).a8)
			t.check(most <= FADED and image.get_width() <= int(CityKit.BAY),
					"the light round a window has no edge at its bay's end (%d of 255)" % most)

func _test_a_flame_comes_out_of_the_window(t: TestRunner) -> void:
	for tall: bool in [false, true]:
		var over_the_floor := func(flame: KitFire.Flame) -> float:
			return KitFire.window(tall, flame).ground_point().y - CityKit.FLOOR
		var high: float = minf(over_the_floor.call(KitFire.Flame.TALL), over_the_floor.call(KitFire.Flame.TALL_TOO))
		var small: float = over_the_floor.call(KitFire.Flame.SMALL)
		var inside: float = over_the_floor.call(KitFire.Flame.INSIDE)
		t.check(high > small and small > inside, "a tall flame rises over a small one, and that over a room's fire")
