extends RefCounted
## `ScratchCanvas` run once against the headless rendering server, which is all this holds: it opens
## an item the server hands out, and that its two draws and its close run without an engine error
## (an engine error fails the whole run).
##
## **It does not see the item freed in a check.** The server answers no question about a canvas item an
## RID names (a freed one answers with an engine error, which fails the run rather than a check). A
## `close()` that frees nothing leaves a leak warning at exit (`WARNING: 2 RIDs of type "CanvasItem"
## were leaked.`), and `tools/test.sh` fails the run on it, naming the line. A headless run
## draws no glyphs either, so what a window caches is measured in
## `docs/evidence/merry-walrus-touch-text-2026-12-02/`, not asserted. That `GlyphWarmUp` closes
## every item it opens is held in `tests/test_glyph_warm_up.gd`, through a recording canvas.

func run(t: TestRunner) -> void:
	_test_each_open_hands_out_an_item_of_its_own(t)

func _test_each_open_hands_out_an_item_of_its_own(t: TestRunner) -> void:
	var canvas := ScratchCanvas.new()
	var first := canvas.open()
	var second := canvas.open()
	t.check(first.is_valid() and second.is_valid() and first != second,
			"the real canvas opens an item of the rendering server each time")
	# Both draws and the close run on the headless server; an engine error here fails the run.
	canvas.write(first, ThemeDB.fallback_font, "Walk on", 38, 12, 1.5)
	canvas.write(first, ThemeDB.fallback_font, "Walk on", 12, 0, 1.0)
	canvas.close(first)
	canvas.close(second)
