class_name DroppingArm
extends RefCounted
## The arm of an officer who puts up a park's barrier (`CordonOfficer`): it lets a pole go, goes to the bundle
## under his other arm for the next one, and comes out again with it. Which of the arm's pictures that is
## (`CarriedPoles.STATES`) follows from the ground he has covered since he let the last one go.
##
## **It keeps up with his walk and never waits for it**: a round paced faster fetches faster, so the next pole is
## in his hand by the next place, and one who stands fetches on at the pace of a walk.

## How far he has walked after letting a pole go when the hand sets off for the next, is at the bundle, leaves
## it, and is out at his side again, in px: a stretch is about a tile.
const _SETS_OFF := 3.5
const _AT_THE_BUNDLE := 11.9
const _LEAVES_IT := 14.7
const _OUT_AGAIN := 23.1
## The least pace it fetches at, in px of his walk a second, whatever he does himself.
const _PACE := 70.0

var _since := INF
var _has_another := true

## Takes it on by one tick: `moved` px of his walk in `delta` seconds.
func follow(moved: float, delta: float) -> void:
	_since += maxf(moved, _PACE * delta)

## The hand opens. It fetches the next pole where there `is_another` to drop, and stays out empty otherwise.
func let_go(is_another: bool) -> void:
	_since = 0.0
	_has_another = is_another

## Whether the next pole is in the hand and out at his side, ready to drop.
func is_ready() -> bool:
	return state() == CarriedPoles.HOLDING

## Which of `CarriedPoles.STATES` it is in.
func state() -> int:
	if _has_another and _since >= _LEAVES_IT:
		var back := clampf((_since - _LEAVES_IT) / (_OUT_AGAIN - _LEAVES_IT), 0.0, 1.0)
		return CarriedPoles.HOLDING - 3 + roundi(back * 3.0)
	if not _has_another:
		return CarriedPoles.EMPTY
	return roundi(clampf((_since - _SETS_OFF) / (_AT_THE_BUNDLE - _SETS_OFF), 0.0, 1.0) * 3.0)
