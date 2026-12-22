extends RefCounted
## `GroundRule`: which share each length is asked by, and the map that hands the rule out, its lattice's own on a map with
## streets and the one it was handed on a map with none.

func run(t: TestRunner) -> void:
	_test_each_length_has_its_own_share(t)
	_test_a_map_hands_out_its_lattices_rule_or_the_one_it_was_handed(t)
	_test_the_words_asked_for_are_the_rule_or_refused_by_name(t)

## Asked with the two settings apart, so a reading of the wrong one is wrong here.
func _test_each_length_has_its_own_share(t: TestRunner) -> void:
	var drawn := GroundRules.plain().drawn().pace(Vector2.UP)
	for rule in GroundRules.of_every_kind():
		var speeds := float(rule.words().get_slice(" ", 0))
		t.close_to(rule.travel().pace(Vector2.UP), speeds, "under %s a mover goes up the screen by the share of speeds" % rule.words())
		t.close_to(rule.drawn().pace(Vector2.UP), drawn, "and the pictures show what they show whatever the settings are")
		for other in GroundRules.of_every_kind():
			t.check(rule.same_as(other) == (rule.words() == other.words()), "%s and %s" % [rule.words(), other.words()])

func _test_a_map_hands_out_its_lattices_rule_or_the_one_it_was_handed(t: TestRunner) -> void:
	var rule := GroundRule.new(0.7, 0.9)
	t.check(CityMap.new(Lattices.under(rule)).ground_rule() == rule, "a city's map hands out its lattice's")
	t.check(GroundRules.open_ground(rule).ground_rule() == rule, "a map with no streets the one it was handed")
	t.check(WorldMap.open_ground().ground_rule().same_as(GroundRule.shipped()), "and one handed none the shipped one")

## The speeds first and then the distances, both ends of the range taken; anything else leaves the shipped rule and names
## what was said.
func _test_the_words_asked_for_are_the_rule_or_refused_by_name(t: TestRunner) -> void:
	var asked := GroundRule.read({"up-the-screen": "0.643,0.8"})
	t.check(asked.same_as(GroundRule.new(0.643, 0.8)) and asked.refusal() == "", "0.643,0.8 is %s" % asked.words())
	t.check(GroundRule.read({"up-the-screen": "%s,1" % GroundRule.LEAST}).refusal() == "", "both ends of the range are taken")
	t.check(GroundRule.read({}).same_as(GroundRule.shipped()) and GroundRule.read({}).refusal() == "",
			"asked for nothing it is the shipped one")
	for said: String in ["0.39,1", "1,1.01", "fast,1", "0.8", "", "0.8,0.8,0.8"]:
		var refused := GroundRule.read({"up-the-screen": said})
		t.check(refused.same_as(GroundRule.shipped()) and refused.refusal().begins_with("up-the-screen '%s'" % said),
				"'%s' is refused by name: %s" % [said, refused.refusal()])
