class_name TutorialGround
extends RefCounted
## **Where day 1's tutorial stands in the city**, worked out before a tile is laid: the five junctions
## the route passes, the park it ends at the corner of, the street along the park and its far junction,
## the eleven blocks kept plain residential round it, and the streets marked so no lasting hard barrier
## is built on them. A pure function of the main road's
## corridor, the city's seed and the home's block, so a test hands it three numbers and no map.
##
## The generator lays it first and every later placement reads it (`CityGenerator`): the inland
## precinct refuses its paving (`paving_kept_off()`), a calm zone, an apartment complex, a big
## building and the power station refuse its blocks (`claims()`), and a dead end refuses its streets
## (`marks()`). Barriers placed at dawn are not kept off: seals, closures, the region wall and the
## catalogue's rows stand on a marked street as on any (inbox #1838 in merry-wombat, first addition).
##
## **The layout** is one lesson street along the doorstep's corridor, away from the main road, one
## bend at its far end, and three more to the north or the south, the route ending at the junction on
## the park's near corner; the street that goes on along the park (`park_street_key()`) is laid and
## marked but is no lesson street and no part of the route, since a route ends where it touches the
## park. The park is inside the elbow on the park street's home side; the seed's hash
## picks north or south, so four shapes exist, mirror images of each other. The step out of the door
## onto the doorstep's street is not counted as the bend: the doorstep's street runs along the home's
## own block, which no row may stand on. The park is one block, three blocks from the home when the
## run goes north and four when it goes south, the nearest calm ground may be.
##
## *Proposed, not asked for:* the split, the park's side, the park's size and the eleven plain blocks;
## the player asked for a park that can always be the tutorial's, a route of one bend and its streets
## marked (inbox #1838 in merry-wombat).

## Lesson streets along the doorstep's corridor before the bend.
const FIRST_RUN_STREETS := 1
## Lesson streets after the bend, the last ending at the park's near corner.
const SECOND_RUN_STREETS := 3

## The junctions the route passes, from the one it leaves the doorstep's street at to the far end of
## the last lesson street, the park's near corner: one more than there are lesson streets.
var _junctions: Array[Vector2i] = []
## The keys (`StreetNetwork.Segment.key()`) of the lesson streets, in the order she walks them.
var _lesson_keys: Array[Vector3i] = []
## The street that goes on from the route's last junction along the park, and its far junction.
var _park_street_key := Vector3i.ZERO
var _park_street_far := Vector2i.ZERO
## Every marked street's key: the lesson streets and the side streets meeting the route at a
## junction past the first.
var _marked := {}
var _marked_in_order: Array[Vector3i] = []
var _park_block := Vector2i.ZERO
## The blocks kept plain residential, in a fixed order, and the same blocks plus the park as a set.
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
	var across := 1 if east else -1
	var row := home.y + 1
	var column := home.x + 1 if east else home.x
	var turn := 1 if south else -1
	_junctions.append(Vector2i(column, row))
	for _step in FIRST_RUN_STREETS:
		_junctions.append(_junctions[_junctions.size() - 1] + Vector2i(across, 0))
	for _step in SECOND_RUN_STREETS:
		_junctions.append(_junctions[_junctions.size() - 1] + Vector2i(0, turn))
	for index in range(1, _junctions.size()):
		_lesson_keys.append(_key_between(_junctions[index - 1], _junctions[index]))
	_park_street_far = _junctions[_junctions.size() - 1] + Vector2i(0, turn)
	_park_street_key = _key_between(_junctions[_junctions.size() - 1], _park_street_far)
	# The park is the park street's block on its home side: inside the elbow.
	_park_block = Vector2i(_park_street_key.x - 1 if east else _park_street_key.x,
			_park_street_key.y)
	_mark_the_streets()
	_claim_the_blocks()
	_work_out_the_paving()

# ---------------------------------------------------------------- questions ---

