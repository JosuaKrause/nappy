class_name TutorialGround
extends RefCounted
## **Where the tutorial's two walks stand in the city**, worked out before a tile is laid: the
## junctions each walk passes, the park each ends at the corner of, the street along each park and its
## far junction, the blocks kept plain residential round them, and the streets marked so no lasting
## hard barrier is built on them. A pure function of the main road's corridor, the city's seed and the
## home's block, so a test hands it three numbers and no map.
##
## The generator lays it first and every later placement reads it (`CityGenerator`): the inland
## precinct refuses its paving (`paving_kept_off()`), a calm zone, an apartment complex, a big
## building and the power station refuse its blocks (`claims()`), and a dead end refuses its streets
## (`marks()`). Barriers placed at dawn are not kept off: seals, closures, the region wall and the
## catalogue's rows stand on a marked street as on any (inbox #1838 in merry-wombat, first addition).
##
## **The first walk** (day 1's) is one lesson street along the doorstep's corridor, away from the main
## road, one bend at its far end, and three more to the north or the south, the route ending at the
## junction on the park's near corner (the park junction); the street that goes on along the park
## (its park street) is laid and marked but is no lesson street and no part of the route, since a route
## ends where it touches the park. The park is inside the elbow on the park street's home side; the
## seed's hash picks north or south, so four shapes exist, mirror images of each other. The step out of
## the door onto the doorstep's street is not counted as the bend: the doorstep's street runs along the
## home's own block, which no row may stand on. The park is one block, three blocks from the home when
## the run goes north and four when it goes south, the nearest calm ground may be.
##
## **The second walk** (day 2's) is the first walk's streets and then one street more, the leg,
## straight on from the park junction away from the home's column, to a junction whose far corner
## touches the second park, one block two blocks from the first along the same row. Its park street
## is the street straight on from the leg along the second park, as the first walk's park street is
## the street straight on from its last lesson street, so the newly claimed blocks stay off the map's
## outermost ring. The leg runs along neither park, so the walk's last junction is the first junction
## of the second park it reaches (inbox #1954 in cozy-squirrel; inbox #1950 in lilac-koala).
##
## *Proposed, not asked for:* the split, the park's side, the park's size, the plain blocks, and the
## second park's place and street; the player asked for a park that can always be the tutorial's, a
## route of one bend and its streets marked (inbox #1838 in merry-wombat), and for day 2 tutorialized
## too (inbox #1954 in cozy-squirrel).

## Lesson streets along the doorstep's corridor before the bend.
const FIRST_RUN_STREETS := 1
## Lesson streets after the bend, the last ending at the first park's near corner.
const SECOND_RUN_STREETS := 3

## **One walk of the tutorial**: the junctions it passes, its lesson streets, the park it ends at the
## corner of, the street along that park and its far junction, and the walk whose streets it starts
## with. A value the ground builds and nothing else constructs, so the two walks answer the same
## questions and one reader builds either day's route from them (`TutorialRoute.on()`).
class Walk extends RefCounted:
	var _junctions: Array[Vector2i] = []
	var _lesson_keys: Array[Vector3i] = []
	var _park_block := Vector2i.ZERO
	var _park_street_key := Vector3i.ZERO
	var _park_street_far := Vector2i.ZERO
	var _before: Walk = null

	func _init(junctions: Array[Vector2i], park_block: Vector2i, park_street_far: Vector2i,
			before: Walk) -> void:
		_junctions = junctions
		for index in range(1, _junctions.size()):
			_lesson_keys.append(TutorialGround._key_between(_junctions[index - 1], _junctions[index]))
		_park_block = park_block
		_park_street_far = park_street_far
		_park_street_key = TutorialGround._key_between(_junctions[_junctions.size() - 1],
				park_street_far)
		_before = before

	## The junctions the walk passes, in the order she walks them, from the one it leaves the
	## doorstep's street at to the far end of the last lesson street, its park's near corner: one
	## more than there are lesson streets.
	func junctions() -> Array[Vector2i]:
		return _junctions.duplicate()

	## The keys (`StreetNetwork.Segment.key()`) of the lesson streets, in the order she walks them,
	## the first leaving the doorstep's street at `junctions()[0]`.
	func lesson_street_keys() -> Array[Vector3i]:
		return _lesson_keys.duplicate()

	## The block the walk's park is.
	func park_block() -> Vector2i:
		return _park_block

	## The key of the street that goes on from the walk's last junction along its park: no lesson
	## street and no part of the route, but marked and kept plain like the rest of the ground.
	func park_street_key() -> Vector3i:
		return _park_street_key

	## The park street's far junction: the park's far corner on its side, where the three streets
	## that are neither the park street nor the one the walk came by are marked.
	func park_street_far_junction() -> Vector2i:
		return _park_street_far

	## The walk whose streets this one starts with, or null for the first.
	func walked_before() -> Walk:
		return _before

var _first: Walk
var _second: Walk
## Every marked street's key: the lesson streets, the park streets and the side streets meeting a
## walk at a junction past the first or a park street at its far junction.
var _marked := {}
var _marked_in_order: Array[Vector3i] = []
## The blocks kept plain residential, in a fixed order, and the same blocks plus both parks as a set.
var _plain: Array[Vector2i] = []
var _claimed := {}
var _paving: Array[Rect2i] = []

## The tutorial's ground for a city whose main road runs along corridor `main_road`, whose home is
## the block `home` and whose seed is `city_seed`. The first run leaves along the doorstep's corridor
## to the side the main road is not on, and the seed's own hash picks the bend's turn.
static func for_city(main_road: int, city_seed: int, home: Vector2i) -> TutorialGround:
	var east := main_road < home.x + 1
	var south := posmod(hash("tutorial:%d" % city_seed), 2) == 0
	return TutorialGround.new(east, south, home)

