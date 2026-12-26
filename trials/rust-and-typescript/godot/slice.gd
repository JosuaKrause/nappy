extends Node2D
## The slice of the crowd's step the trial runs in Godot: the game's own walkers (`LaneMover` with its `WalkerStrategy`,
## their plans, their curbs, the separation pass) on the map and from the starts `data/slice.bin` holds. What `Crowd`
## does around the agents' steps is `step()`, in `Crowd._advance_the_world()`'s order, without cars, events and her.

const HEADER := 8
const STEP := 1.0 / 30.0
const PERSON := 18
const FIGURE := 7
## What the phone shows of the game, and the ground beyond it the game keeps drawn (`DrawnView.MARGIN`).
const SHOWN := Vector2(640.0, 360.0)
const DRAWN_ROOM := 64.0
## What a walker's picture and its marks can cover, `CrowdAgent.DRAWN_REACH`.
const DRAWN_REACH := Rect2(-64.0, -96.75, 128.0, 160.75)

var _map: CityMap
var _field: CrowdField
var _view := SliceView.new()
var _ground := ClearGround.new()
var _pockets := CrowdPockets.new()
var _traffic := TrafficIndex.new()
var _curbs: CurbPlaces
var _gap: GapInTheTraffic
var _people := PeopleOnTheRoad.new()
var _walkers: Array[Walker] = []
var _figures: Array[Figure] = []
var _way: Array[Vector2] = []
var _pace := 0.0
var _ticks := 0
var _she_is_at := Vector2.ZERO
var _data := PackedFloat64Array()
var _people_from := 0
var _uses_plans := true
var _walker_drawer := Callable()

## Lays the map of the file and the camera's way, with nobody on it.
func lay(bytes: PackedByteArray) -> void:
	var numbers := bytes.decode_u32(4)
	_data = bytes.slice(HEADER, HEADER + numbers * 8).to_float64_array()
	var size := Vector2i(int(_data[0]), int(_data[1]))
	_map = SliceMap.new(StreetLattice.new(CitySizes.of_the_game()), size,
			bytes.slice(HEADER + numbers * 8, HEADER + numbers * 8 + size.x * size.y), int(_data[2]), int(_data[3]), _spans())
	var at := int(_data[5])
	for i in int(_data[at]):
		_way.append(Vector2(_data[at + 2 + i * 2], _data[at + 3 + i * 2]))
	_pace = _data[at + 1]
	at = int(_data[6])
	for i in int(_data[at]):
		_figures.append(Figure.new(_data.slice(at + 1 + i * FIGURE, at + 1 + (i + 1) * FIGURE)))
	_people_from = int(_data[7])
	_curbs = CurbPlaces.new(_map, null)
	_gap = GapInTheTraffic.new([] as Array[CrowdAgent], null, RoadShare.new())
	_field = CrowdField.new(_map, _place_on_the_way(0))

func _spans() -> Array[Vector4i]:
	var spans: Array[Vector4i] = []
	var at := int(_data[4])
	for i in int(_data[at]):
		spans.append(Vector4i(int(_data[at + 1 + i * 4]), int(_data[at + 2 + i * 4]), int(_data[at + 3 + i * 4]),
				int(_data[at + 4 + i * 4])))
	return spans

func map() -> CityMap:
	return _map

func walkers() -> Array[Walker]:
	return _walkers

func figures() -> Array[Figure]:
	return _figures

func she_is_at() -> Vector2:
	return _she_is_at

func ticks() -> int:
	return _ticks

func use_plans(now: bool) -> void:
	_uses_plans = now

## What draws a walker: called with him and nothing else, in his own `_draw()`.
func use_drawer(drawer: Callable) -> void:
	_walker_drawer = drawer

