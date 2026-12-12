class_name QuietGroundRule
extends StreetRule
## **No row is loud on the ground that is kept quiet** (world rects, handed in): a candidate that
## counts against her line (`EventPlan.counts_against_the_line()`) and is over the walking decay at
## the top of its pulse anywhere on one of them (`EventPlan.is_loud_on()`) is refused. Under the
## decay a row may be heard there: walking through it nets the meter down, which is the difference
## from `UnusedCalmRule`, whose ground a field may not reach at all. About the ground and the
## candidate alone, so it reads no plan and never bends.
##
## **It leaves one loud row out: the pigeons** (`pigeon_flock`, scenery), which do not count
## against her line, since a flock's shared intensity needs an answer of its own that
## `EventDef.line_reach()` does not give. Model: no node.

var _quiet: Array[Rect2]

func _init(quiet: Array[Rect2]) -> void:
	_quiet = quiet

## Overrides StreetRule.reads_the_plans.
func reads_the_plans() -> bool:
	return false

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], _around: Array[EventPlan]) -> bool:
	if not candidate.counts_against_the_line():
		return true
	for rect in _quiet:
		if candidate.is_loud_on(rect):
			return false
	return true
