class_name TutorialRoute
extends RefCounted
## **A tutorial route**, day 1's or day 2's: the doorstep's street (the first block), then the lesson
## streets one after another, ending at the junction on its park's near corner, where she steps off the
## last box onto the first sidewalk cell that touches the park (the end cell), the way she
## is taught to walk on the day whose spec walks the tutorial (`DaySpec.tutorial_walk()`). **A
## route ends where it touches a park**: the street that goes on along the park is not on it, so it is
## no lesson street, the opening shot never travels it and the hints leave it alone. A pure function
## of the run's city map, worked out once per walk (`TutorialWalks`, built in the composition root,
## `main._build_the_city()`) and handed to `City`, which hands the day's on in its `DayStreets`; nothing
## derives it a second time, and a city handed none has none.
##
## **The route is read from the ground the generator laid** (`on()`, `TutorialGround`, one walk
## of it), never searched for: the generator lays both walks' parks, lesson streets, park streets and
## the plain blocks beside them first, keeps lasting barriers off their streets, and asks the finished city
## again whether the ground holds (`reaches_a_second_area()`; `CityGenerator.validation_problems()`), so every
## generated city has both routes and nothing here refuses one. Day 2's route is day 1's as far as day
## 1's park junction and one street on to the second park; it leaves open day 1's park street as well
## as its own (`leaves_open()`), and remembers day 1's park (`reaches_a_second_area()`). A map with no ground (an authored
## scene's recipe city, a hand-built test map) has no route.
##
## The design is `docs/CITY.md`, "The tutorial's ground" and "Sealing the tree". The player asked for
## day 1 sealed off past its first block, both sidewalks of every side street blocked and the street
## open, so that no valid route leaves the tutorial route past the first block (gentle-owl #1253).
## A through-alley with a mouth on a lesson street or a side street's mouth half is walled by the
## seals (`alley_mouths()`).

## The places of a route walked again that day 2's milestones count (`place_at()`): where she stands in
## the park junction's box of the walk before, on its park's ground, in the box at the end of its park
## street where the remembered way overshoots, or on this route's own park's ground.
enum Place {
	NONE,
	REMEMBERED_PARK_JUNCTION,
	REMEMBERED_PARK,
	DEAD_END,
	PARK,
}

## The doorstep's street: the first block, which the route starts in and nothing seals.
var _home: StreetNetwork.Segment
## The lesson streets, in the order she walks them, the first leaving the doorstep's street.
var _streets: Array[StreetNetwork.Segment] = []
## The junctions the route passes, from the one it leaves the doorstep's street at to the far end
## of the last lesson street, the park's near corner: one more than `_streets`.
var _junctions: Array[Vector2i] = []
## The tutorial park: the block that anchors it, and its own calm ground.
var _park_block := Vector2i(-1, -1)
var _park_rect := Rect2i()
## The street that goes on from the last junction along the park, which the route does not run
## down; null for a route laid by hand with none.
var _park_street: StreetNetwork.Segment = null
## The streets off the line the route leaves open besides its park street: day 2's leaves day 1's park
## street open. Each is a street of the route's junctions with a far junction off them.
var _also_open: Array[StreetNetwork.Segment] = []
## The calm ground of the park of the walk walked before, empty for none: day 2's is day 1's park.
var _remembered_park := Rect2i()
## Which lesson stands on which lesson street and the rows the dawn stands on the route
## (`TutorialLessons`): the walk's own, so a route answers only the lessons its walk teaches.
var _layout: TutorialLessons.Layout
## The map the route was laid on, for the questions about what opens onto it.
var _map: CityMap
## The route's units in the order she walks them (`_route_units()`), laid on the first ask.
var _units: Array[_Unit] = []
var _units_laid := false
## The park's edge (`CalmEdge`), worked out on the first ask, and the end cell.
var _edge: CalmEdge = null
var _end_cell := Rect2i()
var _end_cell_known := false
## The two boxes of the remembered way (`_lay_the_places()`), worked out on the first ask.
var _places_known := false
var _park_junction_box := Rect2i()
var _dead_end_box := Rect2i()

## A route laid by hand or by `on()`: the doorstep's street, the lesson streets in order, the
## junctions from the doorstep's street to the far end of the last one, the park, the street
## along the park the route ends beside, or null, the streets it leaves open besides that one, and the
## calm ground of the park walked to the day before, empty for none, and the walk's lessons, none for a
## route laid with none.
func _init(map: CityMap, home: StreetNetwork.Segment, streets: Array[StreetNetwork.Segment],
		junctions: Array[Vector2i], park_block: Vector2i, park_rect: Rect2i,
		park_street: StreetNetwork.Segment = null,
		also_open: Array[StreetNetwork.Segment] = [], remembered_park := Rect2i(),
		layout: TutorialLessons.Layout = null) -> void:
	_map = map
	_home = home
	_streets = streets
	_junctions = junctions
	_park_block = park_block
	_park_rect = park_rect
	_park_street = park_street
	_also_open = also_open
	_remembered_park = remembered_park
	_layout = layout if layout != null else TutorialLessons.Layout.new()

# ---------------------------------------------------------------- questions ---

## The block that anchors the tutorial park, as `CityMap.calm_blocks_now()` names it.
func park_block() -> Vector2i:
	return _park_block

## Whether one of `blocks` lies in the tutorial park: the blocks she settled in, each named by the
## block she stood in (`CityMap.block_at()`), which in a calm zone may be any of its blocks.
func has_its_park_among(blocks: Array[Vector2i]) -> bool:
	for block in blocks:
		if _map.anchor_of(block) == _park_block:
			return true
	return false

## The doorstep's street: the first block, which the route starts in.
func doorstep_street() -> StreetNetwork.Segment:
	return _home

## The junctions the route passes, in the order she walks them: the one it leaves the doorstep's
## street at, then the far end of each lesson street, one more than `lesson_streets()`; the last is
## the junction on the park's near corner, where the route ends.
func junctions() -> Array[Vector2i]:
	return _junctions.duplicate()

## **Which way she faces once the game has walked her out of her door** on days 1 and 2
## (`DoorStepOut`), standing on `doorstep`: along the doorstep's street toward the junction where the
## route leaves it, as a step along the street's axis. The camera leads where she faces, so the first
## picture of play shows the street the route takes rather than the front of her own building.
func facing_from(doorstep: Vector2) -> Vector2:
	var junction := _map.tile_rect_to_world(_box(_junctions[0])).get_center()
	if _home.horizontal:
		return Vector2.RIGHT if junction.x > doorstep.x else Vector2.LEFT
	return Vector2.DOWN if junction.y > doorstep.y else Vector2.UP

