extends RefCounted
## What day 3's burning building costs to draw, and how far it is seen past its wall (crisp-toad). Not
## a suite: it prints and holds nothing. Run by name:
##
##     tools/test.sh probes/crisp_toad_fire_cost.gd
##
## `FIRE_COST` is one front of each size in a generated city, drawn as the game draws it: how many pictures, and the
## area they blend in screens, 1 being all the camera shows, with as much of the fire in view as fits.
## A picture counts its rectangle and a part of the smoke its outline, which is what the engine fills;
## the box round an outline that leans is larger. `FIRE_REACH` is every front of the cities of
## `REACH_SEEDS` the fire may be sited at: how far each kind of piece is seen past the wall's east end,
## off the pixels of its own pictures, on how many fronts, and how many fronts there are of each width.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

## What the camera shows, in the game's own pixels.
const VIEW := Vector2(640.0, 360.0)

## The city whose fronts are counted: one of each width and height the fire may be sited at.
const COST_SEED := 4242
const REACH_SEEDS: Array[int] = [1917501, 4242, 101, 104, 107, 108, 113, 123, 1, 2, 3, 4, 5, 6, 7, 8]

## The least of a pixel's strength that counts as seen, of 1.
const SEEN := 0.03

var _ends := {}

func run(t: TestRunner) -> void:
	var city := _city(t, COST_SEED)
	var sizes := {}
	for tile in EventScheduler.row_ground(city.map()).tiles_for(Shipped.rows().by_id("burning_building")):
		var front := city.fronts().facade_behind(city.map().tile_to_world(tile))
		if front == null:
			continue
		var size := Vector2i(roundi(front.open_wall()[-1].y / BuildingFacade.TILE), roundi(-front.head() / BuildingFacade.TILE))
		if not sizes.has(size):
			sizes[size] = tile
	for size: Vector2i in sizes:
		await _print_the_cost(t, city, COST_SEED, sizes[size])
	city.free()
	_print_the_reach(t)
	t.check(true, "the probe ran")

static func _city(t: TestRunner, seed_value: int) -> City:
	var run := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	run.header().set_day(3)
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(seed_value, Lattices.game()))
	return city

func _print_the_cost(t: TestRunner, city: City, seed_value: int, tile: Vector2i) -> void:
	var fire := DrawnEvent.build(t, Shipped.rows().by_id("burning_building"), false, null, city.map(),
			city.map().tile_to_world(tile), Vector2.RIGHT, null, city.fronts())
	await DrawnEvent.frames(t)
	var shapes: Array[PackedVector2Array] = []
	var of_smoke: Array[bool] = []
	var bounds := Rect2()
	for entry in DrawnEvent.shown(fire):
		var rect := RecordingEventDrawer.rect_about(entry, fire)
		var shape := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
				Vector2(rect.position.x, rect.end.y)])
		if entry.kind == &"faded":
			shape = RecordingEventDrawer.outline_about(entry, fire)
			rect = Rect2(shape[0], Vector2.ZERO)
			for corner in shape:
				rect = rect.expand(corner)
		shapes.append(shape)
		of_smoke.append(entry.kind == &"faded")
		bounds = rect if not bounds.has_area() else bounds.merge(rect)
	# The sidewalk before it at the bottom of the view, and the middle of the fire in the middle.
	var corner := Vector2(bounds.get_center().x - VIEW.x * 0.5, 40.0 - VIEW.y)
	var view := PackedVector2Array([corner, corner + Vector2(VIEW.x, 0.0), corner + VIEW,
			corner + Vector2(0.0, VIEW.y)])
	var all := 0.0
	var smoke := 0.0
	for i in shapes.size():
		for part in Geometry2D.intersect_polygons(shapes[i], view):
			var area := _area_of(part) / (VIEW.x * VIEW.y)
			all += area
			smoke += area if of_smoke[i] else 0.0
	var front := city.fronts().facade_behind(fire.global_position)
	print("FIRE_COST seed %d tile %s | %d rows of wall, %s | %d pictures | %.2f screens, %.2f of them smoke"
			% [seed_value, tile, roundi(-front.head() / BuildingFacade.TILE), front.open_wall(),
			shapes.size(), all, smoke])
	fire.free()

static func _area_of(outline: PackedVector2Array) -> float:
	var twice := 0.0
	for i in outline.size():
		twice += outline[i].cross(outline[(i + 1) % outline.size()])
	return absf(twice) * 0.5

func _print_the_reach(t: TestRunner) -> void:
	var fronts := 0
	var widths := {}
	var farthest := {}
	var past := {}
	for seed_value in REACH_SEEDS:
		var city := _city(t, seed_value)
		var met := {}
		for tile in EventScheduler.row_ground(city.map()).tiles_for(
				Shipped.rows().by_id("burning_building")):
			var front := city.fronts().facade_behind(city.map().tile_to_world(tile))
			if front == null or met.has(front.foot()):
				continue
			met[front.foot()] = true
			fronts += 1
			var cols := roundi(front.open_wall()[-1].y / BuildingFacade.TILE)
			widths[cols] = widths.get(cols, 0) + 1
			var wall := cols * BuildingFacade.TILE
			var reach := {}
			var fire := BuildingFire.new(front)
			for piece in fire.pieces():
				var loop := piece.picture_at(0).rsplit("_", true, 1)[0]
				var kind := loop.get_file().get_slice("_", 0)
				reach[kind] = maxf(reach.get(kind, -INF),
						piece.rect().position.x + _end_of(loop) - wall)
			for smoke in fire.smoke():
				for i in smoke.outline().size():
					reach["smoke"] = maxf(reach.get("smoke", -INF), smoke.outline()[i].x - wall)
			for kind: String in reach:
				farthest[kind] = maxf(farthest.get(kind, -INF), reach[kind])
				past[kind] = past.get(kind, 0) + int(reach[kind] > 0.0)
		city.free()
	widths.sort()
	print("FIRE_REACH %d fronts in %d cities, by width %s" % [fronts, REACH_SEEDS.size(), widths])
	for kind: String in farthest:
		print("FIRE_REACH %s: %.1f px past the wall at most, past it at all on %d fronts"
				% [kind, farthest[kind], past[kind]])

## How far into its picture a loop is seen, from the west, over its eight pictures.
func _end_of(loop: String) -> float:
	if not _ends.has(loop):
		var end := 0
		for frame in KitFire.FRAMES:
			var picture := Image.load_from_file(ProjectSettings.globalize_path(
					"res://art/%s_%d.png" % [loop, frame]))
			for x in range(end, picture.get_width()):
				for y in picture.get_height():
					if picture.get_pixel(x, y).a > SEEN:
						end = x + 1
						break
		_ends[loop] = float(end)
	return _ends[loop]
