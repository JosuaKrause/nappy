class_name DawnTutorial
extends DawnPhase
## **The lessons, stood on the tutorial route at dawn** (`TutorialRoute`, handed in on the day
## whose spec walks one, `DawnContext.tutorial_route()`), the rows its walk's table names
## (`TutorialRoute.lesson_slots()`, `TutorialLessons`; `_tiles_for()` reads each slot's tiles). Day 1's: the market stall on the sidewalk across
## from the line for (2), a noise she can pass wide; the delivery van shutting the line's sidewalk just
## past the box where the line crosses for (4); the yeller pacing the line's sidewalk for (6), the
## last street before the park. (3)'s dog walker is sent toward her by the director, never placed
## (`EventDirector`), and (5) is the crossing where the cars start, the far end of (4)'s street,
## where the line crosses a carriageway again (`TutorialRoute`). The second walk's table is empty:
## nothing is placed on its route, and every one of its locations is drawn empty all the same.
##
## **The yeller's slot starts at the junction she comes onto his street at**, lesson (5)'s crossing
## with cars, so wherever he stands his beat reaches that crossing and she meets the two lessons on
## one spot, where the player made timing him a lesson of his own after it *(gentle-owl #1253)*.
## Kept off that junction, his beat leaves his sidewalk only at the far junction, where his field
## reaches the park she has not used (`UnusedCalmRule`), and he stands on almost no day. Which of
## the two to give up is the player's to choose; the record grassy-beaver-golden-puffin counts each
## option measured.
##
## Every other location of the route's units past the first block, its lesson streets and their
## junction boxes, and of the streets it leaves open and their far boxes (the street along its park,
## and on day 2 day 1's park street too), is drawn empty, so nothing else stands between the lessons,
## and every unit off the route draws from its view's bag as on any other day. *(gentle-owl #1253: on day 1 the
## obstacles on the way to the park are placed at dawn, authored to teach one lesson after another,
## and placement off the route happens normally.)*
##
## **Placed outside the bags, and that is the exception made honestly**, as `DawnLesson` makes it
## for the run: everywhere else at dawn the density is the bags', and a lesson that comes only when
## the draw agrees is not a lesson. One day of fourteen, and only on its route.
##
## **Each row is offered through the dawn's own path and judged by the day's rules**
## (`RuledLocationGround.offer_on()`, `StreetInvalidation`), on the row's own ground for the day
## (`RowGround.offers_for()`) along its slot, the tiles in the slot's order: a row no tile of its
## slot takes is not placed and the run log says so, which is the right failure direction. Nothing
## is drawn on a stream, so a retried day 1 replays the same lessons. *Proposed, not asked for:* the
## route's other locations left empty is the orchestrator's reading (gentle-owl #1253), open to the
## player's correction.
##
## **Once the lessons stand, no row drawn after them is loud on the route's quiet ground**
## (`TutorialRoute.quiet_ground()`: the dog walker's street and the junction box at each end,
## `StreetInvalidation.keep_quiet()`), so the player who answers his thought by crossing is not met
## by a leaf blower drawn for a side street beside it, heard on the route with no thought of its
## own. The lessons are judged before it is told, since one may be loud there and must stand all
## the same. Every judge after this phase asks it, a unit's draw during the walk included.
## *Proposed, not asked for:* the ground is the narrowest that mends the entry, a reading of
## gentle-owl #1253 (placement off the route happens normally), which it narrows, open to the
## player's overturn; the whole route is the board's question. Model: no node.

## Overrides DawnPhase.run.
func run(context: DawnContext) -> void:
	var route := context.tutorial_route()
	if route == null:
		return
	var day := context.day()
	var map := context.map()
	var events := context.events()
	var ground := context.ground()
	var locations := context.locations()
	var judged := RuledLocationGround.new(day, context.day_seed(), map, events.standing(),
			context.corridor(), LocationFit.new(day, map, context.builder(), ground),
			context.rules(), ground, true, true)
	for slot in route.lesson_slots():
		var row_id := slot.row_id()
		var def := context.rows().heated(context.rows().by_id(row_id),
				context.heat()).for_day(day)
		var plan := _stand(def, _tiles_for(route, slot), map, ground, locations, judged, events)
		context.note("plan", "day %d's tutorial: %s %s" % [day, row_id,
				("at " + RunTrace.tile(map.world_to_tile(plan.placed_at()))) if plan
				else "has no tile of its slot the day's rules allow"])
	var quiet: Array[Rect2] = []
	for unit in route.quiet_ground():
		quiet.append(map.tile_rect_to_world(unit))
	if not quiet.is_empty():
		context.rules().keep_quiet(quiet)
	var units := {}
	for unit in route.units_past_the_first_block():
		units[unit] = true
	for unit in route.left_open_units():
		units[unit] = true
	for location in locations.open_locations():
		if units.has(location.part_of()):
			locations.record(location, null)

## **The tiles of `slot` on `route`**, in the order they are offered: the tiles of the slot's sidewalk of
## its street (the line's or the far one), nearest the place its offers start from (the middle of the
## sidewalk, or the junction box she comes onto the street by), ties in reading
## order. Empty where the route has no such street.
static func _tiles_for(route: TutorialRoute, slot: TutorialLessons.Slot) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var streets := route.lesson_streets()
	if slot.street() < 0 or slot.street() >= streets.size():
		return tiles
	var street := streets[slot.street()]
	var band := route.line_sidewalk(street) if slot.sidewalk() == TutorialLessons.Sidewalk.LINE \
			else route.far_sidewalk(street)
	var from := Vector2(band.get_center())
	if slot.from() == TutorialLessons.From.ARRIVAL_BOX:
		from = _box_centre(route.arrives_at(street))
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			tiles.append(Vector2i(x, y))
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (Vector2(a) - from).length_squared()
		var db := (Vector2(b) - from).length_squared()
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	return tiles

## The centre of `junction`'s box, in tiles.
static func _box_centre(junction: Vector2i) -> Vector2:
	return Vector2(junction * CityMap.period()) + Vector2.ONE * (Tuning.STREET_WIDTH * 0.5)

## Stands `def` on the first tile of `tiles` that is its ground for the day and that the day's
## rules allow, assigned to the location holding it; answers the plan, or null where none is.
static func _stand(def: EventDef, tiles: Array[Vector2i], map: CityMap, ground: RowGround,
		locations: DayLocations, judged: RuledLocationGround, events: DayEvents) -> EventPlan:
	var own := ground.offers_for(def)
	for tile in tiles:
		if not own.has(tile):
			continue
		var location := locations.holding(tile, map.tile_at(tile))
		if location == null or not location.is_open():
			continue
		var one: Array[Vector2i] = [tile]
		var plan := judged.offer_on(def, location, one, events.placements())
		if plan:
			locations.assign_to(location, plan)
			events.add(plan)
			return plan
	return null
