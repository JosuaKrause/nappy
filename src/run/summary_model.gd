class_name SummaryModel
extends RefCounted
## What one summary screen says: the screen between days, a day brief, the end of a run and the
## escape's last screen. Pure: it reads the run (`RunState`), the day's end (`DayEnd`) and the words
## (`Texts`), holds no node and draws nothing. `DaySummary` renders it; the only thing left to the
## screen is breaking a line between sentences to its label's width (`SentenceLines`), which needs
## the label's font.
##
## Also the one place the run's standing (the day of fourteen and the nerves left) and the
## resistance tally are worded: the pause screen reads `standing_line()`.

## The big heading above the title; empty on a screen that has none, which hides it.
var _heading := ""
var _title := ""
## Whether the title is prose the screen breaks between sentences (the clock line, a section's
## words), rather than a fixed line ("Day 3 of 14", an ending's title).
var title_is_prose := false
## The one line a resumed day's brief adds about what opening the save cost; empty hides it.
var _note := ""
## The prose the body opens with — an ending's or the epilogue's paragraph — which the screen breaks
## between sentences to the body's width before `body()` places it; empty when the body has none.
var body_prose := ""
## The morning's own line (`Texts.DAY_BRIEF`); empty on a screen that has none, which hides it.
var _brief := ""
## Whether the continue button shows. Not on an ending (Playtest 28 finding 4: "the game over screen
## cannot have a continue button"): the held restart stays, and every other screen carries on.
var shows_continue := true
## Whether the screen is the outcome of a loss: a lost day, a lost section of the escape, or the
## `GAME OVER` of a run lost.
var _tells_a_loss := false

## The body's format: its first slot is the opening prose as the screen broke it, the rest are
## `_body_fill`. A body with no prose is its text after an empty opening.
var _body_shape := "%s%s"
var _body_fill: Array = [""]

## The line above the title, `""` for none.
func heading_text() -> String:
	return _heading

## The title line.
func title_text() -> String:
	return _title

## Whether the title is a sentence the screen breaks to fit its label, rather than a short line.
func title_is_a_sentence() -> bool:
	return title_is_prose

## The note under the title, `""` for none.
func note_text() -> String:
	return _note

## The prose the body is made of, before the screen breaks it to fit (`body()` puts it back).
func body_sentence() -> String:
	return body_prose

## The brief of the day to come, `""` for none.
func brief_text() -> String:
	return _brief

## Whether the screen offers its continue prompt.
func offers_continue() -> bool:
	return shows_continue

## Whether the screen is the outcome of a day, a section of the escape or a run that was lost.
func tells_of_a_loss() -> bool:
	return _tells_a_loss

## The body as drawn, with `prose` — `body_prose` as the screen broke it — in its place.
func body(prose: String) -> String:
	var fill: Array = [prose]
	fill.append_array(_body_fill)
	return _body_shape % fill

func _plain_body(text: String) -> void:
	_body_shape = "%s%s"
	_body_fill = [text]

# ------------------------------------------------------------- the screens ---

## The day brief: what a saved game opens on once the title's start is pressed, and the screen each
## section of the escape opens on. Three things, no more: the day (or the section's own words,
## `section_title`, where "Day N of 14" stands), the nerves as the run holds them, and the morning's
## own line, which a section has none of. `note_line` is what opening the save cost
## (`Texts.RESUMED_*`), or `""` for a save that cost nothing and for a section.
static func brief_for(run: RunState, note_line := "", section_title := "") -> SummaryModel:
	var model := SummaryModel.new()
	model._note = note_line
	if section_title == "":
		model._title = day_line(run.header().day())
	else:
		model._title = section_title
		model.title_is_prose = true
	model._plain_body(nerves_line(run.header().nerves()))
	model._brief = Texts.DAY_BRIEF.get(run.header().day(), "") if section_title == "" else ""
	return model

