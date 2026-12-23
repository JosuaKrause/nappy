extends RefCounted
## `RouteSpec`, how a row travels as one value: a refinement returns a copy and leaves the route it was asked of
## as it was, and a copy made of a copy carries every setting of the route it came from. The stop to look at her
## (`stopping_to_look()`) is the setting a copy could drop: a refinement made after it (a beat, a stop where it
## arrives) must keep it.

func run(t: TestRunner) -> void:
	_test_a_stop_is_a_copy_that_leaves_the_route_as_it_was(t)
	_test_a_copy_of_a_stopping_route_keeps_its_stop(t)

## The route is a walk at 32 px/s down a street, and not stopping.
static func _walk() -> RouteSpec:
	return RouteSpec.at(32.0, RouteSpec.Kind.ALONG_STREET).up_to_tiles(30)

## **A stop is a copy**: the route it was asked of still never stops, and the copy walks as it did.
func _test_a_stop_is_a_copy_that_leaves_the_route_as_it_was(t: TestRunner) -> void:
	var walk := _walk()
	var stopping := walk.stopping_to_look(1.5, 0.25)
	t.check(walk.looks_for() == 0.0 and walk.looks_from_share() == 0.0,
			"the route it was asked of never stops")
	t.check(stopping != walk and stopping.speed() == walk.speed() and stopping.kind() == walk.kind()
			and stopping.tiles(false) == walk.tiles(false) and stopping.tiles(true) == walk.tiles(true),
			"the copy walks as the route did")

## **A route refined after its stop keeps the stop.** Mutation: `_copy()` not carrying it.
func _test_a_copy_of_a_stopping_route_keeps_its_stop(t: TestRunner) -> void:
	var stopping := _walk().stopping_to_look(1.5, 0.25)
	var refined := stopping.pacing().parking_where_it_arrives()
	t.check(refined.looks_for() == stopping.looks_for() and refined.looks_from_share() == stopping.looks_from_share(),
			"a beat that parks where it arrives still stops to look as it did")
