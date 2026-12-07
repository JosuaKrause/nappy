extends RefCounted
## `HudLines`: which of her words and the teaching line stands, one line of text at a time, and the glow's line
## (the plan's section 5, as amended). The class is handed the run's ledger and the reports the HUD hears
## (`EventBus`'s thought and rim signals, as method calls), and answers what each label shows; nothing else is
## real but the ledger it counts the glow's line in, a plain counter the amendment asks the suite to hold real.

const AVOID := &"walk_wide"
const THING := 77

func run(t: TestRunner) -> void:
	_test_one_line_of_text_at_a_time(t)
	_test_a_covered_line_keeps_its_clock_and_shows_again(t)
	_test_a_lesson_asked_while_a_thought_stands_waits(t)
	_test_the_run_lesson_takes_the_line_from_her_words(t)
	_test_her_words_fade_with_the_cloud(t)
	_test_the_glow_line_waits_for_her_words_or_their_thought_being_obsolete(t)
	_test_the_glow_line_needs_a_rim_on_the_standing_thoughts_thing(t)
	_test_the_glow_line_is_for_a_thing_she_passes_on_her_way(t)
	_test_the_glow_line_has_no_chance_once_the_fade_has_begun(t)
	_test_the_glow_line_stands_its_seconds_whatever_the_rim_and_thought_do(t)
	_test_a_new_thought_that_asks_a_move_ends_the_glow_line(t)
	_test_any_other_new_thought_waits_for_the_glow_line_to_end(t)
	_test_the_glow_line_is_said_once_a_run_and_given_back_with_a_lost_attempt(t)
	_test_a_glow_line_cut_short_is_refunded(t)
	_test_learned_lessons_say_no_glow_line(t)
	_test_the_glow_line_waits_under_the_run_lesson(t)
	_test_a_thought_about_another_thing_of_the_same_kind_is_a_new_thought(t)

func _lines(ledger: HintLedger = null) -> HudLines:
	return HudLines.new(ledger if ledger != null else HintLedger.new())

func _cross() -> StringName:
	return SeenCase.id_of(SeenCase.Kind.CROSS)

## A thought to avoid of `case` about THING goes up.
func _put_up(lines: HudLines, case: SeenCase.Kind, thing := THING) -> void:
	lines.the_thought_stands(AVOID, Vector2i.ZERO, SeenCase.id_of(case), thing)

## Nothing was said: for half a second after the trigger, well inside the glow's three, no glow's line shows, the
## teaching line is empty and the ledger still has its show, none of which holds once a wrong line was ever said.
func _silent(t: TestRunner, lines: HudLines, ledger: HintLedger, why: String) -> void:
	_stand(lines, 0.5)
	t.check(lines.teaching_line() == "" and not lines.shows_the_glow()
			and ledger.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN), why)

## Her words stand `seconds`, in frames of a tenth.
func _stand(lines: HudLines, seconds: float) -> void:
	for i in int(round(seconds * 10.0)):
		lines.step(0.1)

func _test_one_line_of_text_at_a_time(t: TestRunner) -> void:
	var lines := _lines()
	lines.say("Tap to walk", 7.0)
	t.check(lines.teaching_line() == "Tap to walk" and lines.words_line() == "", "a lesson alone is the teaching line")
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0)
	t.check(lines.words_line() == Texts.THOUGHT_PARK and lines.teaching_line() == "",
			"her words cover it: one text, never two")
	lines.the_thought_is_down()
	t.check(lines.words_line() == "" and lines.teaching_line() == "Tap to walk", "and it shows again when they go")

func _test_a_covered_line_keeps_its_clock_and_shows_again(t: TestRunner) -> void:
	var lines := _lines()
	lines.say("Tap to walk", 7.0)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0)
	_stand(lines, 4.0)
	lines.the_thought_is_down()
	t.check(lines.teaching_line() == "Tap to walk", "a lesson covered four seconds of its seven shows again")
	_stand(lines, 3.5)
	t.check(lines.teaching_line() == "", "but its clock ran on under the words: it is over when its seven are")
	var short := _lines()
	short.say("Tap to walk", 2.0)
	short.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0)
	_stand(short, 3.0)
	short.the_thought_is_down()
	t.check(short.teaching_line() == "", "a lesson whose time ran out under the words does not come back")

func _test_a_lesson_asked_while_a_thought_stands_waits(t: TestRunner) -> void:
	var lines := _lines()
	t.check(lines.is_free(), "with nothing standing a lesson may start")
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0)
	t.check(not lines.is_free(), "while a thought stands none starts: the HUD waits")
	lines.the_thought_is_down()
	t.check(lines.is_free(), "and once it is down one may")
	lines.say("Press to pause", 5.0)
	t.check(not lines.is_free(), "while a lesson stands none starts")
	_stand(lines, 5.1)
	t.check(lines.is_free(), "and when its time is out one may")