func _init(east: bool, south: bool, home: Vector2i) -> void:
	var across := Vector2i(1 if east else -1, 0)
	var turn := Vector2i(0, 1 if south else -1)
	var junctions: Array[Vector2i] = [Vector2i(home.x + 1 if east else home.x, home.y + 1)]
	for _step in FIRST_RUN_STREETS:
		junctions.append(junctions[junctions.size() - 1] + across)
	for _step in SECOND_RUN_STREETS:
		junctions.append(junctions[junctions.size() - 1] + turn)
	var park_junction := junctions[junctions.size() - 1]
	# The first park is the park street's block on its home side: inside the elbow.
	var first_street := _key_between(park_junction, park_junction + turn)
	var first_park := Vector2i(first_street.x - 1 if east else first_street.x, first_street.y)
	_first = Walk.new(junctions, first_park, park_junction + turn, null)
	# The second walk goes one street on across, and its park street one more: the second park is
	# that street's block on the side the long run went, in the first park's row.
	var leg_end := park_junction + across
	var walked: Array[Vector2i] = junctions.duplicate()
	walked.append(leg_end)
	var second_street := _key_between(leg_end, leg_end + across)
	var second_park := Vector2i(second_street.x,
			second_street.y if south else second_street.y - 1)
	_second = Walk.new(walked, second_park, leg_end + across, _first)
	_mark_the_streets()
	_claim_the_blocks()
	_work_out_the_paving()

# ---------------------------------------------------------------- questions ---

## Day 1's walk: four lesson streets to the first park, the walk play hands a route for today.
func first_walk() -> Walk:
	return _first

## Both walks, the first first: day 1's, and day 2's, which is the first walk's streets and the leg
## to the second park.
func walks() -> Array[Walk]:
	var both: Array[Walk] = [_first, _second]
	return both

## The blocks of both parks, the first walk's first.
func park_blocks() -> Array[Vector2i]:
	var both: Array[Vector2i] = [_first.park_block(), _second.park_block()]
	return both

## The blocks kept plain residential: both sides of every marked street but the parks, in a fixed
## order. Neither park is among them.
func plain_blocks() -> Array[Vector2i]:
	return _plain.duplicate()

## Whether `block` is a park's or one of the plain blocks: ground nothing else is laid on.
func claims(block: Vector2i) -> bool:
	return _claimed.has(block)

## Whether the street with this `key` is marked: a lesson street, a park street, or a side street
## meeting a walk at a junction past the first or a park street at its far junction. No lasting hard
## barrier stands on one.
func marks(key: Vector3i) -> bool:
	return _marked.has(key)

## Every marked street's key, in a fixed order.
func marked_streets() -> Array[Vector3i]:
	return _marked_in_order.duplicate()

## The tile rects of the marked streets and of every junction box either walk passes, both park
## streets' far boxes included: the ground an inland precinct's paving may not touch.
func paving_kept_off() -> Array[Rect2i]:
	return _paving.duplicate()

# --------------------------------------------------------------- derivation ---

## Each walk's lesson streets and park street, then every other street meeting a walk at a junction
## past the first or its park street at the far junction.
func _mark_the_streets() -> void:
	# The lattice is a function of `Tuning.CITY_BLOCKS` alone, so a network built here answers what
	# meets a junction without a map.
	var lattice := StreetNetwork.new()
	for walk in walks():
		for key in walk.lesson_street_keys():
			_mark(key)
		_mark(walk.park_street_key())
	for junction in _boxes(1):
		for segment in lattice.at_junction(junction):
			_mark(segment.key())

func _mark(key: Vector3i) -> void:
	if not _marked.has(key):
		_marked[key] = true
		_marked_in_order.append(key)

## Both blocks every marked street runs along, the parks excepted: what stands beside a marked
## street is residential frontage and nothing a seal at its mouth could be walked round.
func _claim_the_blocks() -> void:
	var lattice := Rect2i(Vector2i.ZERO, Tuning.CITY_BLOCKS)
	var parks := park_blocks()
	for key in _marked_in_order:
		var beside := [Vector2i(key.x, key.y),
				Vector2i(key.x, key.y - 1) if key.z == 0 else Vector2i(key.x - 1, key.y)]
		for block: Vector2i in beside:
			if lattice.has_point(block) and not parks.has(block) and not _claimed.has(block):
				_claimed[block] = true
				_plain.append(block)
	for park in parks:
		_claimed[park] = true

func _work_out_the_paving() -> void:
	for key in _marked_in_order:
		_paving.append(StreetNetwork.Segment.new(Vector2i(key.x, key.y), key.z == 0).tile_rect())
	for junction in _boxes(0):
		_paving.append(Rect2i(junction * CityMap.period(),
				Vector2i(Tuning.STREET_WIDTH, Tuning.STREET_WIDTH)))

## Every junction box of both walks from index `from` of each walk's junctions on, and both park
## streets' far junctions, each once, in a fixed order.
func _boxes(from: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for walk in walks():
		var boxes: Array[Vector2i] = walk.junctions().slice(from)
		boxes.append(walk.park_street_far_junction())
		for junction in boxes:
			if not found.has(junction):
				found.append(junction)
	return found

## The key of the street between two neighbouring junctions.
static func _key_between(one: Vector2i, other: Vector2i) -> Vector3i:
	if one.y == other.y:
		return Vector3i(mini(one.x, other.x), one.y, 0)
	return Vector3i(one.x, mini(one.y, other.y), 1)
