extends RefCounted
## `SidewalkFilling`: what fills a sidewalk from the houses to the curb, one row a thing. Its pictures are the atlas's
## (`AtlasTable`), which is data, so nothing is mocked.

const THINGS: Array[StringName] = [&"restaurant", &"dumpster", &"scaffolding", &"dug_up_sidewalk", &"market_stall"]

func run(t: TestRunner) -> void:
	_test_every_picture_is_on_its_page_and_holds_its_own_middle(t)
	_test_it_is_as_wide_as_whatever_sidewalk_it_stands_on(t)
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