## The lesson streets, in the order she walks them, the first leaving the doorstep's street at
## the junction the route leaves it by.
func lesson_streets() -> Array[StreetNetwork.Segment]:
	return _streets.duplicate()

## The ground no other branch of the day's tree may use: the lesson streets, every junction box
## past the first, every street the route leaves open and its far box, the half of each side street past the first block
## nearest the route (its mouth, where `SealPlanner` stands its seal), and the tutorial park. So no other branch merges
## into the route past its first block, reaches the park another way, or runs over a side street's
## mouth: a calm area that opens onto a side street is reached along the far half, so the seal at
## the mouth never stands on a branch and never leaves the side street open for one.
func kept_ground() -> Dictionary:
	var found := _ground_past_the_first_block()
	for unit in left_open_units():
		for tile in _map.rect_tiles(unit):
			found[tile] = true
	for tile in _map.rect_tiles(_park_rect):
		found[tile] = true
	for mouth in side_street_mouths():
		var segment: StreetNetwork.Segment = mouth[0]
		for tile in _map.rect_tiles(_mouth_half(segment, bool(mouth[1]))):
			found[tile] = true
	return found

## The half of `segment` nearest its `at_a` end: the ground a seal at that mouth stands on.
static func _mouth_half(segment: StreetNetwork.Segment, at_a: bool) -> Rect2i:
	var rect := segment.tile_rect()
	if segment.horizontal:
		var half := rect.size.x / 2
		return Rect2i(Vector2i(rect.position.x if at_a else rect.end.x - half, rect.position.y),
				Vector2i(half, rect.size.y))
	var tall := rect.size.y / 2
	return Rect2i(Vector2i(rect.position.x, rect.position.y if at_a else rect.end.y - tall),
			Vector2i(rect.size.x, tall))

## The side streets past the first block, each with the end of it that opens onto the route
## (`true` for its `a` end), one entry per mouth: every real street meeting the route at a junction
## past the first, or a street it leaves open at that street's far junction, that is neither a lesson
## street nor a street left open. A side street with both ends on the route has two.
func side_street_mouths() -> Array[Array]:
	var found: Array[Array] = []
	var on_route := {}
	for segment in _streets:
		on_route[segment.key()] = true
	var meeting: Array[Vector2i] = _junctions.slice(1)
	for segment in _streets_left_open():
		on_route[segment.key()] = true
		meeting.append(_far_end(segment))
	for junction in meeting:
		for arm in _map.street_network().at_junction(junction):
			if on_route.has(arm.key()) or not _map.has_street(arm.key()):
				continue
			found.append([arm, arm.a == junction])
	return found

## **The mouths of the route whose seal picture the walk names** (`TutorialLessons.Layout.named_mouths()`),
## as `mouth_key()` of the street and its end to the id of the picture: day 2's is the street straight
## on at the bend, which the loud car accident closes instead of a rolled soft pair. A named mouth is one
## of `side_street_mouths()`; a route on which the street straight on does not exist (a map with no such
## street) names none.
func named_mouths() -> Dictionary:
	var found := {}
	var mouths := side_street_mouths()
	for named in _layout.named_mouths():
		var index := named.junction()
		if index < 1 or index >= _junctions.size():
			continue
		var junction := _junctions[index]
		var straight_on := junction - _junctions[index - 1]
		for mouth in mouths:
			var arm: StreetNetwork.Segment = mouth[0]
			var at_a: bool = mouth[1]
			if (arm.a if at_a else arm.b) == junction \
					and arm.other_end(junction) - junction == straight_on:
				found[TutorialRoute.mouth_key(arm, at_a)] = named.picture()
	return found

## What names one mouth of a side street in `named_mouths()`: the street's key and which of its ends
## opens onto the route (`true` for its `a` end).
static func mouth_key(segment: StreetNetwork.Segment, at_a: bool) -> Vector4i:
	var key := segment.key()
	return Vector4i(key.x, key.y, key.z, 1 if at_a else 0)

## The through-alleys with a mouth on a lesson street, a street left open or a side street's mouth half
## past the first block (the stub between the route's junction box and the side street's seal), each with
## which mouth (`true` for the one at its rect's start), one entry per such mouth.
func alley_mouths() -> Array[Array]:
	var found: Array[Array] = []
	var lesson := {}
	var along: Array[StreetNetwork.Segment] = _streets.duplicate()
	along.append_array(_streets_left_open())
	for segment in along:
		for tile in _map.rect_tiles(segment.tile_rect()):
			lesson[tile] = true
	for mouth in side_street_mouths():
		var segment: StreetNetwork.Segment = mouth[0]
		for tile in _map.rect_tiles(_mouth_half(segment, bool(mouth[1]))):
			lesson[tile] = true
	for rect in _map.alley_lots():
		if _map.tile_at(rect.position) != GameEnums.TileType.ALLEY:
			continue
		var vertical := rect.size.x < rect.size.y
		for at_start: bool in [true, false]:
			var mouth := SealPlanner.alley_mouth_rect(rect, vertical, at_start)
			var outside := mouth.position + (
					(Vector2i.UP if at_start else Vector2i(0, mouth.size.y)) if vertical
					else (Vector2i.LEFT if at_start else Vector2i(mouth.size.x, 0)))
			if lesson.has(outside):
				found.append([rect, at_start])
	return found

## **The units the route runs through past the first block**, as tile rects, which is how
## `Location.part_of()` names a unit: each lesson street's, and the junction box at each end of
## one, the box where the route leaves the doorstep's street included. What day 1's lessons are
## stood among and every other location of is drawn empty (`DawnTutorial`).
func units_past_the_first_block() -> Array[Rect2i]:
	var units: Array[Rect2i] = []
	for segment in _streets:
		units.append(segment.tile_rect())
	for junction in _junctions:
		units.append(_box(junction))
	return units

## **Whether `segment` is a street the route leaves open**: the street that goes on from the last
## junction along its park, which the route ends beside and does not run down, and on day 2 day 1's
## park street, which goes on from day 1's park junction along day 1's park. No seal stands on one
## (`SealPlanner`): a body beside open grass closes nothing, the park street's would stand one or two
## tiles from the end cell, and day 1's park street is where day 2's walk overshoots into the dead end
## at its far junction.
func leaves_open(segment: StreetNetwork.Segment) -> bool:
	for open in _streets_left_open():
		if open.key() == segment.key():
			return true
	return false

