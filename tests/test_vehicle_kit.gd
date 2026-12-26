extends RefCounted
## `VehicleKit`, the table of the vehicles at real size, against the pictures it names: what the steps that install them
## rest on. Every picture a row names is on the row's page and every picture of those pages is some row's, so a missing
## sibling (a way, a wheel step, a shadow, a door, a step of the person inside) fails; a driving vehicle's wheels stand
## on its body's canvas; and a door has a picture wherever `VehicleDoor` puts one in view.
##
## **A ground point, a margin and a corner are held twice**, so that neither a number nor a picture moves alone: to
## `<name>_places.json` and `shadows.json`, which lie beside the pictures and are written with them.
##
## It reads the region table, the membership file and those two, and builds no game object.

const LongShadowPoints := preload("res://tests/long_shadow_points.gd")
const PICTURES := "res://art/illustrated/event-vehicles"
const MEMBERSHIP := "res://assets/atlases/membership.json"
## The view a heading is seen in, by way, as `VehicleKit.canvas_margins()` is keyed.
const VIEWS: Dictionary[String, String] = {
	"east": "side", "west": "side", "south": "front", "north": "back", "south-east": "front_diagonal",
	"south-west": "front_diagonal", "north-east": "back_diagonal", "north-west": "back_diagonal",
}

func run(t: TestRunner) -> void:
	var vehicles := VehicleKit.all()
	_test_each_name_is_one_vehicle(t, vehicles)
	_test_every_picture_is_on_the_vehicles_page(t, vehicles)
	_test_the_pages_hold_nothing_else(t, vehicles)
	for vehicle in vehicles:
		_test_the_canvases(t, vehicle)
		_test_the_box_in_view_lies_in_the_side_picture(t, vehicle)
		_test_the_shadow_is_laid_by_the_renders_point(t, vehicle)
		_test_the_margins_and_corners_are_the_renders(t, vehicle)
		_test_a_driving_one_has_its_wheels(t, vehicle)
		_test_a_door_has_its_pictures_where_it_is_in_view(t, vehicle)

func _test_each_name_is_one_vehicle(t: TestRunner, vehicles: Array[VehicleKit]) -> void:
	var names := {}
	for vehicle in vehicles:
		names[vehicle.name()] = true
	t.check(not vehicles.is_empty() and names.size() == vehicles.size(), "every row has a name of its own")

## Every picture `vehicle` names: its bodies, its wheels at each step, its doors, the person inside, its lamps and
## its shadows.
func _named_by(vehicle: VehicleKit) -> Array[StringName]:
	var names: Array[StringName] = []
	for way in vehicle.headings():
		names.append(StringName(vehicle.body(way)))
		names.append(vehicle.shadow(way))
		for step in RollingWheels.PICTURES:
			var wheels := StringName(vehicle.wheels(way, step * RollingWheels.STEP))
			if not wheels.is_empty() and wheels not in names:
				names.append(wheels)
		for overlay in vehicle.doors(way) + vehicle.people(way):
			names.append(StringName(overlay.picture()))
		for lamp in vehicle.lamps():
			if vehicle.shows_lamp(way, lamp):
				names.append(StringName(vehicle.lamp(way, lamp)))
	return names

func _test_every_picture_is_on_the_vehicles_page(t: TestRunner, vehicles: Array[VehicleKit]) -> void:
	var table := AtlasTable.baked()
	for vehicle in vehicles:
		var absent: Array[StringName] = []
		for name in _named_by(vehicle):
			if table.group_of(name) != vehicle.page():
				absent.append(name)
		t.check(absent.is_empty(), "%s has every picture it names on the page '%s' (%s)"
				% [vehicle.name(), vehicle.page(), absent.slice(0, 4)])

## A picture on a vehicle's page that no row names would be loaded with the page and never drawn.
func _test_the_pages_hold_nothing_else(t: TestRunner, vehicles: Array[VehicleKit]) -> void:
	var named := {}
	for vehicle in vehicles:
		for name in _named_by(vehicle):
			named[name] = vehicle.page()
	var membership := _read(MEMBERSHIP)
	var groups: Dictionary = membership["groups"]
	for vehicle in vehicles:
		var group: Dictionary = groups.get(String(vehicle.page()), {})
		var members: Array = group.get("members", [])
		var unnamed: Array[String] = []
		for member: String in members:
			if named.get(AtlasLibrary.region_name_for(member), &"") != vehicle.page():
				unnamed.append(member.get_file())
		t.check(not members.is_empty() and unnamed.is_empty(), "the page '%s' holds only what rows name (%s)"
				% [vehicle.page(), unnamed.slice(0, 4)])

## The body and the wheels are cut from one render onto one canvas.
func _test_the_canvases(t: TestRunner, vehicle: VehicleKit) -> void:
	var table := AtlasTable.baked()
	var places := _read("%s/%s_places.json" % [PICTURES, vehicle.name()])
	var canvases: Dictionary = places["canvas"]
	t.check(canvases.size() == vehicle.headings().size(), "%s has a way for every one rendered" % vehicle.name())
	for way in vehicle.headings():
		var size := table.native_size(StringName(vehicle.body(way)))
		var rendered: Array = canvases.get(way, [0, 0])
		var wide: float = rendered[0]
		var high: float = rendered[1]
		t.check(Vector2(size) == Vector2(wide, high), "%s heading %s has the render's canvas (%s)"
				% [vehicle.name(), way, size])
		var wheels := StringName(vehicle.wheels(way, 0.0))
		t.check(wheels.is_empty() or table.native_size(wheels) == size,
				"%s heading %s has its wheels on its body's canvas" % [vehicle.name(), way])

