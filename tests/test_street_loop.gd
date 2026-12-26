extends RefCounted
## `StreetLoop`: what shuts a street from house to house and never stands still, one row a thing. Its pictures are the
## atlas's (`AtlasTable`), which is data, so nothing is mocked. A row of barricades that goes away from the camera is cut by the
## lines under its trestles' feet, which are read against the row's own picture.

const THINGS: Array[StringName] = [&"burst_water_main"]

func run(t: TestRunner) -> void:
	_test_what_moves_is_on_a_page_by_number_and_what_stands_still_on_one_of_colors(t)
	_test_a_round_shows_every_picture_and_begins_again(t)
	_test_a_row_of_barricades_stands_at_either_end_of_the_ground_it_shuts(t)
	_test_a_row_that_goes_away_is_cut_where_its_trestles_stand(t)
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

## **On a street running across, a row goes away from the camera and stands in as many parts as it has trestles**, each sorted at its
## own feet. The parts of a row show every line of its picture once, wall to wall and none further from the next than a tile, and a part
## ends on the line its trestle's outermost leg ends on: the picture's first drawn column is drawn on the last line of it and not on
## the line under that.
func _test_a_row_that_goes_away_is_cut_where_its_trestles_stand(t: TestRunner) -> void:
	for thing in THINGS:
		for is_paved: bool in [false, true]:
			var rows: Dictionary[String, bool] = {}
			var parts: Array[StreetLoop.Part] = []
			for part in StreetLoop.of(thing).on_a_street(false, is_paved).parts():
				if part.piece().parts()[0].has_area():
					rows[part.pictures()[0]] = true
					parts.append(part)
			t.check(rows.size() == 2, "%s has a row at either end (%s)" % [thing, rows.keys()])
			for named in rows:
				_the_parts_are_the_row(t, named, parts.filter(func(part: StreetLoop.Part) -> bool: return part.pictures()[0] == named))

func _the_parts_are_the_row(t: TestRunner, named: String, parts: Array[StreetLoop.Part]) -> void:
	var image := Image.load_from_file("res://art/%s.png" % named)
	var first := image.get_used_rect().position.x
	var under := 0.0
	var widest := 0.0
	var feet: Array[float] = []
	for part in parts:
		var shown := part.piece().parts()[0]
		t.check(shown.position == Vector2(0.0, under) and shown.size.x == image.get_width(),
				"%s: a part begins where the one behind it ends (%s after line %.0f)" % [named, shown, under])
		under = shown.end.y
		t.check(part.piece().foot() == under - part.middle().y, "%s: and is sorted on its last line (%.0f)" % [named, under])
		t.check(image.get_pixel(first, int(under) - 1).a > 0.0 and image.get_pixel(first, int(under)).a == 0.0,
				"%s: where its trestle's leg ends (line %.0f)" % [named, under])
		if not feet.is_empty():
			widest = maxf(widest, part.piece().foot() - feet[-1])
		feet.append(part.piece().foot())
	t.check(under >= image.get_used_rect().end.y, "%s: the parts show all of it (%.0f of %d lines)" % [named, under, image.get_used_rect().end.y])
	t.check(widest <= Tuning.TILE_SIZE and feet[-1] - feet[0] > 6 * Tuning.TILE_SIZE,
			"%s: wall to wall, no two further apart than a tile (%d of them, %.0f px at most)" % [named, feet.size(), widest])

## A thought bubble and a badge lay a picture as it is on its page, where one of a loop holds no colors.
func _test_it_stands_for_itself_by_a_small_picture_in_its_colors(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	for thing in THINGS:
		var icon := StreetLoop.of(thing).icon()
		t.check(table.has_region(StringName(icon)) and not icon in StreetLoop.pictures_of(EventDef.Look.BURST_MAIN),
				"%s has a small picture of its own" % thing)
		t.check(not table.has_region(StringName(AtlasLibrary.COLORS_OF % table.group_of(StringName(icon)))),
				"%s is on a page of colors" % icon)

func _test_each_kind_of_street_has_a_hole_of_its_own(t: TestRunner) -> void:
	for thing in THINGS:
		var first := {}
		for loop in _loops_of(thing):
			first[loop.pictures()[0]] = true
		t.check(first.size() == 4, "%s has a hole for each of the four streets (%d)" % [thing, first.size()])
