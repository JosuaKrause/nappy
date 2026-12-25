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

## Lays the plan: `covered` px along its lane a tick, nought for one who stands, for `ticks` ticks from the next one on.
## None is no plan.
func lay(covered: float, ticks: int) -> void:
	_covered = covered
	_ticks_left = maxi(ticks, 0)

func end() -> void:
	_ticks_left = 0

## Whether the body's next tick is gone by the plan.
func is_laid() -> bool:
	return _ticks_left > 0

## Whether the plan was laid for ticks that cover `covered` px and for nothing near it: any other is something that
## happened, to the body's pace or to the length of a tick.
func is_for(covered: float) -> bool:
	return covered == _covered

## Has the plan end in `ticks` ticks, where it does not end sooner: something nearer has come up.
func cut_to(ticks: int) -> void:
	_ticks_left = clampi(ticks, 0, _ticks_left)

## One tick is gone by it.
func pass_a_tick() -> void:
	_ticks_left = maxi(_ticks_left - 1, 0)