## **The units of the streets the route leaves open**, as tile rects: each street and its far junction
## box. None is part of the route, so no lesson stands on one, and each is drawn as bare as the route's
## units (`DawnTutorial`) so its sidewalks stay open and empty. Empty for a route laid with none.
func left_open_units() -> Array[Rect2i]:
	var units: Array[Rect2i] = []
	for segment in _streets_left_open():
		units.append(segment.tile_rect())
		units.append(_box(_far_end(segment)))
	return units

## The park street, where the route has one, then the other streets it leaves open.
func _streets_left_open() -> Array[StreetNetwork.Segment]:
	var found: Array[StreetNetwork.Segment] = []
	if _park_street != null:
		found.append(_park_street)
	found.append_array(_also_open)
	return found

## The end of `segment`, a street the route leaves open, that is not one of the route's junctions.
func _far_end(segment: StreetNetwork.Segment) -> Vector2i:
	return segment.b if _junctions.has(segment.a) else segment.a

func _ground_past_the_first_block() -> Dictionary:
	var found := {}
	for segment in _streets:
		for tile in _map.rect_tiles(segment.tile_rect()):
			found[tile] = true
	for i in range(1, _junctions.size()):
		for tile in _map.rect_tiles(_box(_junctions[i])):
			found[tile] = true
	return found

func _box(junction: Vector2i) -> Rect2i:
	return _map.lattice().box_rect(junction)

# ------------------------------------------------------------------- lessons ---

## Where none is: a junction for a lesson the route is too short to lay.
const NO_JUNCTION := Vector2i(-1, -1)

## **The lesson street `lesson` stands on**, or null for a crossing, for a lesson the route's layout does
## not have (`TutorialLessons.Layout`) or on a route too short for it. The street
## along the park is no lesson street, since a field on it would reach the park she has not used yet,
## which no row may (`UnusedCalmRule`). *Proposed, not asked for:* the street each of day 1's lessons
## takes is the builder's reading of the progression.
func _lesson_street(lesson: TutorialLessons.Lesson) -> StreetNetwork.Segment:
	var index := _index_of(lesson)
	return _streets[index] if index >= 0 else null

## **Whether `tile` is on the street `lesson` stands on** (`_lesson_street()`): what the director
## asks before it sends lesson (3)'s dog walker. False for a crossing, or on a route too short for
## the lesson.
func is_on_lesson(lesson: TutorialLessons.Lesson, tile: Vector2i) -> bool:
	var street := _lesson_street(lesson)
	return street != null and street.tile_rect().has_point(tile)

## **Whether `tile` is on her way to `lesson`'s street or on it**: going to the park, every tile of the
## route from her front step through the street itself (the doorstep's street, each junction box and
## lesson street before it, the junction box she comes onto it by); `homeward`, the street before it
## on that way, the junction box she comes onto it by, and the street itself. Where the director asks
## to send lesson (3)'s dog walkers, which may set off before she turns the corner
## (`way_toward_her_along()`), and on her way out as far back as her front step, so that he is on his
## street and walking into her view before she comes to the junction box, where the crosswalk is.
## False for a crossing, or on a route too short for it.
func is_coming_to_lesson(lesson: TutorialLessons.Lesson, tile: Vector2i,
		homeward := false) -> bool:
	var index := _index_of(lesson)
	if index < 0:
		return false
	if _streets[index].tile_rect().has_point(tile):
		return true
	if not homeward:
		var steps := steps_along(tile)
		return steps >= 0 and steps < _steps_through(_streets[index])
	var box := _box(_junctions[index + 1] if homeward else _junctions[index])
	var before: StreetNetwork.Segment = null
	if homeward:
		before = _streets[index + 1] if index + 1 < _streets.size() else null
	else:
		before = _streets[index - 1] if index > 0 else _home
	return box.has_point(tile) or (before != null and before.tile_rect().has_point(tile))

## **How many steps of her walk are left of `lesson`'s street from `tile`**: the steps along the route from
## `tile` to one past the street's last tile, so the street's length at its first tile and 1 at its last. -1 off the
## route, past the street and where the route has no such street. Where the director asks how near the end of lesson (2)'s
## street she is before it sends lesson (3)'s dog walker: the distance to the corner his street begins at is what
## decides when his thought goes up against hers.
func steps_short_of(lesson: TutorialLessons.Lesson, tile: Vector2i) -> int:
	var index := _index_of(lesson)
	if index < 0:
		return -1
	var steps := steps_along(tile)
	var through := _steps_through(_streets[index])
	return through - steps if steps >= 0 and steps < through else -1

## **The steps count one past `street`'s last tile along the route** (`steps_along()`).
func _steps_through(street: StreetNetwork.Segment) -> int:
	for unit in _route_units():
		if unit.rect() == street.tile_rect():
			return unit.end_steps()
	return 0

## **Whether `tile` is on `lesson`'s street or on the route past it toward the park**: its street,
## the junction box she comes onto it by from home, and every lesson street and junction box after
## it. On her walk home the director holds its route bag here until lesson (3)'s street has sent her
## its dog walker (`EventDirector`). False for a crossing, or on a route too short for it.
func lies_toward_the_park(lesson: TutorialLessons.Lesson, tile: Vector2i) -> bool:
	var index := _index_of(lesson)
	if index < 0:
		return false
	for i in range(index, _streets.size()):
		if _streets[i].tile_rect().has_point(tile):
			return true
	for i in range(index, _junctions.size()):
		if _box(_junctions[i]).has_point(tile):
			return true
	return false

## **The way along the line's sidewalk of `lesson`'s street toward her**, going to the park or
## `homeward`, as two world points down the middle of that sidewalk: the end she has still to come
## to, then the end she comes onto it at. A thing that walks it comes down her sidewalk toward her,
## round the corner she has still to turn, where the line straight on from her has no ground past the
## street's far end (a T, a calm zone, the map's edge). Empty for a crossing, or on a route too short
## for it.
func way_toward_her_along(lesson: TutorialLessons.Lesson,
		homeward := false) -> PackedVector2Array:
	var street := _lesson_street(lesson)
	if street == null:
		return PackedVector2Array()
	var band := _map.tile_rect_to_world(line_sidewalk(street))
	var middle := band.get_center()
	var half := Vector2(band.size.x * 0.5 - Tuning.TILE_SIZE * 0.5, 0.0) if street.horizontal \
			else Vector2(0.0, band.size.y * 0.5 - Tuning.TILE_SIZE * 0.5)
	var from_home := _map.tile_rect_to_world(_box(arrives_at(street))).get_center()
	var one := middle - half
	var other := middle + half
	var near := one if one.distance_squared_to(from_home) < other.distance_squared_to(from_home) \
			else other
	var far := other if near == one else one
	return PackedVector2Array([near, far]) if homeward else PackedVector2Array([far, near])

