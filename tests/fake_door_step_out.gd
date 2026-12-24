extends DoorStepOut
## A walk out of her door that walks nobody, for a suite about the door that sets it off (`DoorOpening`)
## rather than the walk (`DoorStepOut`'s own is `tests/test_door_step_out.gd`'s): it notes when it is told to
## set off or to arrive, and says she is through the wall, and there, when the suite tells it to. A `Node`:
## the suite that makes one frees it.

## What it answers for the seconds the walk still takes.
const TAKES := 1.5

## What it was told, in order: `"set off"`, `"arrive"`.
var _told: Array[String] = []

func told() -> Array[String]:
	return _told

## She comes past the wall's foot.
func come_through() -> void:
	came_through.emit()

## She stands where play begins.
func be_there() -> void:
	walked_out.emit()

## Overrides DoorStepOut.set_off.
func set_off() -> void:
	_told.append("set off")

## Overrides DoorStepOut.arrive_now.
## At once through the wall and there, as the real one is.
func arrive_now() -> void:
	_told.append("arrive")
	come_through()
	be_there()

## Overrides DoorStepOut.seconds_left.
func seconds_left() -> float:
	return TAKES
