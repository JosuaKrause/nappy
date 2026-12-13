extends RefCounted
## `HudLines`: which of her words and the teaching line stands, one line of text at a time, in the order the run
## lesson, her words, then the teaching line. The class is handed the reports the HUD hears (`EventBus`'s thought
## signals, as method calls) and the seconds of play, and answers what each label shows; nothing in it is another
## object, so nothing here is mocked.

const WAY := &"way_to_park"

func run(t: TestRunner) -> void:
	_test_one_line_of_text_at_a_time(t)
	_test_a_covered_line_keeps_its_clock_and_shows_again(t)
	_test_a_lesson_asked_while_a_thought_stands_waits(t)
	_test_the_run_lesson_takes_the_line_from_her_words(t)
	_test_her_words_fade_with_the_cloud(t)
	_test_a_thought_about_another_thing_of_the_same_kind_is_a_new_thought(t)
	_test_no_two_texts_stand_in_any_frame_of_a_lesson_a_thought_and_the_run_lesson(t)
	_test_a_teaching_line_fades_over_its_last_second(t)
	_test_a_new_day_clears_both_lines(t)

func _lines() -> HudLines:
	return HudLines.new()

## Her words stand `seconds`, in frames of a tenth.
func _stand(lines: HudLines, seconds: float) -> void:
	for i in int(round(seconds * 10.0)):
		lines.step(0.1)

func _test_one_line_of_text_at_a_time(t: TestRunner) -> void:
	var lines := _lines()
	lines.say("Tap to walk", 7.0)
	t.check(lines.teaching_line() == "Tap to walk" and lines.words_line() == "", "a lesson alone is the teaching line")
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0, &"")
	t.check(lines.words_line() == Texts.THOUGHT_PARK and lines.teaching_line() == "",
			"her words cover it: one text, never two")
	lines.the_thought_is_down()
	t.check(lines.words_line() == "" and lines.teaching_line() == "Tap to walk", "and it shows again when they go")

## A teaching line stands whole until its last second, then fades evenly to nothing as its time runs out.
func _test_a_teaching_line_fades_over_its_last_second(t: TestRunner) -> void:
	var lines := _lines()
	lines.say("Tap to walk", 3.0)
	t.check(lines.teaching_alpha() == 1.0, "a line just said is whole")
	_stand(lines, 1.9)
	t.check(lines.teaching_alpha() == 1.0, "and stays whole until its last second begins")
	_stand(lines, 0.6)
	t.close_to(lines.teaching_alpha(), 0.5, "half a second from its end it is half faded", 0.01)
	_stand(lines, 0.5)
	t.close_to(lines.teaching_alpha(), 0.0, "and gone as its time runs out", 0.01)

func _test_a_covered_line_keeps_its_clock_and_shows_again(t: TestRunner) -> void:
	var lines := _lines()
	lines.say("Tap to walk", 7.0)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0, &"")
	_stand(lines, 4.0)
	lines.the_thought_is_down()
	t.check(lines.teaching_line() == "Tap to walk", "a lesson covered four seconds of its seven shows again")
	_stand(lines, 3.5)
	t.check(lines.teaching_line() == "", "but its clock ran on under the words: it is over when its seven are")
	var short := _lines()
	short.say("Tap to walk", 2.0)
	short.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0, &"")
	_stand(short, 3.0)
	short.the_thought_is_down()
	t.check(short.teaching_line() == "", "a lesson whose time ran out under the words does not come back")

func _test_a_lesson_asked_while_a_thought_stands_waits(t: TestRunner) -> void:
	var lines := _lines()
	t.check(lines.is_free(), "with nothing standing a lesson may start")
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0, &"")
	t.check(not lines.is_free(), "while a thought stands none starts: the HUD waits")
	lines.the_thought_is_down()
	t.check(lines.is_free(), "and once it is down one may")
	lines.say("Press to pause", 5.0)
	t.check(not lines.is_free(), "while a lesson stands none starts")
	_stand(lines, 5.1)
	t.check(lines.is_free(), "and when its time is out one may")

func _test_the_run_lesson_takes_the_line_from_her_words(t: TestRunner) -> void:
	var lines := _lines()
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0, &"")
	lines.say("Double tap to run", 5.0, HudLines.Teach.RUN)
	t.check(lines.teaching_line() == "Double tap to run" and lines.words_line() == "",
			"the run lesson, an instruction about danger, takes the line from her words")
	_stand(lines, 5.5)
	t.check(lines.words_line() == Texts.THOUGHT_PARK and lines.teaching_line() == "",
			"her words return when it ends")

