class_name HudLines
extends RefCounted
## **Which of her words and the teaching line stands, one line of text at a time** (inbox #2040 in
## dappled-hawk: "not to shower the player with too much information"): the one place that says what the
## HUD's two labels show, which is never two texts in one frame. The HUD hands every report of the thought
## bubble (`EventBus.thought_put_up` and the rest), every teaching line it says and every second of play (the
## HUD hands none while the tree is paused, so a line a pause covers keeps the seconds it had left), and shows
## what `teaching_line()` and `words_line()` answer; this holds the clocks.
##
## **The order**, highest first: the run lesson, which a chaser's warning raises and which is an instruction
## about danger, takes the line from everything; then her words; then the teaching line. A line that is covered
## is not dropped: **its clock runs on and it shows again if time is left**. A teaching line asked for while a
## thought stands (the pause lesson) waits to start (`is_free()`).
##
## No text of the HUD says what a cue means: the text in play is her thought and nothing else (inbox #2073 in
## striped-hare), so the rim round a thing that costs her is drawn and nothing here explains it.

## What a teaching line is, for where it stands in the order.
enum Teach {
	## An ordinary lesson: covered by her words, its clock running on.
	PLAIN,
	## The run lesson: takes the line from her words.
	RUN,
}

## Which hint says what, from `Texts`.
var _words := HintWords.new()

## The teaching line: its text, how long it has left, and what it is.
var _teach_text := ""
var _teach_left := 0.0
var _teach_kind := Teach.PLAIN

## The thought that stands, as the last report said (`&""` for none): its hint, the way its arrow points, the
## case, the id of the thing it is about and what she calls it.
var _hint := &""
var _direction := Vector2i.ZERO
var _about := &""
var _thing := 0
var _called := &""
## Whether her words fade, and how.
var _fading := false
var _fade_left := 0.0
var _fade_total := 1.0

# ---------------------------------------------------------------- the teaching line ---

## Says `line` on the teaching line for `seconds`, replacing what it said. It is covered while her words stand,
## its clock running on; `Teach.RUN` takes the line from them.
func say(line: String, seconds: float, kind := Teach.PLAIN) -> void:
	_teach_text = line
	_teach_left = seconds
	_teach_kind = kind

## Whether nothing stands to be read: no teaching line with time left and no words. A lesson that is asked for
## while a thought stands (the pause lesson) waits for this.
func is_free() -> bool:
	return _teach_left <= 0.0 and not _words_stand()

## What the teaching label shows: the run lesson, then nothing while her words stand, and otherwise the teaching
## line while it has time left; empty for none.
func teaching_line() -> String:
	if _run_stands():
		return _teach_text
	if _words_stand():
		return ""
	return _teach_text if _teach_left > 0.0 else ""

## How strongly the teaching label shows its line: a line fades out over its last second rather than
## blinking off, as a subtitle leaves.
func teaching_alpha() -> float:
	return clampf(_teach_left, 0.0, 1.0)

# ------------------------------------------------------------------------ her words ---

## What her words label shows: the line of the thought that stands while it holds the line, empty for none.
func words_line() -> String:
	if _run_stands():
		return ""
	return _words_text()

## How strongly her words show: whole, and fading over the seconds the cloud's last moment takes.
func words_alpha() -> float:
	if not _fading:
		return 1.0
	return _fade_left / _fade_total

## The thought bubble stands with `hint` and an arrow pointing `direction`, about a thing of case `about` that
## stands as `thing` and that she calls `called` (`EventBus.thought_put_up`).
func the_thought_stands(hint: StringName, direction: Vector2i, about: StringName, thing: int,
		called: StringName) -> void:
	var fading_on := _fading and hint == _hint and about == _about and thing == _thing and called == _called
	_hint = hint
	_direction = direction
	_about = about
	_thing = thing
	_called = called
	if not fading_on:
		_stand_whole()

## The thought bubble came down.
func the_thought_is_down() -> void:
	_hint = &""
	_direction = Vector2i.ZERO
	_about = &""
	_thing = 0
	_called = &""
	_stand_whole()

## The cloud begins its last `seconds`: her words fade over the same ones.
func the_cloud_is_leaving(seconds: float) -> void:
	_fade_total = maxf(seconds, 0.001)
	_fade_left = seconds
	_fading = true

## A new day: nothing stands.
func begin_day() -> void:
	_teach_text = ""
	_teach_left = 0.0
	the_thought_is_down()

## Lets `seconds` of play pass (the HUD hands none while the tree is paused): the clocks of the teaching line and
## of her words' fade run.
func step(seconds: float) -> void:
	_teach_left = maxf(0.0, _teach_left - seconds)
	if _fading:
		_fade_left = maxf(0.0, _fade_left - seconds)

# ------------------------------------------------------------------------- inside ---

func _run_stands() -> bool:
	return _teach_kind == Teach.RUN and _teach_left > 0.0

func _words_text() -> String:
	if _hint == &"":
		return ""
	return _words.line_for(_hint, _direction, _about, _called)

func _words_stand() -> bool:
	return _words_text() != ""

func _stand_whole() -> void:
	_fading = false
	_fade_left = 0.0
