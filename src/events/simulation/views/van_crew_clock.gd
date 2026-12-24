class_name VanCrewClock
extends RefCounted
## **What the person who works at a parked van does when**: the ice cream truck's seller at his window, the man in the
## sewer crew's manhole, and whoever has a set round (`VehicleKit.worker_round()`: the cable crew's and the power
## crew's). A round of small steps, each held for a time drawn anew, so nobody at a van is a statue and no two of them
## move in step (inbox #2418 in speckled-marmot). A set round is taken up at a step drawn once, so two of them are apart
## from the start.
##
## **A clock of the van's own**, told the time and never where she is, since somebody who stirred as she came near would
## be a warning. The steps are the pictures' own words (`VehicleKit.people()`); `GONE` is nobody to see. A time asked
## earlier than the last one starts the van's day again, and the same roll is the same clock.
##
## Pure: no node and no engine clock.

const GONE := ""
const _STILL := "still"
## How long each step is held, in seconds, between two ends.
const _SELLS: Dictionary[String, Vector2] = {
	"rests": Vector2(1.0, 2.2), "rests_briefly": Vector2(0.3, 0.6), "back": Vector2(0.3, 0.5),
	"blink": Vector2(0.17, 0.17), "looks": Vector2(0.9, 1.6), "holds_out": Vector2(1.4, 2.0),
	"puts_away": Vector2(0.35, 0.45), "digs_near": Vector2(0.26, 0.34), "digs_far": Vector2(0.26, 0.34),
	"lifts": Vector2(0.45, 0.6), "fills": Vector2(0.4, 0.55),
}
const _WORKS: Dictionary[String, Vector2] = {
	_STILL: Vector2(0.5, 0.9), "brings": Vector2(0.18, 0.18), "over": Vector2(0.18, 0.18),
	"lays": Vector2(0.34, 0.44), "lets_go": Vector2(0.18, 0.18), "grips": Vector2(0.28, 0.38),
	"pushes": Vector2(0.16, 0.16), "rises": Vector2(0.16, 0.16), "top": Vector2(0.5, 1.1),
	"looks_left": Vector2(0.7, 1.3), "looks_right": Vector2(0.7, 1.3),
}
## The steps of `_SELLS` that are the picture of him at rest.
const _RESTING: Array[String] = ["rests", "rests_briefly", "back"]
## How often he digs in the tub for one ball.
const _DIGS := Vector2i(2, 3)
## The man in the manhole climbs in 13 pictures, two a rung: he pulls himself up, and rests on it.
const _CLIMBS := 13
const _PULLS := Vector2(0.12, 0.12)
const _RESTS_ON_A_RUNG := Vector2(0.26, 0.36)
const _BELOW := Vector2(3.5, 6.0)
const _LAYS_THE_WRENCH: Array[String] = ["brings", "over", "lays", "lets_go", "grips", "pushes", "rises"]

var _roll: int
var _sells: bool
## The set round he goes through, empty for the seller and the man in the manhole.
var _set_round: Array[VehicleKit.Beat] = []
## The beats of `_set_round` still to come, in step with `_coming`.
var _beats: Array[VehicleKit.Beat] = []
var _chance := RandomNumberGenerator.new()
var _coming: Array[String] = []
var _step := _STILL
var _began := 0.0
var _changes := 0.0
## How many steps he has begun.
var _begun := 0

## The clock of the van whose roll is `roll`: of whoever goes through `set_round`, and with none given of a seller, or
## of the man in the manhole where not `sells`.
func _init(sells: bool, roll: int, set_round: Array[VehicleKit.Beat] = []) -> void:
	_sells = sells
	_roll = roll
	_set_round = set_round
	_begin()

## The step he is in `now` seconds into the van's day.
func step_at(now: float) -> String:
	if now < _began:
		_begin()
	while now >= _changes:
		_go_on()
	return _step

## How many steps he has begun by the time last asked about, which tells one drawing of him from the next.
func begun() -> int:
	return _begun

## Of `people`, the pictures of him on a van heading `way` (`VehicleKit.people()`), the one of `step`, or null for a step that shows nobody. **Of the ice cream truck seen from an
## end he is seen on the side of the houses alone**, right heading up the screen and left heading down, and with his arm in
## or out: `holds_out`, and every other step as `still`.
static func shown(people: Array[VehicleKit.Overlay], way: String, step: String) -> VehicleKit.Overlay:
	if step.is_empty():
		return null
	var found: VehicleKit.Overlay = null
	var by_the_houses := "_right_" if way == "north" else "_left_"
	for one in people:
		var is_end_on := one.picture().contains("_seller_left_") or one.picture().contains("_seller_right_")
		if is_end_on and not one.picture().contains(by_the_houses):
			continue
		if one.picture().ends_with("_" + step):
			return one
		if one.picture().ends_with("_still") and is_end_on:
			found = one
	return found

func _begin() -> void:
	_begun = 0
	_chance.seed = hash([_roll, "van_crew"])
	_coming = []
	_beats = []
	_changes = 0.0
	if not _set_round.is_empty():
		_beats = _set_round.slice(_chance.randi_range(0, _set_round.size() - 1))
	_go_on()

func _go_on() -> void:
	if not _set_round.is_empty():
		_go_on_in_the_set_round()
		return
	if _coming.is_empty():
		_coming = _a_sale() if _sells else _a_look_out()
	var next: String = _coming.pop_front()
	var held := _held(next)
	_step = _STILL if next in _RESTING else next
	_began = _changes
	_begun += 1
	_changes += _chance.randf_range(held.x, held.y)

func _go_on_in_the_set_round() -> void:
	if _beats.is_empty():
		_beats = _set_round.duplicate()
	var next: VehicleKit.Beat = _beats.pop_front()
	_step = next.step()
	_began = _changes
	_begun += 1
	_changes += _chance.randf_range(next.held().x, next.held().y)

func _held(step: String) -> Vector2:
	if _sells:
		return _SELLS[step]
	if step == GONE:
		return _BELOW
	if step.begins_with("up_"):
		return _PULLS if int(step.trim_prefix("up_")) % 2 == 1 else _RESTS_ON_A_RUNG
	return _WORKS[step]

## A rest with two blinks and a look in it, then a cone held out, put away and filled anew.
func _a_sale() -> Array[String]:
	var round_of: Array[String] = ["rests", "blink", "rests", "looks", "rests_briefly", "blink", "rests", "holds_out",
			"back", "puts_away"]
	for dig in _chance.randi_range(_DIGS.x, _DIGS.y):
		round_of.append_array(["digs_near", "digs_far"] as Array[String])
	round_of.append_array(["lifts", "fills"] as Array[String])
	return round_of

## Up rung by rung, a wrench laid on the rim, up to the waist, a look to either side, and all of it the other way round.
func _a_look_out() -> Array[String]:
	var up: Array[String] = []
	for picture in _CLIMBS:
		up.append("up_%02d" % picture)
	up.append(_STILL)
	up.append_array(_LAYS_THE_WRENCH)
	var down := up.duplicate()
	down.reverse()
	var looks: Array[String] = ["looks_left", "looks_right"]
	if _chance.randi_range(0, 1) == 1:
		looks.reverse()
	var round_of := up
	round_of.append_array(["top", looks[0], "top", looks[1], "top"] as Array[String])
	round_of.append_array(down)
	round_of.append(GONE)
	return round_of
