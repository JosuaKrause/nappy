class_name FakeUnitDraw
extends UnitDraw
## A stand-in for the day's units' draw whose answer a check sets: how far round her the ground has
## drawn (`DayUnits.drawn_round()`), the one thing `WayConfirmation` asks of it. Handed to a walk
## (`FakeWalkEvents.use_unit_draw()`) where the check needs a place beyond the ground drawn round her,
## so a way from home is confirmed to it. The real draw's own logic is checked once, in its own suites.
## A helper, not a suite: the runner loads only `test_*.gd`.

var _fake_units: Units

## `drawn_round` is how far round her every undrawn unit lies, whatever the point: `INF` for none left.
func _init(drawn_round: float) -> void:
	super(null, null, null, [] as Array[EventPlan], null)
	_fake_units = Units.new(drawn_round)

## Overrides UnitDraw.units.
func units() -> DayUnits:
	return _fake_units

## The units, answering one distance for every point.
class Units extends DayUnits:
	var _round := INF

	func _init(drawn_round: float) -> void:
		_round = drawn_round

	## Overrides DayUnits.drawn_round.
	func drawn_round(_at: Vector2) -> float:
		return _round
