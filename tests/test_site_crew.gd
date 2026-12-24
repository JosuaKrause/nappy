extends RefCounted
## `SiteCrew`: the two who may work at a dug-up sidewalk. Their pictures are the atlas's (`AtlasTable`), which is data, so
## nothing is mocked.

func run(t: TestRunner) -> void:
	_test_every_picture_of_theirs_is_on_a_page(t)
	_test_both_go_round_together_and_begin_again(t)
	_test_the_digger_never_stands_still_for_long(t)

func _test_every_picture_of_theirs_is_on_a_page(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var crew := SiteCrew.at(runs_up)
		t.check(crew.size() == 2, "two work there")
		for worker in crew:
			for named in worker.pictures():
				t.check(AtlasTable.baked().has_region(StringName(named)) and AtlasTable.baked().has_region(StringName(named + "_shadow")),
						"%s and its shadow are on a page" % named)

func _test_both_go_round_together_and_begin_again(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		for worker in SiteCrew.at(runs_up):
			var shown := {}
			for step in roundi(SiteCrew.round_seconds() / SiteCrew.STEP):
				var now := (step + 0.5) * SiteCrew.STEP
				shown[worker.picture(now)] = true
				t.check(worker.picture(now) == worker.picture(now + SiteCrew.round_seconds()),
						"a round later he is where he was at %.2f s" % now)
				t.check(worker.shadow(now) == StringName(worker.picture(now) + "_shadow"), "his shadow is his own at %.2f s" % now)
			t.check(shown.size() == worker.pictures().size(), "a round shows every picture of his (%d of %d)"
					% [shown.size(), worker.pictures().size()])

func _test_the_digger_never_stands_still_for_long(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var digger := SiteCrew.at(runs_up)[1]
		var still := 0.0
		var longest := 0.0
		for step in roundi(SiteCrew.round_seconds() / SiteCrew.STEP):
			var now := (step + 0.5) * SiteCrew.STEP
			still = still + SiteCrew.STEP if digger.picture(now) == digger.picture(now + SiteCrew.STEP) else 0.0
			longest = maxf(longest, still)
		t.check(longest < 0.5, "who digs moves on within half a second (%.2f s)" % longest)
