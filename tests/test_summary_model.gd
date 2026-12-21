extends RefCounted
## `SummaryModel`: what each summary screen says, built from a run of the test's own, a day's end
## and `Texts`, with no screen at all — and the run's standing and the resistance tally, worded once
## for the day summary, the brief and the pause.

func run(t: TestRunner) -> void:
	_test_a_won_days_summary_names_the_coming_day(t)
	_test_a_lost_days_summary_says_it_is_tried_again(t)
	_test_a_last_nerve_names_the_checkpoint(t)
	_test_a_lost_sections_summary_carries_its_words(t)
	_test_a_brief_is_the_day_the_nerves_and_the_morning(t)
	_test_an_ending_has_no_continue_and_names_its_day_when_bad(t)
	_test_the_epilogue_names_the_way_out_and_its_clock(t)
	_test_a_total_short_by_a_reload_says_so_under_it(t)
	_test_the_tally_counts_errands_and_contacts_lost(t)

func _run_on(day: int, nerves: int) -> RunState:
	var run := RunState.new()
	run.header().set_day(day)
	run.header().set_nerves(nerves)
	return run

func _ended(result: GameEnums.DayResult, reason := "", elapsed := 0.0) -> DayEnd:
	return DayEnd.new(result, reason, elapsed)

func _test_a_won_days_summary_names_the_coming_day(t: TestRunner) -> void:
	var run := _run_on(5, 3)
	var model := SummaryModel.day_over(run, _ended(GameEnums.DayResult.WON, "", 84.0))
	t.check(model.title_text() == "She fell asleep after 1:24." and model.title_is_a_sentence(),
			"a won day's title is the clock it ended on ('%s')" % model.title_text())
	t.check(model.body("") == "Day 5 of %d\n\nNerves left: ***" % Tuning.RUN_LENGTH_DAYS,
			"its body is the coming day and the nerves carried into it ('%s')" % model.body(""))
	t.check(model.brief_text() == Texts.DAY_BRIEF.get(5, "") and model.heading_text() == "" and model.note_text() == ""
			and model.offers_continue(), "with the morning's line, no heading, no note, and a continue")

func _test_a_lost_days_summary_says_it_is_tried_again(t: TestRunner) -> void:
	var run := _run_on(4, 2)
	run.resistance().set_progress(2)
	var model := SummaryModel.day_over(run, _ended(GameEnums.DayResult.LOST_CRYING,
			Texts.DAY_LOST_CRYING, 84.0))
	t.check(model.title_text() == "She started crying after 1:24. "
			+ Texts.DAY_LOST_CRYING.substr(Texts.DAY_LOST_CRYING.find(". ") + 2),
			"a crying loss reads the clock into its first sentence ('%s')" % model.title_text())
	var lines := model.body("").split("\n")
	t.check(lines[0] == "Day 4 of %d" % Tuning.RUN_LENGTH_DAYS,
			"a retry shows the same day again ('%s')" % lines[0])
	t.check(lines.has("You try day 4 again.") and lines[lines.size() - 1] == "Errands run: 2 of %d"
			% Tuning.RESISTANCE_GOAL, "it says the day is tried again, then the tally ('%s')"
			% model.body(""))
	var timeout := SummaryModel.day_over(run, _ended(GameEnums.DayResult.LOST_TIMEOUT,
			Texts.DAY_LOST_DUSK, 180.0))
	t.check(timeout.title_text() == Texts.DAY_LOST_DUSK, "a timeout shows its reason and no clock")
	t.check(model.tells_of_a_loss() and timeout.tells_of_a_loss()
			and not SummaryModel.day_over(run, _ended(GameEnums.DayResult.WON)).tells_of_a_loss()
			and not SummaryModel.brief_for(run).tells_of_a_loss()
			and SummaryModel.ending(run, GameEnums.Ending.BAD).tells_of_a_loss()
			and not SummaryModel.ending(run, GameEnums.Ending.NEUTRAL).tells_of_a_loss()
			and not SummaryModel.ending(run, GameEnums.Ending.GOOD).tells_of_a_loss(),
			"a lost day's summary and GAME OVER tell of a loss; a won day's, a brief and a won "
			+ "ending do not")