func _test_the_run_lesson_takes_the_line_from_her_words(t: TestRunner) -> void:
	var lines := _lines()
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0)
	lines.say("Double tap to run", 5.0, HudLines.Teach.RUN)
	t.check(lines.teaching_line() == "Double tap to run" and lines.words_line() == "",
			"the run lesson, an instruction about danger, takes the line from her words")
	_stand(lines, 5.5)
	t.check(lines.words_line() == Texts.THOUGHT_PARK and lines.teaching_line() == "",
			"her words return when it ends")

func _test_her_words_fade_with_the_cloud(t: TestRunner) -> void:
	var lines := _lines()
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0)
	t.close_to(lines.words_alpha(), 1.0, "her words stand whole while the cloud does", 0.001)
	lines.the_cloud_is_leaving(0.4)
	lines.step(0.2)
	t.close_to(lines.words_alpha(), 0.5, "told the cloud is leaving, they fade over the same seconds", 0.001)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.UP, &"", 0)
	t.close_to(lines.words_alpha(), 0.5, "the same thought reported again does not bring them back", 0.001)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.BACK_TO_ROUTE), Vector2i.LEFT, &"", 0)
	t.close_to(lines.words_alpha(), 1.0, "a thought going up stands whole again", 0.001)

func _test_the_glow_line_waits_for_her_words_or_their_thought_being_obsolete(t: TestRunner) -> void:
	var lines := _lines()
	_put_up(lines, SeenCase.Kind.CROSS)
	lines.rim_is_drawn(THING, true)
	_stand(lines, HudLines.WORDS_FIRST_SECONDS - 0.2)
	t.check(lines.teaching_line() == "" and lines.words_line() == Texts.THOUGHT_CROSS_AT_THE_CROSSWALK,
			"a drawn rim does not take the line from words that still ask something of her and have not stood two seconds")
	_stand(lines, 0.3)
	t.check(lines.teaching_line() == Texts.GLOW_LESSON_CROSS and lines.words_line() == "",
			"two seconds on, the glow's line takes the line from her words, the cross text")
	var early := _lines()
	_put_up(early, SeenCase.Kind.CROSS)
	early.rim_is_drawn(THING, true)
	_stand(early, 0.5)
	early.the_thought_is_obsolete()
	t.check(early.teaching_line() == Texts.GLOW_LESSON_CROSS,
			"obsolete words ask nothing more, so they are released at once")
	var between := _lines()
	_put_up(between, SeenCase.Kind.BETWEEN)
	between.rim_is_drawn(THING, true)
	between.the_thought_is_obsolete()
	t.check(between.teaching_line() == Texts.GLOW_LESSON, "a thing to wait out between its beats says the line without the cross")
	var keep := _lines()
	_put_up(keep, SeenCase.Kind.KEEP_AWAY)
	keep.rim_is_drawn(THING, true)
	keep.the_thought_is_obsolete()
	t.check(keep.teaching_line() == Texts.GLOW_LESSON, "and so does a thing to keep away from")
	var rim_late := _lines()
	_put_up(rim_late, SeenCase.Kind.CROSS)
	_stand(rim_late, 3.0)
	t.check(rim_late.teaching_line() == "", "no rim, no line however long the words stand")
	rim_late.rim_is_drawn(THING, true)
	t.check(rim_late.teaching_line() == Texts.GLOW_LESSON_CROSS,
			"the rim drawn after the two seconds raises it at once")

func _test_the_glow_line_needs_a_rim_on_the_standing_thoughts_thing(t: TestRunner) -> void:
	var ledger_other := HintLedger.new()
	var other := _lines(ledger_other)
	_put_up(other, SeenCase.Kind.CROSS)
	other.rim_is_drawn(THING + 1, true)
	other.the_thought_is_obsolete()
	_silent(t, other, ledger_other, "a rim on another thing raises nothing")
	var ledger_none := HintLedger.new()
	var none := _lines(ledger_none)
	none.rim_is_drawn(THING, true)
	_silent(t, none, ledger_none, "a rim with no thought standing raises nothing")
	var ledger_gone := HintLedger.new()
	var gone := _lines(ledger_gone)
	_put_up(gone, SeenCase.Kind.CROSS)
	gone.rim_is_drawn(THING, true)
	gone.rim_is_drawn(THING, false)
	gone.the_thought_is_obsolete()
	_silent(t, gone, ledger_gone, "a rim that is gone raises nothing")

