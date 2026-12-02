"""Throwaway warm patch (never committed to src/): the proposed cut as an experiment.

Usage: python3 patch_warm.py CHECKOUT   (after patch_tail.py)

At the dawn, after the day's first step is begun, draws the mark's words (the Teach line's size 38,
outline 12) and the task line the touch puts in the resistance label (size 12, outline 5) once into a
throwaway canvas item through the fallback font, so the font cache holds every glyph and its texture
page is uploaded before the touch. Prints the time it took.
"""
import sys
from pathlib import Path

root = Path(sys.argv[1])


def sub(path, old, new, count=1):
    p = root / path
    s = p.read_text()
    assert s.count(old) == count, (path, old[:60], s.count(old))
    p.write_text(s.replace(old, new))


sub("src/spike_lap.gd", """static func now() -> int:""", """static func warm(text: String, size: int, outline: int) -> void:
	var rid := RenderingServer.canvas_item_create()
	var font := ThemeDB.fallback_font
	font.draw_string(rid, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	font.draw_string_outline(rid, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline)
	RenderingServer.free_rid(rid)

static func now() -> int:""")
sub("src/resistance/resistance_director.gd", """	_begin_step(step, true)
	_ask_ahead_for_the_task_ground(step)
""", """	_begin_step(step, true)
	var warm_from := SpikeLap.now()
	if step != null and step.brief != "":
		SpikeLap.warm(step.brief, 38, 12)
		var task_step := ResistanceSteps.by_index(step.index + 1, _steps)
		if task_step != null:
			SpikeLap.warm(Texts.TASK_LINE % (task_step.header if task_step.header != "" else task_step.title).to_lower(), 12, 5)
	print("[WARM] %.2f ms for step %d" % [(SpikeLap.now() - warm_from) / 1000.0, step.index if step != null else -1])
	_ask_ahead_for_the_task_ground(step)
""")
print("warm patched")
