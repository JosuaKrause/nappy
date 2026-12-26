extends RefCounted
## `HintLedger`: the shows each thought-bubble hint has had this run, given back with a lost
## attempt and saved under a key of its own. Built the way the run builds it, as a part of a
## `RunState`, so the registry's own walks (a dawn photograph, a give-back) are what is exercised.

func run(t: TestRunner) -> void:
	_test_a_hint_has_a_few_shows_and_then_none(t)
	_test_the_shows_left_count_down_to_none(t)
	_test_a_refunded_show_is_not_counted(t)
	_test_a_lost_attempt_gives_its_shows_back(t)
	_test_a_show_that_stays_is_not_given_back(t)
	_test_the_ledger_survives_the_save(t)
	_test_a_save_holding_the_ids_of_the_removed_glow_line_loads(t)

func _test_a_hint_has_a_few_shows_and_then_none(t: TestRunner) -> void:
	var ledger := RunState.new().hints()
	var limit := 2
	t.check(ledger.has_shows_left(&"use_zebra", limit), "a hint never shown has shows left")
	ledger.record_show(&"use_zebra")
	t.check(ledger.has_shows_left(&"use_zebra", limit), "one show of two leaves one")
	t.check(ledger.record_show(&"use_zebra") == 2, "a show answers how many the hint has had")
	t.check(not ledger.has_shows_left(&"use_zebra", limit), "the limit is the last show")
	t.check(ledger.has_shows_left(&"walk_wide", limit), "another hint's shows are its own")

func _test_the_shows_left_count_down_to_none(t: TestRunner) -> void:
	var ledger := RunState.new().hints()
	t.check(ledger.shows_left(&"use_zebra", 3) == 3, "a hint never shown has all its shows left")
	ledger.record_show(&"use_zebra")
	t.check(ledger.shows_left(&"use_zebra", 3) == 2, "each show takes one off")
	ledger.refund_show(&"use_zebra")
	t.check(ledger.shows_left(&"use_zebra", 3) == 3, "a show given back is left again")
	for show in 5:
		ledger.record_show(&"use_zebra")
	t.check(ledger.shows_left(&"use_zebra", 3) == 0, "past its limit a hint has none, never fewer")
	t.check(ledger.shows_left(&"walk_wide", 3) == 3, "another hint's shows are its own")

func _test_a_refunded_show_is_not_counted(t: TestRunner) -> void:
	var ledger := RunState.new().hints()
	ledger.record_show(&"turn_back")
	ledger.refund_show(&"turn_back")
	t.check(ledger.record_show(&"turn_back") == 1, "a show given back leaves the count where it was")
	ledger.refund_show(&"walk_wide")
	t.check(ledger.record_show(&"walk_wide") == 1, "and a hint with none to give back stays at none")

func _test_a_lost_attempt_gives_its_shows_back(t: TestRunner) -> void:
	var run := RunState.new()
	run.hints().record_show(&"way_to_park")
	run.run_parts().photograph()
	run.hints().record_show(&"way_to_park")
	run.hints().record_show(&"walk_wide")
	run.run_parts().give_back()
	t.check(run.hints().has_shows_left(&"way_to_park", 2),
			"the shows since the dawn are given back, the ones before it kept")
	t.check(not run.hints().has_shows_left(&"way_to_park", 1), "the one before the dawn stays counted")
	t.check(run.hints().has_shows_left(&"walk_wide", 1), "a hint first shown in the attempt is unshown")

func _test_a_show_that_stays_is_not_given_back(t: TestRunner) -> void:
	var run := RunState.new()
	run.run_parts().photograph()
	run.hints().record_show(&"head_home", true)
	run.hints().record_show(&"way_to_park")
	run.run_parts().give_back()
	t.check(not run.hints().has_shows_left(&"head_home", 1), "a show that stays through a lost day is still counted")
	t.check(run.hints().has_shows_left(&"way_to_park", 1), "the same attempt's other show is given back")
	var json := JSON.new()
	t.check(json.parse(JSON.stringify(run.hints().to_data())) == OK, "its data is JSON-safe")
	var restored := HintLedger.new()
	restored.restore(json.data as Dictionary)
	restored.give_back()
	t.check(not restored.has_shows_left(&"head_home", 1), "and it is still counted after the save and another lost day")

func _test_the_ledger_survives_the_save(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	ledger.record_show(&"back_to_route")
	ledger.record_show(&"back_to_route")
	ledger.photograph()
	var json := JSON.new()
	t.check(json.parse(JSON.stringify(ledger.to_data())) == OK, "its data is JSON-safe")
	var restored := HintLedger.new()
	restored.restore(json.data as Dictionary)
	t.check(not restored.has_shows_left(&"back_to_route", 2), "its shows come back as whole numbers")
	restored.give_back()
	t.check(not restored.has_shows_left(&"back_to_route", 2), "and so does its photograph")
	var fresh := HintLedger.new()
	fresh.restore({})
	t.check(fresh.has_shows_left(&"back_to_route", 1), "a save from before the bubbles loads with none shown")

## A run saved while the HUD still said what a glow means holds the two ids that line counted under. The ledger
## loads such a save as it loads any: the ids stay as counts nobody asks for, nothing is migrated, and every id a
## hint does ask for answers as it did.
func _test_a_save_holding_the_ids_of_the_removed_glow_line_loads(t: TestRunner) -> void:
	var saved := {
		"shown": {"glow_line": 1, "glow_line_cross": 1, "back_to_route": 2},
		"dawn_shown": {"glow_line": 1, "back_to_route": 1},
	}
	var ledger := HintLedger.new()
	ledger.restore(saved)
	t.check(not ledger.has_shows_left(&"back_to_route", 2), "the hints' own counts load beside the ids")
	t.check(ledger.has_shows_left(&"way_to_park", 1), "a hint the save did not count has its shows")
	ledger.give_back()
	t.check(ledger.has_shows_left(&"back_to_route", 2) and not ledger.has_shows_left(&"back_to_route", 1),
			"the dawn's photograph loads too, and a lost attempt gives its shows back")
	var json := JSON.new()
	t.check(json.parse(JSON.stringify(ledger.to_data())) == OK, "and the ledger still writes JSON-safe data")