func _test_the_glow_line_is_for_a_thing_she_passes_on_her_way(t: TestRunner) -> void:
	for case: SeenCase.Kind in [SeenCase.Kind.NOT_THAT_WAY, SeenCase.Kind.FINE_FAR, SeenCase.Kind.FINE_ROOM,
			SeenCase.Kind.FINE_QUIET]:
		var ledger := HintLedger.new()
		var lines := _lines(ledger)
		lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WALK_PAST if case in SeenCase.harmless()
				else HintKind.Kind.WALK_WIDE), Vector2i.ZERO, SeenCase.id_of(case), THING)
		lines.rim_is_drawn(THING, true)
		lines.the_thought_is_obsolete()
		_silent(t, lines, ledger, "the %s thought never raises the glow's line" % SeenCase.id_of(case))
	var ledger_none := HintLedger.new()
	var other := _lines(ledger_none)
	other.the_thought_stands(HintKind.id_of(HintKind.Kind.CROSS_STREET), Vector2i.ZERO, &"", THING)
	other.rim_is_drawn(THING, true)
	other.the_thought_is_obsolete()
	_silent(t, other, ledger_none, "nor does a thought that is about no case")

func _test_the_glow_line_has_no_chance_once_the_fade_has_begun(t: TestRunner) -> void:
	var lines := _lines()
	_put_up(lines, SeenCase.Kind.CROSS)
	lines.rim_is_drawn(THING, true)
	_stand(lines, 1.0)
	lines.the_cloud_is_leaving(0.4)
	_stand(lines, 2.0)
	t.check(lines.teaching_line() == "", "a thought whose fade has begun is not named by a line")

func _test_the_glow_line_stands_its_seconds_whatever_the_rim_and_thought_do(t: TestRunner) -> void:
	var lines := _lines()
	_put_up(lines, SeenCase.Kind.CROSS)
	lines.rim_is_drawn(THING, true)
	lines.the_thought_is_obsolete()
	_stand(lines, 1.0)
	lines.rim_is_drawn(THING, false)
	lines.the_thought_is_down()
	_stand(lines, 1.0)
	t.check(lines.teaching_line() == Texts.GLOW_LESSON_CROSS,
			"the rim out and the thought down, the line stands on: two of its three seconds")
	t.close_to(lines.teaching_alpha(), 1.0, "whole, until its last second", 0.001)
	_stand(lines, 0.7)
	t.check(lines.teaching_alpha() < 1.0 and lines.teaching_line() == Texts.GLOW_LESSON_CROSS,
			"it fades over its last second")
	_stand(lines, 0.5)
	t.check(lines.teaching_line() == "", "and it is gone after its three")

func _test_a_new_thought_that_asks_a_move_ends_the_glow_line(t: TestRunner) -> void:
	for hint: HintKind.Kind in [HintKind.Kind.TURN_BACK, HintKind.Kind.BACK_TO_ROUTE, HintKind.Kind.USE_ZEBRA,
			HintKind.Kind.CROSS_STREET]:
		var lines := _lines()
		_put_up(lines, SeenCase.Kind.BETWEEN)
		lines.rim_is_drawn(THING, true)
		lines.the_thought_is_obsolete()
		_stand(lines, 1.5)
		lines.the_thought_stands(HintKind.id_of(hint), Vector2i.ZERO, &"", 0)
		t.check(lines.teaching_line() == "" and lines.words_line() != "",
				"the %s thought takes the line from the glow's line, ending it" % HintKind.id_of(hint))
	var again := _lines()
	_put_up(again, SeenCase.Kind.BETWEEN)
	again.rim_is_drawn(THING, true)
	again.the_thought_is_obsolete()
	_stand(again, 1.0)
	_put_up(again, SeenCase.Kind.KEEP_AWAY, THING + 1)
	t.check(again.teaching_line() == "" and again.words_line() == Texts.THOUGHT_LOUD,
			"another thing to pass on her way, asking its own move, takes it too")
	var same := _lines()
	_put_up(same, SeenCase.Kind.BETWEEN)
	same.rim_is_drawn(THING, true)
	same.the_thought_is_obsolete()
	_stand(same, 1.0)
	_put_up(same, SeenCase.Kind.BETWEEN)
	t.check(same.teaching_line() == Texts.GLOW_LESSON, "the same thought reported again is no new thought")

func _test_any_other_new_thought_waits_for_the_glow_line_to_end(t: TestRunner) -> void:
	var lines := _lines()
	_put_up(lines, SeenCase.Kind.BETWEEN)
	lines.rim_is_drawn(THING, true)
	lines.the_thought_is_obsolete()
	_stand(lines, 1.0)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WALK_PAST), Vector2i.ZERO,
			SeenCase.id_of(SeenCase.Kind.FINE_ROOM), THING + 1)
	t.check(lines.teaching_line() == Texts.GLOW_LESSON and lines.words_line() == "",
			"a thought that asks no move shows its cloud at once and its words when the line ends")
	_stand(lines, 2.1)
	t.check(lines.teaching_line() == "" and lines.words_line() == Texts.THOUGHT_FINE_ROOM,
			"its words show when the line ends")
	var covered := _lines()
	_put_up(covered, SeenCase.Kind.BETWEEN)
	covered.rim_is_drawn(THING, true)
	covered.the_thought_is_obsolete()
	_stand(covered, 3.1)
	t.check(covered.teaching_line() == "" and covered.words_line() == Texts.THOUGHT_BETWEEN,
			"when the line ends and the thought it covered still stands, her words show again")