## Puts the first `count` people of the file where they start, and the figures and the camera at theirs.
func people(count: int) -> void:
	for walker in _walkers:
		walker.free()
	_walkers.clear()
	_people.empty()
	_curbs.empty()
	_ticks = 0
	_move_the_others()
	_field.centre_on(_she_is_at)
	for figure in _figures:
		_map.unlist_move(figure.move())
		_map.list_move(figure.move(), figure.place_at(0))
	for i in count:
		var walker := Walker.new()
		walker.use_crowd_parts(_traffic, _pockets, _view, null, _ground)
		walker.use_plans(_uses_plans)
		walker.draw_with(_walker_drawer)
		walker.start(_map, _field, _data.slice(_people_from + i * PERSON, _people_from + (i + 1) * PERSON))
		walker.lane().strategy().use_curbs(_curbs, _gap, _people)
		walker.go_on_from(_data[_people_from + i * PERSON + 2], _data[_people_from + i * PERSON + 3])
		add_child(walker)
		_walkers.append(walker)

func _place_on_the_way(tick: int) -> Vector2:
	var round_trip := 0.0
	for i in _way.size():
		round_trip += _way[i].distance_to(_way[(i + 1) % _way.size()])
	var gone := fmod(float(tick) * _pace, round_trip)
	for i in _way.size():
		var next := _way[(i + 1) % _way.size()]
		var leg := _way[i].distance_to(next)
		if gone <= leg:
			return Vector2(_way[i].x + (next.x - _way[i].x) * (gone / leg), _way[i].y + (next.y - _way[i].y) * (gone / leg))
		gone -= leg
	return _way[0]

func _move_the_others() -> void:
	_she_is_at = _place_on_the_way(_ticks)
	_view.look_at(_she_is_at)
	for figure in _figures:
		figure.move().place(figure.place_at(_ticks))

## One tick of the crowd, as `Crowd.step()` goes about it.
func step() -> void:
	_ticks += 1
	_move_the_others()
	_map.course_keepers().gather()
	_curbs.refresh()
	_gap.refresh()
	_ground.refresh(_map)
	_field.centre_on(_she_is_at)
	var keepers := _map.course_keepers()
	var inside := _field.well_inside()
	var drawn := _view.drawn_box()
	for walker in _walkers:
		if not walker.goes_on_quietly(STEP, keepers, inside, drawn):
			walker.step(STEP)

## The generated city's ground as the file holds it, with nothing closed and nothing standing on it.
class SliceMap extends CityMap:
	func _init(streets: StreetLattice, size: Vector2i, tiles: PackedByteArray, main_road: int, city: int,
			precincts: Array[Vector4i]) -> void:
		super(streets, size)
		_tiles = tiles
		_main_road = main_road
		_seed_used = city
		_precinct_spans = precincts

class SliceView extends CrowdView:
	var _at := Vector2.ZERO
	func look_at(at: Vector2) -> void:
		_at = at
	## Overrides CrowdView.drawn_box.
	func drawn_box() -> Rect2:
		return Rect2(_at - SHOWN * 0.5, SHOWN).grow(DRAWN_ROOM)

## Somebody who keeps to his course and is walked round, as an event's figure is: up and down a stretch of sidewalk.
class Figure extends RefCounted:
	var _numbers: PackedFloat64Array
	var _move := MoveProposal.new()
	func _init(numbers: PackedFloat64Array) -> void:
		_numbers = numbers
		_move.use_body_radius(numbers[6])
	func move() -> MoveProposal:
		return _move
	func is_vertical() -> bool:
		return _numbers[0] != 0.0
	func _gone(tick: int) -> float:
		return fmod(_numbers[5] + float(tick) * _numbers[4], 2.0 * (_numbers[3] - _numbers[2]))
	func direction_at(tick: int) -> float:
		return 1.0 if _gone(tick) <= _numbers[3] - _numbers[2] else -1.0
	func ground_covered(tick: int) -> float:
		return _numbers[5] + float(tick) * _numbers[4]
	func place_at(tick: int) -> Vector2:
		var long := _numbers[3] - _numbers[2]
		var gone := _gone(tick)
		var along := _numbers[2] + (gone if gone <= long else 2.0 * long - gone)
		return Vector2(_numbers[1], along) if is_vertical() else Vector2(along, _numbers[1])

