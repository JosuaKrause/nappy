extends RefCounted
## `HudLines`: which of her words and the teaching line stands, one line of text at a time, and the glow's line
## (the plan's section 5, as amended). The class is handed the run's ledger and the reports the HUD hears
## (`EventBus`'s thought and rim signals, as method calls), and answers what each label shows; nothing else is
## real but the ledger it counts the glow's line in, a plain counter the amendment asks the suite to hold real.

const AVOID := &"walk_wide"
const THING := 77
const _BUS := preload("res://src/autoload/event_bus.gd")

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
	_test_a_cross_moment_after_the_plain_text_says_the_cross_text(t)
	_test_a_cross_moment_first_says_the_cross_text_only(t)
	_test_the_plain_text_is_said_once(t)
	_test_a_lost_attempt_gives_both_texts_back(t)
	_test_the_refund_is_of_what_the_showing_counted(t)
	_test_a_save_from_before_the_cross_count(t)
	_test_a_saved_run_says_neither_text_again(t)
	_test_the_glow_line_says_on_the_bus_when_it_goes_up_and_ends(t)
	_test_a_line_covered_by_the_run_lesson_says_its_shown_seconds(t)
	_test_the_days_end_ends_a_standing_glow_line(t)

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

# ---------------------------------------------------------------- the two texts ---

## The thing `thing` of `case` has its thought up, its rim drawn and its thought obsolete: the moment the glow's line
## waits for.
func _moment(lines: HudLines, case: SeenCase.Kind, thing := THING) -> void:
	_put_up(lines, case, thing)
	lines.rim_is_drawn(thing, true)
	lines.the_thought_is_obsolete()

## Her words stand `seconds`, in frames of a tenth, and at every frame the teaching label and her words are never
## both set: one line of text at a time.
func _stand_one_line(t: TestRunner, lines: HudLines, seconds: float, why: String) -> void:
	var both := 0
	for i in int(round(seconds * 10.0)):
		lines.step(0.1)
		if lines.teaching_line() != "" and lines.words_line() != "":
			both += 1
	t.check(both == 0, "%s: never two texts in a frame" % why)

## Nothing is said after a text was said: the line itself is empty and no glow stands, which `_silent()` cannot check
## once `glow_line` is spent.
func _says_nothing(t: TestRunner, lines: HudLines, why: String) -> void:
	_stand(lines, 0.5)
	t.check(lines.teaching_line() == "" and not lines.shows_the_glow(), why)

## The glow's line stands now with `text`.
func _says(t: TestRunner, lines: HudLines, text: String, why: String) -> void:
	t.check(lines.shows_the_glow() and lines.teaching_line() == text, why)

## A moment of `case` says its text in full: it goes up and stands out its three seconds.
func _said_in_full(t: TestRunner, lines: HudLines, case: SeenCase.Kind, text: String, thing: int, why: String) -> void:
	_moment(lines, case, thing)
	_says(t, lines, text, why)
	_stand(lines, HudLines.GLOW_LINE_SECONDS + 0.5)

## A thought that asks a move takes the line at once: the glow's line it covers is cut.
func _turn_back(lines: HudLines) -> void:
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.TURN_BACK), Vector2i.ZERO, &"", 0)
	lines.the_thought_is_down()