func _test_a_last_nerve_names_the_checkpoint(t: TestRunner) -> void:
	var run := _run_on(8, Tuning.STARTING_NERVES)
	var end := _ended(GameEnums.DayResult.LOST_TIMEOUT, "Dusk came.")
	end.mark_sending_the_run_back()
	var body := SummaryModel.day_over(run, end).body("")
	t.check(body.contains("Your nerves gave out. Back to day 8.") and not body.contains("again"),
			"a normal run's last nerve names the day she goes back to ('%s')" % body)

func _test_a_lost_sections_summary_carries_its_words(t: TestRunner) -> void:
	var run := _run_on(Tuning.RUN_LENGTH_DAYS, 2)
	run.resistance().set_progress(3)
	var model := SummaryModel.day_over(run, _ended(GameEnums.DayResult.LOST_HARD_FAIL,
			"It never slowed down.", 30.0), "Escape the city")
	t.check(model.body("") == "Escape the city\n\nNerves left: **",
			"a lost section names itself where the day stands, with no retry line and no tally ('%s')"
			% model.body(""))
	t.check(model.brief_text() == "", "and no morning line")

func _test_a_brief_is_the_day_the_nerves_and_the_morning(t: TestRunner) -> void:
	var run := _run_on(1, 4)
	var model := SummaryModel.brief_for(run, Texts.RESUMED_DAY_LOST)
	t.check(model.title_text() == "Day 1 of %d" % Tuning.RUN_LENGTH_DAYS
			and not model.title_is_a_sentence(), "a brief names the day plainly")
	t.check(model.body("") == "Nerves left: ****" and model.note_text() == Texts.RESUMED_DAY_LOST
			and model.brief_text() == Texts.DAY_BRIEF[1], "with the nerves, its note and the morning's line")
	var section := SummaryModel.brief_for(run, "", "Escape the building")
	t.check(section.title_text() == "Escape the building" and section.title_is_a_sentence()
			and section.brief_text() == "" and section.note_text() == "", "a section's brief carries its own words")

func _test_an_ending_has_no_continue_and_names_its_day_when_bad(t: TestRunner) -> void:
	var run := _run_on(9, 0)
	run.header().set_play_ticks(22620)
	var bad := SummaryModel.ending(run, GameEnums.Ending.BAD)
	t.check(not bad.offers_continue()
			and bad.heading_text() == Texts.ENDING_HEADING[GameEnums.Ending.BAD],
			"an ending has its heading and no continue")
	t.check(bad.body_sentence() == Texts.ENDING_BODY[GameEnums.Ending.BAD], "its prose is its paragraph")
	t.check(bad.body("PROSE") == Texts.ENDING_PLAYED % ["PROSE",
			RunState.format_clock(run.header().play_seconds()), "", "", Texts.ENDING_DAY_REACHED % 9],
			"and its body the paragraph, the time played and the day")
	run.facts().set_last_day_seconds(84.5)
	var with_day := SummaryModel.ending(run, GameEnums.Ending.BAD)
	t.check(with_day.body("PROSE") == Texts.ENDING_PLAYED % ["PROSE",
			RunState.format_clock(run.header().play_seconds()), "",
			Texts.ENDING_LAST_DAY % RunState.format_clock(84.5), Texts.ENDING_DAY_REACHED % 9],
			"given the day that ended it, an ending shows that day's time beside the total")
	t.check(with_day.body("").contains(RunState.format_clock(run.header().play_seconds()))
			and with_day.body("").contains(RunState.format_clock(84.5)),
			"and both clocks are on the screen")
	var good := SummaryModel.ending(run, GameEnums.Ending.GOOD)
	t.check(not good.body("").contains("made it to day"), "the good ending names no day")

