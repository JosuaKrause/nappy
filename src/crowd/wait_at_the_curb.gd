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
const LOOKS_EVERY := 6
## The most px anybody of the crowd goes in a tick: how long one far from the crossing need not ask again.
const A_TICK := 5.0
## How far apart from the exact place each one stands, at the most: back from the curb and to either side, in px.
const APART := Vector2(5.0, 4.0)

var _mover: LaneMover
var _lane: LaneMover.Lane
var _curbs: CurbPlaces
var _gap: GapInTheTraffic
var _heeds := false
var _apart := Vector2.ZERO
var _looks := 0
## For how many ticks nothing here can matter to them, and whether anything does.
var _asks_in := 0
var _is_at_it := false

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
	_heeds = heeds_the_light(seed_value)
	_apart = Vector2(APART.x * float((roll >> 10) % 8) / 7.0, APART.y * (float((roll >> 13) % 8) / 3.5 - 1.0))
	_looks = (roll >> 16) % LOOKS_EVERY

## Whether the walker of a seed is somebody who waits at red.
static func heeds_the_light(seed_value: int) -> bool:
	return float(hash(seed_value) % 1000) / 1000.0 < Tuning.CROWD_WAITS_AT_RED

## Whether they stand at the curb on this tick.
func holds() -> bool:
	return _stands

## Whether they turn to the road on this tick, having stood aside: they are drawn facing the way they would go.
func turns_to_the_road() -> bool:
	return _turns

## Gives up the place and whatever they had in mind: on every way out.
func let_go() -> void:
	_asks_in = 0
	if not _is_at_it:
		return
	_is_at_it = false
	_give_back()
	_stands = false
	_set_out = false
	_turns = false
	_settled = false
	_stop_steering()

## One tick, before the step. `may_steer` is false while a sidestep or a way round a body has the steering.
func advance(may_steer: bool) -> void:
	if _asks_in > 0:
		_asks_in -= 1
		return
	var along := _mover.position.x
	var far := _curbs.distance_to_the_crossing(along)
	if far > 0.0:
		let_go()
		_asks_in = floori(far / A_TICK)
		return
	var street := _lane.corridor_index()
	if not may_steer:
		_settled = false
	if _stands and _settled and _place != CurbPlaces.NONE and _curbs.is_red(street):
		# Nothing moves them but the light, or a gap.
		_turns = false
		_consider_setting_out(street)
		return
	var ahead := _curbs.distance_to_the_curb(along, _lane.direction())
	var lane := _lane.lane_index()
	var sidewalk := _curbs.sidewalk_of(lane)
	if sidewalk < 0 or ahead > _curbs.reach() or ahead < -_curbs.road_px() - _curbs.corner_px():
		let_go()
		return
	_is_at_it = true
	var file := lane - _curbs.first_lane(sidewalk)
	_turns = false
	if ahead < (-PUSHED_OVER if _stands else 0.0):
		_give_back()
		_stands = false
		_set_out = false
		# Coming off the road, past those who stand at the far curb.
		_go_through(CurbPlaces.curb_of(street, -_lane.direction(), _curbs.first_lane(sidewalk)), file, sidewalk, may_steer)
		return
	if not _curbs.is_red(street):
		let_go()
		return
	var curb := CurbPlaces.curb_of(street, _lane.direction(), _curbs.first_lane(sidewalk))
	if _set_out:
		_go_through(curb, file, sidewalk, may_steer)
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
			_steer_to(_curbs.line(street, sidewalk, CurbPlaces.file_of(_place)) + _apart.y, sidewalk)
	_stands = ahead <= stops + _apart.x
	if may_steer:
		_face_the_road()
	if _stands:
		_consider_setting_out(street)

## Somebody who does not heed the light sets out as soon as there is a gap.
func _consider_setting_out(street: int) -> void:
	if _heeds:
		return
	_looks = (_looks + 1) % LOOKS_EVERY
	if _looks == 0 and _gap.is_there(_mover.position, _lane.direction(), _mover.speed(), _curbs.junction(street)):
		_give_back()
		_stands = false
		_settled = false
		_set_out = true

## Past the ones who stand at a curb: their own line where nobody stands in it, the other lane's, or between the two.
func _go_through(curb: Vector3i, file: int, sidewalk: int, may_steer: bool) -> void:
	if not _curbs.has_somebody_in(curb, file):
		_stop_steering()
		return
	if not may_steer:
		return
	var street := _lane.corridor_index()
	var other := _curbs.line(street, sidewalk, 1 - file)
	_steer_to(other if not _curbs.has_somebody_in(curb, 1 - file) \
			else (_curbs.line(street, sidewalk, file) + other) * 0.5, sidewalk)

func _steer_to(line: float, sidewalk: int) -> void:
	# To a quarter px, which a place on the map holds exactly: a remainder would leave them steering, and facing, to the side.
	_lane.detour_to_within(snappedf(line, 0.25), _curbs.band(_lane.corridor_index(), sidewalk))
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