func _test_a_cross_moment_after_the_plain_text_says_the_cross_text(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	var lines := _lines(ledger)
	_moment(lines, SeenCase.Kind.KEEP_AWAY)
	_says(t, lines, Texts.GLOW_LESSON, "a man to keep away from comes first: the plain text")
	_stand_one_line(t, lines, 1.9, "the plain text standing")
	_put_up(lines, SeenCase.Kind.CROSS, THING + 1)
	t.check(not lines.shows_the_glow() and lines.words_line() == Texts.THOUGHT_CROSS_AT_THE_CROSSWALK,
			"a cross thought about another thing takes the line from it, as a thought that asks a move does")
	lines.rim_is_drawn(THING + 1, true)
	_stand_one_line(t, lines, HudLines.WORDS_FIRST_SECONDS - 0.1, "the cross thought's words standing")
	t.check(lines.teaching_line() == "" and lines.words_line() == Texts.THOUGHT_CROSS_AT_THE_CROSSWALK,
			"her words stand their two seconds before the glow's line may take the line")
	_stand_one_line(t, lines, 0.2, "the two seconds out")
	t.check(lines.shows_the_glow() and lines.teaching_line() == Texts.GLOW_LESSON_CROSS and lines.words_line() == "",
			"then the cross text goes up, and her words are empty under it")
	_stand_one_line(t, lines, HudLines.GLOW_LINE_SECONDS + 0.5, "the cross text standing")
	_moment(lines, SeenCase.Kind.CROSS, THING + 2)
	_says_nothing(t, lines, "a further cross thing says nothing")
	_moment(lines, SeenCase.Kind.KEEP_AWAY, THING + 3)
	_says_nothing(t, lines, "and a further keep-away thing says nothing")
	t.check(not ledger.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN)
			and not ledger.has_shows_left(HudLines.GLOW_CROSS_HINT, HudLines.GLOW_SHOWS_A_RUN),
			"both texts are counted")

func _test_a_cross_moment_first_says_the_cross_text_only(t: TestRunner) -> void:
	var lines := _lines()
	_said_in_full(t, lines, SeenCase.Kind.CROSS, Texts.GLOW_LESSON_CROSS, THING, "a cross moment first: the cross text")
	_moment(lines, SeenCase.Kind.KEEP_AWAY, THING + 1)
	_says_nothing(t, lines, "a keep-away moment after it says nothing: the cross text holds the plain sentence")
	_moment(lines, SeenCase.Kind.CROSS, THING + 2)
	_says_nothing(t, lines, "and a second cross moment says nothing")

func _test_the_plain_text_is_said_once(t: TestRunner) -> void:
	var lines := _lines()
	_said_in_full(t, lines, SeenCase.Kind.KEEP_AWAY, Texts.GLOW_LESSON, THING, "a keep-away moment says the plain text")
	_moment(lines, SeenCase.Kind.BETWEEN, THING + 1)
	_says_nothing(t, lines, "a second moment to pass on her way says nothing")

