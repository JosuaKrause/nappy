extends RefCounted
## `SidewalkFilling`: what fills a sidewalk from the houses to the curb, one row a thing. Its pictures are the atlas's
## (`AtlasTable`), which is data, so nothing is mocked.

const THINGS: Array[StringName] = [&"restaurant", &"dumpster", &"scaffolding"]

func run(t: TestRunner) -> void:
	_test_every_picture_is_on_its_page_and_holds_its_own_middle(t)
	_test_it_is_as_wide_as_whatever_sidewalk_it_stands_on(t)
	_test_a_scaffold_has_no_picture_for_the_sidewalk_that_shows_no_front(t)

func _test_every_picture_is_on_its_page_and_holds_its_own_middle(t: TestRunner) -> void:
	for thing in THINGS:
		var filling := SidewalkFilling.of(thing)
		for place: SidewalkFilling.Place in SidewalkFilling.Place.values():
			var here := filling.at(place)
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

func _test_a_scaffold_has_no_picture_for_the_sidewalk_that_shows_no_front(t: TestRunner) -> void:
	var scaffolding := SidewalkFilling.of(&"scaffolding")
	t.check(not scaffolding.stands_at(SidewalkFilling.Place.LOWER), "no front shows behind the lower sidewalk")
	for place: SidewalkFilling.Place in [SidewalkFilling.Place.UPPER, SidewalkFilling.Place.LEFT, SidewalkFilling.Place.RIGHT]:
		t.check(scaffolding.stands_at(place), "it stands on every other one")
