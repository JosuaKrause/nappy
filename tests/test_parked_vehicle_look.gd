extends RefCounted
## How a parked vehicle is drawn (`EventVehicleLook._draw_parked_vehicle()`), asked of every row that stands on a
## vehicle's own ground: the picture of the way it heads, never mirrored, its wheels on the near edge of the ground it is
## solid on, with the long shadow of its own shape laid from there; which vehicle a row of several (a delivery, a
## repair crew) is, by the tile it stands on; and that whoever goes through a set round (`VehicleKit.worker_round()`) is
## drawn at his van as it goes. Which pictures a vehicle has is `tests/test_vehicle_kit.gd`'s, and that she cannot get past one is
## `tests/test_sidewalk_is_shut.gd`'s.
##
## Each is a real event on a hand-made street, drawn over real frames through a recording drawer.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const EastWestStreet := preload("res://tests/east_west_street.gd")
const NorthSouthStreet := preload("res://tests/north_south_street.gd")
const LongShadowPoints := preload("res://tests/long_shadow_points.gd")
## Each way a vehicle parks: its word in a picture's name, the way it heads, and whether its street runs up the screen.
const WAYS: Array[Array] = [["east", Vector2.RIGHT, false], ["west", Vector2.LEFT, false],
		["south", Vector2.DOWN, true], ["north", Vector2.UP, true]]
## How many tiles along a street a row of several vehicles is stood on to see each one it may be.
const STOOD_TILES := 12
## How often a van with a set round is looked at, and how long it is stepped between two looks, in seconds: together
## longer than any one round.
const LOOKS := 24
const BETWEEN_LOOKS := 0.7
## The rows that are one of several vehicles, picked by the tile.
const OF_SEVERAL: Array[String] = ["delivery_van", "repair_van"]

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	var pages: Dictionary[StringName, bool] = {}
	for kit in VehicleKit.all():
		pages[kit.page()] = true
	for page in pages:
		atlas.acquire(page)
	var asked := 0
	for row in CatalogueRows.every():
		if row.body().vehicles().is_empty() or not row.body().stands_on_its_ground():
			continue
		asked += 1
		for way in WAYS:
			await _test_it_stands_on_its_ground(t, row, way, atlas)
	t.check(asked > 0, "some row stands on a vehicle's own ground (%d)" % asked)
	for id in OF_SEVERAL:
		for up: bool in [false, true]:
			await _test_a_row_of_several_is_the_vehicle_its_tile_picks(t, id, up)
	for page in pages:
		atlas.release(page)

func _street(up: bool) -> WorldMap:
	return NorthSouthStreet.new() if up else EastWestStreet.new()

## The pictures `instance` stands on its own canvas.
func _stood(instance: EventInstance) -> Array[Dictionary]:
	var stood: Array[Dictionary] = []
	for entry in DrawnEvent.shown(instance):
		if entry.canvas == instance and entry.kind == &"stand":
			stood.append(entry)
	return stood

## `row`, as the vehicle its tile picks, parked heading `way`.
func _test_it_stands_on_its_ground(t: TestRunner, row: EventDef, way: Array, atlas: AtlasLibrary) -> void:
	var word: String = way[0]
	var up: bool = way[2]
	var heading: Vector2 = way[1]
	var here := row.on_the_street_at(DrawnEvent.AT)
	var instance: EventInstance = await DrawnEvent.stand(t, here, false, atlas, _street(up), DrawnEvent.AT, heading)
	var named := String(here.body().vehicles()[0])
	var name := "'%s' as a %s heading %s" % [row.id(), named, word]
	var stood := _stood(instance)
	t.check(stood.size() == 1 and stood[0].picture == "illustrated/event-vehicles/%s_%s" % [named, word],
			"%s stands in the picture of that way alone (%s)" % [name, stood.map(
			func(entry: Dictionary) -> String: return entry.picture)])
	var foot := VehicleFootprint.of(StringName(named)).southern_reach(heading)
	if stood.size() == 1:
		var rect: Rect2 = stood[0].rect
		var margin: float = VehicleKit.of(StringName(named)).canvas_margins()[
				{"east": "side", "west": "side", "south": "front", "north": "back"}[word]]
		t.check(not stood[0].mirrored, "%s is not mirrored" % name)
		var seen := instance.drawn_box()
		t.check(rect.grow(2.0).encloses(seen) and seen.grow(margin + 12.0).encloses(rect),
				"%s is in her view by its picture there (%s, %s)" % [name, rect, seen])
		t.check(absf(rect.end.y - margin - foot) <= 1.0, "%s has its wheels on the near edge of its ground (%.1f, %.1f)"
				% [name, rect.end.y - margin, foot])
	var shadow := DrawnEvent.drawer_of(instance).shadow_of(instance) as RecordingGroundShadow
	t.check(str(shadow.picture()).ends_with("%s_%s" % [named, word])
			and (Vector2(0.0, foot) - shadow.picture_box().position).distance_to(
			LongShadowPoints.ground_point(named)) <= 1.0,
			"%s casts that way's long shadow from there (%s)" % [name, shadow.picture()])
	instance.free()

