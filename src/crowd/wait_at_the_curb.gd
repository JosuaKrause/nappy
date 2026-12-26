class_name WaitAtTheCurb
extends RefCounted
## **What one walker of the crowd does at the curb of a road**: he looks before the first step, sets out when the cars leave
## him the time (`GapInTheTraffic`), and stands at a place of the curb (`CurbPlaces`) until then, facing the road. The player:
## a walker crosses when he does not get hit (inbox #2693 in azure-sparrow), at every road and not only the main one.
##
## **Some wait for the main road's red light** (`Tuning.CROWD_WAITS_AT_RED`; the player: "let's have some people who stop at
## the red light so the player gets the hint that the light is red", inbox #2693 in azure-sparrow). Who does is their nature,
## read off their seed once, the same at every red; anybody else goes over on red in a gap. With no light that decides, on
## the last night too, nobody waits for one.
##
## **Whoever sets out walks as he asked for it**: at the pace and on the line the gap was read for, until he is over the road,
## and the cars know of him from then on (`PeopleOnTheRoad`). So one who stood asks only from his place, with nobody before
## him, and one who has only now come asks as he comes up to the curb and walks on without a stop.
##
## **Whoever waits makes room for somebody who comes along the road** (`make_room()`): a step back or forward from their line,
## and into his place again once they are past.
##
## It holds the pace and the steering, and nothing else: `WalkerStrategy` asks `holds()` and `goes()` for the first, and its
## own sidestep and way round a body come before the second.

## How far over the curb somebody who stands may be pushed and still stands, in px.
const PUSHED_OVER := 14.0
## Every how many ticks one who does not heed the light looks for a gap.
const LOOKS_EVERY := 6
## The most px anybody of the crowd goes in a tick: how long one far from the crossing need not ask again.
const A_TICK := 5.0
## For how many ticks one who is on his way over, or off it at the far side, is left to go on as he does.
const KEEPS_ON_FOR := 5
## How far to either side of the exact place each one stands, at the most, in px. Never back from the curb nor nearer it:
## a place lies between the lines the main road's sidewalk is walked on, with nothing to spare.
const APART := 4.0
## How far off somebody's line he stands who makes room for them, in px, and for how long after they were last on their way
## to him, in seconds: past what a contact is let go at (`Tuning.BUMP_CLEAR_RADIUS`).
const CLEAR_OF_THEM := 24.0
const MAKES_ROOM_FOR := 0.8
## How near the curb he may go for that, how near somebody who stands before him, and how far to a side who has somebody
## close behind him, in px.
const NEAREST := 6.0
const BEHIND_ANOTHER := 14.0
const PAST_THE_ONE_BEHIND := 18.0
## How far inside the edge of his sidewalk he goes over the road, in px: the half width of who walks.
const INSIDE_THE_EDGE := 7.0
## Within how much of where he means to stand he is there, in px.
const THERE := 0.1

var _mover: LaneMover
var _lane: LaneMover.Lane
var _curbs: CurbPlaces
var _gap: GapInTheTraffic
var _people: PeopleOnTheRoad
## The ground of the way he walks now, the road he comes to or is on, and his way over it once he asks for one.
var _ground: CurbGround
var _road := -1
var _way: WalkOver = null
## Whether that way leads over a road, and which road, street and lane that was asked of.
var _is_a_road := false
var _asked_at := Vector4i(-1, -1, -1, -1)
var _heeds := false
var _apart := 0.0
var _looks := 0
## For how many ticks nothing here can matter to them, and whether anything does.
var _asks_in := 0
var _is_at_it := false

var _curb := Vector4i.ZERO
var _place := CurbPlaces.NONE
## Whether they stand, have set out, or are steered off their own line by this.
var _stands := false
var _set_out := false
var _steers := false
## Whether they have stopped moving to the side while they stand, and whether they did so on this tick.
var _settled := false
var _turns := false
## The line he keeps on the road, across his street, and whether he does.
var _line := 0.0
var _keeps_line := false
## How far from the curb he makes room for somebody, for how long still, and which way he walks for it or back into his
## place: 1 toward the road, -1 away from it, 0 for one who stands.
var _aside_at := 0.0
var _aside_left := 0.0
var _goes := 0.0

func _init(mover: LaneMover, curbs: CurbPlaces, gap: GapInTheTraffic, people: PeopleOnTheRoad, heeds: bool, seed_value: int) -> void:
	_mover = mover
	_lane = mover.lane()
	_curbs = curbs
	_gap = gap
	_people = people
	# Read from the seed and not drawn, so the rest of the crowd walks as it would without it.
	var roll := hash(seed_value)
	_heeds = heeds
	_apart = APART * (float((roll >> 13) % 8) / 3.5 - 1.0)
	_looks = (roll >> 16) % LOOKS_EVERY