## The box a vehicle is in her view by is its body seen from the side: nearly as long as the side picture, and no higher
## than it, the roof the picture shows over the body left out.
func _test_the_box_in_view_lies_in_the_side_picture(t: TestRunner, vehicle: VehicleKit) -> void:
	var side := "east" if "east" in vehicle.headings() else "west"
	var size := Vector2(AtlasTable.baked().native_size(StringName(vehicle.body(side))))
	var box := VehicleFootprint.seen_from_the_side(StringName(vehicle.name()))
	t.check(box.x <= size.x and box.x >= size.x * 0.8 and box.y < size.y and box.y >= size.y * 0.35,
			"%s is in her view by a box of its side (%s in %s)" % [vehicle.name(), box, size])

func _test_the_shadow_is_laid_by_the_renders_point(t: TestRunner, vehicle: VehicleKit) -> void:
	var point := LongShadowPoints.ground_point(vehicle.name())
	t.check(vehicle.ground_point_on_the_shadow() == point,
			"%s lays its shadow by the point the render wrote (%s)" % [vehicle.name(), point])
	for way in vehicle.headings():
		var size := Vector2(AtlasTable.baked().native_size(vehicle.shadow(way)))
		t.check(size == LongShadowPoints.canvas(vehicle.name()),
				"%s heading %s has a shadow on the canvas that point belongs to" % [vehicle.name(), way])

func _test_the_margins_and_corners_are_the_renders(t: TestRunner, vehicle: VehicleKit) -> void:
	var places := _read("%s/%s_places.json" % [PICTURES, vehicle.name()])
	var empty_rows: Dictionary = places["empty rows"]
	var corners: Dictionary = places["overlays"]
	var margins := vehicle.canvas_margins()
	var wrong: Array[String] = []
	var overlays := 0
	for way in vehicle.headings():
		var margin: float = margins.get(VIEWS[way], -1.0)
		var rows: float = empty_rows.get(way, -2.0)
		t.check(margin == rows, "%s heading %s stands %d rows above its canvas's bottom (%d)"
				% [vehicle.name(), way, rows, margin])
		for overlay in vehicle.doors(way) + vehicle.people(way):
			overlays += 1
			var what := "%s_%s" % [way, overlay.picture().trim_prefix(vehicle.body(way) + "_")]
			var corner: Array = corners.get(what, [INF, INF])
			var x: float = corner[0]
			var y: float = corner[1]
			if overlay.at() != Vector2(x, y):
				wrong.append(what)
	t.check(wrong.is_empty() and overlays == corners.size(),
			"%s lays all %d of its small pictures where they were cut from (%d named; off: %s)"
			% [vehicle.name(), corners.size(), overlays, wrong.slice(0, 4)])

## A driving vehicle heads every way a shadow is cast for, and rolls through `RollingWheels`' pictures but where it is
## seen from an end; one that stands has its wheels in its picture.
func _test_a_driving_one_has_its_wheels(t: TestRunner, vehicle: VehicleKit) -> void:
	if not vehicle.drives():
		for way in vehicle.headings():
			t.check(vehicle.wheels(way, 0.0).is_empty(), "%s stands and has no wheels apart" % vehicle.name())
		return
	t.check(vehicle.headings() == GroundShadow.WAYS, "%s heads every way" % vehicle.name())
	for way in vehicle.headings():
		var steps := {}
		for step in RollingWheels.PICTURES:
			steps[vehicle.wheels(way, step * RollingWheels.STEP)] = true
		var from_an_end := GroundShadow.WAYS.find(way) in RollingWheels.SEEN_FROM_AN_END
		t.check(steps.size() == (1 if from_an_end else RollingWheels.PICTURES),
				"%s heading %s rolls through %d picture(s)" % [vehicle.name(), way, steps.size()])

## Wherever `VehicleDoor` puts a door of this vehicle in view along a street, the row has each picture of it on its way,
## and nowhere else: a vehicle lets somebody out where it stands, which is along a street. A door in the side shows on
## either side where both are seen edge on.
func _test_a_door_has_its_pictures_where_it_is_in_view(t: TestRunner, vehicle: VehicleKit) -> void:
	for way in vehicle.headings():
		if way not in VehicleKit.STREET_WAYS:
			t.check(vehicle.doors(way).is_empty(), "%s heading %s has no door along no street" % [vehicle.name(), way])
			continue
		var heading := Vector2.from_angle(GroundShadow.WAYS.find(way) * PI / 4.0)
		var door := VehicleDoor.of(vehicle.look(), heading)
		var owed := 0
		if door != null:
			# In the back whoever gets out stands behind the vehicle's middle, in the side beside it.
			var in_the_side := door.stands_at(0.0).y > 0.0
			var outs: Array[Vector2] = [Vector2.DOWN]
			if in_the_side:
				outs = [heading.orthogonal(), -heading.orthogonal()]
			for out in outs:
				owed += door.pictures() if door.is_in_view(heading, out) else 0
		t.check(vehicle.doors(way).size() == owed, "%s heading %s has %d pictures of a door (%d)"
				% [vehicle.name(), way, owed, vehicle.doors(way).size()])

func _read(path: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	var data: Dictionary = parser.data
	return data
