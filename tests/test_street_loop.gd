extends RefCounted
## `StreetLoop`: what shuts a street from house to house and never stands still, one row a thing. Its pictures are the
## atlas's (`AtlasTable`), which is data, so nothing is mocked.

const THINGS: Array[StringName] = [&"burst_water_main"]

func run(t: TestRunner) -> void:
	_test_every_picture_is_on_a_page_by_number_and_holds_the_middle_of_its_ground(t)
	_test_a_round_shows_every_picture_and_begins_again(t)
	_test_it_stands_for_itself_by_a_small_picture_in_its_colors(t)
	_test_each_kind_of_street_has_pictures_of_its_own(t)

func _loops_of(thing: StringName) -> Array[StreetLoop.Loop]:
	var found: Array[StreetLoop.Loop] = []
	for runs_up: bool in [false, true]:
		for is_paved: bool in [false, true]:
			found.append(StreetLoop.of(thing).on_a_street(runs_up, is_paved))
	return found

func _test_every_picture_is_on_a_page_by_number_and_holds_the_middle_of_its_ground(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	for thing in THINGS:
		for loop in _loops_of(thing):
			var canvas := EventPictures.native_size(loop.picture(0))
			for named in loop.pictures():
				t.check(table.has_region(StringName(named)), "%s is on a page" % named)
				t.check(table.has_region(StringName(AtlasLibrary.COLORS_OF % table.group_of(StringName(named)))),
						"%s is on a page with its colors" % named)
				t.check(EventPictures.native_size(named) == canvas, "%s is as large as the others of its loop" % named)
			t.check(table.has_region(loop.shadow()), "%s is on a page" % loop.shadow())
			for size: Vector2 in [canvas, EventPictures.native_size(String(loop.shadow()))]:
				t.check(Rect2(Vector2.ZERO, size).has_point(loop.middle()), "the middle of the ground lies on %s" % loop.picture(0))

func _test_a_round_shows_every_picture_and_begins_again(t: TestRunner) -> void:
	for thing in THINGS:
		for loop in _loops_of(thing):
			var shown := {}
			for step in loop.pictures().size():
				var now := (step + 0.5) * StreetLoop.SECONDS_A_PICTURE
				shown[loop.number_at(now)] = true
				t.check(loop.number_at(now) == loop.number_at(now + loop.lasts()), "a round later it is where it was at %.3f s" % now)
			t.check(shown.size() == loop.pictures().size(), "a round shows every picture (%d of %d)"
					% [shown.size(), loop.pictures().size()])

## A thought bubble and a badge lay a picture as it is on its page, where one of a loop holds no colors.
func _test_it_stands_for_itself_by_a_small_picture_in_its_colors(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	for thing in THINGS:
		var icon := StreetLoop.of(thing).icon()
		t.check(table.has_region(StringName(icon)) and not icon in StreetLoop.of(thing).pictures(),
				"%s has a small picture of its own" % thing)
		t.check(not table.has_region(StringName(AtlasLibrary.COLORS_OF % table.group_of(StringName(icon)))),
				"%s is on a page of colors" % icon)

func _test_each_kind_of_street_has_pictures_of_its_own(t: TestRunner) -> void:
	for thing in THINGS:
		var first := {}
		for loop in _loops_of(thing):
			first[loop.picture(0)] = true
		t.check(first.size() == 4, "%s has a loop for each of the four streets (%d)" % [thing, first.size()])