## Whether the walker of a seed is somebody who waits at red.
static func heeds_the_light(seed_value: int) -> bool:
	return float(hash(seed_value) % 1000) / 1000.0 < Tuning.CROWD_WAITS_AT_RED

## Whether they stand at the curb on this tick.
func holds() -> bool:
	return _stands or _keeps_line and _way != null and _way.stands_before_a_car()

## Whether nothing happens to him on this tick: he is in his place and looks for a gap on a later one. Not for more than two ticks
## in a row, so that he is still out of the way of whoever keeps their course.
func rests() -> bool:
	return _settled and _stands and _asks_in % 3 != 0

## Which way he walks who stands at the curb, into his place, a step to make room or back again: 1 toward the road, -1 away
## from it, 0 not at all, and in between for a last step that is no whole one.
func goes() -> float:
	return _goes if _stands else 0.0

## Whether he is on his way over, at the pace and on the line he found the gap for.
func is_over() -> bool:
	return _set_out

## Whether he keeps his line and goes round nobody: on the road, from the moment he sets out.
func keeps_his_line() -> bool:
	return _keeps_line

## Somebody comes in his way before he is on the road: he looks for a gap again. Whether he could.
func think_again() -> bool:
	if not _set_out or _to_the_curb(_lane.position_along()) < 0.0:
		return false
	_asks_in = 0
	_set_out = false
	_leave_the_road()
	_stop_steering()
	return true

## **Somebody comes along the road and will pass at `along`**: he who waits, or comes to his place, stands clear of that
## line until they are past: nearer the curb where he is on that side of it and there is ground and nobody, and otherwise
## behind it. False where that is none of his business, and he hurries or waits as everybody does.
func make_room(along: float) -> bool:
	if not _is_at_it or _set_out or _keeps_line or not (_stands or _place != CurbPlaces.NONE):
		return false
	var theirs := _to_the_curb(along)
	var rests := _rests_at()
	if absf(theirs - rests) >= CLEAR_OF_THEM:
		# His place is clear of them, and he is in it or comes to it on his own side of their way.
		return _stands or rests > theirs
	var nearer := theirs - CLEAR_OF_THEM
	var nearest := _curbs.stop_before_the_curb(_ground, _place - 2) + BEHIND_ANOTHER if _curbs.has_somebody_before(_curb, _place) else NEAREST
	var is_free := nearer >= nearest and _to_the_curb(_lane.position_along()) < theirs
	_aside_at = nearer if is_free else theirs + CLEAR_OF_THEM
	_aside_left = MAKES_ROOM_FOR
	_settled = false
	_asks_in = 0
	return true

## Whether they turn to the road on this tick, having stood aside: they are drawn facing the way they would go.
func turns_to_the_road() -> bool:
	return _turns

## He has turned a corner or changed his lane: the road he comes to now may be a step away.
func look_at_once() -> void:
	_asks_in = 0

## For how many ticks `advance()` does nothing but count them and nothing said here changes his pace, for a walker who goes on
## along his lane in the same tile: none for one who stands, or has a place to stand at and may be asked to make room. One on
## the road before whom a car comes to stand is told of it (`WalkOver.stand_before_a_car()`). One whose lane leads over no road
## here has nothing to ask until the box ahead of him is another, which is not in this tile.
func is_quiet_for() -> int:
	if _asks_in > 0:
		return 0 if holds() or _place != CurbPlaces.NONE else _asks_in
	if _is_at_it:
		return 0
	var where := Vector4i(_lane.box_ahead(), _lane.corridor_index(), _lane.lane_index(), int(_lane.is_vertical()))
	return LaneMover.NOTHING_AHEAD if not _is_a_road and where == _asked_at else 0

## `ticks` ticks have gone by that `advance()` was not called for (`is_quiet_for()`).
func let_ticks_pass(ticks: int) -> void:
	_asks_in = maxi(0, _asks_in - ticks)

## Gives up the place and whatever they had in mind: on every way out.
func let_go() -> void:
	_asks_in = 0
	if not _is_at_it:
		return
	_is_at_it = false
	_give_back()
	_leave_the_road()
	_road = -1
	_stands = false
	_set_out = false
	_turns = false
	_settled = false
	_aside_left = 0.0
	_goes = 0.0
	_stop_steering()

