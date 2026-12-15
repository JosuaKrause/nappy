extends RefCounted
## **`JunctionBoxes`, where the junction boxes lie along a street.** Its answers are the lattice's
## arithmetic, so the suite holds the relationships a car sent from box to box rests on (`WayOn`,
## `EventDirector`): a box holds the coordinates from where it starts to just short of where it
## ends, a car a pixel short of a box comes to that box next, one inside a box has that box behind
## it and the next one past it, and one where it leaves a box has that box behind it. Plain values
## only: it builds nothing.

func run(t: TestRunner) -> void:
	_test_a_box_holds_its_span(t)
	_test_short_of_a_box_that_box_comes_next(t)
	_test_inside_a_box_it_is_behind_her_and_the_next_one_past(t)
	_test_where_a_car_leaves_a_box_that_box_is_behind_it(t)
	_test_a_box_is_as_long_as_the_street_that_crosses_the_car_is_wide(t)

## Each box holds its own span, from where it starts to a pixel short of where it ends, and nothing
## a pixel outside it; its middle lies inside it.
func _test_a_box_holds_its_span(t: TestRunner) -> void:
	for index: int in [1, 3]:
		var low := JunctionBoxes.entry(Lattices.up(), index, true)
		var high := JunctionBoxes.exit(Lattices.up(), index, true)
		t.check(JunctionBoxes.holding(Lattices.up(), low) == index and JunctionBoxes.holding(Lattices.up(), high - 1.0) == index
				and JunctionBoxes.holding(Lattices.up(), JunctionBoxes.centre(Lattices.up(), index)) == index,
				"box %d holds %.0f to %.0f and its middle" % [index, low, high - 1.0])
		t.check(JunctionBoxes.holding(Lattices.up(), low - 1.0) == -1 and JunctionBoxes.holding(Lattices.up(), high) == -1,
				"and not a pixel either side of it")

## A pixel short of a box, driving either way, the box ahead is that box and the box behind the
## one before it, so a leg asked from there crosses it.
func _test_short_of_a_box_that_box_comes_next(t: TestRunner) -> void:
	for forward: bool in [true, false]:
		var along := JunctionBoxes.short_of(Lattices.up(), 2, forward)
		var before := 1 if forward else 3
		t.check(JunctionBoxes.ahead(Lattices.up(), along, forward) == 2
				and JunctionBoxes.behind(Lattices.up(), along, forward) == before
				and JunctionBoxes.past(Lattices.up(), along, forward) == 2,
				"short of box 2 driving %s, box 2 is ahead and box %d behind"
				% ["up" if forward else "down", before])

## Inside a box she stands in it: it is the box ahead of her and behind her, and the first box
## wholly past her is the next one along.
func _test_inside_a_box_it_is_behind_her_and_the_next_one_past(t: TestRunner) -> void:
	var along := JunctionBoxes.centre(Lattices.up(), 2)
	for forward: bool in [true, false]:
		var next := 3 if forward else 1
		t.check(JunctionBoxes.ahead(Lattices.up(), along, forward) == 2
				and JunctionBoxes.behind(Lattices.up(), along, forward) == 2
				and JunctionBoxes.past(Lattices.up(), along, forward) == next,
				"inside box 2 going %s, it is ahead and behind and box %d is past"
				% ["up" if forward else "down", next])

## Where a car leaves a box, every leg's end, that box is the one behind it, so the next leg
## starts from it.
func _test_where_a_car_leaves_a_box_that_box_is_behind_it(t: TestRunner) -> void:
	for forward: bool in [true, false]:
		var along := JunctionBoxes.exit(Lattices.up(), 2, forward)
		t.check(JunctionBoxes.behind(Lattices.up(), along, forward) == 2,
				"leaving box 2 going %s at %.0f, it is behind" % ["up" if forward else "down", along])

## **A box is as long along a car's street as the street that crosses it is wide**, whichever way the car
## drives, on a lattice whose streets are seven tiles wide up the screen and six across it: one that
## asked the car's own street would size every box wrong on one of the two.
func _test_a_box_is_as_long_as_the_street_that_crosses_the_car_is_wide(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	for vertical: bool in [true, false]:
		var crossing := lattice.cross_streets(vertical)
		for forward: bool in [true, false]:
			t.check(is_equal_approx(absf(JunctionBoxes.exit(crossing, 2, forward)
					- JunctionBoxes.entry(crossing, 2, forward)), crossing.width_px())
					and JunctionBoxes.holding(crossing, JunctionBoxes.centre(crossing, 2)) == 2,
					"driving %s %s a box is %.0f px long and holds its middle"
					% ["up" if vertical else "across", "forward" if forward else "back", crossing.width_px()])
