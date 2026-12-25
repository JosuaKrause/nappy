extends RefCounted
## **How much of somebody who stands in one place a standing vehicle's picture covers**, over many cities and every
## day: each day planned as the game plans it (`PlacementProbeDay`, every unit drawn, the seals, the region wall and
## its doors with it), every person placed to stand or sit and every standing vehicle near him drawn through the
## game's own looks, and his own pixels counted that the vehicle's pixels lie over, drawn after him
## (the draw order is each canvas's place down the screen). Not a suite: it prints, and runs by name:
##
##     SB_FROM=0 SB_TO=3 tools/test.sh probes/seen_behind_vehicles.gd
##
## `SB_FROM` and `SB_TO` (not included) are the cities of `PlacementProbeDay` it plans (0 and 30 when unset),
## `SB_DAYS` a comma-separated list of days (all fourteen when unset). With `SB_WHERE_ONLY` set nothing is drawn and no
## `SBH` line printed, for the counts and places alone. Prints one `SBD` line for each city's day with
## the people it placed by row (`SBP`), one `SBW` line for each row with every place it put it, and one `SBH` line for each person a vehicle covers any of:
## city, day, the person's row, where he stands, the vehicle's row, which way the street there runs, the share of
## his pixels covered, and whether the vehicle was planned before him or after.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

## The rows with somebody who stands or sits in one place in their picture, and what of the row's pictures he is:
## "" for every picture of it (he is the picture, or part of one with what he stands at), else only the pictures
## whose name holds one of these words.
const PEOPLE := {
	"busker": [],
	"leaf_blower": ["sweeper/stand_"],
	"poster_crew": [],
	"poster_crew_square": [],
	"food_cart": [],
	"market_stall": ["/people/"],
	"cafe_tables": ["/people/"],
	"construction": ["/people/"],
	"checkpoint_hut": ["guard"],
	"checkpoint_gate": [],
	"roadblock": ["guard", "policeman"],
	"closing_roadblock": ["guard", "policeman"],
	"alley_robbery": [],
	"charging_dog": [],
	"protest": [],
	"firefight": [],
}
## The rows that are a vehicle standing in the street, or end as one.
const VEHICLES := ["delivery_van", "moving_van", "repair_van", "ice_cream_van", "night_raid",
		"reversing_lorry", "burnt_out_car", "car_accident", "fire_truck"]

## Where around a person a vehicle is near enough to be drawn over him, in px: from a little above to well below.
const REACH_X := 220.0
const REACH_UP := 60.0
const REACH_DOWN := 190.0

var _atlas := AtlasLibrary.new()
var _pages := {}
var _t: TestRunner

func run(t: TestRunner) -> void:
	_t = t
	var from := int(OS.get_environment("SB_FROM")) if OS.has_environment("SB_FROM") else 0
	var to := int(OS.get_environment("SB_TO")) if OS.has_environment("SB_TO") else 30
	var days: Array[int] = []
	if OS.has_environment("SB_DAYS"):
		for text in OS.get_environment("SB_DAYS").split(","):
			days.append(int(text))
	else:
		for day in range(1, 15):
			days.append(day)
	for group in AtlasTable.baked().groups():
		_atlas.acquire(group)
	for i in range(from, to):
		for day in days:
			await _day(i, day)
	t.check(true, "seen-behind probe ran")

func _day(i: int, day: int) -> void:
	var the_day := PlacementProbeDay.prepared(day, i, "seen_behind", _t, day <= 2)
	var plans: Array[EventPlan] = the_day.placements().duplicate()
	plans.append_array(the_day.standing())
	plans.append_array(the_day.door_plans())
	var seen := {}
	var vehicles: Array[EventPlan] = []
	var people: Array[EventPlan] = []
	var counts := {}
	for plan in plans:
		if seen.has(plan) or not plan.is_placed():
			continue
		seen[plan] = true
		var id := plan.row_id()
		if id == "burning_building":
			vehicles.append_array(_engines_called_to(plan, the_day.map))
		if VEHICLES.has(id):
			vehicles.append(plan)
		elif PEOPLE.has(id):
			people.append(plan)
			counts[id] = int(counts.get(id, 0)) + 1
	print("SBD %d %d %d" % [i, day, vehicles.size()])
	for id: String in counts:
		print("SBP %d %d %s %d" % [i, day, id, counts[id]])
	for plan in vehicles:
		print("SBV %d %d %s 1" % [i, day, plan.row_id()])
	_print_where(i, day, seen)
	if OS.has_environment("SB_WHERE_ONLY"):
		the_day.city.free()
		return
	var drawn_vehicles := {}
	for person in people:
		var at := person.body_at()
		var near: Array[EventPlan] = []
		for vehicle in vehicles:
			var end := _where_it_stands(vehicle)
			if absf(end.x - at.x) < REACH_X and end.y - at.y > -REACH_UP and end.y - at.y < REACH_DOWN:
				near.append(vehicle)
		if near.is_empty():
			continue
		var words: Array = PEOPLE[person.row_id()]
		var him := await _pictures_of(person, the_day.map, day, words, person.row_id())
		for vehicle in near:
			if not drawn_vehicles.has(vehicle):
				drawn_vehicles[vehicle] = await _pictures_of(vehicle, the_day.map, day, [], vehicle.row_id())
			var over: Array = drawn_vehicles[vehicle]
			var share := _share_covered(him, over)
			if share > 0.0:
				var offsets := the_day.map.corridor_offsets(the_day.map.world_to_tile(_where_it_stands(vehicle)))
				var runs := "junction" if offsets.x >= 0 and offsets.y >= 0 else ("up" if offsets.x >= 0 else "across")
				var placed_by := "row"
				if vehicle.is_a_fixed_part():
					placed_by = "seal"
				elif vehicle.row_id() != "fire_truck" and plans.find(vehicle) > plans.find(person):
					placed_by = "row_later"
				print("SBH %d %d %s %d,%d %s %s %.3f %s" % [i, day, person.row_id(), int(at.x), int(at.y),
						vehicle.row_id(), runs, share, placed_by])
	the_day.city.free()

