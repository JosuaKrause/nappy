class_name FireStreets
extends RefCounted
## **The streets a house may burn on today, and the streets kept open so that its engine comes straight along the house's
## own**: picked at dawn, before anything shuts a street, and handed to whatever shuts one *(inbox #2814: "just rig the
## placement so you choose potential burning house locations first and make sure there are 3 consequtive open street
## segments. do that before placing the barriers for the day")*.
##
## **A house may burn on** a street across the screen that the day's routes walk with a building's front beside them, where
## it is one of `IN_A_ROW` streets on one line that all exist and carry cars, the junction boxes between and beside them
## included. Every such street of the routes has its row, so there is one on her way whichever branch she takes.
##
## **Kept open** is every street of such a row. The routes' own are never shut; the others are told to whoever would shut
## them and checked before a barrier is accepted: `ClosurePlanner` closes another street instead, `SealPlanner` seals one with
## a picture that stands on its two sidewalks and leaves the road free, and no row of the day lies on its road
## (`KeptRoadRule`). Of a street's rows the one that keeps the fewest streets off the routes open is taken.
##
## Empty on a day no row burns a front and calls a car to it, and for a caller that keeps none.

## How many streets on end the car needs open: the house's own and two more, on either side of it or one on each. They hold
## the road the engine asks for on one side or the other wherever she sees the fire from (`RoadsToAFront`), which
## `tests/test_fire_streets.gd` holds.
const IN_A_ROW := 3

## The key of a street (`StreetNetwork.Segment.key()`) a house may burn on -> true.
var _burn := {}
## The key of a street kept open -> true.
var _open := {}

## Picks the streets of the day `spec` describes on `map`, repainted for it, off the day's routes `tree` and clear of the
## region wall and its doors (`region`). `rows` says whether anything burns that day. Rolls nothing.
static func plan_day(rows: EventCatalogue, map: CityMap, spec: DaySpec, tree: RouteSource, region: RegionPlan) -> FireStreets:
	var streets := FireStreets.new()
	if not _a_house_burns_on(rows, spec.day_number()):
		return streets
	var refused := {}
	for segment in region.wall_segments():
		refused[segment.key()] = true
	for segment in region.door_segments():
		refused[segment.key()] = true
	var held := {}
	if spec.keeps_the_home_streets_clear():
		for segment in map.street_network().around_blocks(Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
			held[segment.key()] = true
	for segment in tree.streets_on_the_walk():
		if segment.horizontal and not held.has(segment.key()) and _has_a_front_on_the_routes(map, tree, segment):
			streets._keep_a_row_with(map, tree, segment, refused)
	return streets

## Whether a row of `day` burns the front it stands at and calls a car to it.
static func _a_house_burns_on(rows: EventCatalogue, day: int) -> bool:
	return rows.available_on(day).any(func(row: EventDef) -> bool: return row.burns_its_front() and row.calls_in() != "")

## Whether a route walks past a building's front on `segment`.
static func _has_a_front_on_the_routes(map: CityMap, tree: RouteSource, segment: StreetNetwork.Segment) -> bool:
	var rect := segment.tile_rect()
	for x in range(rect.position.x, rect.end.x):
		var tile := Vector2i(x, rect.position.y)
		var behind := tile + Vector2i.UP
		if map.in_bounds(behind) and map.tile_at(behind) == GameEnums.TileType.BUILDING and tree.carries_a_route(tile):
			return true
	return false

## Lets a house burn on `segment` and keeps the row with it open that takes the fewest streets off the routes more than are
## kept already, the one with a street to either side of it first; nothing where there is no row.
func _keep_a_row_with(map: CityMap, tree: RouteSource, segment: StreetNetwork.Segment, refused: Dictionary) -> void:
	var key := segment.key()
	var best: Array[Vector3i] = []
	var fewest := IN_A_ROW + 1
	for before: int in [1, 0, 2]:
		var row: Array[Vector3i] = []
		var more := 0
		for x in range(key.x - before, key.x - before + IN_A_ROW):
			var street := map.street_network().by_key(Vector3i(x, key.y, key.z))
			if street == null or not map.has_street(street.key()) or refused.has(street.key()) \
					or not _carries_cars_from_box_to_box(map, street):
				break
			row.append(street.key())
			more += int(not _open.has(street.key()) and not tree.walks_the_street(street))
		if row.size() == IN_A_ROW and more < fewest:
			fewest = more
			best = row
	if best.is_empty():
		return
	_burn[key] = true
	for street in best:
		_open[street] = true

## Whether the road of `segment` and of both junction boxes at its ends carries cars: a pedestrian street that crosses there
## paves the whole box (`CityMap.is_driveable_at()`), and the engine never drives over paving.
static func _carries_cars_from_box_to_box(map: CityMap, segment: StreetNetwork.Segment) -> bool:
	return not TutorialRoute.is_a_precinct(map, segment) \
			and map.is_driveable_at(false, map.lattice().box_rect(segment.a).get_center()) \
			and map.is_driveable_at(false, map.lattice().box_rect(segment.b).get_center())

## Whether a house may burn on the street `key`.
func may_burn_on(key: Vector3i) -> bool:
	return _burn.has(key)

## Whether the street `key` is kept open today: nothing may shut its road.
func keeps_open(key: Vector3i) -> bool:
	return _open.has(key)

## Whether the day keeps no street open.
func is_empty() -> bool:
	return _open.is_empty()

## How many streets a house may burn on and how many are kept open, as the run log prints them.
func summary_words() -> String:
	return "a house may burn on %d streets, %d kept open for its engine" % [_burn.size(), _open.size()]