## **Where lesson (3)'s dog walker's way may be searched from, going to the park**: the middle of the sidewalk
## tile `CORNER_DEPTH_TILES` on from the far end of his way (`way_toward_her_along()`, its first point), along the
## same row, on the far side of the junction corner past that end. Created there he walks onto his street at once,
## so the director may put him on the first point of the way out of her sight even where his drawing at the far end
## is in her view, which a few px of her place across her sidewalk are enough to bring about. `Vector2.INF` for a
## crossing, a route too short for the lesson, and ground there that is not sidewalk. **Answered by the route, not a
## constant in the director**: the corner's depth is a fact of the route's ground, and a number in the director
## would restate the city's geometry and go stale in silence.
func the_ground_his_way_may_be_searched_from(lesson: TutorialLessons.Lesson) -> Vector2:
	var way := way_toward_her_along(lesson)
	if way.size() < 2:
		return Vector2.INF
	var outward := way[1].direction_to(way[0])
	var along_y := absf(outward.y) > absf(outward.x)
	var past := way[0] + outward * absf(_map.grid().span_from(way[0], along_y, CORNER_DEPTH_TILES))
	if _map.tile_at(_map.world_to_tile(past)) != GameEnums.TileType.SIDEWALK:
		return Vector2.INF
	return past

## How deep the junction corner is past the end of a lesson street, in tiles: the two tiles the line's sidewalk
## goes on round the corner before the street across the junction begins. **Two because that is the sidewalk the
## line has there**: a street is two tiles of sidewalk either side of its road, so a point two tiles on is the
## farthest that is still the line's sidewalk, and the first point of the search is the last ground a walker can be
## created on. Two tiles is a sidewalk, 72 px across a street running across and 80 across one running up, eighteen
## or twenty steps of `EventDirector.LESSON_WALKER_SEARCH_STEP` (4 px), so with her in the middle of her sidewalk the
## search lands on the same pixel as one from the far end.
const CORNER_DEPTH_TILES := 2

## **The sidewalk she walks along `segment`**, a lesson street: the band of its tile rect
## (`StreetLattice.sidewalk_bands()`) the line keeps to, which the day's tree walks
## (`line_ground()`). An empty rect for a street the route does not run down.
func line_sidewalk(segment: StreetNetwork.Segment) -> Rect2i:
	var index := _streets.find(segment)
	if index < 0:
		return Rect2i()
	return _map.lattice().sidewalk_bands(segment.tile_rect(), segment.horizontal)[_line()[index]]

## **The sidewalk across the carriageway from the line on `segment`**, a lesson street: where the
## market stall stands, and the one the delivery van shuts. An empty rect for a street the route
## does not run down.
func far_sidewalk(segment: StreetNetwork.Segment) -> Rect2i:
	var index := _streets.find(segment)
	if index < 0:
		return Rect2i()
	return _map.lattice().sidewalk_bands(segment.tile_rect(), segment.horizontal)[1 - _line()[index]]

## **The rows the dawn stands on this route**, in the order it stands them (`TutorialLessons.Layout.slots()`):
## day 1's three, day 2's two.
func lesson_slots() -> Array[TutorialLessons.Slot]:
	return _layout.slots()

## **Whether she has walked this route's first streets before**: the route remembers the park of the
## walk walked before it (day 2's remembers day 1's), so she is heading for a park she knows and the
## way-to-park bubble does not spend its show at the start (`WayToParkWatcher`).
func is_walked_again() -> bool:
	return _remembered_park.has_area()

## **The calm ground of the park of the walk walked before**, as a tile rect, empty for none: day 2's
## is day 1's park, which the day's dawn spoils (`DawnSpoilers`) and the line passes the corner of.
func remembered_park() -> Rect2i:
	return _remembered_park

## **The tiles of the junction box the route passes at the remembered park's corner**: the park
## junction, where day 1's route ended and day 2's line goes on across, the place she is to see the
## remembered park from (`DawnContext.seen_from()`). Empty for a route with no remembered park, or
## whose junctions none touches it.
func remembered_park_junction() -> Array[Vector2i]:
	_lay_the_places()
	var none: Array[Vector2i] = []
	return _map.rect_tiles(_park_junction_box) if _park_junction_box.has_area() else none

## The junction the route passes at the remembered park's corner, `NO_JUNCTION` for none: the one
## reading of it, for `remembered_park_junction()`, `place_at()` and the dead end.
func _remembered_park_junction() -> Vector2i:
	if not _remembered_park.has_area():
		return NO_JUNCTION
	for i in range(1, _junctions.size()):
		if _touches_the_remembered_park(_junctions[i]):
			return _junctions[i]
	return NO_JUNCTION

## Works out, once, the two boxes of the remembered way: the remembered park's junction and the dead
## end, the far junction of the street the route leaves open that goes on from that junction along the
## remembered park. Both stay empty for a route that remembers no park.
func _lay_the_places() -> void:
	if _places_known:
		return
	_places_known = true
	var junction := _remembered_park_junction()
	if junction == NO_JUNCTION:
		return
	_park_junction_box = _box(junction)
	for street in _also_open:
		if street.a == junction or street.b == junction:
			_dead_end_box = _box(street.other_end(junction))
			return

## Whether the box of `junction` touches the remembered park grown by a street's width: the one reading
## of which junction is the park's, for `remembered_park_junction()` and `_far_from_the_remembered_park()`.
func _touches_the_remembered_park(junction: Vector2i) -> bool:
	return _map.lattice().with_the_streets_round(_remembered_park).intersects(_box(junction))

## **The ground past the crossing with no cars**, as tile rects: the sidewalk the line leaves lesson
## (4)'s junction on (`line_sidewalk()` of its street), every lesson street after it, and every
## junction box past that junction, lesson (5)'s at the street's far end first. The sidewalk she
## arrives toward, which the van shuts just past the box, is not on it, nor is the street's
## carriageway: she has not crossed yet. It is where the car-free start lets the cars in
## (`CarFreeStart`), so the lesson and the release read one answer. Empty on a route too short for
## lesson (4).
func ground_past_the_crossing_with_no_cars() -> Array[Rect2i]:
	var rects: Array[Rect2i] = []
	var index := _index_of(TutorialLessons.Lesson.CROSSING_WITH_NO_CARS)
	if index < 0:
		return rects
	rects.append(line_sidewalk(_streets[index]))
	for i in range(index + 1, _streets.size()):
		rects.append(_streets[i].tile_rect())
	for i in range(index + 1, _junctions.size()):
		rects.append(_box(_junctions[i]))
	return rects