## **A row of several vehicles is the one its tile picks** (`EventDef.on_the_street_at()`): all three are met along a
## street, each is drawn as the vehicle whose ground it is solid on, and the same place, or another pixel of its tile, is
## the same vehicle again, as for a plan streamed out and back in.
func _test_a_row_of_several_is_the_vehicle_its_tile_picks(t: TestRunner, id: String, up: bool) -> void:
	var row := Shipped.rows().by_id(id)
	var map := _street(up)
	var along := Vector2.DOWN if up else Vector2.RIGHT
	var word := "south" if up else "east"
	var met: Dictionary[StringName, bool] = {}
	for i in STOOD_TILES:
		var at := DrawnEvent.AT + along * Tuning.TILE_SIZE * float(i)
		var here := row.on_the_street_at(at)
		var named := here.body().vehicles()[0]
		var first_met := not met.has(named)
		met[named] = true
		t.check(here.body().vehicles().size() == 1 and row.on_the_street_at(row.lattice().grid().middle_of(
				row.lattice().grid().tile_at(at))).body().vehicles() == here.body().vehicles(),
				"'%s' at %s is one vehicle, whichever pixel of its tile it stands on (%s)" % [id, at, named])
		var instance: EventInstance = await DrawnEvent.stand(t, here, false, null, map, at, along)
		var stood := _stood(instance).filter(func(entry: Dictionary) -> bool:
			return entry.picture == "illustrated/event-vehicles/%s_%s" % [named, word])
		t.check(stood.size() == 1, "and it is drawn as the %s it is solid as" % named)
		if first_met and not VehicleKit.of(named).worker_round().is_empty():
			await _test_the_one_at_work_is_drawn(t, instance, String(named), word)
		instance.free()
	t.check(met.size() == row.body().vehicles().size(), "along %d tiles of a street running %s each %s is met (%s)"
			% [STOOD_TILES, "up" if up else "across", id, met.keys()])

## **Whoever has a set round is drawn at his van at every moment of it**, in the pictures of the way it heads: the look
## hands its clock the round of the vehicle it draws, so every step asked for is one the vehicle has a picture of.
func _test_the_one_at_work_is_drawn(t: TestRunner, instance: EventInstance, named: String, word: String) -> void:
	var worker := "illustrated/event-vehicles/%s_%s_worker_" % [named, word]
	var seen: Dictionary[String, bool] = {}
	var missing := 0
	for look in LOOKS:
		var drawn := DrawnEvent.shown(instance).filter(func(entry: Dictionary) -> bool:
			return str(entry.picture).begins_with(worker))
		if drawn.size() == 1:
			seen[str(drawn[0].picture)] = true
		else:
			missing += 1
		instance.step(BETWEEN_LOOKS)
		await DrawnEvent.frames(t)
	t.check(missing == 0, "the %s heading %s has its worker at every look (%d without of %d)"
			% [named, word, missing, LOOKS])
	t.check(seen.size() > 2, "and he moves (%d pictures of him)" % seen.size())
