class_name WaitAtTheCurb
extends RefCounted
## **What one walker of the crowd does at the main road's curb while the light for people on foot is red** (the player: "let's
## have some people who stop at the red light so the player gets the hint that the light is red", inbox #2693 in
## azure-sparrow).
##
## Who heeds the light (`Tuning.CROWD_WAITS_AT_RED`) is their nature: read off their seed once, the same at every red. They
## take a place at the curb (`CurbPlaces`), stand there facing the road and go when it turns green. Anybody else goes over
## on red as soon as the cars leave them the time (`GapInTheTraffic`), and stands at a place of the curb until then. With no
## light that decides, on the last night too, nobody waits.
##
## It holds the pace and the steering, and nothing else: `WalkerStrategy` asks `holds()` for the first, and its own sidestep
## and way round a body come before the second.

## How far over the curb somebody who stands may be pushed and still stands, in px.
const PUSHED_OVER := 14.0
## Every how many ticks one who does not heed the light looks for a gap.
const LOOKS_EVERY := 4
## How far apart from the exact place each one stands, at the most: back from the curb and to either side, in px.
const APART := Vector2(5.0, 4.0)

var _mover: LaneMover
var _lane: LaneMover.Lane
var _curbs: CurbPlaces
var _gap: GapInTheTraffic
var _heeds := false
var _apart := Vector2.ZERO
var _looks := 0

var _curb := Vector3i.ZERO
var _place := CurbPlaces.NONE
## Whether they stand, have set out on red, or are steered off their own line by this.
var _stands := false
var _set_out := false
var _steers := false
## Whether they have stopped moving to the side while they stand, and whether they did so on this tick.
var _settled := false
var _turns := false

func _init(mover: LaneMover, curbs: CurbPlaces, gap: GapInTheTraffic, seed_value: int) -> void:
	_mover = mover
	_lane = mover.lane()
	_curbs = curbs
	_gap = gap
	# Read from the seed and not drawn, so the rest of the crowd walks as it would without it.
	var roll := hash(seed_value)
	_heeds = heeds_the_light(float(roll % 1000) / 1000.0)
	_apart = Vector2(APART.x * float((roll >> 10) % 8) / 7.0, APART.y * (float((roll >> 13) % 8) / 3.5 - 1.0))
	_looks = (roll >> 16) % LOOKS_EVERY

## Whether a roll in `[0, 1)` is somebody who waits at red.
static func heeds_the_light(roll: float) -> bool:
	return roll < Tuning.CROWD_WAITS_AT_RED

## Whether they stand at the curb on this tick.
func holds() -> bool:
	return _stands

## Whether they turn to the road on this tick, having stood aside: they are drawn facing the way they would go.
func turns_to_the_road() -> bool:
	return _turns

## Gives up the place and whatever they had in mind: on every way out.
func let_go() -> void:
	_give_back()
	_stands = false
	_set_out = false
	_turns = false
	_settled = false
	_stop_steering()

## One tick, before the step. `may_steer` is false while a sidestep or a way round a body has the steering.
func advance(may_steer: bool) -> void:
	var ahead := _curbs.distance_to_the_curb(_lane.position_along(), _lane.direction())
	if ahead > _curbs.reach() or ahead < -_curbs.road_px() - _curbs.corner_px():
		let_go()
		return
	var street := _lane.corridor_index()
	var lanes := CrowdLanes.walkable_offsets(_lane.map(), false, street,
			_lane.crossing_street().coordinate_at(_lane.position_along()))
	var sidewalk := WalkerStrategy.footway_of(_lane.street(), lanes, _lane.lane_index())
	var file := maxi(0, sidewalk.find(_lane.lane_index()))
	_turns = false
	if ahead < (-PUSHED_OVER if _stands else 0.0):
		_give_back()
		_stands = false
		_set_out = false
		# Coming off the road, past those who stand at the far curb.
		_go_through(CurbPlaces.curb_of(street, -_lane.direction(), sidewalk[0]), file, sidewalk, lanes, may_steer)
		return
	if not _curbs.is_red(street):
		let_go()
		return
	var curb := CurbPlaces.curb_of(street, _lane.direction(), sidewalk[0])
	if _set_out:
		_go_through(curb, file, sidewalk, lanes, may_steer)
		return
	if _place == CurbPlaces.NONE:
		_curb = curb
		_place = _curbs.take(_mover.get_instance_id(), curb, file, ahead)
		if _place == CurbPlaces.NONE and ahead > CurbPlaces.FRONT + APART.x:
			_stands = false
			return
	var stops := CurbPlaces.FRONT
	if _place != CurbPlaces.NONE:
		stops = _curbs.stop_before_the_curb(_place)
		if may_steer:
			_steer_to(_line_of(sidewalk[mini(CurbPlaces.file_of(_place), sidewalk.size() - 1)], lanes) + _apart.y, sidewalk)
	_stands = ahead <= stops + _apart.x
	_face_the_road()
	if not _heeds and _stands and _finds_a_gap(street):
		_give_back()
		_stands = false
		_set_out = true

func _finds_a_gap(street: int) -> bool:
	_looks = (_looks + 1) % LOOKS_EVERY
	return _looks == 0 and _gap.is_there(_mover.position, _lane.direction(), _mover.speed(), _curbs.junction(street))

## Past the ones who stand at a curb: their own line where nobody stands in it, the other lane's, or between the two.
func _go_through(curb: Vector3i, file: int, sidewalk: Array[int], lanes: Array[int], may_steer: bool) -> void:
	if not _curbs.has_somebody_in(curb, file):
		_stop_steering()
		return
	if not may_steer:
		return
	var own := _line_of(sidewalk[file], lanes)
	var other := _line_of(sidewalk[mini(1 - mini(file, 1), sidewalk.size() - 1)], lanes)
	_steer_to(other if not _curbs.has_somebody_in(curb, 1 - mini(file, 1)) else (own + other) * 0.5, sidewalk)

func _line_of(lane: int, lanes: Array[int]) -> float:
	return CrowdLanes.walker_lane_centre(_lane.street(), _lane.corridor_index(), lane, lanes)

func _steer_to(line: float, sidewalk: Array[int]) -> void:
	var street := _lane.street()
	var start := street.start_px(_lane.corridor_index())
	_lane.detour_to_within(line, Vector2(start + street.px_of(sidewalk[0]),
			start + street.px_of(sidewalk[sidewalk.size() - 1] + 1)))
	_steers = true

func _stop_steering() -> void:
	if _steers:
		_steers = false
		_lane.end_the_detour()

func _give_back() -> void:
	if _place != CurbPlaces.NONE:
		_curbs.give_back(_mover.get_instance_id(), _curb, _place)
		_place = CurbPlaces.NONE

func _face_the_road() -> void:
	var settled := _stands and _mover.steering_added_to(Vector2.ZERO) == Vector2.ZERO
	_turns = settled and not _settled
	_settled = settled
