extends RefCounted
## `StreetLoop`: what shuts a street from house to house and never stands still, one row a thing. Its pictures are the
## atlas's (`AtlasTable`), which is data, so nothing is mocked.

const THINGS: Array[StringName] = [&"burst_water_main"]

func run(t: TestRunner) -> void:
	_test_what_moves_is_on_a_page_by_number_and_what_stands_still_on_one_of_colors(t)
	_test_a_round_shows_every_picture_and_begins_again(t)
	_test_a_row_of_barricades_stands_at_either_end_of_the_ground_it_shuts(t)
	_test_it_stands_for_itself_by_a_small_picture_in_its_colors(t)
	_test_each_kind_of_street_has_a_hole_of_its_own(t)

func _loops_of(thing: StringName) -> Array[StreetLoop.Loop]:
	var found: Array[StreetLoop.Loop] = []
	for runs_up: bool in [false, true]:
		for is_paved: bool in [false, true]:
			found.append(StreetLoop.of(thing).on_a_street(runs_up, is_paved))
	return found

func _is_by_number(table: AtlasTable, picture: String) -> bool:
	return table.has_region(StringName(AtlasLibrary.COLORS_OF % table.group_of(StringName(picture))))

func _test_what_moves_is_on_a_page_by_number_and_what_stands_still_on_one_of_colors(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	for thing in THINGS:
		for loop in _loops_of(thing):
			var moving := 0
			for part in loop.parts():
				var pictures := part.pictures()
				moving += int(pictures.size() > 1)
				for named in pictures:
					t.check(table.has_region(StringName(named)), "%s is on a page" % named)
					t.check(_is_by_number(table, named) == (pictures.size() > 1), "%s is held by number only where it moves" % named)
					t.check(EventPictures.native_size(named) == EventPictures.native_size(pictures[0]),
							"%s is as large as the others of its round" % named)
			t.check(moving == 1, "one part of it moves (%d)" % moving)

func _test_a_round_shows_every_picture_and_begins_again(t: TestRunner) -> void:
	for thing in THINGS:
		for loop in _loops_of(thing):
			for part in loop.parts():
				var shown := {}
				for step in part.pictures().size():
					var now := (step + 0.5) * StreetLoop.SECONDS_A_PICTURE
					shown[part.picture_at(now)] = true
					t.check(part.picture_at(now) == part.picture_at(now + loop.lasts()),
							"a round later it is where it was at %.3f s" % now)
				t.check(shown.size() == part.pictures().size(), "a round shows every picture (%d of %d)"
						% [shown.size(), part.pictures().size()])

## Nobody walks through a barricade, and none stands off the ground that is shut: what is drawn of it ends along its street
## where that ground does, but for what rises above the farther row on a street running up.
func _test_a_row_of_barricades_stands_at_either_end_of_the_ground_it_shuts(t: TestRunner) -> void:
	for thing in THINGS:
		for runs_up: bool in [false, true]:
			var half := StreetLoop.of(thing).half_extents(runs_up, 0.0)
			var seen := Rect2()
			for part in StreetLoop.of(thing).on_a_street(runs_up, false).parts():
				var canvas := Rect2(-part.middle(), EventPictures.native_size(part.pictures()[0]))
				seen = canvas if not seen.has_area() else seen.merge(canvas)
			var ends := [-seen.position.y, seen.end.y] if runs_up else [-seen.position.x, seen.end.x]
			# A canvas has 2 px to 3 px of margin.
			t.check(absf(float(ends[1]) - half.x) <= 3.0, "its picture ends where the shut ground does (%s of %s)" % [ends[1], half.x])
			t.check(float(ends[0]) >= half.x and (runs_up or float(ends[0]) <= half.x + 3.0),
					"and begins where it does (%s of %s)" % [ends[0], half.x])

## A thought bubble and a badge lay a picture as it is on its page, where one of a loop holds no colors.
func _test_it_stands_for_itself_by_a_small_picture_in_its_colors(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	for thing in THINGS:
		var icon := StreetLoop.of(thing).icon()
		t.check(table.has_region(StringName(icon)) and not icon in StreetLoop.of(thing).pictures(),
				"%s has a small picture of its own" % thing)
		t.check(not table.has_region(StringName(AtlasLibrary.COLORS_OF % table.group_of(StringName(icon)))),
				"%s is on a page of colors" % icon)

func _test_each_kind_of_street_has_a_hole_of_its_own(t: TestRunner) -> void:
	for thing in THINGS:
		var first := {}
		for loop in _loops_of(thing):
			first[loop.pictures()[0]] = true
		t.check(first.size() == 4, "%s has a hole for each of the four streets (%d)" % [thing, first.size()])
