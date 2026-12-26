extends RefCounted
## `SidewalkFilling`: what fills a sidewalk from the houses to the curb, one row a thing. Its pictures are the atlas's
## (`AtlasTable`), which is data, so nothing is mocked. How far each is drawn past the middle of its ground is read off the
## pictures' own files and held against the numbers the row keeps.

const THINGS: Array[StringName] = [&"restaurant", &"dumpster", &"scaffolding", &"dug_up_sidewalk", &"market_stall"]

func run(t: TestRunner) -> void:
	_test_every_picture_is_on_its_page_and_holds_its_own_middle(t)
	_test_it_is_as_wide_as_whatever_sidewalk_it_stands_on(t)
	_test_it_reaches_as_far_along_its_street_as_it_is_drawn_and_no_further(t)
	_test_a_dumpster_moved_to_a_window_is_clear_of_the_corner(t)
	_test_a_scaffold_has_no_picture_for_the_sidewalk_that_shows_no_front(t)
	_test_only_the_stall_has_a_front_and_shows_it_the_way_it_faces(t)
	_test_the_dumpster_has_its_chute_only_turned_to_a_house(t)

func _test_every_picture_is_on_its_page_and_holds_its_own_middle(t: TestRunner) -> void:
	for thing in THINGS:
		var filling := SidewalkFilling.of(thing)
		var ways: Array[SidewalkFilling.Picture] = []
		for place: SidewalkFilling.Place in SidewalkFilling.Place.values():
			for toward: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				ways.append(filling.at(place, toward))
		for here in ways:
			for canvas: Array in [[here.picture(), here.middle()], [String(here.shadow()), here.middle_of_the_shadow()]]:
				var named: String = canvas[0]
				var middle: Vector2 = canvas[1]
				t.check(AtlasTable.baked().has_region(StringName(named)), "%s is on a page" % named)
				t.check(Rect2(Vector2.ZERO, EventPictures.native_size(named)).has_point(middle),
						"the middle of the ground lies on %s" % named)
		t.check(filling.icon() in filling.pictures(), "%s stands for itself by a picture of its own" % thing)

func _test_it_is_as_wide_as_whatever_sidewalk_it_stands_on(t: TestRunner) -> void:
	for thing in THINGS:
		for wide: float in [64.0, 72.0, 80.0]:
			for runs_up: bool in [false, true]:
				t.check(is_equal_approx(SidewalkFilling.of(thing).half_extents(runs_up, wide).y * 2.0, wide),
						"%s covers a sidewalk of %.0f px" % [thing, wide])

## **What the rule at a house's corner reads is what the pictures show** (`SidewalkFilling.reach_along_its_street()`): on
## every picture it has, the solid pixels (more than half opaque) lie within the reach at both ends of its street, and the
## reach is no further than the widest picture's pixels or the body's own ground: at each end on a street running up, at the
## further of the two on one running across.
func _test_it_reaches_as_far_along_its_street_as_it_is_drawn_and_no_further(t: TestRunner) -> void:
	for thing in THINGS:
		var filling := SidewalkFilling.of(thing)
		for runs_up: bool in [false, true]:
			var drawn := Vector2.ZERO
			var places: Array[SidewalkFilling.Place] = [SidewalkFilling.Place.UPPER, SidewalkFilling.Place.LOWER]
			if runs_up:
				places = [SidewalkFilling.Place.LEFT, SidewalkFilling.Place.RIGHT]
			for place in places:
				if not filling.stands_at(place):
					continue
				for toward: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
					var here := filling.at(place, toward)
					var solid := _solid_box("res://art/%s.png" % here.picture())
					var box := Rect2(Vector2(solid.position) - here.middle(), Vector2(solid.size))
					drawn = drawn.max(Vector2(-box.position.y, box.end.y) if runs_up else Vector2(-box.position.x, box.end.x))
			var reach := filling.reach_along_its_street(runs_up)
			var half := filling.half_extents(runs_up, 80.0).x
			var way := "up" if runs_up else "across"
			t.check(drawn.x <= reach.x and drawn.y <= reach.y, "%s, %s: drawn %s is within its reach %s" % [thing, way, drawn, reach])
			# Across a street the row keeps one number for both sides, so the further of the two is what it is held to.
			var widest := drawn if runs_up else Vector2.ONE * maxf(drawn.x, drawn.y)
			t.check(reach.x <= maxf(widest.x, half) and reach.y <= maxf(widest.y, half),
					"%s, %s: its reach %s is no further than what is drawn %s or its ground %.2f" % [thing, way, reach, drawn, half])

