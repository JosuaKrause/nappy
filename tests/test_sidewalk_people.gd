extends RefCounted
## `SidewalkPeople`: who is at the restaurant's tables and behind the market stall. Their pictures are the atlas's
## (`AtlasTable`), which is data, so nothing is mocked.

func run(t: TestRunner) -> void:
	_test_every_picture_of_theirs_is_on_their_page_and_shows_in_a_round(t)
	_test_everybody_at_a_place_goes_round_in_the_same_time(t)
	_test_no_two_at_the_tables_do_the_same_at_the_same_time(t)

func _places() -> Dictionary[String, Array]:
	var places: Dictionary[String, Array] = {
		"across": SidewalkPeople.at_the_tables_across(),
		"left": SidewalkPeople.at_the_tables_on_the_left(),
		"right": SidewalkPeople.at_the_tables_on_the_right(),
	}
	for way: StringName in [&"west", &"east", &"north", &"south"]:
		places["stall " + way] = SidewalkPeople.behind_the_stall(way)
	return places

func _test_every_picture_of_theirs_is_on_their_page_and_shows_in_a_round(t: TestRunner) -> void:
	var places := _places()
	for place in places:
		t.check(not places[place].is_empty(), "somebody is there (%s)" % place)
		for one: PlacePerson in places[place]:
			var shown := {}
			for step in one.step_at(one.round_seconds() + 0.01):
				shown[one.picture(one.round_seconds() * step / one.step_at(one.round_seconds() + 0.01) + 0.01)] = true
			for named in one.pictures():
				t.check(AtlasTable.baked().group_of(StringName(named)) == SidewalkPeople.PAGE, "%s is on their page" % named)
				t.check(shown.has(named), "%s shows in the round" % named)

func _test_everybody_at_a_place_goes_round_in_the_same_time(t: TestRunner) -> void:
	var places := _places()
	for place in places:
		var first: PlacePerson = places[place][0]
		for one: PlacePerson in places[place]:
			t.check(is_equal_approx(one.round_seconds(), first.round_seconds()) and one.step_at(3.05) == first.step_at(3.05),
					"%s: one redraw a step serves everybody there" % place)

## Two guests who do the same are somewhere else in it, so nothing at the tables happens twice at once.
func _test_no_two_at_the_tables_do_the_same_at_the_same_time(t: TestRunner) -> void:
	for people: Array[PlacePerson] in [SidewalkPeople.at_the_tables_across(), SidewalkPeople.at_the_tables_on_the_left(),
			SidewalkPeople.at_the_tables_on_the_right()]:
		var rounds := {}
		for one in people:
			var numbers := ""
			for step in one.step_at(one.round_seconds() + 0.01):
				numbers += one.picture((step + 0.5) * one.round_seconds() / one.step_at(one.round_seconds() + 0.01)).right(3) + " "
			t.check(not rounds.has(numbers), "%s does what nobody else does just then" % one.picture(0.0).get_file())
			rounds[numbers] = true