## **The ground no row drawn after the lessons may be loud on**, as tile rects: the street lesson
## (3) is met on (both sidewalks and the carriageway) and the junction box at each end. The director
## sends a dog walker toward her down that street going to the park and again going home, and his
## thought sends her across it, so the far sidewalk and the box she crosses in are where she
## lands, from either end. Empty for a route whose layout has no lesson (3), the second walk's, and
## on a route too short for it. *Proposed, not asked for:* which ground is quiet is the design's
## reading of gentle-owl #1253, and whether it is the whole route past the first block is the
## player's question on the board (gentle-badger-whole-route): that ground is
## `units_past_the_first_block()` returned here and nothing else changed.
func quiet_ground() -> Array[Rect2i]:
	var rects: Array[Rect2i] = []
	var index := _index_of(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM)
	if index < 0:
		return rects
	rects.append(_streets[index].tile_rect())
	rects.append(_box(_junctions[index]))
	rects.append(_box(_junctions[index + 1]))
	return rects

## **The junction where she comes onto `segment`**, a lesson street: its end nearer the doorstep
## along the route. `NO_JUNCTION` for a street the route does not run down.
func arrives_at(segment: StreetNetwork.Segment) -> Vector2i:
	var index := _streets.find(segment)
	return _junctions[index] if index >= 0 else NO_JUNCTION

## **Whether `tile` is on the route**: her front step, the doorstep's street, a lesson street, either of its
## sidewalks or its carriageway, or one of the junction boxes along it. The director asks it on
## each of her steps on day 1, so it reads the rects rather than building the route's tiles.
func runs_over(tile: Vector2i) -> bool:
	return steps_along(tile) >= 0

## **How far along the route a tile is**, in steps, or -1 off the route (so `steps_along(tile) >= 0`
## is `runs_over(tile)`). The steps count tiles along each street's own axis from the end of the
## doorstep's street away from the route's first junction, on to the junction box on the park's
## corner. **The same for every tile across a street** (both sidewalks and the carriageway of one
## row) **and for every tile of one junction box**, which is one step, and so is the end cell: a
## lateral move or a turn in a box does not change it. What the wrong-way bubble reads to know she
## walks the route backwards (`BackToRouteWatcher`). Asked every tick, so it reads the units' rects
## and builds no tile set.
func steps_along(tile: Vector2i) -> int:
	for unit in _route_units():
		if unit.has_tile(tile):
			return unit.steps_at(tile)
	return -1

## **The step along the route toward the park from `tile`**, as a unit step on the screen: along
## the doorstep's street toward the first junction, along a lesson street toward its far junction,
## and in a junction box along the route's next street. Zero in the last box, in the end cell and off
## the route. It is the route's own open ground, so the step can be walked.
func way_on(tile: Vector2i) -> Vector2i:
	for unit in _route_units():
		if unit.has_tile(tile):
			return unit.step()
	return Vector2i.ZERO

## **The step toward the park from `tile`**, as a unit step on the screen: `way_on()` wherever it has one, and
## where it has none, the route's last two stretches as they are laid. **In the last box, per tile**: where her tile
## lies in the end cell's span along the box's edge, the step out to the cell; where it does not, the step across
## the box toward that span, which is what the route's line does from there (it crosses the carriageway beside the
## end corner, `_end_corner()`, to the cell). From the end cell the step into the park. Each outward step is one
## only where the two rects share an edge (`_step_across()`), so it is ground she can walk and every step is on the
## route; where the park's way in lies across the last street, or the cell is not beside the box, there is none and a
## sign that names a way names no way (an arrow is true or it is not there). Zero off the route and in the park. A
## method beside `way_on()` and not `way_on()` itself, since the route's line (`RouteLine`) reads `way_on()` and takes
## no corner in the last box.
func way_to_park(tile: Vector2i) -> Vector2i:
	var step := way_on(tile)
	if step != Vector2i.ZERO or _junctions.is_empty():
		return step
	var end := _the_end_cell()
	if not end.has_area():
		return Vector2i.ZERO
	if end.has_point(tile):
		return _step_across(_park_rect, end)
	var box := _box(_junctions[_junctions.size() - 1])
	if not box.has_point(tile):
		return Vector2i.ZERO
	var out := _step_across(end, box)
	if out == Vector2i.ZERO:
		return Vector2i.ZERO
	if out.y != 0:
		return out if tile.x >= end.position.x and tile.x < end.end.x \
				else (Vector2i.RIGHT if tile.x < end.position.x else Vector2i.LEFT)
	return out if tile.y >= end.position.y and tile.y < end.end.y \
			else (Vector2i.DOWN if tile.y < end.position.y else Vector2i.UP)

## The screen step from `from` to the rect `to` when the two share an edge (they touch along it, and their
## spans overlap on the other axis); zero otherwise.
static func _step_across(to: Rect2i, from: Rect2i) -> Vector2i:
	var along_x := to.position.x < from.end.x and from.position.x < to.end.x
	var along_y := to.position.y < from.end.y and from.position.y < to.end.y
	if along_x and to.position.y == from.end.y:
		return Vector2i.DOWN
	if along_x and to.end.y == from.position.y:
		return Vector2i.UP
	if along_y and to.position.x == from.end.x:
		return Vector2i.RIGHT
	if along_y and to.end.x == from.position.x:
		return Vector2i.LEFT
	return Vector2i.ZERO

## **Every tile the route runs over**, as a set of tiles: exactly the tiles `runs_over()` answers.
func ground() -> Dictionary:
	var found := {}
	for unit in _route_units():
		for tile in _map.rect_tiles(unit.rect()):
			found[tile] = true
	return found

## **Whether `tile` is beside the tutorial park**: the park's own ground grown by one street's
## width on every side (the park, the four streets round it and their four junction boxes), or
## ground that touches it (`touches_its_park()`). Nothing she does there is the way away from the
## park, which is in sight and a step off.
func is_beside_its_park(tile: Vector2i) -> bool:
	return _map.lattice().with_the_streets_round(_park_rect).has_point(tile) or touches_its_park(tile)