## A walker of the crowd without what makes him a member of it: `CrowdAgent`'s answers to the hooks of `LaneMover`,
## less the excitement, the shadow and the marks.
class Walker extends LaneMover:
	var _stale := false
	var _ground_gone := 0.0
	var _last_ground := 0.0
	var _unseen_step := Vector2.ZERO
	var _facing := 2
	var _coat := 0
	var _walk := 0
	var _drawer := Callable()

	func draw_with(drawer: Callable) -> void:
		_drawer = drawer
	func start(map: CityMap, field: CrowdField, row: PackedFloat64Array) -> void:
		_take_kind(Kind.WALKER)
		_take_the_shape()
		_take_the_map(map)
		_field = field
		_hand_the_strategy_its_parts()
		_rng.seed = int(row[0]) << 32 | int(row[1])
		_face(row[4] != 0.0)
		_corridor = int(row[5])
		_lane = int(row[6])
		_direction = row[7]
		_speed = row[8]
		_cruise = row[8]
		_lane_centre = row[9]
		position = Vector2(row[10], row[11])
		_move.place(position)
		_junction = int(row[12])
		_coat = int(row[16])
		_walk = int(row[17])
	func go_on_from(high: float, low: float) -> void:
		_rng.state = int(high) << 32 | int(low)
	func as_a_row() -> PackedFloat64Array:
		var curb := WaitAtTheCurb.new(self, null, null, null, WaitAtTheCurb.heeds_the_light(_rng.seed), _rng.seed)
		return PackedFloat64Array([float(_rng.seed >> 32 & 0xffffffff), float(_rng.seed & 0xffffffff),
				float(_rng.state >> 32 & 0xffffffff), float(_rng.state & 0xffffffff), 1.0 if _vertical else 0.0,
				_corridor, _lane, _direction, _speed, _lane_centre, position.x, position.y, _junction,
				1.0 if curb._heeds else 0.0, curb._apart, curb._looks, _coat, _walk])
	func facing() -> int:
		return _facing
	func coat() -> int:
		return _coat
	func walk() -> int:
		return _walk
	## The ground his picture has walked, `into` of the way through the tick, as `DrawnStep` has it.
	func ground_gone(into: float) -> float:
		return _ground_gone - _last_ground * (1.0 - into)
	## How his plan stands: the ticks it still holds, and how many of them pass without a question, as one number.
	func how_his_plan_stands() -> float:
		return _plan._ticks_left * 1000.0 + _plan._quiet
	func is_on_the_screen() -> bool:
		return not _stale
	func _draw() -> void:
		if _drawer.is_valid() and not _stale:
			_drawer.call(self)
	## Overrides LaneMover._entry_picture_clearance.
	func _entry_picture_clearance() -> float:
		return WalkerLook.HEIGHT if _vertical else WalkerLook.HALF_WIDTH
	## Overrides LaneMover._dress.
	func _dress() -> void:
		_coat = _rng.randi_range(0, 7)
		_walk = posmod(hash(_rng.state), 2)
	## Overrides LaneMover.restart_the_picture.
	func restart_the_picture() -> void:
		_ground_gone = 0.0
		_last_ground = 0.0
		_unseen_step = Vector2.ZERO
	## Overrides LaneMover.advance_the_picture.
	func advance_the_picture(covered: Vector2) -> void:
		if _stale:
			_unseen_step = covered
			return
		_last_ground = covered.dot(EightDirection.way(_facing))
		_ground_gone += _last_ground
	## Overrides LaneMover._is_unseen.
	func _is_unseen() -> bool:
		return _stale
	## Overrides LaneMover._ends_the_frame_unseen.
	func _ends_the_frame_unseen(_delta: float, drawn: Rect2) -> bool:
		return not drawn.intersects(Rect2(position + DRAWN_REACH.position, DRAWN_REACH.size))
	## Overrides LaneMover.end_the_frame.
	func end_the_frame(_delta: float) -> bool:
		if not _view.drawn_box().intersects(Rect2(position + DRAWN_REACH.position, DRAWN_REACH.size)):
			_stale = true
			return false
		end_the_plan()
		if _unseen_step != Vector2.ZERO:
			_facing = EightDirection.update(_facing, _unseen_step * 30.0, WalkerLook.IDLE_SPEED)
			_unseen_step = Vector2.ZERO
		_facing = EightDirection.update(_facing, steering_added_to(velocity()), WalkerLook.IDLE_SPEED)
		_stale = false
		return true