## One `SBW` line for each row of the day: every place it was put, so two runs say what moved and what was lost.
func _print_where(i: int, day: int, plans: Dictionary) -> void:
	var places := {}
	for plan: EventPlan in plans:
		var at := plan.placed_at()
		var id := plan.row_id()
		if not places.has(id):
			places[id] = []
		var of_row: Array = places[id]
		of_row.append("%d,%d" % [int(at.x), int(at.y)])
	for id: String in places:
		var of_row: Array = places[id]
		print("SBW %d %d %s %s" % [i, day, id, ";".join(PackedStringArray(of_row))])

## The engine where it may come to stand at the front `fire` burns on: a plan of its row at each stop the game would
## send it to (`RoadsToAFront.stops_for()`), heading the way it drives in.
func _engines_called_to(fire: EventPlan, map: CityMap) -> Array[EventPlan]:
	var row := Shipped.rows().by_id(fire.calls_in())
	var found: Array[EventPlan] = []
	if row == null:
		return found
	var at := fire.placed_at()
	var places := {}
	for stop in RoadsToAFront.new(map).stops_for(at, row.heard_within(), at):
		for way in stop.ways_out():
			var here := stop.at(way)
			if places.has(here):
				continue
			places[here] = true
			var plan := EventPlan.new(row, here)
			plan.face(-way)
			found.append(plan)
		break
	return found

func _where_it_stands(plan: EventPlan) -> Vector2:
	return plan.body_at()

## The pictures `plan`'s event shows where it stands, each `[picture, rect in the world, mirrored, sort y, band]`,
## those whose name holds one of `words` where any are given.
func _pictures_of(plan: EventPlan, map: CityMap, day: int, words: Array, id: String) -> Array:
	var instance := EventInstance.new()
	var drawer := RecordingEventDrawer.new(_atlas)
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).on(map) \
			.on_the_walk_of(DaySpec.for_day(day)).drawn_from(_atlas).drawing_through(drawer)
	instance.setup(plan.row(), plan.placed_at(), plan.walks(), plan.faces(), surroundings, plan.gate())
	_t.add_child(instance)
	for frame in 3:
		await _t.get_tree().process_frame
	var found := []
	var names := {}
	for entry in drawer.draws:
		var picture: String = entry.picture
		if picture.is_empty() or entry.kind == &"caret" or entry.kind == &"lay":
			continue
		if picture.contains("shadow") or picture.contains("/air") or picture.contains("lamp_lit"):
			continue
		if not words.is_empty():
			var is_him := false
			for word: String in words:
				is_him = is_him or picture.contains(word)
			if not is_him:
				continue
		var canvas := entry.canvas as CanvasItem
		if not is_instance_valid(canvas) or not canvas.is_inside_tree():
			continue
		var transform := canvas.get_global_transform()
		var rect: Rect2 = transform * (entry.rect as Rect2)
		var band: Rect2 = entry.band
		if band.has_area():
			band = transform * band
		var key := "%s %s" % [picture, rect]
		if names.has(key):
			continue
		names[key] = true
		found.append([picture, rect, bool(entry.mirrored), transform.origin.y, band])
	if OS.has_environment("SB_NAMES"):
		print("SBN %s %s" % [id, found.map(func(one: Array) -> String: return "%s %s y=%d" % [one[0], one[1], int(one[3])])])
	instance.free()
	return found

func _page(picture: StringName) -> Image:
	var group := AtlasTable.baked().group_of(picture)
	if not _pages.has(group):
		_pages[group] = _atlas.page_image(group)
	return _pages[group]

func _is_solid(one: Array, world: Vector2) -> bool:
	var rect: Rect2 = one[1]
	if not rect.has_point(world):
		return false
	var band: Rect2 = one[4]
	if band.has_area() and not band.has_point(world):
		return false
	var name := StringName(one[0] as String)
	var table := AtlasTable.baked()
	var native := Vector2(table.native_size(name))
	var texel := (world - rect.position) / rect.size * native
	if bool(one[2]):
		texel.x = native.x - texel.x
	var region := table.region_rect(name)
	var inside := Vector2i(texel.floor()) - table.part_at(name)
	if inside.x < 0 or inside.y < 0 or inside.x >= region.size.x or inside.y >= region.size.y:
		return false
	return _page(name).get_pixelv(region.position + inside).a > 0.5

## The most any one picture of `him` has of its pixels under a picture of `over` drawn after it: a café's guest or
## a rank's one protester counts as himself.
func _share_covered(him: Array, over: Array) -> float:
	var most := 0.0
	for one: Array in him:
		most = maxf(most, _share_of_one(one, over))
	return most

func _share_of_one(picture: Array, over: Array) -> float:
	if over.is_empty():
		return 0.0
	var box: Rect2 = picture[1]
	var vehicle: Rect2 = over[0][1]
	for one: Array in over:
		vehicle = vehicle.merge(one[1])
	if not box.intersects(vehicle):
		return 0.0
	var mine := 0
	var covered := 0
	var from := box.position.floor()
	for y in int(ceil(box.size.y)):
		for x in int(ceil(box.size.x)):
			var world := from + Vector2(x + 0.5, y + 0.5)
			if not _is_solid(picture, world):
				continue
			mine += 1
			for one: Array in over:
				if float(one[3]) > float(picture[3]) and _is_solid(one, world):
					covered += 1
					break
	return float(covered) / float(mine) if mine > 0 else 0.0