func _test_the_epilogue_names_the_way_out_and_its_clock(t: TestRunner) -> void:
	var end := DayEnd.new(GameEnums.DayResult.WON, "", 42.5, CityExit.Kind.TUNNEL)
	var run := _run_on(14, 3)
	run.header().set_play_ticks(22620)
	var model := SummaryModel.epilogue(run, end)
	t.check(model.offers_continue() and model.heading_text() == Texts.FINALE_HEADING
			and model.title_text() == Texts.FINALE_TITLE,
			"the epilogue has its heading and title, and a continue back to the title")
	t.check(model.body_sentence() == Texts.FINALE_BODY[CityExit.Kind.TUNNEL]
			and model.body("P") == Texts.FINALE_OUT_IN % ["P", RunState.format_clock(42.5),
			RunState.format_clock(run.header().play_seconds()), ""],
			"its body is the way she took, the clock she took it on and the whole run's time")
	t.check(model.body("").contains(RunState.format_clock(42.5))
			and model.body("").contains(RunState.format_clock(run.header().play_seconds())),
			"both the escape's and the run's clock are on the epilogue")

## A run that was resumed from a save written mid-walk has a total time that is short by the lost
## stretch, so each screen that shows the total says so under it. A day's own clock is whole (the day
## restarts) and carries no line, and a run never reloaded mid-day carries none anywhere.
func _test_a_total_short_by_a_reload_says_so_under_it(t: TestRunner) -> void:
	var run := _run_on(9, 0)
	run.header().set_play_ticks(22620)
	run.facts().set_last_day_seconds(84.5)
	var total := RunState.format_clock(run.header().play_seconds())
	t.check(not SummaryModel.ending(run, GameEnums.Ending.BAD).body("").contains("Inaccurate"),
			"an ending of a run never reloaded mid-day marks nothing")
	run.facts().note_a_reload_mid_day()
	var ending := SummaryModel.ending(run, GameEnums.Ending.BAD).body("")
	t.check(ending.contains("Time played: %s%s" % [total, Texts.TIME_PLAYED_INACCURATE]),
			"a flagged run's ending says under the total that the game was reloaded mid-day")
	t.check(ending.contains(Texts.ENDING_LAST_DAY % RunState.format_clock(84.5))
			and not ending.contains(RunState.format_clock(84.5) + Texts.TIME_PLAYED_INACCURATE),
			"the last day's own clock is not marked")
	var end := DayEnd.new(GameEnums.DayResult.WON, "", 42.5, CityExit.Kind.TUNNEL)
	var epilogue := SummaryModel.epilogue(run, end).body("")
	t.check(epilogue.ends_with("Time played: %s%s" % [total, Texts.TIME_PLAYED_INACCURATE])
			and epilogue.contains("Out in: %s\n" % RunState.format_clock(42.5)),
			"the epilogue marks the whole run's time and not the escape's own")
	var over := SummaryModel.day_over(run, _ended(GameEnums.DayResult.WON)).body("")
	t.check(not over.contains("Inaccurate"), "a day's summary, whose clock is whole, is not marked")

## The tally is the last line of a day summary once she has joined the resistance, read off the
## summary a won day's end builds.
func _tally_on_the_summary(run: RunState) -> String:
	var lines := SummaryModel.day_over(run, _ended(GameEnums.DayResult.WON)).body("").split("\n")
	return lines[lines.size() - 1]

func _test_the_tally_counts_errands_and_contacts_lost(t: TestRunner) -> void:
	var run := _run_on(6, 3)
	run.resistance().set_progress(1)
	t.check(_tally_on_the_summary(run) == "Errands run: 1 of %d" % Tuning.RESISTANCE_GOAL,
			"the errands run of the goal")
	GivenRun.failed_steps(run, [4])
	t.check(_tally_on_the_summary(run).ends_with(Texts.SUMMARY_TALLY_LOST_ONE), "one contact lost")
	GivenRun.failed_steps(run, [4, 7])
	t.check(_tally_on_the_summary(run).ends_with(Texts.SUMMARY_TALLY_LOST % 2),
			"several contacts lost")
	run.resistance().set_progress(Tuning.RESISTANCE_GOAL)
	t.check(_tally_on_the_summary(run) == Texts.SUMMARY_TALLY_DONE,
			"and done enough once the last night's work is on offer")