## The summary of a day that just ended, or of a lost section of the escape (`section_title`, its
## own words, standing where "Day N of 14" stands).
##
## **Everything but the one line about the day that ended is the coming day's.** The title is the
## clock the day ended on, worded by `_clock_line()`; the day, the nerves and the morning's line read
## the run as it stands now — a win has already moved `run.header().day()` on, and a loss leaves it on
## the day being retried, so the screen names the day she is about to walk.
##
## **`end.sends_the_run_back()` is a normal run's last nerve**: the run is back at its checkpoint's dawn with
## every nerve, so the line that says she tries the day again names the day she goes back to
## instead (gentle-osprey, the player's own example: "Back to day 8"). A lost section reports its
## reason like any lost day (minty-lemur #785), and its words say which is tried again; a section has
## no morning line and no tally of its own.
static func day_over(run: RunState, end: DayEnd, section_title := "") -> SummaryModel:
	var model := SummaryModel.new()
	model._title = _clock_line(end.outcome(), end.loss_reason(), RunState.format_clock_seconds(end.lasted_seconds()))
	model.title_is_prose = true
	model._tells_a_loss = end.outcome() != GameEnums.DayResult.WON
	var day := run.header().day()
	var nerves := run.header().nerves()
	var retrying := end.outcome() != GameEnums.DayResult.WON and nerves > 0 and section_title == ""
	var lines: Array[String] = [day_line(day) if section_title == "" else section_title]
	lines.append("")
	# The state she carries into the coming day, on a win as much as a loss, drawn as stars.
	lines.append(nerves_line(nerves))
	# The calendar does not move on a loss, so the screen says so — or, when the last nerve sent a
	# normal run back, which day it went back to, and why every star is there again.
	if end.sends_the_run_back():
		lines.append(Texts.SUMMARY_BACK_TO_CHECKPOINT % day)
	elif retrying:
		lines.append(Texts.SUMMARY_TRY_AGAIN % day)
	# The tally is the only place the subquest is ever spelled out. In the world it is chalk on an
	# alley's ground.
	if run.has_joined_resistance() and section_title == "":
		lines.append("")
		lines.append(_resistance_tally(run))
	model._plain_body("\n".join(lines))
	model._brief = Texts.DAY_BRIEF.get(day, "") if section_title == "" else ""
	return model

## The last screen of a run: its heading, its title, its paragraph and the run's total length to the
## millisecond (`run.header().play_seconds()`), beside the clock of the last day when the run holds
## one (`run.facts().last_day_seconds()`, the day that ended the run, which the save keeps, so a
## saved ending opened again shows it too). `which` is the run's ending; a rig (`--ending`) names
## one of its own. The day reached is shown on the `BAD` ending alone, the only one that can end
## mid-day, and it is the last day played, never advanced past the day a run ends on.
static func ending(run: RunState, which: GameEnums.Ending) -> SummaryModel:
	var model := SummaryModel.new()
	model._heading = Texts.ENDING_HEADING.get(which, Texts.ENDING_HEADING_DEFAULT)
	model._title = Texts.ENDING_TITLE.get(which, Texts.ENDING_TITLE_DEFAULT)
	model.body_prose = Texts.ENDING_BODY.get(which, "")
	var day_reached := Texts.ENDING_DAY_REACHED % run.header().day() \
			if which == GameEnums.Ending.BAD else ""
	model._body_shape = Texts.ENDING_PLAYED
	var last_day_seconds := run.facts().last_day_seconds()
	var last_day := Texts.ENDING_LAST_DAY % RunState.format_clock(last_day_seconds) \
			if last_day_seconds >= 0.0 else ""
	model._body_fill = [RunState.format_clock(run.header().play_seconds()), _inaccurate_line(run),
			last_day, day_reached]
	model.shows_continue = false
	model._tells_a_loss = which == GameEnums.Ending.BAD
	return model