## **The route as units in the order she walks them**, laid once on the first ask: her front step
## (the notch between the doorstep and her door, `CityMap.home_tile_rect()`: where she starts, a step
## before the route's first street and the same count, so standing on it is neither wrong nor ahead),
## the doorstep's street, then each junction box and the lesson street leaving it in turn, the last box, and the end
## cell. The one place the route's ground is said, so `runs_over()`, `steps_along()`, `way_on()` and
## `ground()` agree and a change to where the route ends is a change here.
func _route_units() -> Array[_Unit]:
	if _units_laid:
		return _units
	_units_laid = true
	if _home == null or _junctions.is_empty():
		return _units
	var front_step := _map.home_tile_rect()
	if front_step.has_area():
		_units.append(_Unit.new(front_step, _step_toward(_home.tile_rect(), front_step), 0, false))
	var into_the_route := _junctions[0] - _home.other_end(_junctions[0])
	var home := _Unit.new(_home.tile_rect(), into_the_route, 0, true)
	_units.append(home)
	var next := home.end_steps()
	for i in _junctions.size():
		var leaving := Vector2i.ZERO
		if i < _streets.size():
			leaving = _streets[i].other_end(_junctions[i]) - _junctions[i]
		var box := _Unit.new(_box(_junctions[i]), leaving, next, false)
		_units.append(box)
		next = box.end_steps()
		if i < _streets.size():
			var street := _Unit.new(_streets[i].tile_rect(), leaving, next, true)
			_units.append(street)
			next = street.end_steps()
	var end := _the_end_cell()
	if end.has_area():
		_units.append(_Unit.new(end, Vector2i.ZERO, next, false))
	return _units

## The screen step from `from` to the rect `to` beside it: the way off her front step onto the street.
static func _step_toward(to: Rect2i, from: Rect2i) -> Vector2i:
	if to.position.y >= from.end.y:
		return Vector2i.DOWN
	if to.end.y <= from.position.y:
		return Vector2i.UP
	return Vector2i.RIGHT if to.position.x >= from.end.x else Vector2i.LEFT

## One stretch of the route: a tile rect, the step along it toward the park, and the steps count at
## its first tile. A street counts a step a tile along its axis; a junction box and the end cell
## count one step in all.
class _Unit extends RefCounted:
	var _rect: Rect2i
	var _step: Vector2i
	var _start: int
	var _is_street: bool

	func _init(rect: Rect2i, step: Vector2i, start: int, is_street: bool) -> void:
		_rect = rect
		_step = step
		_start = start
		_is_street = is_street

	func rect() -> Rect2i:
		return _rect

	func step() -> Vector2i:
		return _step

	func has_tile(tile: Vector2i) -> bool:
		return _rect.has_point(tile)

	## The steps count of `tile`, a tile of this unit.
	func steps_at(tile: Vector2i) -> int:
		if not _is_street:
			return _start
		if _step.x != 0:
			return _start + (tile.x - _rect.position.x if _step.x > 0 else _rect.end.x - 1 - tile.x)
		return _start + (tile.y - _rect.position.y if _step.y > 0 else _rect.end.y - 1 - tile.y)

	## The steps count the next unit starts at: one past this unit's last tile.
	func end_steps() -> int:
		if not _is_street:
			return _start + 1
		return _start + (_rect.size.x if _step.x != 0 else _rect.size.y)

## **Whether `tile` is in the tutorial park**: its own ground.
func has_in_its_park(tile: Vector2i) -> bool:
	return _park_rect.has_point(tile) and Tile.is_calm(_map.tile_at(tile))

## **The line she is meant to walk, as ground**: the sidewalk she walks along each lesson street
## (`line_sidewalk()`), every junction box the route passes and the end cell, the one cell of the
## park's edge it ends on. The day's tree grows the park's branch on this alone (`RouteTree`), so the
## sidewalk the tree walks, which the day's rules keep free of bodies (`RouteSidewalkRule`), is the
## line's, and the far sidewalk is where a lesson's row may stand.
func line_ground() -> Dictionary:
	var found := {}
	for segment in _streets:
		for tile in _map.rect_tiles(line_sidewalk(segment)):
			found[tile] = true
	for junction in _junctions:
		for tile in _map.rect_tiles(_box(junction)):
			found[tile] = true
	for tile in _map.rect_tiles(_the_end_cell()):
		found[tile] = true
	return found

## **The corners of the junction boxes the line's sidewalks end at**, as a set of tiles: in each box the route
## passes, the square of sidewalk where the sidewalk she comes by ends and the one where the sidewalk she
## leaves by begins, the first box's from her own front door's sidewalk and the last box's to the end cell.
## The rest of a box `line_ground()` holds whole is ground the line has no business on. No lamp of a
## crossing stands at one (`StreetFixturePlan`). **Where the line crosses a box corner to corner** the other
## two corners are not in the set and one of them may hold the lamp, which she passes.
func corners_of_the_line() -> Dictionary:
	var found := {}
	for i in _junctions.size():
		var junction := _junctions[i]
		var corners: Array[Vector2i] = []
		if i == 0:
			corners.append(_corner(_home, _side_of_the_door(), junction))
		elif i <= _streets.size():
			corners.append(_corner(_streets[i - 1], _line()[i - 1], junction))
		if i < _streets.size():
			corners.append(_corner(_streets[i], _line()[i], junction))
		elif _end_corner().x >= 0:
			corners.append(_end_corner())
		for corner in corners:
			for tile in _map.rect_tiles(_map.lattice().corner_rect(junction, corner)):
				found[tile] = true
	return found

## The side of the doorstep's street her front door is on, as an index into
## `StreetLattice.sidewalk_bands()`.
func _side_of_the_door() -> int:
	var door := Vector2(_map.home_tile_rect().get_center())
	var street := Vector2(_home.tile_rect().get_center())
	return 0 if (door.y < street.y if _home.horizontal else door.x < street.x) else 1

## **Which place of the route `tile` is in**, for the milestones the page counts of a day walked again
## (`Place`): the route's own park's ground, then the remembered park's ground, the box at the far end
## of that park's street, where the remembered way overshoots, and the box of the junction where the
## walk before arrived at its park, which the way on starts in. `Place.NONE` for any other tile, and
## for a route that remembers no park, whose only place is its own park.
func place_at(tile: Vector2i) -> Place:
	_lay_the_places()
	if has_in_its_park(tile):
		return Place.PARK
	if _remembered_park.has_point(tile) and Tile.is_calm(_map.tile_at(tile)):
		return Place.REMEMBERED_PARK
	if _park_junction_box.has_point(tile):
		return Place.REMEMBERED_PARK_JUNCTION
	if _dead_end_box.has_point(tile):
		return Place.DEAD_END
	return Place.NONE

