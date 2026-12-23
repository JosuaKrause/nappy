class_name FakeWalkLight
extends TrafficSignals
## The main road's lights with the answers a test sets: every light for people on foot open or red, the main road's cars let
## go in so many seconds, and the power on or out.

var _open := false
var _cars_go_in := 0.0
var _has_power := true

func show_people(open: bool, cars_go_in := 0.0) -> void:
	_open = open
	_cars_go_in = cars_go_in

func cut_the_power() -> void:
	_has_power = false

## Overrides TrafficSignals.is_signalled.
func is_signalled(junction: Vector2i) -> bool:
	return _has_power and has_lights(junction)

## Overrides TrafficSignals.walk_is_open.
func walk_is_open(junction: Vector2i) -> bool:
	return is_signalled(junction) and _open

## Overrides TrafficSignals.green_for.
func green_for(_junction: Vector2i, vertical: bool) -> bool:
	return _has_power and _open != vertical and (_open or _cars_go_in <= 0.0)

## Overrides TrafficSignals.seconds_until_green.
func seconds_until_green(junction: Vector2i, vertical: bool) -> float:
	return INF if not is_signalled(junction) else 0.0 if green_for(junction, vertical) else _cars_go_in if vertical else 5.0
