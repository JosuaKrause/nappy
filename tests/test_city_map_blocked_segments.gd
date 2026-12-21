extends RefCounted
## `CityMap.blocked_segments()`, the lattice as a route search must see it: the streets this city
## never had, plus whatever today has shut on top of them. Every route search is handed it, and a
## closure left out of it lets a route run through ground that is shut.
##
## A hand-built map with one street taken out of its lattice and no generator: the answer is the
## set of keys the map was told are absent and the keys it is handed.

const ABSENT := Vector3i(3, 3, 0)
const CLOSED := Vector3i(5, 2, 1)

func run(t: TestRunner) -> void:
	_test_the_absent_streets_are_blocked_with_nothing_closed(t)
	_test_todays_closures_are_blocked_with_the_absent_streets(t)
	_test_the_answer_is_a_copy(t)

func _map() -> CityMap:
	var map := CityMap.new(Lattices.game(), Vector2i(8, 8))
	map.mark_street_absent(ABSENT)
	return map

func _test_the_absent_streets_are_blocked_with_nothing_closed(t: TestRunner) -> void:
	var blocked := _map().blocked_segments()
	t.check(blocked.size() == 1 and blocked.has(ABSENT),
			"with nothing closed the blocked streets are the absent one (%s)" % [blocked.keys()])

func _test_todays_closures_are_blocked_with_the_absent_streets(t: TestRunner) -> void:
	var blocked := _map().blocked_segments({CLOSED: true})
	t.check(blocked.size() == 2 and blocked.has(ABSENT) and blocked.has(CLOSED),
			"a closed street is blocked beside the absent one (%s)" % [blocked.keys()])

## What the caller does with the answer, adding its own closures to it, leaves the map's lattice alone.
func _test_the_answer_is_a_copy(t: TestRunner) -> void:
	var map := _map()
	map.blocked_segments({CLOSED: true})[Vector3i(1, 1, 1)] = true
	t.check(map.has_street(Vector3i(1, 1, 1)) and map.blocked_segments().size() == 1,
			"a key added to an answer is not a street the map lost")
	var bare := map.blocked_segments()
	bare[Vector3i(2, 2, 0)] = true
	t.check(map.has_street(Vector3i(2, 2, 0)) and map.blocked_segments().size() == 1,
			"the answer with nothing closed is a copy too")