## **Where the route touches the park**: the end cell, as a tile rect, the first sidewalk cell of the
## park street beside the last junction's box that touches the park (`CalmEdge`), where she steps
## off toward the grass. The first such cell beside the box where the route has no park street. Empty
## where the park does not touch that junction.
func _the_end_cell() -> Rect2i:
	if not _end_cell_known:
		_end_cell = _find_the_end_cell()
		_end_cell_known = true
	return _end_cell

## **Whether `tile` is on ground that touches the tutorial park**: either lane of a sidewalk along
## it (`CalmEdge.touches()`, cell grain). She has not left the way to the park there, which the
## back-to-the-route bubble and the director's hold read.
func touches_its_park(tile: Vector2i) -> bool:
	return _park_edge() != null and _park_edge().touches(tile)

func _park_edge() -> CalmEdge:
	if _edge == null and _map != null and _park_rect.has_area():
		_edge = CalmEdge.of(_map, _park_rect)
	return _edge

func _find_the_end_cell() -> Rect2i:
	var edge := _park_edge()
	if edge == null or _junctions.is_empty():
		return Rect2i()
	for cell in edge.end_cells_at(_junctions[_junctions.size() - 1]):
		var rect := _map.route_cells().rect_of(cell)
		if _park_street == null or _park_street.tile_rect().encloses(rect):
			return rect
	return Rect2i()

## The index into `_streets` of the street `lesson` stands on, per the route's layout; -1 for a crossing,
## which is a junction, for a lesson the layout does not have, or on a route too short for it.
func _index_of(lesson: TutorialLessons.Lesson) -> int:
	var index := _layout.street_of(lesson)
	return index if index < _streets.size() else -1

## The side of each lesson street the line keeps to, in `_streets`' order, as an index into
## `StreetLattice.sidewalk_bands()` of the street's rect: laid on the first ask (`_lay_the_line()`).
var _sides: Array[int] = []

func _line() -> Array[int]:
	if _sides.size() != _streets.size():
		_sides = _lay_the_line()
	return _sides

## **The line, chosen among every choice of sides**, the route's few streets making that a few
## dozen: at the last junction the fewest carriageways crossed from the last street's sidewalk to
## the end cell's corner, where the tree's branch reaches the park; for a route with a remembered
## park, on the street that arrives at a junction beside that park the sidewalk away from it, so she
## walks past its corner on the far side (`_far_from_the_remembered_park()`); where the layout has
## lesson (4), a change of side across its street at its junction, so the sidewalk she arrives toward
## is the one the van shuts (lesson (8)'s street the same, its crew's van); a carriageway crossed at lesson (5)'s junction where any line crosses
## one there; and, of the rest, the fewest crossings before lesson (4), where crossing is not yet
## taught, then the fewest in all.
func _lay_the_line() -> Array[int]:
	var count := _streets.size()
	var best: Array[int] = []
	if count == 0:
		return best
	var end := _end_corner()
	var last := _junctions[count]
	var crossing := _index_of(TutorialLessons.Lesson.CROSSING_WITH_NO_CARS)
	var in_traffic := _index_of(TutorialLessons.Lesson.CROSSING_IN_TRAFFIC)
	var far: Array[int] = []
	for i in count:
		far.append(_far_from_the_remembered_park(i))
	var best_cost := INF
	for bits in 1 << count:
		var sides: Array[int] = []
		for i in count:
			sides.append((bits >> i) & 1)
		var cost := _cost_of(sides, crossing, in_traffic)
		for i in count:
			if far[i] >= 0 and sides[i] != far[i]:
				cost += NEAR_SIDE_COST
		if end.x >= 0:
			cost += _crossings(last, _corner(_streets[count - 1], sides[count - 1], last), end)
		if cost < best_cost:
			best_cost = cost
			best = sides
	if best.is_empty():
		best.resize(count)
		best.fill(0)
	return best

## What walking on the sidewalk of a street beside the remembered park nearest it costs in
## `_lay_the_line()`: more than any number of carriageways a line crosses, so the far side wins
## wherever it can be walked.
const NEAR_SIDE_COST := 10000.0

## The side (as an index into `StreetLattice.sidewalk_bands()`) of lesson street `index` away from the
## remembered park where that street arrives at a junction beside the park, else -1: a route with no
## remembered park, and every street that does not arrive at a corner of it, has no side to keep.
func _far_from_the_remembered_park(index: int) -> int:
	if not _remembered_park.has_area():
		return -1
	if not _touches_the_remembered_park(_junctions[index + 1]):
		return -1
	var street := _streets[index]
	var park_at := Vector2(_remembered_park.get_center())
	var street_at := Vector2(street.tile_rect().get_center())
	var near := (0 if park_at.y < street_at.y else 1) if street.horizontal \
			else (0 if park_at.x < street_at.x else 1)
	return 1 - near

## What a choice of `sides` costs (`_lay_the_line()`): `INF` where it does not cross lesson
## (4)'s street at `crossing`'s junction, or lesson (8)'s at `in_traffic`'s, each -1 where the layout
## has no such lesson. Only (4) is taught before it is practised, so only it shapes the costs about it.
func _cost_of(sides: Array[int], crossing: int, in_traffic: int) -> float:
	var cost := 0.0
	for i in sides.size():
		var junction := _junctions[i]
		var leaving := _corner(_streets[i], sides[i], junction)
		var crossed := 0
		if i == 0:
			crossed = mini(_crossings(junction, _corner(_home, 0, junction), leaving),
					_crossings(junction, _corner(_home, 1, junction), leaving))
		else:
			var arriving := _corner(_streets[i - 1], sides[i - 1], junction)
			crossed = _crossings(junction, arriving, leaving)
			if (i == crossing or i == in_traffic) and _across(_streets[i], arriving) == sides[i]:
				return INF
		if crossing >= 0 and i < crossing:
			cost += 10.0 * crossed
		elif crossing >= 0 and i == crossing + 1 and crossed == 0:
			cost += 1000.0
		else:
			cost += crossed
	return cost

## The corner of `junction`'s box where side `side` of `segment`, a street meeting there,
## meets it: `Vector2i(0 west or 1 east, 0 north or 1 south)`.
static func _corner(segment: StreetNetwork.Segment, side: int, junction: Vector2i) -> Vector2i:
	var other := segment.other_end(junction)
	if segment.horizontal:
		return Vector2i(0 if other.x < junction.x else 1, side)
	return Vector2i(side, 0 if other.y < junction.y else 1)

