extends RefCounted
## `StreetLoop`: what shuts a street from house to house, one row a thing: the burst water main, whose water never stands
## still, and the fence round street works, which has a shadow and nothing that moves; and the shadow of a fallen
## front's heap (`WallFall`), before each of the four walls. Its pictures are the atlas's (`AtlasTable`), which is
## data, so nothing is mocked. What goes away from the camera is cut by the lines under its feet, which are read
## against its own picture.

const THINGS: Array[StringName] = [&"burst_water_main", &"works_fence"]
const MAIN := &"burst_water_main"
const FENCE := &"works_fence"

func run(t: TestRunner) -> void:
	_test_what_moves_is_on_a_page_by_number_and_what_stands_still_on_one_of_colors(t)
	_test_a_round_shows_every_picture_and_begins_again(t)
	_test_a_row_of_barricades_stands_at_either_end_of_the_ground_it_shuts(t)
	_test_a_row_that_goes_away_is_cut_where_its_trestles_stand(t)
	_test_it_stands_for_itself_by_a_small_picture_in_its_colors(t)
	_test_each_kind_of_street_has_a_hole_of_its_own(t)
	_test_the_fence_shows_every_point_of_its_picture_once(t)
	_test_the_fences_posts_are_cut_where_they_stand(t)
	_test_the_fence_and_a_heap_have_a_shadow_and_it_is_on_a_page(t)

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
			t.check(moving == int(thing == MAIN), "%s: its water moves and nothing else does (%d)" % [thing, moving])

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
	for is_paved: bool in [false, true]:
		var rows: Dictionary[String, bool] = {}
		var parts: Array[StreetLoop.Part] = []
		for part in StreetLoop.of(MAIN).on_a_street(false, is_paved).parts():
			if part.piece().parts()[0].has_area():
				rows[part.pictures()[0]] = true
				parts.append(part)
		t.check(rows.size() == 2, "it has a row at either end (%s)" % [rows.keys()])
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
		t.check(table.has_region(StringName(icon))
				and not _loops_of(thing).any(func(loop: StreetLoop.Loop) -> bool: return icon in loop.pictures()),
				"%s has a small picture of its own" % thing)
		t.check(not table.has_region(StringName(AtlasLibrary.COLORS_OF % table.group_of(StringName(icon)))),
				"%s is on a page of colors" % icon)

func _test_each_kind_of_street_has_a_hole_of_its_own(t: TestRunner) -> void:
	var first := {}
	for loop in _loops_of(MAIN):
		first[loop.pictures()[0]] = true
	t.check(first.size() == 4, "it has a hole for each of the four streets (%d)" % first.size())

func _the_fence(runs_up: bool) -> Array[StreetLoop.Part]:
	return StreetLoop.of(FENCE).on_a_street(runs_up, true).parts()

## The parts of a canvas a part of the fence shows, all of it where it is in one piece.
func _shown_by(part: StreetLoop.Part, image: Image) -> Array[Rect2]:
	var whole: Array[Rect2] = [Rect2(Vector2.ZERO, image.get_size())]
	return part.piece().parts() if part.piece().parts()[0].has_area() else whole

func _test_the_fence_shows_every_point_of_its_picture_once(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var parts := _the_fence(runs_up)
		var image := Image.load_from_file("res://art/%s.png" % parts[0].pictures()[0])
		var wrong := 0
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).a == 0.0:
					continue
				var times := 0
				for part in parts:
					for shown in _shown_by(part, image):
						times += int(shown.has_point(Vector2(x, y)))
				wrong += int(times != 1)
		t.check(wrong == 0, "running %s: every point of it is in one part (%d are not)" % ["up" if runs_up else "across", wrong])

## **On a street running across the fence goes away from the camera.** Each of its ten feet ends a part, on the line the foot's outer end
## ends on: something is drawn there on that line and nothing on the one under it. A sign is one part, sorted on its last line. What
## lies on the ground between the two rows is under her from the far wall to the near one.
func _test_the_fences_posts_are_cut_where_they_stand(t: TestRunner) -> void:
	var parts := _the_fence(false)
	var image := Image.load_from_file("res://art/%s.png" % parts[0].pictures()[0])
	var used := image.get_used_rect()
	var feet := {used.position.x: 0, used.end.x - 1: 0}
	var signs := 0
	for part in parts:
		var stands_on := int(part.middle().y + part.piece().foot())
		var shown := part.piece().parts()[0]
		var last := 0.0
		for band in part.piece().parts():
			last = maxf(last, band.end.y)
		if shown.size.x > image.get_width() * 0.5:
			t.check(stands_on < used.get_center().y and last >= used.end.y, "what lies on the ground is sorted at its far end (line %d)" % stands_on)
			continue
		t.check(stands_on == int(last), "a post or a sign is sorted on its last line (%d of %d)" % [stands_on, last])
		var outer := -1
		for column: int in feet:
			outer = column if column >= shown.position.x and column < shown.end.x else outer
		signs += int(outer < 0)
		if outer >= 0:
			feet[outer] = int(feet[outer]) + 1
			t.check(_is_drawn_near(image, outer, stands_on - 1) and not _is_drawn_near(image, outer, stands_on),
					"a post ends where its foot does (line %d)" % stands_on)
	t.check(signs == 2 and feet.values() == [5, 5], "two signs, and a row of five feet at either end (%d, %s)" % [signs, feet])

## Whether anything is drawn on `line` within 3 px of the column `outer`, where a foot's end is and the mesh is not.
func _is_drawn_near(image: Image, outer: int, line: int) -> bool:
	for column in range(maxi(0, outer - 3), mini(image.get_width(), outer + 4)):
		if image.get_pixel(column, line).a > 0.0:
			return true
	return false

func _test_the_fence_and_a_heap_have_a_shadow_and_it_is_on_a_page(t: TestRunner) -> void:
	for loop in _loops_of(MAIN):
		t.check(loop.shadow() == &"", "ground torn open casts none")
	for runs_up: bool in [false, true]:
		_has_its_shadow_on_a_page(t, FENCE, runs_up)
	# A wall's heap lies on the street before it: north and south on one running across, west and east on one running up.
	for wall: WallFall.Wall in WallFall.Wall.values():
		_has_its_shadow_on_a_page(t, WallFall.heap_of(wall, 0), wall in [WallFall.Wall.WEST, WallFall.Wall.EAST])

func _has_its_shadow_on_a_page(t: TestRunner, thing: StringName, runs_up: bool) -> void:
	var loop := StreetLoop.of(thing).on_a_street(runs_up, true)
	var named := loop.shadow()
	var on_a_page := AtlasTable.baked().has_region(named)
	t.check(on_a_page, "%s has a shadow on a page (%s)" % [thing, named])
	if on_a_page:
		var size := EventPictures.native_size(String(named))
		t.check(Rect2(Vector2.ZERO, size).has_point(loop.middle_of_the_shadow()), "and the middle of its street is on it")
