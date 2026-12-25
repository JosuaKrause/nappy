extends RefCounted
## `SiteCrew`: the two who may work at a dug-up sidewalk. Their pictures are the atlas's (`AtlasTable`), which is data, so
## nothing is mocked.

func run(t: TestRunner) -> void:
	_test_every_picture_of_theirs_is_on_a_page(t)
	_test_both_go_round_in_the_same_time(t)
	_test_the_digger_never_stands_still_for_long(t)

func _test_every_picture_of_theirs_is_on_a_page(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var crew := SiteCrew.at(runs_up)
		t.check(crew.size() == 2, "two work there")
		for worker in crew:
			for named in worker.pictures():
				t.check(AtlasTable.baked().has_region(StringName(named)) and AtlasTable.baked().has_region(StringName(named + "_shadow")),
						"%s and its shadow are on a page" % named)

func _test_both_go_round_in_the_same_time(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var crew := SiteCrew.at(runs_up)
		t.check(is_equal_approx(crew[0].round_seconds(), crew[1].round_seconds()), "both begin again together")
		t.check(crew[0].has_shadows() and crew[1].has_shadows(), "each has a shadow of his own")

func _test_the_digger_never_stands_still_for_long(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var digger := SiteCrew.at(runs_up)[1]
		var still := 0.0
		var longest := 0.0
		for step in roundi(digger.round_seconds() / SiteCrew.STEP):
			var now := (step + 0.5) * SiteCrew.STEP
			still = still + SiteCrew.STEP if digger.picture(now) == digger.picture(now + SiteCrew.STEP) else 0.0
			longest = maxf(longest, still)
		t.check(longest < 0.5, "who digs moves on within half a second (%.2f s)" % longest)
