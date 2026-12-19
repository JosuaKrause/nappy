extends RefCounted
## `StreetNetwork.route_count()`, how many street-disjoint routes lead from the doorstep street to a
## calm area, counted up to a cap: asked alone, on the lattice with every street closed but the few
## a case opens, so the route a case reads is the one it drew. No city, no map, no calm area: the
## graph is handed the streets it may use.
##
## **The lattice is the real one**, `StreetNetwork.new()`, a function of `Tuning.CITY_BLOCKS` alone
## that every city shares, so a street's key here is the key it has in the game. Junction (x, y) is
## the corner a segment key `(x, y, 0)` runs east from and `(x, y, 1)` runs south from.
##
## **Two things the count owes the guarantee that keeps every day winnable**, which no other suite
## holds on a case built to fail it: a closed street carries no route (the production `closed` set is
## `CityMap.blocked_segments()`, the absent streets inside a calm zone with today's closures, so a
## street that kept its capacity would run a route through a park), and the count stops at the cap it
## was asked for. The residual back edge of the max flow has no case here, because no input can tell
## it from its absence: every street already carries a unit in each direction, which is what lets
## the second augmentation cancel the first, and the doorstep has two exits, so the flow is never
## more than two augmentations long.

func run(t: TestRunner) -> void:
	_test_a_closed_street_carries_no_route(t)
	_test_a_route_through_a_closed_street_is_not_a_second_route(t)
	_test_the_count_stops_at_its_cap(t)
	_test_a_street_is_as_wide_as_the_streets_running_its_way(t)

## Every street of the lattice but the ones named, as the `closed` set `route_count()` is handed.
func _all_closed_but(network: StreetNetwork, open: Array[Vector3i]) -> Dictionary:
	var closed := {}
	for segment in network.segments():
		if not open.has(segment.key()):
			closed[segment.key()] = true
	return closed

func _access(network: StreetNetwork, key: Vector3i) -> Array[StreetNetwork.Segment]:
	var access: Array[StreetNetwork.Segment] = [network.by_key(key)]
	return access

## The doorstep street runs south from junction (0, 0). A chain of four streets along the top row
## leads east to the street the calm area opens onto.
func _test_a_closed_street_carries_no_route(t: TestRunner) -> void:
	var network := StreetNetwork.new(Lattices.game())
	var home := network.by_key(Vector3i(0, 0, 1))
	var arrive := Vector3i(4, 0, 0)
	var chain: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(2, 0, 0),
			Vector3i(3, 0, 0), arrive]
	t.check(network.route_count(home, _access(network, arrive), _all_closed_but(network, chain)) == 1,
			"an unbroken chain of open streets is one route")
	var gaps: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(2, 0, 0), Vector3i(3, 0, 0)]
	for gap: Vector3i in gaps:
		var open := chain.duplicate()
		open.erase(gap)
		var closed := _all_closed_but(network, open)
		t.check(network.route_count(home, _access(network, arrive), closed) == 0,
				"a chain with the street %s closed is no route at all" % [gap])
	var nothing: Array[Vector3i] = [arrive]
	t.check(network.route_count(home, _access(network, arrive),
			_all_closed_but(network, nothing)) == 0,
			"with every street but the calm area's own closed there is no route")

## Two routes of two and three streets from the doorstep (junctions (0, 0) and (0, 1)) to the
## street at (2, 0): the top row, and the row below with the last step up. A closure on the second
## leaves one, never two, since the closed street is not a street a route can take.
func _test_a_route_through_a_closed_street_is_not_a_second_route(t: TestRunner) -> void:
	var network := StreetNetwork.new(Lattices.game())
	var home := network.by_key(Vector3i(0, 0, 1))
	var arrive := Vector3i(2, 0, 0)
	var top: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0)]
	var below: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(2, 0, 1)]
	var open: Array[Vector3i] = [arrive]
	open.append_array(top)
	open.append_array(below)
	t.check(network.route_count(home, _access(network, arrive), _all_closed_but(network, open)) == 2,
			"the top row and the row below are two routes")
	var cut := open.duplicate()
	cut.erase(Vector3i(2, 0, 1))
	t.check(network.route_count(home, _access(network, arrive), _all_closed_but(network, cut)) == 1,
			"closing the last street of the lower row leaves one route")
	var shared := open.duplicate()
	shared.erase(Vector3i(1, 0, 0))
	t.check(network.route_count(home, _access(network, arrive),
			_all_closed_but(network, shared)) == 1,
			"closing a street of the top row leaves the lower row alone")

## The same two routes, counted up to a cap: a cap is a ceiling, so one asked for one is one.
func _test_the_count_stops_at_its_cap(t: TestRunner) -> void:
	var network := StreetNetwork.new(Lattices.game())
	var home := network.by_key(Vector3i(0, 0, 1))
	var arrive := Vector3i(2, 0, 0)
	var open: Array[Vector3i] = [arrive, Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0),
			Vector3i(1, 1, 0), Vector3i(2, 0, 1)]
	var closed := _all_closed_but(network, open)
	t.check(network.route_count(home, _access(network, arrive), closed, 0) == 0,
			"a cap of none counts none")
	t.check(network.route_count(home, _access(network, arrive), closed, 1) == 1,
			"a cap of one stops at one although two routes are open")
	t.check(network.route_count(home, _access(network, arrive), closed, 2) == 2,
			"a cap of two counts both routes")

## A street's section is that of the streets running its way: a street running down the screen (key `z` of 1) is seven
## tiles wide on a lattice whose streets up are seven and across are six, one running east (`z` of 0) six.
func _test_a_street_is_as_wide_as_the_streets_running_its_way(t: TestRunner) -> void:
	var network := StreetNetwork.new(Lattices.seven_up_six_across(8, 2))
	t.check(network.by_key(Vector3i(1, 1, 1)).section().width() == 7, "a street running up the screen is seven tiles wide")
	t.check(network.by_key(Vector3i(1, 1, 0)).section().width() == 6, "a street running across it is six")
