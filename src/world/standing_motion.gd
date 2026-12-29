class_name StandingMotion
extends RefCounted
## **What somebody who stands does while they stand still**, somebody of the crowd or a man at a barrier: a slow breath, now and then the weight on
## one leg and the head turned a little to a side, so nobody who waits is a statue and no two who wait
## side by side move in step *(inbox #2418 in speckled-marmot: "all of them should have some motion or
## animation. even if it's just a blink or something. it looks weird if there is no motion at all")*.
## And now and then the eyes shut for a moment.
## *(inbox #2880: "it's a general rule that living entities should have some form of movement or animation", of the men at the
## barriers.)* Which of the four somebody has pictures of is their figure's (`WalkerFigure`, `ModelledFigure`):
## the crowd's person wears dark glasses, so nobody of them is seen to blink.
##
## **It begins from the pose a walk stops in and is told the time and nothing else** (`begin()`,
## `run_on()`): where she is never reaches it, since a head that turned as she came near would be a
## warning. No hand lifts and nothing flashes.
##
## The breath, the legs and the head each wait by themselves. How long each lasts is `ParkPersonClock`'s,
## whose motions the player saw and liked; that clock is of somebody who is at rest the whole day and
## begins part of the way into it, and this one is of somebody who stops and goes on many times a day.
##
## Pure: no node, no scene and no engine clock.

## Which leg the weight is on, and where the head looks: the pictures of somebody standing.
enum Weight { ON_BOTH, ON_LEFT, ON_RIGHT }
enum Look { AHEAD, LEFT, RIGHT }

## The least somebody stands before the weight first goes to one leg, in seconds, so that a stop of a
## moment is only a stop.
const STANDS_FIRST := 1.0

## Every wait is drawn from it: the person's own, seeded by `take_seed()`.
var _chance := RandomNumberGenerator.new()
## The same for the eyes, apart from the rest, so that whoever has no eyes to be seen moves as if there were none.
var _eyes_chance := RandomNumberGenerator.new()

## A breath in and out, this person's own for as long as they keep their seed, in seconds.
var _breath := ParkPersonClock.BREATH.x

var _breathes_out := false
var _weight := Weight.ON_BOTH
var _look := Look.AHEAD
var _eyes_shut := false
## The leg and the side that come next, each the other one than the last.
var _next_leg := Weight.ON_LEFT
var _next_side := Look.LEFT

## How long until the next change of each, in seconds.
var _breath_in := 0.0
var _weight_in := 0.0
var _look_in := 0.0
var _eyes_in := 0.0

func _init() -> void:
	take_seed(0)

## Gives the person a breath and waits of their own, from `number`, any whole number: the same for the
## same number.
func take_seed(number: int) -> void:
	_chance.seed = hash([number, "stands"])
	_eyes_chance.seed = hash([number, "blinks"])
	_breath = _between(ParkPersonClock.BREATH)
	begin()

## The person has come to a stand: the pose their walk stops in, and every first change a wait away.
## **The head does not turn within the time somebody stops for her** (`Tuning.BUMP_STEP_ASIDE_TIME`), or
## whoever lets her pass would look round as she does.
func begin() -> void:
	_breathes_out = false
	_weight = Weight.ON_BOTH
	_look = Look.AHEAD
	_next_leg = Weight.ON_LEFT if _chance.randf() < 0.5 else Weight.ON_RIGHT
	_next_side = Look.LEFT if _chance.randf() < 0.5 else Look.RIGHT
	_breath_in = _chance.randf_range(0.0, _breath * ParkPersonClock.BREATH_IN_SHARE)
	_weight_in = _chance.randf_range(STANDS_FIRST, ParkPersonClock.ON_ONE_LEG.y)
	_eyes_shut = false
	_eyes_in = _until_the_next_blink()
	_look_in = _chance.randf_range(Tuning.BUMP_STEP_ASIDE_TIME, ParkPersonClock.BETWEEN_TURNS.y)

## Whether somebody asked about by `follow()` stood the last time, and when that was.
var _stood := false
var _followed_to := 0.0
## Whether the head is kept as it is (`keep_the_head_still()`).
var _keeps_the_head_still := false

## `begin()` and `run_on()` for somebody who is looked at now and then, not on every tick: whether they `stand` at `now`,
## in seconds of whichever clock they live by. The first ask that finds them standing begins the stand, and one for a
## moment already told changes nothing. Answers whether anything of how they stand is another since the last ask.
func follow(stands: bool, now: float) -> bool:
	var changed := false
	if stands and _stood:
		changed = run_on(maxf(now - _followed_to, 0.0))
	elif stands:
		begin()
		changed = true
	_stood = stands
	_followed_to = now
	return changed

## Whether the head looks ahead whatever its turn: of somebody who has noticed her, whose look aside would say something.
func keep_the_head_still(kept: bool) -> void:
	_keeps_the_head_still = kept

## The person stands `seconds` longer. Answers whether the breath, the weight, the head or the eyes changed.
func run_on(seconds: float) -> bool:
	_breath_in -= seconds
	_weight_in -= seconds
	_look_in -= seconds
	_eyes_in -= seconds
	if minf(minf(_breath_in, _weight_in), minf(_look_in, _eyes_in)) > 0.0:
		return false
	while _breath_in <= 0.0:
		_breathes_out = not _breathes_out
		_breath_in += _breath * (1.0 - ParkPersonClock.BREATH_IN_SHARE if _breathes_out
				else ParkPersonClock.BREATH_IN_SHARE)
	while _weight_in <= 0.0:
		_shift_the_weight()
	while _look_in <= 0.0:
		_turn_the_head()
	while _eyes_in <= 0.0:
		_eyes_shut = not _eyes_shut
		_eyes_in += ParkPersonClock.BLINK if _eyes_shut else _until_the_next_blink() - ParkPersonClock.BLINK
	return true

## Whether the breath is let out, the chest a pixel lower.
func breathes_out() -> bool:
	return _breathes_out

func weight() -> Weight:
	return _weight

func look() -> Look:
	return Look.AHEAD if _keeps_the_head_still else _look

## Whether the eyes are shut, a moment of `ParkPersonClock.BLINK`.
func eyes_shut() -> bool:
	return _eyes_shut

func _until_the_next_blink() -> float:
	return _eyes_chance.randf_range(ParkPersonClock.BETWEEN_BLINKS.x, ParkPersonClock.BETWEEN_BLINKS.y)

## Onto one leg, and from it to the other by way of both.
func _shift_the_weight() -> void:
	if _weight != Weight.ON_BOTH:
		_weight = Weight.ON_BOTH
		_weight_in += ParkPersonClock.ON_BOTH_LEGS
		return
	_weight = _next_leg
	_next_leg = Weight.ON_RIGHT if _weight == Weight.ON_LEFT else Weight.ON_LEFT
	_weight_in += _between(ParkPersonClock.ON_ONE_LEG)

## To one side and back ahead, the next time to the other.
func _turn_the_head() -> void:
	if _look != Look.AHEAD:
		_look = Look.AHEAD
		_look_in += _between(ParkPersonClock.BETWEEN_TURNS)
		return
	_look = _next_side
	_next_side = Look.RIGHT if _look == Look.LEFT else Look.LEFT
	_look_in += _between(ParkPersonClock.HELD_TURN)

func _between(ends: Vector2) -> float:
	return _chance.randf_range(ends.x, ends.y)