## The side of `segment` a corner of a box it meets is on, across the street.
static func _across(segment: StreetNetwork.Segment, corner: Vector2i) -> int:
	return corner.y if segment.horizontal else corner.x

## How many carriageways she crosses going round `junction`'s box from corner `from` to corner
## `to`, the fewer way round: one for each arm between them that is a street the city has
## (`CityMap.has_street()`), the pavement left of one it does not have crossed for nothing.
func _crossings(junction: Vector2i, from: Vector2i, to: Vector2i) -> int:
	if from == to:
		return 0
	if from.y == to.y:
		return _arm(junction, Vector2i(0, -1 if from.y == 0 else 1))
	if from.x == to.x:
		return _arm(junction, Vector2i(-1 if from.x == 0 else 1, 0))
	var by_row := _crossings(junction, from, Vector2i(to.x, from.y)) \
			+ _crossings(junction, Vector2i(to.x, from.y), to)
	var by_column := _crossings(junction, from, Vector2i(from.x, to.y)) \
			+ _crossings(junction, Vector2i(from.x, to.y), to)
	return mini(by_row, by_column)

## One where the street leaving `junction` toward `direction` is one the city has, else none.
func _arm(junction: Vector2i, direction: Vector2i) -> int:
	for segment in _map.street_network().at_junction(junction):
		if segment.other_end(junction) - junction == direction:
			return 1 if _map.has_street(segment.key()) else 0
	return 0

## The corner of the last junction's box the end cell is at, as `_corner()` names a corner; `(-1, -1)`
## where the park does not touch the box.
func _end_corner() -> Vector2i:
	var cell := _the_end_cell()
	if not cell.has_area():
		return Vector2i(-1, -1)
	var middle := _map.lattice().box_middle(_junctions[_junctions.size() - 1])
	return Vector2i(0 if cell.position.x < middle.x else 1, 0 if cell.position.y < middle.y else 1)

# ----------------------------------------------------------------- the laid one ---

## **One walk's tutorial route as the generator laid it** (`CityMap.tutorial_ground()`): the
## doorstep's street, the walk's lesson streets, the park it names and the street along it, and for a
## walk that starts with another's streets (day 2's) that walk's park street, left open, and its park,
## remembered. Null for no walk, and where the walk does not stand on the map (a street gone, a park
## missing). The generator lays the ground from the home block its home notch is carved in, so the
## first junction is always an end of the doorstep's street. `layout` is the walk's lessons
## (`TutorialLessons.layout_for()`); the generator's own check of the laid ground hands none, since it
## asks nothing of a lesson.
static func on(map: CityMap, walk: TutorialGround.Walk,
		layout: TutorialLessons.Layout = null) -> TutorialRoute:
	var home := ClosurePlanner.home_street(map)
	if walk == null or not home:
		return null
	var streets: Array[StreetNetwork.Segment] = []
	for key in walk.lesson_street_keys():
		var segment := TutorialRoute._street_of(map, key)
		if not segment:
			return null
		streets.append(segment)
	var park_street := TutorialRoute._street_of(map, walk.park_street_key())
	if not park_street:
		return null
	var also_open: Array[StreetNetwork.Segment] = []
	var remembered := Rect2i()
	var before := walk.walked_before()
	if before != null:
		var spur := TutorialRoute._street_of(map, before.park_street_key())
		var earlier := TutorialRoute._calm_area_of(map, before.park_block())
		if not spur or not earlier:
			return null
		also_open.append(spur)
		remembered = earlier.rect
	var park := TutorialRoute._calm_area_of(map, walk.park_block())
	if not park:
		return null
	return TutorialRoute.new(map, home, streets, walk.junctions(), park.block, park.rect,
			park_street, also_open, remembered, layout)

## The street with `key` where the city has it, else null.
static func _street_of(map: CityMap, key: Vector3i) -> StreetNetwork.Segment:
	var segment := map.street_network().by_key(key)
	return segment if segment and map.has_street(key) else null

## The calm area `block` anchors, else null.
static func _calm_area_of(map: CityMap, block: Vector2i) -> ClosurePlanner.CalmArea:
	for area in ClosurePlanner.calm_areas(map):
		if area.block == block:
			return area
	return null

## Whether a calm area other than the park is reachable from the doorstep's street and its two
## junction boxes with the route's kept ground out, the carriageway crossed only in a junction box
## and the main road walked only across: the ground the day's other branches grow on. The park walked
## to the day before (`_remembered_park`) is taken as closed and not counted, since on the day this
## route is walked it is spoiled and off the tree.
func reaches_a_second_area() -> bool:
	var areas := ClosurePlanner.calm_areas(_map)
	var area_of := {}
	var park := -1
	for index in areas.size():
		if areas[index].block == _park_block:
			park = index
		for tile in _map.rect_tiles(areas[index].rect):
			if Tile.is_calm(_map.tile_at(tile)):
				area_of[tile] = index
	var blocked := kept_ground()
	for tile in _map.rect_tiles(_remembered_park):
		blocked[tile] = true
	var sources := _map.rect_tiles(_home.tile_rect())
	for junction: Vector2i in [_home.a, _home.b]:
		sources.append_array(_map.rect_tiles(_box(junction)))
	var seen := {}
	var queue: Array[Vector2i] = []
	for tile in sources:
		if _map.is_walkable(tile) and not blocked.has(tile):
			seen[tile] = true
			queue.append(tile)
	var main := _map.main_road_corridor()
	var head := 0
	while head < queue.size():
		var tile := queue[head]
		head += 1
		if area_of.has(tile) and int(area_of[tile]) != park:
			return true
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = tile + offset
			if seen.has(next) or blocked.has(next) or not _map.in_bounds(next) \
					or not _map.is_walkable(next):
				continue
			if _map.lattice().junction_at(next) == Vector2i(-1, -1):
				if Tile.is_road(_map.tile_at(next)):
					continue
				if main >= 0 and _map.street_kind_at(true, next) == GameEnums.StreetKind.MAIN:
					continue
			seen[next] = true
			queue.append(next)
	return false

## Whether `segment` is a precinct, read at its middle: the question the seals' pictures are offered
## on (`SealPlanner`).
static func is_a_precinct(map: CityMap, segment: StreetNetwork.Segment) -> bool:
	var rect := segment.tile_rect()
	var along: int = rect.get_center().x if segment.horizontal else rect.get_center().y
	var index: int = segment.a.y if segment.horizontal else segment.a.x
	return map.street_kind(not segment.horizontal, index, along) == GameEnums.StreetKind.PEDESTRIAN