## One tick, before the step. `may_steer` is false while a sidestep or a way round a body has the steering, and
## `at_his_pace` while he hurries or waits for somebody.
func advance(delta: float, may_steer: bool, at_his_pace: bool) -> void:
	if _asks_in > 0:
		_asks_in -= 1
		return
	if may_steer and _settled and _stands and _aside_left <= 0.0 and _place != CurbPlaces.NONE:
		# Nothing moves them but the light, or a gap, which they look for every few ticks.
		_turns = false
		var red := _curbs.is_red(_lane.is_vertical(), _road, _lane.corridor_index())
		_counts_his_wait(delta * LOOKS_EVERY, red)
		_asks_in = LOOKS_EVERY - 1
		if at_his_pace:
			_consider_setting_out(red)
		return
	var along := _lane.position_along()
	var ground := _curbs.ground(_lane.is_vertical())
	var road := _lane.box_ahead()
	if _is_at_it and (road != _road or ground != _ground):
		let_go()
	_ground = ground
	var ahead := ground.distance_to_the_curb(road, along, _lane.direction())
	var lane := _lane.lane_index()
	var sidewalk := ground.sidewalk_of(lane)
	var far := ahead - _curbs.reach(ground)
	if far > 0.0 or sidewalk < 0:
		let_go()
		_asks_in = floori(maxf(0.0, far) / A_TICK)
		return
	var street := _lane.corridor_index()
	_road = road
	var where := Vector4i(road, street, lane, int(_lane.is_vertical()))
	if where != _asked_at:
		_asked_at = where
		_is_a_road = ground.leads_over_a_road(road, street, lane)
	if not _is_a_road:
		return
	_is_at_it = true
	var is_red := _curbs.is_red(_lane.is_vertical(), road, street)
	if not _set_out and (_stands or _place != CurbPlaces.NONE):
		_counts_his_wait(delta, is_red)
	if not may_steer:
		_settled = false
	var file := lane - ground.first_lane(sidewalk)
	_turns = false
	if ahead < (-PUSHED_OVER if _stands else 0.0):
		_give_back()
		_stands = false
		if -ahead < ground.road_px():
			if not _set_out:
				_set_out_from_here()
			if may_steer:
				_keep_the_line()
				_asks_in = KEEPS_ON_FOR
			return
		_set_out = false
		_leave_the_road()
		_let_go_of_the_line()
		# Off the road, past those who stand at the far curb.
		_go_through(CurbPlaces.curb_of(_lane.is_vertical(), road, street, -_lane.direction(), ground.first_lane(sidewalk)), file, sidewalk, may_steer)
		return
	if _set_out:
		if may_steer:
			_keep_the_line()
			_asks_in = KEEPS_ON_FOR
		return
	_let_go_of_the_line()
	var curb := CurbPlaces.curb_of(_lane.is_vertical(), road, street, _lane.direction(), ground.first_lane(sidewalk))
	if _place == CurbPlaces.NONE:
		if not is_red or not _heeds:
			# He comes up to the curb and looks: where there is a gap he walks on.
			var stops := _curbs.stop_before_the_curb(ground, 0)
			if not is_red and ahead > stops + LOOKS_BEFORE and not _curbs.has_somebody_in(curb, file):
				_asks_in = mini(floori((ahead - stops) / A_TICK), LOOKS_EVERY)
				return
			if ahead <= stops + LOOKS_BEFORE and at_his_pace and may_steer and not _curbs.has_somebody_in(curb, file) and _is_there_a_gap():
				_set_out_from_here()
				_keep_the_line()
				return
			if not is_red and ahead > stops and not _curbs.has_somebody_in(curb, file):
				return
		_curb = curb
		_place = _curbs.take(_mover.get_instance_id(), ground, curb, file, ahead)
	var rests := _rests_at()
	var a_step := maxf(_mover.speed() * delta, THERE)
	if _place == CurbPlaces.NONE and ahead >= rests + a_step:
		_stands = false
		return
	_aside_left = maxf(0.0, _aside_left - delta)
	if may_steer and _place != CurbPlaces.NONE:
		var its_line := ground.line(street, sidewalk, CurbPlaces.file_of(_place)) + _apart
		if _aside_left > 0.0 and _aside_at > rests and _curbs.has_somebody_behind(_curb, _place):
			its_line = move_toward(its_line, _middle_of(street, sidewalk), PAST_THE_ONE_BEHIND)
		_steer_to(its_line, sidewalk)
	_stands = _aside_left > 0.0 or ahead < rests + a_step
	_goes = _way_to(_aside_at if _aside_left > 0.0 else rests, ahead, a_step) if _stands else 0.0
	if may_steer:
		_face_the_road()
	# One whom a body beside him keeps from his place sets out from where that leaves him.
	var is_still := may_steer or _goes == 0.0 and _mover.steering_added_to(Vector2.ZERO) == Vector2.ZERO
	_looks = (_looks + 1) % LOOKS_EVERY
	if _looks == 0 and (_settled or not is_red and is_still) and at_his_pace:
		_consider_setting_out(is_red)

