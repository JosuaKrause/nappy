extends RefCounted
## **An order drawn from names** (`SeededOrder`) is even: over many cities no street and no corner of the city comes
## first far more often than another, and the two sides of a street do not follow each other. Asked of the names of a drawn
## lattice's sides, which differ in their last characters alone; no city is made.
##
## Each bound lies far outside what an even draw gives and far inside what an order by the raw hash of the names gives,
## which the comment beside it says.

const CITIES := 500

func run(t: TestRunner) -> void:
	var sides: Array[Vector4i] = []
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			for way in 2:
				for lane in Lattices.game().streets(way == 1).curb_lanes():
					sides.append(Vector4i(x, y, way, lane))
	_test_every_side_comes_first_about_as_often(t, sides)
	_test_the_same_names_come_in_the_same_order(t, sides)

static func _names(city: int, sides: Array[Vector4i]) -> Array[String]:
	var names: Array[String] = []
	for side in sides:
		names.append("a_kind:%d:%s:%d" % [city, Vector3i(side.x, side.y, side.z), side.w])
	return names

func _test_every_side_comes_first_about_as_often(t: TestRunner, sides: Array[Vector4i]) -> void:
	var firsts := {}
	var corners := {}
	var together := 0
	for i in CITIES:
		var order := SeededOrder.of(_names(505050 + 13 * i, sides))
		var first := sides[order[0]]
		firsts[first] = firsts.get(first, 0) + 1
		var corner := Vector2i(first.x * 2 / Tuning.CITY_BLOCKS.x, first.y * 2 / Tuning.CITY_BLOCKS.y)
		corners[corner] = corners.get(corner, 0) + 1
		for at in range(1, order.size()):
			# The two sides of a street are named one after the other.
			if order[at] / 2 == order[at - 1] / 2:
				together += 1
	# An even draw brings about 310 of the 484 sides first in as many cities, the raw hash under 130.
	t.check(firsts.size() > 230, "%d of %d sides come first somewhere" % [firsts.size(), sides.size()])
	var most: int = firsts.values().max()
	t.check(most <= 10, "none of them in more than 10 of %d cities (%d), where 1 is even" % [CITIES, most])
	# The corners are 6 and 5 blocks a side, so an even draw gives them 103 to 149.
	t.check(corners.size() == 4 and corners.values().min() > 60 and corners.values().max() < 200,
			"each corner of the city about as often as its size (%s)" % [corners])
	# One pair a city by chance, and by the raw hash all 242.
	t.check(together < 3 * CITIES, "the two sides of a street follow each other %.1f times a city"
			% (float(together) / CITIES))

func _test_the_same_names_come_in_the_same_order(t: TestRunner, sides: Array[Vector4i]) -> void:
	var names := _names(4242, sides)
	var order := SeededOrder.of(names)
	t.check(order == SeededOrder.of(names) and order != SeededOrder.of(_names(4243, sides)),
			"the same names come in the same order, another city's in another")
	var gone := order[0]
	names.remove_at(gone)
	var without: Array[int] = []
	for at in SeededOrder.of(names):
		without.append(at if at < gone else at + 1)
	t.check(without == order.slice(1), "and one left out moves no other")
