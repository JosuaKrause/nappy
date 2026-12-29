class_name LanePlan
extends RefCounted
## **For how long nothing has to be decided for one body of the crowd, and what each of them covers until then** (inbox
## #2819 in spotted-otter: "you can compute it once. you only need to recompute it if something unexpected happens").
##
## A plan is a promise about the whole step: for the ticks it has left, none of the questions the body asks on every tick
## can get another answer, so the whole step would do nothing but move it on. It decides nothing and is no second way of
## walking. **Ending one is always safe**, at any time, twice or with none laid, since the body then takes its whole step;
## so every doubt ends it.
##
## It knows no map and no mover: the body's kind lays it, and the body goes on by it.

var _covered := 0.0
var _ticks_left := 0
## What a tick adds to its place, across the screen and up it, as whole floats: rounded into a `Vector2` first, the sum would
## be another one than the whole step's.
var _across := 0.0
var _up := 0.0
## For how many of the ticks left nobody has to be asked anything (`be_quiet_for()`), and how many went by so since they were
## last told of (`take_the_quiet_ticks()`).
var _quiet := 0
var _went_quietly := 0

## Lays the plan: `covered` px along its lane a tick, nought for one who stands, the way `heading` points, for `ticks` ticks
## from the next one on. None is no plan.
func lay(covered: float, heading: Vector2, ticks: int) -> void:
	_covered = covered
	_across = covered * heading.x
	_up = covered * heading.y
	_ticks_left = maxi(ticks, 0)
	_quiet = 0

func end() -> void:
	_ticks_left = 0
	_quiet = 0

## Says that of the ticks left the next `ticks` need nobody asked: whoever is asked on every tick would only count one down.
func be_quiet_for(ticks: int) -> void:
	_quiet = mini(ticks, _ticks_left)

## Where a tick nobody is asked on takes the body that stands at `from`, and one such tick is gone; `Vector2.INF` where
## somebody has to be asked.
func go_quietly(from: Vector2) -> Vector2:
	if _quiet <= 0:
		return Vector2.INF
	_quiet -= 1
	_ticks_left -= 1
	_went_quietly += 1
	return Vector2(from.x + _across, from.y + _up)

## Gives back the tick `go_quietly()` just took: something has to be asked on it after all.
func give_the_tick_back() -> void:
	_quiet += 1
	_ticks_left += 1
	_went_quietly -= 1

## How many ticks went by with nobody asked, for whoever counts them; none are left to tell of after it.
func take_the_quiet_ticks() -> int:
	var gone := _went_quietly
	_went_quietly = 0
	return gone

## Whether the body's next tick is gone by the plan.
func is_laid() -> bool:
	return _ticks_left > 0

## Whether the plan was laid for ticks that cover `covered` px and for nothing near it: any other is something that
## happened, to the body's pace or to the length of a tick. **Only a tick on which somebody is asked comes here.** A quiet
## one (`go_quietly()`) takes the step the plan was laid with and checks neither: a plan is for ticks of one length, as the
## game's are, and whoever would vary that length has to end the plans.
func is_for(covered: float) -> bool:
	return covered == _covered

## The step a tick of it takes.
func step() -> Vector2:
	return Vector2(_across, _up)

## Has the plan end in `ticks` ticks, where it does not end sooner: something nearer has come up.
func cut_to(ticks: int) -> void:
	_ticks_left = clampi(ticks, 0, _ticks_left)
	_quiet = mini(_quiet, _ticks_left)

## One tick is gone by it.
func pass_a_tick() -> void:
	_ticks_left = maxi(_ticks_left - 1, 0)