## How long he has stood at the curb, for the cars that have their turn: at a red light nobody has one to claim.
func _counts_his_wait(delta: float, is_red: bool) -> void:
	if is_red:
		_way = null
	elif _way == null:
		_way = WalkOver.new(_mover, _ground, _road)
	else:
		_way.waits_for(delta)

## How far from the curb he stands who is in his place, or in none, in px.
func _rests_at() -> float:
	return _curbs.stop_before_the_curb(_ground, maxi(_place, 0))

## Which way somebody `ahead` px from the curb walks to stand `at` px from it, `a_step` px in this tick at the most: 0 once
## he is there, and less than a whole step for the last one, so that he stands at his place and not a step over it.
func _way_to(at: float, ahead: float, a_step: float) -> float:
	if absf(ahead - at) <= THERE:
		return 0.0
	return clampf((ahead - at) / a_step, -1.0, 1.0)

## How far before the curb the first place lies he looks already who comes up to it, in px: a walker's few steps.
const LOOKS_BEFORE := 12.0

## He sets out from where he stands as soon as there is a gap, with nobody before him, and on red only one who does not heed
## it. One the curb has no place for stands at it all the same, and nobody is before him.
func _consider_setting_out(is_red: bool) -> void:
	if is_red and _heeds or _place != CurbPlaces.NONE and _curbs.has_somebody_before(_curb, _place):
		return
	if _is_there_a_gap():
		_set_out_from_here()
		_keep_the_line()

func _is_there_a_gap() -> bool:
	return _gap.is_there(_way if _way != null else WalkOver.new(_mover, _ground, _road))

## He is on his way over, and the cars know of him.
func _set_out_from_here() -> void:
	_give_back()
	_stands = false
	_settled = false
	_leave_the_road()
	_set_out = true
	_way = WalkOver.new(_mover, _ground, _road)
	_people.sets_out(_way)

## The cars need not look at him any more.
func _leave_the_road() -> void:
	if _way != null:
		_people.leaves(_way)
		_way = null

## How far ahead of somebody at `along` the curb he comes to is, in px.
func _to_the_curb(along: float) -> float:
	return _ground.distance_to_the_curb(_road, along, _lane.direction())

## Past the ones who stand at a curb: their own line where nobody stands in it, the other lane's, or between the two.
func _go_through(curb: Vector4i, file: int, sidewalk: int, may_steer: bool) -> void:
	if not _curbs.has_somebody_in(curb, file):
		_stop_steering()
		_asks_in = KEEPS_ON_FOR
		return
	if not may_steer:
		return
	var street := _lane.corridor_index()
	_asks_in = KEEPS_ON_FOR
	_steer_to(_ground.line(street, sidewalk, 1 - file) if not _curbs.has_somebody_in(curb, 1 - file) \
			else _middle_of(street, sidewalk), sidewalk)

## The line between the two that sidewalk is walked on.
func _middle_of(street: int, sidewalk: int) -> float:
	return (_ground.line(street, sidewalk, 0) + _ground.line(street, sidewalk, 1)) * 0.5

## He walks straight on from where he is, and goes on doing so once somebody has pushed him off it. One who has just come round
## the corner is on the very edge of his sidewalk still: he keeps a body's width inside it, or he would go over beside the paint.
func _keep_the_line() -> void:
	var sidewalk := _ground.sidewalk_of(_lane.lane_index())
	if not _keeps_line:
		_keeps_line = true
		var band := _ground.band(_lane.corridor_index(), sidewalk)
		_line = clampf(_lane.position_across(), band.x + INSIDE_THE_EDGE, band.y - INSIDE_THE_EDGE)
	_steer_to(_line, sidewalk)

func _let_go_of_the_line() -> void:
	if _keeps_line:
		_keeps_line = false
		# He went round nobody on the way: what stands before him now is looked for afresh.
		_lane.look_ahead_afresh()

func _steer_to(line: float, sidewalk: int) -> void:
	# To a quarter px, which a place on the map holds exactly: a remainder would leave them steering, and facing, to the side.
	_lane.detour_to_within(snappedf(line, 0.25), _ground.band(_lane.corridor_index(), sidewalk))
	_steers = true

func _stop_steering() -> void:
	_let_go_of_the_line()
	if _steers:
		_steers = false
		_lane.end_the_detour()

func _give_back() -> void:
	if _place != CurbPlaces.NONE:
		_curbs.give_back(_mover.get_instance_id(), _curb, _place)
		_place = CurbPlaces.NONE

func _face_the_road() -> void:
	var settled := _stands and _goes == 0.0 and _mover.steering_added_to(Vector2.ZERO) == Vector2.ZERO
	_turns = settled and not _settled
	_settled = settled