func _test_her_words_fade_with_the_cloud(t: TestRunner) -> void:
	var lines := _lines()
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.ZERO, &"", 0, &"")
	t.close_to(lines.words_alpha(), 1.0, "her words stand whole while the cloud does", 0.001)
	lines.the_cloud_is_leaving(0.4)
	lines.step(0.2)
	t.close_to(lines.words_alpha(), 0.5, "told the cloud is leaving, they fade over the same seconds", 0.001)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.WAY_TO_PARK), Vector2i.UP, &"", 0, &"")
	t.close_to(lines.words_alpha(), 0.5, "the same thought reported again does not bring them back", 0.001)
	lines.the_thought_stands(HintKind.id_of(HintKind.Kind.BACK_TO_ROUTE), Vector2i.LEFT, &"", 0, &"")
	t.close_to(lines.words_alpha(), 1.0, "a thought going up stands whole again", 0.001)

func _test_a_thought_about_another_thing_of_the_same_kind_is_a_new_thought(t: TestRunner) -> void:
	var avoid := HintKind.id_of(HintKind.Kind.WALK_WIDE)
	var lines := _lines()
	lines.the_thought_stands(avoid, Vector2i.ZERO, SeenCase.id_of(SeenCase.Kind.KEEP_AWAY), 77, &"dog")
	lines.the_cloud_is_leaving(0.4)
	lines.step(0.2)
	t.close_to(lines.words_alpha(), 0.5, "the cloud leaving fades her words", 0.001)
	lines.the_thought_stands(avoid, Vector2i.ZERO, SeenCase.id_of(SeenCase.Kind.KEEP_AWAY), 77, &"dog")
	t.close_to(lines.words_alpha(), 0.5, "the same thought about the same thing reported again does not bring them back", 0.001)
	lines.the_thought_stands(avoid, Vector2i.ZERO, SeenCase.id_of(SeenCase.Kind.KEEP_AWAY), 78, &"dog")
	t.close_to(lines.words_alpha(), 1.0, "the same hint and case about another thing stands whole: the cloud is whole", 0.001)

## **One line of text at a time, in the order the run lesson, her words, the teaching line**: in every frame of a
## sequence that raises each in turn and takes each away, at most one of the two labels is set, and the one that is
## set is the highest that stands. A text never pops in beside or over another.
func _test_no_two_texts_stand_in_any_frame_of_a_lesson_a_thought_and_the_run_lesson(t: TestRunner) -> void:
	var lines := _lines()
	var both := 0
	var frames := 0
	var script: Array[Callable] = [
		func() -> void: lines.say("Tap to walk", 6.0),
		func() -> void: lines.the_thought_stands(WAY, Vector2i.ZERO, &"", 0, &""),
		func() -> void: lines.say("Double tap to run", 3.0, HudLines.Teach.RUN),
		func() -> void: lines.the_thought_is_down(),
		func() -> void: lines.the_thought_stands(WAY, Vector2i.ZERO, &"", 0, &""),
	]
	for step_in: Callable in script:
		step_in.call()
		for i in 25:
			lines.step(0.1)
			frames += 1
			if lines.teaching_line() != "" and lines.words_line() != "":
				both += 1
	t.check(frames == 125 and both == 0, "in no frame of the sequence are both labels set (%d of %d)" % [both, frames])
	var order := _lines()
	order.the_thought_stands(WAY, Vector2i.ZERO, &"", 0, &"")
	order.say("Tap to walk", 6.0)
	t.check(order.words_line() == Texts.THOUGHT_PARK and order.teaching_line() == "",
			"her words rank over the teaching line, which waits under them")
	order.say("Double tap to run", 3.0, HudLines.Teach.RUN)
	t.check(order.teaching_line() == "Double tap to run" and order.words_line() == "",
			"the run lesson ranks over her words")
	_stand(order, 3.1)
	t.check(order.words_line() == Texts.THOUGHT_PARK and order.teaching_line() == "",
			"the run lesson over, her words stand again with nothing between them and it")

## A new day: nothing stands, neither a lesson nor a thought.
func _test_a_new_day_clears_both_lines(t: TestRunner) -> void:
	var lines := _lines()
	lines.say("Tap to walk", 6.0)
	lines.the_thought_stands(WAY, Vector2i.ZERO, &"", 0, &"")
	lines.begin_day()
	t.check(lines.teaching_line() == "" and lines.words_line() == "" and lines.is_free(),
			"a new day begins with no line standing")