## The box of the pixels of the picture at `path` that are more than half opaque (an alpha above 128 of 255).
func _solid_box(path: String) -> Rect2i:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	var bytes := image.get_data()
	var low := image.get_size()
	var high := Vector2i.ZERO
	for y in image.get_height():
		for x in image.get_width():
			if bytes[(y * image.get_width() + x) * 4 + 3] > 128:
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x + 1, y + 1))
	return Rect2i(low, high - low)

## **A dumpster moved to a window keeps to its house by its ground alone**: the seals keep the ground of a moved body her
## radius from both junction boxes (`SealPlanner`), and across a street, the one way a chute hangs, the dumpster is drawn
## no further past its middle than that, so the move asks no corner of its own.
func _test_a_dumpster_moved_to_a_window_is_clear_of_the_corner(t: TestRunner) -> void:
	var filling := SidewalkFilling.of(&"dumpster")
	var reach := filling.reach_along_its_street(false)
	var kept := filling.half_extents(false, 80.0).x + Tuning.PLAYER_BODY_RADIUS
	t.check(maxf(reach.x, reach.y) <= kept, "the dumpster reaches %.0fpx across, within the %.0fpx its ground is kept"
			% [maxf(reach.x, reach.y), kept])

func _test_a_scaffold_has_no_picture_for_the_sidewalk_that_shows_no_front(t: TestRunner) -> void:
	var scaffolding := SidewalkFilling.of(&"scaffolding")
	t.check(not scaffolding.stands_at(SidewalkFilling.Place.LOWER), "no front shows behind the lower sidewalk")
	for place: SidewalkFilling.Place in [SidewalkFilling.Place.UPPER, SidewalkFilling.Place.LEFT, SidewalkFilling.Place.RIGHT]:
		t.check(scaffolding.stands_at(place), "it stands on every other one")

func _test_only_the_stall_has_a_front_and_shows_it_the_way_it_faces(t: TestRunner) -> void:
	for thing in THINGS:
		var filling := SidewalkFilling.of(thing)
		t.check(filling.turns() == (thing == &"market_stall"), "%s has a front or has none" % thing)
		for pair: Array in [[SidewalkFilling.Place.UPPER, Vector2.LEFT, Vector2.RIGHT],
				[SidewalkFilling.Place.LEFT, Vector2.UP, Vector2.DOWN]]:
			var place: SidewalkFilling.Place = pair[0]
			var one: Vector2 = pair[1]
			var other: Vector2 = pair[2]
			if place == SidewalkFilling.Place.LEFT or thing != &"dumpster":
				t.check((filling.at(place, one).picture() != filling.at(place, other).picture()) == filling.turns(),
						"%s shows another side to each way only with a front" % thing)

func _test_the_dumpster_has_its_chute_only_turned_to_a_house(t: TestRunner) -> void:
	var dumpster := SidewalkFilling.of(&"dumpster")
	t.check(dumpster.at(SidewalkFilling.Place.UPPER, Vector2.UP).hangs_from_a_window(), "below a window it has its chute")
	t.check(not dumpster.at(SidewalkFilling.Place.UPPER, Vector2.RIGHT).leans_on_a_front(),
			"on the same sidewalk with no house behind it, it has none")
	for toward: Vector2 in [Vector2.UP, Vector2.RIGHT]:
		t.check(not dumpster.at(SidewalkFilling.Place.LOWER, toward).leans_on_a_front(), "on the lower one it never has")
