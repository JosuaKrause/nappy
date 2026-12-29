extends RefCounted
## `SixteenDirection`: which of sixteen ways stands for a heading, and what holds it at a boundary.

func run(t: TestRunner) -> void:
	_test_each_way_is_the_nearest_to_its_own_heading(t)
	_test_the_eight_ways_are_every_second_one(t)
	_test_a_heading_that_trembles_at_a_boundary_keeps_its_picture(t)
	_test_a_heading_that_stays_past_the_hold_is_followed(t)

func _at(degrees: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(degrees))

func _test_each_way_is_the_nearest_to_its_own_heading(t: TestRunner) -> void:
	for way in SixteenDirection.COUNT:
		for off: float in [-11.0, 0.0, 11.0]:
			var degrees := way * 360.0 / 16.0 + off
			t.check(SixteenDirection.nearest(_at(degrees)) == way, "%.1f degrees is way %d" % [degrees, way])

func _test_the_eight_ways_are_every_second_one(t: TestRunner) -> void:
	for sector in 8:
		var heading := EightDirection.way(sector)
		t.check(SixteenDirection.nearest(heading) == 2 * sector
				and SixteenDirection.WAYS[2 * sector] == GroundShadow.WAYS[sector],
				"%s of the eight is one of the sixteen, by the same name" % GroundShadow.WAYS[sector])

## On any boundary, the wrap past east among them, a heading that swings by 4 degrees to either side shows one picture
## however often it goes to and fro.
func _test_a_heading_that_trembles_at_a_boundary_keeps_its_picture(t: TestRunner) -> void:
	for way in SixteenDirection.COUNT:
		var boundary := way * 22.5 + 11.25
		for start: int in [way, posmod(way + 1, 16)]:
			var shown := start
			var changes := 0
			for i in 40:
				var next := SixteenDirection.update(shown, _at(boundary + (4.0 if i % 2 == 0 else -4.0)))
				changes += int(next != shown)
				shown = next
			t.check(changes == 0, "at %.2f degrees way %d stands still (%d changes)" % [boundary, start, changes])

func _test_a_heading_that_stays_past_the_hold_is_followed(t: TestRunner) -> void:
	for way in SixteenDirection.COUNT:
		t.check(SixteenDirection.update(way, _at(way * 22.5 + 17.0)) == posmod(way + 1, 16)
				and SixteenDirection.update(way, _at(way * 22.5 - 17.0)) == posmod(way - 1, 16),
				"17 degrees off its middle way %d gives way to the next" % way)
		t.check(SixteenDirection.update(way, _at(way * 22.5 + 180.0)) == posmod(way + 8, 16), "and turned about to the opposite")