func _test_the_glow_line_is_said_once_a_run_and_given_back_with_a_lost_attempt(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	ledger.photograph()
	var lines := _lines(ledger)
	_put_up(lines, SeenCase.Kind.CROSS)
	lines.rim_is_drawn(THING, true)
	lines.the_thought_is_obsolete()
	_stand(lines, 3.5)
	t.check(not ledger.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN), "the ledger counts it")
	_put_up(lines, SeenCase.Kind.BETWEEN, THING + 1)
	lines.rim_is_drawn(THING + 1, true)
	lines.the_thought_is_obsolete()
	_stand(lines, 3.0)
	t.check(lines.teaching_line() == "", "said once a run: a second qualifying thought raises nothing")
	ledger.give_back()
	var retried := _lines(ledger)
	_put_up(retried, SeenCase.Kind.CROSS)
	retried.rim_is_drawn(THING, true)
	retried.the_thought_is_obsolete()
	t.check(retried.teaching_line() == Texts.GLOW_LESSON_CROSS, "a lost attempt gives it back: said again")

func _test_a_glow_line_cut_short_is_refunded(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	var lines := _lines(ledger)
	_put_up(lines, SeenCase.Kind.BETWEEN)
	lines.rim_is_drawn(THING, true)
	lines.the_thought_is_obsolete()
	_stand(lines, 0.5)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.TURN_BACK), Vector2i.ZERO, &"", 0)
	t.check(ledger.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN),
			"a line that stood under a second is refunded: she barely saw it")
	var seen := HintLedger.new()
	var long := _lines(seen)
	_put_up(long, SeenCase.Kind.BETWEEN)
	long.rim_is_drawn(THING, true)
	long.the_thought_is_obsolete()
	_stand(long, 1.5)
	long.the_thought_stands(HintKind.id_of(HintKind.Kind.TURN_BACK), Vector2i.ZERO, &"", 0)
	t.check(not seen.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN),
			"one that stood its second and a half stays counted")

func _test_learned_lessons_say_no_glow_line(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	var lines := HudLines.new(ledger, true)
	_put_up(lines, SeenCase.Kind.CROSS)
	lines.rim_is_drawn(THING, true)
	lines.the_thought_is_obsolete()
	_silent(t, lines, ledger, "an authored mid-game scene, which says no lesson at all, says no glow's line")

func _test_the_glow_line_waits_under_the_run_lesson(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	var lines := _lines(ledger)
	lines.say("Double tap to run", 5.0, HudLines.Teach.RUN)
	_put_up(lines, SeenCase.Kind.CROSS)
	lines.rim_is_drawn(THING, true)
	lines.the_thought_is_obsolete()
	_stand(lines, 4.0)
	t.check(lines.teaching_line() == "Double tap to run" and not lines.shows_the_glow()
			and ledger.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN),
			"the glow's line does not go up under the run lesson, and nothing is spent on it")
	_stand(lines, 1.5)
	t.check(lines.shows_the_glow() and lines.teaching_line() == Texts.GLOW_LESSON_CROSS
			and not ledger.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN),
			"it is said when the run lesson ends, its moment still holding, and counted then")
	var cut_ledger := HintLedger.new()
	var cut := _lines(cut_ledger)
	_put_up(cut, SeenCase.Kind.CROSS)
	cut.rim_is_drawn(THING, true)
	cut.the_thought_is_obsolete()
	_stand(cut, 0.5)
	cut.say("Double tap to run", 5.0, HudLines.Teach.RUN)
	_stand(cut, 3.0)
	t.check(not cut.shows_the_glow() and cut.teaching_line() == "Double tap to run"
			and cut_ledger.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN),
			"a run lesson that covers it after half a second leaves it run out unseen and refunded")

func _test_a_thought_about_another_thing_of_the_same_kind_is_a_new_thought(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	var lines := _lines(ledger)
	_put_up(lines, SeenCase.Kind.KEEP_AWAY)
	lines.the_cloud_is_leaving(0.4)
	lines.step(0.2)
	_put_up(lines, SeenCase.Kind.KEEP_AWAY, THING + 1)
	t.close_to(lines.words_alpha(), 1.0, "the same hint and case about another thing stands whole: the cloud is whole", 0.001)
	lines.rim_is_drawn(THING + 1, true)
	lines.the_thought_is_obsolete()
	t.check(lines.shows_the_glow(), "and, not fading, it can raise the glow's line")