func _test_a_lost_attempt_gives_both_texts_back(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	ledger.photograph()
	var lines := _lines(ledger)
	_said_in_full(t, lines, SeenCase.Kind.KEEP_AWAY, Texts.GLOW_LESSON, THING, "the plain text")
	_said_in_full(t, lines, SeenCase.Kind.CROSS, Texts.GLOW_LESSON_CROSS, THING + 1, "then the cross text")
	ledger.give_back()
	var retried := _lines(ledger)
	_moment(retried, SeenCase.Kind.KEEP_AWAY)
	_says(t, retried, Texts.GLOW_LESSON, "a lost attempt says the plain text again at a keep-away moment")
	var again := _lines(ledger)
	ledger.give_back()
	_moment(again, SeenCase.Kind.CROSS)
	_says(t, again, Texts.GLOW_LESSON_CROSS, "and the cross text again at a cross moment")

func _test_the_refund_is_of_what_the_showing_counted(t: TestRunner) -> void:
	# A first cross text cut under a second counts nothing.
	var lines := _lines()
	_moment(lines, SeenCase.Kind.CROSS)
	_says(t, lines, Texts.GLOW_LESSON_CROSS, "a cross moment says the cross text")
	_stand(lines, 0.5)
	_turn_back(lines)
	_moment(lines, SeenCase.Kind.KEEP_AWAY, THING + 1)
	_says(t, lines, Texts.GLOW_LESSON, "cut under a second, both ids are back: a keep-away moment says the plain text")
	_stand(lines, HudLines.GLOW_LINE_SECONDS + 0.5)
	_moment(lines, SeenCase.Kind.CROSS, THING + 2)
	_says(t, lines, Texts.GLOW_LESSON_CROSS, "and a cross moment says the cross text")
	# A plain text cut under a second by a cross thought: the cross text follows at that thought's moment.
	var cut := _lines()
	_moment(cut, SeenCase.Kind.KEEP_AWAY)
	_put_up(cut, SeenCase.Kind.CROSS, THING + 1)
	cut.rim_is_drawn(THING + 1, true)
	cut.the_thought_is_obsolete()
	_says(t, cut, Texts.GLOW_LESSON_CROSS, "a plain text cut at once: the cross thought's own moment says the cross text")
	_stand(cut, HudLines.GLOW_LINE_SECONDS + 0.5)
	_moment(cut, SeenCase.Kind.KEEP_AWAY, THING + 2)
	_says_nothing(t, cut, "and a later keep-away moment says nothing")
	# The plain text in full, then a follow-up cross text cut under a second counts only the cross id.
	var follow := _lines()
	_said_in_full(t, follow, SeenCase.Kind.KEEP_AWAY, Texts.GLOW_LESSON, THING, "the plain text in full")
	_moment(follow, SeenCase.Kind.CROSS, THING + 1)
	_says(t, follow, Texts.GLOW_LESSON_CROSS, "a cross moment after it says the cross text")
	_stand(follow, 0.5)
	_turn_back(follow)
	_moment(follow, SeenCase.Kind.KEEP_AWAY, THING + 2)
	_says_nothing(t, follow, "cut under a second, the plain text is still spent: a keep-away moment says nothing")
	_moment(follow, SeenCase.Kind.CROSS, THING + 3)
	_says(t, follow, Texts.GLOW_LESSON_CROSS, "and a later cross moment says the cross text again")

func _test_a_save_from_before_the_cross_count(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	ledger.restore({"shown": {"glow_line": 1}, "dawn_shown": {"glow_line": 1}})
	var lines := _lines(ledger)
	_moment(lines, SeenCase.Kind.KEEP_AWAY)
	_says_nothing(t, lines, "a run saved with the glow's line spent says no plain text again")
	_moment(lines, SeenCase.Kind.CROSS, THING + 1)
	_says(t, lines, Texts.GLOW_LESSON_CROSS, "and says the cross text at its next cross moment")
	_stand(lines, HudLines.GLOW_LINE_SECONDS + 0.5)
	_moment(lines, SeenCase.Kind.CROSS, THING + 2)
	_says_nothing(t, lines, "once")

func _test_a_saved_run_says_neither_text_again(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	var lines := _lines(ledger)
	_said_in_full(t, lines, SeenCase.Kind.KEEP_AWAY, Texts.GLOW_LESSON, THING, "the plain text")
	_said_in_full(t, lines, SeenCase.Kind.CROSS, Texts.GLOW_LESSON_CROSS, THING + 1, "the cross text")
	var restored := HintLedger.new()
	restored.restore(ledger.to_data())
	var later := _lines(restored)
	_moment(later, SeenCase.Kind.KEEP_AWAY)
	_says_nothing(t, later, "a saved run does not say the plain text again")
	_moment(later, SeenCase.Kind.CROSS, THING + 1)
	_says_nothing(t, later, "nor the cross text")

## **The glow's line says on the bus when it goes up and when it ends** (`EventBus.glow_line_said`, `glow_line_ended`,
## which the run log's `cue` lines are written from): which text it was, and at its end how long it was shown and
## whether its show was given back.
func _test_the_glow_line_says_on_the_bus_when_it_goes_up_and_ends(t: TestRunner) -> void:
	var bus := _BUS.new()
	var said: Array[bool] = []
	var ended: Array[Array] = []
	bus.glow_line_said.connect(func(cross: bool) -> void: said.append(cross))
	bus.glow_line_ended.connect(func(cross: bool, seconds: float, given_back: bool) -> void:
			ended.append([cross, snappedf(seconds, 0.1), given_back]))
	var lines := HudLines.new(HintLedger.new(), false, bus)
	_moment(lines, SeenCase.Kind.BETWEEN)
	t.check(said == [false] and ended.is_empty(), "the plain text is said going up, once, and has not ended (%s)" % [said])
	_stand(lines, HudLines.GLOW_LINE_SECONDS + 0.5)
	t.check(said == [false] and ended == [[false, HudLines.GLOW_LINE_SECONDS, false]],
			"it is said ended once, after its three seconds, its show kept (%s)" % [ended])
	_moment(lines, SeenCase.Kind.CROSS, THING + 1)
	_stand(lines, 0.5)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.TURN_BACK), Vector2i.ZERO, &"", 0)
	t.check(said == [false, true] and ended.size() == 2 and ended[1] == [true, 0.5, true],
			"the cross text is said as the cross text, and a line a thought took away after half a second is said ended with its show given back (%s)" % [ended])
	bus.free()

## A line the run lesson covers is shown only while it is not covered: its seconds under the lesson run out the
## line but are not reported as shown, so a line covered after half a second ends with half a second shown, its show
## given back, and not with its three.
func _test_a_line_covered_by_the_run_lesson_says_its_shown_seconds(t: TestRunner) -> void:
	var bus := _BUS.new()
	var ended: Array[Array] = []
	bus.glow_line_ended.connect(func(cross: bool, seconds: float, given_back: bool) -> void:
			ended.append([cross, snappedf(seconds, 0.1), given_back]))
	var lines := HudLines.new(HintLedger.new(), false, bus)
	_moment(lines, SeenCase.Kind.BETWEEN)
	_stand(lines, 0.5)
	lines.say("Double tap to run", 10.0, HudLines.Teach.RUN)
	_stand(lines, HudLines.GLOW_LINE_SECONDS)
	t.check(ended == [[false, 0.5, true]],
			"a line covered by the run lesson after half a second ends with the half second it was shown, not its three (%s)" % [ended])
	bus.free()

## The day's end ends a standing glow line as any end does: a line shown under a second gives its shows back and
## says so, one shown longer keeps them, and with no line standing nothing is said.
func _test_the_days_end_ends_a_standing_glow_line(t: TestRunner) -> void:
	var bus := _BUS.new()
	var ended: Array[Array] = []
	bus.glow_line_ended.connect(func(cross: bool, seconds: float, given_back: bool) -> void:
			ended.append([cross, snappedf(seconds, 0.1), given_back]))
	var ledger := HintLedger.new()
	var lines := HudLines.new(ledger, false, bus)
	lines.end_the_day()
	t.check(ended.is_empty(), "no line standing: the day's end says nothing")
	_moment(lines, SeenCase.Kind.CROSS)
	_stand(lines, 0.5)
	lines.end_the_day()
	t.check(ended == [[true, 0.5, true]], "a cross line stood half a second is said ended, its show given back (%s)" % [ended])
	t.check(ledger.has_shows_left(HudLines.GLOW_CROSS_HINT, HudLines.GLOW_SHOWS_A_RUN)
			and ledger.has_shows_left(HudLines.GLOW_HINT, HudLines.GLOW_SHOWS_A_RUN),
			"both ids have their show again")
	t.check(not lines.shows_the_glow(), "and the line is gone")
	ended.clear()
	var kept := HintLedger.new()
	var later := HudLines.new(kept, false, bus)
	_moment(later, SeenCase.Kind.CROSS)
	_stand(later, 1.5)
	later.end_the_day()
	t.check(ended == [[true, 1.5, false]], "a line stood a second and a half is said ended with its show kept (%s)" % [ended])
	t.check(not kept.has_shows_left(HudLines.GLOW_CROSS_HINT, HudLines.GLOW_SHOWS_A_RUN),
			"and the shows stay counted")
	bus.free()
