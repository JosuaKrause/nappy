extends RefCounted
## `GlyphWarmUp`'s rule: a string is drawn once through a canvas item that is opened for it and
## freed at once, at the size and outline it is handed, and never again for the same key. The
## canvas is a recording one (`tests/recording_scratch_canvas.gd`), so what is asked of it is what
## is read. The real canvas is only run, once, against the headless rendering server: what a window
## caches is measured, not asserted.

const RecordingScratchCanvas := preload("res://tests/recording_scratch_canvas.gd")

func run(t: TestRunner) -> void:
	_test_a_string_is_drawn_in_an_item_freed_at_once(t)
	_test_the_size_and_outline_are_the_ones_handed(t)
	_test_the_same_draw_is_made_once(t)
	_test_another_size_or_outline_is_another_draw(t)
	_test_nothing_is_drawn_for_empty_words_or_no_font(t)
	_test_the_real_canvas_opens_draws_and_frees_an_item(t)

func _test_a_string_is_drawn_in_an_item_freed_at_once(t: TestRunner) -> void:
	var canvas := RecordingScratchCanvas.new()
	GlyphWarmUp.new(canvas).draw_once(ThemeDB.fallback_font, "Walk on", 38, 12, 1.0)
	t.check(canvas.calls() == [["open"], ["write", "Walk on", 38, 12, 1.0], ["close"]],
			"a string is written into an item opened for it, which is closed straight after")

func _test_the_size_and_outline_are_the_ones_handed(t: TestRunner) -> void:
	var canvas := RecordingScratchCanvas.new()
	var warm_up := GlyphWarmUp.new(canvas)
	warm_up.draw_once(ThemeDB.fallback_font, "out there: a note", 12, 5, 1.0)
	warm_up.draw_once(ThemeDB.fallback_font, "the long message", 38, 12, 1.0)
	t.check(canvas.written() == [["out there: a note", 12, 5, 1.0], ["the long message", 38, 12, 1.0]],
			"each string is drawn at the size and outline its label draws with")

func _test_the_same_draw_is_made_once(t: TestRunner) -> void:
	var canvas := RecordingScratchCanvas.new()
	var warm_up := GlyphWarmUp.new(canvas)
	for _i in 3:
		warm_up.draw_once(ThemeDB.fallback_font, "the same line", 12, 5, 1.0)
	t.check(canvas.written().size() == 1, "a line drawn once is not drawn again on a retried day")

func _test_another_size_or_outline_is_another_draw(t: TestRunner) -> void:
	var canvas := RecordingScratchCanvas.new()
	var warm_up := GlyphWarmUp.new(canvas)
	warm_up.draw_once(ThemeDB.fallback_font, "line", 12, 5, 1.0)
	warm_up.draw_once(ThemeDB.fallback_font, "line", 38, 5, 1.0)
	warm_up.draw_once(ThemeDB.fallback_font, "line", 12, 12, 1.0)
	warm_up.draw_once(ThemeDB.fallback_font, "line", 12, 5, 1.5)
	t.check(canvas.written().size() == 4,
			"the cache is keyed on size, outline and oversampling, so a draw at one warms nothing at another")

func _test_nothing_is_drawn_for_empty_words_or_no_font(t: TestRunner) -> void:
	var canvas := RecordingScratchCanvas.new()
	var warm_up := GlyphWarmUp.new(canvas)
	warm_up.draw_once(ThemeDB.fallback_font, "", 12, 5, 1.0)
	warm_up.draw_once(null, "words", 12, 5, 1.0)
	t.check(canvas.calls().is_empty(), "no item is opened when there is nothing to draw")

func _test_the_real_canvas_opens_draws_and_frees_an_item(t: TestRunner) -> void:
	var canvas := ScratchCanvas.new()
	var item := canvas.open()
	t.check(item.is_valid(), "the real canvas opens an item of the rendering server")
	canvas.write(item, ThemeDB.fallback_font, "Walk on", 38, 12, 1.5)
	canvas.write(item, ThemeDB.fallback_font, "Walk on", 12, 0, 1.0)
	canvas.close(item)
	t.check(true, "and writes into it and frees it without an engine error")