## The junctions the route passes, in the order she walks them, from the one it leaves the
## doorstep's street at to the far end of the last lesson street, the park's near corner.
func junctions() -> Array[Vector2i]:
	return _junctions.duplicate()

## The keys of the lesson streets, in the order she walks them, the first leaving the doorstep's
## street at `junctions()[0]`.
func lesson_street_keys() -> Array[Vector3i]:
	return _lesson_keys.duplicate()

## The key of the street that goes on from the route's last junction along the park: no lesson
## street and no part of the route, but marked and kept plain like the rest of the ground.
func park_street_key() -> Vector3i:
	return _park_street_key

## The park street's far junction: the park's far corner on its side, where the three streets that
## are neither the park street nor the one the route came by are marked.
func park_street_far_junction() -> Vector2i:
	return _park_street_far

## The block the tutorial park is.
func park_block() -> Vector2i:
	return _park_block

## The eleven blocks kept plain residential: both sides of every lesson street, the block outside the
## bend and the blocks past the far end, in a fixed order. The park is not among them.
func plain_blocks() -> Array[Vector2i]:
	return _plain.duplicate()

## Whether `block` is the park's or one of the plain blocks: ground nothing else is laid on.
func claims(block: Vector2i) -> bool:
	return _claimed.has(block)

## Whether the street with this `key` is marked: a lesson street, or a side street meeting the
## route at a junction past the first. No lasting hard barrier stands on one.
func marks(key: Vector3i) -> bool:
	return _marked.has(key)

## Every marked street's key, in a fixed order.
func marked_streets() -> Array[Vector3i]:
	return _marked_in_order.duplicate()

## The tile rects of the marked streets and of every junction box the route passes: the ground an
## inland precinct's paving may not touch.
func paving_kept_off() -> Array[Rect2i]:
	return _paving.duplicate()

# --------------------------------------------------------------- derivation ---

## The lesson streets and the park street, then every other street meeting the route at a junction
## past the first or the park street at its far junction.
func _mark_the_streets() -> void:
	for key in _lesson_keys:
		_mark(key)
	_mark(_park_street_key)
	# The lattice is a function of `Tuning.CITY_BLOCKS` alone, so a network built here answers what
	# meets a junction without a map.
	var lattice := StreetNetwork.new()
	var meeting: Array[Vector2i] = _junctions.slice(1)
	meeting.append(_park_street_far)
	for junction in meeting:
		for segment in lattice.at_junction(junction):
			_mark(segment.key())

func _mark(key: Vector3i) -> void:
	if not _marked.has(key):
		_marked[key] = true
		_marked_in_order.append(key)

## Both blocks every marked street runs along, the park excepted: what stands beside a marked
## street is residential frontage and nothing a seal at its mouth could be walked round.
func _claim_the_blocks() -> void:
	var lattice := Rect2i(Vector2i.ZERO, Tuning.CITY_BLOCKS)
	for key in _marked_in_order:
		var beside := [Vector2i(key.x, key.y),
				Vector2i(key.x, key.y - 1) if key.z == 0 else Vector2i(key.x - 1, key.y)]
		for block: Vector2i in beside:
			if lattice.has_point(block) and block != _park_block and not _claimed.has(block):
				_claimed[block] = true
				_plain.append(block)
	_claimed[_park_block] = true

func _work_out_the_paving() -> void:
	for key in _marked_in_order:
		_paving.append(StreetNetwork.Segment.new(Vector2i(key.x, key.y), key.z == 0).tile_rect())
	var boxes: Array[Vector2i] = _junctions.duplicate()
	boxes.append(_park_street_far)
	for junction in boxes:
		_paving.append(Rect2i(junction * CityMap.period(),
				Vector2i(Tuning.STREET_WIDTH, Tuning.STREET_WIDTH)))

## The key of the street between two neighbouring junctions.
static func _key_between(one: Vector2i, other: Vector2i) -> Vector3i:
	if one.y == other.y:
		return Vector3i(mini(one.x, other.x), one.y, 0)
	return Vector3i(one.x, mini(one.y, other.y), 1)