## The escape's own last screen: the tunnel or the bridge behind her (`end.exit_taken()`, a
## `CityExit.Kind`), the clock she took it on to the millisecond and the whole run's time
## (`run.header().play_seconds()`) beside it — and nothing triumphant (`docs/NARRATIVE.md`, "No
## triumphalism"). Not a fourth ending: an ending is a run's outcome, and this is the last screen of
## the sequence the run hands over to.
static func epilogue(run: RunState, end: DayEnd) -> SummaryModel:
	var model := SummaryModel.new()
	model._heading = Texts.FINALE_HEADING
	model._title = Texts.FINALE_TITLE
	model.body_prose = Texts.FINALE_BODY.get(end.exit_taken(), Texts.FINALE_BODY_DEFAULT)
	model._body_shape = Texts.FINALE_OUT_IN
	model._body_fill = [RunState.format_clock(end.lasted_seconds()),
			RunState.format_clock(run.header().play_seconds()), _inaccurate_line(run)]
	return model

# ---------------------------------------------------------- the lines, once ---

## What stands under a run's total time: that a reload in the middle of a day made it short, or
## nothing. The total is the one time a reload breaks, since a day restarts whole; a day's own clock
## and the escape's own are never marked.
static func _inaccurate_line(run: RunState) -> String:
	return Texts.TIME_PLAYED_INACCURATE if run.facts().total_time_is_short() else ""

## "Day N of 14": where the run stands in its calendar, on the summary, the brief and the pause.
static func day_line(day: int) -> String:
	return Texts.SUMMARY_DAY % [day, Tuning.RUN_LENGTH_DAYS]

## The nerves left, as stars (`Texts.nerve_stars()`, data below this layer) — never a digit — on every screen that shows
## them.
static func nerves_line(nerves: int) -> String:
	return Texts.SUMMARY_NERVES % Texts.nerve_stars(nerves)

## Where the run stands, on one line: the pause screen's, the day and the nerves it covers in the HUD.
static func standing_line(run: RunState) -> String:
	return Texts.PAUSE_STANDING % [day_line(run.header().day()), nerves_line(run.header().nerves())]

## The resistance's tally: the errands run of the goal and the contacts lost, or that the work is
## done enough once the last night's sabotage is on offer. The morning's line is not part of it.
static func _resistance_tally(run: RunState) -> String:
	if run.sabotage_available():
		return Texts.SUMMARY_TALLY_DONE
	var done := run.resistance().progress()
	var lost := run.resistance().failed_steps().size()
	var line := Texts.SUMMARY_TALLY % [done, Tuning.RESISTANCE_GOAL]
	if lost > 0:
		line += Texts.SUMMARY_TALLY_LOST_ONE if lost == 1 else Texts.SUMMARY_TALLY_LOST % lost
	return line

## The line that says when the day ended — the ask behind M154: *"can you show the time of the day
## when dieing/completing a day ... fell asleep after xx:xx or something like that"*. `clock` is the
## HUD clock's own `m:ss` (`RunState.format_clock_seconds()`), never the ending screen's millisecond
## form, which the player named as what they did not want here.
##
## Phrased per outcome, because `reason` is not a single shape: a crying loss's reason names the
## moment itself ("She started crying. ...") so the clock reads into that first sentence, and every
## other reason keeps its own sentence whole with the clock as a sentence of its own after it. A
## timeout shows no clock at all: dusk is the whole day, and printing the day's own length back is
## the total the player does not want here.
static func _clock_line(result: GameEnums.DayResult, reason: String, clock: String) -> String:
	match result:
		GameEnums.DayResult.WON:
			return Texts.SUMMARY_FELL_ASLEEP % clock
		GameEnums.DayResult.LOST_TIMEOUT:
			return reason
		GameEnums.DayResult.LOST_CRYING:
			var cut := reason.find(". ")
			if cut == -1:
				return Texts.SUMMARY_REASON_AFTER % [reason, clock]
			return Texts.SUMMARY_REASON_AFTER_REST % [reason.substr(0, cut), clock, reason.substr(cut + 1)]
		_:
			return Texts.SUMMARY_REASON_THEN_CLOCK % [reason, clock]
