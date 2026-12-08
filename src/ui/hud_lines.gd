class_name HudLines
extends RefCounted
## **Which of her words and the teaching line stands, one line of text at a time** (inbox #2040 in
## dappled-hawk: "not to shower the player with too much information"): the one place that says what the
## HUD's two labels show, which is never two texts in one frame. The HUD hands every report of the thought
## bubble (`EventBus.thought_put_up` and the rest), every teaching line it says and every second of play (the
## HUD hands none while the tree is paused, so a line a pause covers keeps the seconds it had left), and shows
## what `teaching_line()` and `words_line()` answer; this holds the clocks. A glow line standing when the day ends
## is ended then (`end_the_day()`).
##
## **The order**, highest first: the run lesson, which a chaser's warning raises and which is an instruction
## about danger, takes the line from everything; then the glow's line; then her words; then the teaching line.
## A line that is covered is not dropped: **its clock runs on and it shows again if time is left**. A teaching
## line asked for while a thought stands (the pause lesson) waits to start (`is_free()`).
##
## **The glow's line** (`GLOW_LINE_SECONDS`) says what a rim means, in two texts that are each said once a run, the
## plain one only before the cross one. A text goes up at a *moment*: a thought about a thing she passes on her way
## (a thing to cross for, to wait out between its beats, or to keep away from: `SeenCase.ends_behind_her()`) stands, its fade has not begun and the thing has a rim drawn, at any
## strength, once her words have stood `WORDS_FIRST_SECONDS` or the thought is obsolete, whichever is first, and the
## case and the counts below decide which text goes up and whether: the plain text's first time is the run's first
## moment of a thing to wait out or to keep away from, if no text has been said; the cross text's first time is the
## run's first moment of a thing to cross for where it is unsaid, the same day or a later one. A
## rim's strength is what has already landed, so a line that waited for a strong one would speak after the cost.
## It is the plain text (`Texts.GLOW_LESSON`) for a thing to wait out or to keep away from and the cross text
## (`Texts.GLOW_LESSON_CROSS`, which adds why she crosses) for a thing to cross for: a cross moment says the cross
## text if it has not been said, whatever was said before it, the same day or a later one, and a plain moment says the
## plain text if neither text has been. A run hears one line when a cross moment comes first and at most two when a
## plain one does. It takes the line from her words, and the cloud stays: the cloud, the rim and the line name one thing. Once up
## it stands its three seconds whatever the rim and the thought then do, unless a newly put up thought that asks a
## move (`_asks_a_move()`) takes the line from it, as the run lesson takes it from a thought: the cloud and the
## words never differ for a move (inbox #1976 in dotted-heron). It is counted in the run's `HintLedger`: the cross
## text under `GLOW_CROSS_HINT` and, if `GLOW_HINT` still has its show, under that too, since it holds the plain
## sentence; the plain text under `GLOW_HINT`. A lost attempt gives them back and a saved run does not say either
## again. A line shown less than `GLOW_COUNTED_AFTER_SECONDS` gives back the ids it counted and no other. **It never goes up under the run lesson**, which covers it: it waits and
## is said when the run lesson ends if its moment still holds, and the seconds it stands under a run lesson that
## comes later are not counted as shown.
##
## **It says on the event bus when it goes up and when it ends** (`EventBus.glow_line_said`, `glow_line_ended`), as
## `ExcitementHalo` says a rim, for the run log's `cue` lines: nothing in `src/ui` holds the run's trace.
##
## *Proposed, not asked for*, open to the player's overturn: every pick of the plan's section 12 (14, 19, 20, 21)
## that this carries, the player's words being inbox #2041 in dappled-hawk (the player learns a halo is noise and
## the reason to cross) and inbox #2040 (one line, ranked).

## What a teaching line is, for where it stands in the order.
enum Teach {
	## An ordinary lesson: covered by her words and by the glow's line, its clock running on.
	PLAIN,
	## The run lesson: takes the line from her words and from the glow's line.
	RUN,
}

## How long the glow's line stands once up, in seconds.
const GLOW_LINE_SECONDS := 3.0
## How long, in seconds, her words stand before the glow's line may take the line from them, when their thought
## is not obsolete.
const WORDS_FIRST_SECONDS := 2.0
## How long, in seconds, the glow's line must have stood to count as a show.
const GLOW_COUNTED_AFTER_SECONDS := 1.0
## The id counted when what a glow means has been said, by either text.
const GLOW_HINT := &"glow_line"
## The id the cross text is counted under: its second sentence, why she crosses, is said once a run.
const GLOW_CROSS_HINT := &"glow_line_cross"
## The most times each of the glow's texts is said in a run.
const GLOW_SHOWS_A_RUN := 1

## The event bus script, so the bus handed on has a class.
const _BUS := preload("res://src/autoload/event_bus.gd")

var _ledger: HintLedger
## The bus the glow's line is said going up and ending on (`EventBus.glow_line_said`, `glow_line_ended`), which
## the run log's `cue` lines are written from; none says nothing.
var _bus: _BUS = null
var _words := HintWords.new()
var _lessons_learned := false

## The teaching line: its text, how long it has left, and what it is.
var _teach_text := ""
var _teach_left := 0.0
var _teach_kind := Teach.PLAIN

## The thought that stands, as the last report said (`&""` for none): its hint, the way its arrow points, the
## case and the id of the thing it is about.
var _hint := &""
var _direction := Vector2i.ZERO
var _about := &""
var _thing := 0
## How long her words have stood on the line, whether the thought is obsolete, and how her words fade.
var _stood := 0.0
var _obsolete := false
var _fading := false
var _fade_left := 0.0
var _fade_total := 1.0
## The things with a rim drawn, by instance id.
var _rims := {}

## The glow's line: its text and how long it has left (none while zero), how long it has stood, and the thought
## it covers (its hint, case and thing), whose replacement by another that asks a move ends it.
var _glow_text := ""
var _glow_left := 0.0
var _glow_stood := 0.0
var _glow_hint := &""
var _glow_about := &""
var _glow_thing := 0
## The ledger ids the standing line counted, one or two, which a line cut short gives back.
var _glow_ids: Array[StringName] = []

## Lines over `ledger`, the run's: the glow's line is counted in it. `lessons_learned` is an authored mid-game
## scene's `tutorial_complete`, which says no lesson at all. `bus` is where the glow's line says that it goes up
## and that it ends, as `ExcitementHalo` says a rim: the HUD hands the game's, a suite its own, none says nothing.
func _init(ledger: HintLedger, lessons_learned := false, bus: _BUS = null) -> void:
	_ledger = ledger
	_lessons_learned = lessons_learned
	_bus = bus

# ---------------------------------------------------------------- the teaching line ---

## Says `line` on the teaching line for `seconds`, replacing what it said. It is covered while her words or the
## glow's line stand, its clock running on; `Teach.RUN` takes the line from both.
func say(line: String, seconds: float, kind := Teach.PLAIN) -> void:
	_teach_text = line
	_teach_left = seconds
	_teach_kind = kind

## Whether nothing stands to be read: no teaching line with time left, no words and no glow's line. A lesson
## that is asked for while a thought stands (the pause lesson) waits for this.
func is_free() -> bool:
	return _teach_left <= 0.0 and not _words_stand() and not _glow_stands()

## What the teaching label shows: the run lesson over the glow's line over nothing while her words stand, and
## otherwise the teaching line while it has time left; empty for none.
func teaching_line() -> String:
	if _run_stands():
		return _teach_text
	if _glow_stands():
		return _glow_text
	if _words_stand():
		return ""
	return _teach_text if _teach_left > 0.0 else ""

## How strongly the teaching label shows its line: a line fades out over its last second rather than
## blinking off, as a subtitle leaves.
func teaching_alpha() -> float:
	if _run_stands() or not _glow_stands():
		return clampf(_teach_left, 0.0, 1.0)
	return clampf(_glow_left, 0.0, 1.0)

## Whether what the teaching label shows is the glow's line.
func shows_the_glow() -> bool:
	return _glow_stands() and not _run_stands()

# ------------------------------------------------------------------------ her words ---

## What her words label shows: the line of the thought that stands while it holds the line, empty for none.
func words_line() -> String:
	if _glow_stands() or _run_stands():
		return ""
	return _words_text()

## How strongly her words show: whole, and fading over the seconds the cloud's last moment takes.
func words_alpha() -> float:
	if not _fading:
		return 1.0
	return _fade_left / _fade_total

## The thought bubble stands with `hint` and an arrow pointing `direction`, about a thing of case `about` that
## stands as `thing` (`EventBus.thought_put_up`).
func the_thought_stands(hint: StringName, direction: Vector2i, about: StringName, thing: int) -> void:
	var same := hint == _hint and about == _about and thing == _thing
	var fading_on := _fading and hint == _hint and about == _about and thing == _thing
	_hint = hint
	_direction = direction
	_about = about
	_thing = thing
	if not fading_on:
		_stand_whole()
	if not same:
		_stood = 0.0
		_obsolete = false
		if _glow_stands() and _asks_a_move(hint, about) \
				and not (hint == _glow_hint and about == _glow_about and thing == _glow_thing):
			_end_the_glow()
	_look_for_the_glow()

## The thought bubble came down.
func the_thought_is_down() -> void:
	_hint = &""
	_direction = Vector2i.ZERO
	_about = &""
	_thing = 0
	_stood = 0.0
	_obsolete = false
	_stand_whole()

## The cloud begins its last `seconds`: her words fade over the same ones.
func the_cloud_is_leaving(seconds: float) -> void:
	_fade_total = maxf(seconds, 0.001)
	_fade_left = seconds
	_fading = true

## The standing thought is obsolete: she does what it asks, or its thing is behind her.
func the_thought_is_obsolete() -> void:
	if _hint == &"":
		return
	_obsolete = true
	_look_for_the_glow()

## `thing`'s rim is drawn (`EventBus.rim_drawn`), or is no longer.
func rim_is_drawn(thing: int, drawn: bool) -> void:
	if drawn:
		_rims[thing] = true
		_look_for_the_glow()
	else:
		_rims.erase(thing)

## A new day: nothing stands, and no rim is drawn yet.
func begin_day() -> void:
	_teach_text = ""
	_teach_left = 0.0
	_glow_left = 0.0
	_rims.clear()
	the_thought_is_down()

## The day is over: a standing glow line ends as any end does, giving back its shows if it was shown under
## `GLOW_COUNTED_AFTER_SECONDS` and saying so on the bus.
func end_the_day() -> void:
	if _glow_stands():
		_end_the_glow()

## Lets `seconds` of play pass (the HUD hands none while the tree is paused): the clocks of the teaching line, her
## words, their fade and the glow's line run, and the glow's line goes up if its moment has come.
func step(seconds: float) -> void:
	_teach_left = maxf(0.0, _teach_left - seconds)
	if _fading:
		_fade_left = maxf(0.0, _fade_left - seconds)
	if _glow_stands():
		if not _run_stands():
			_glow_stood += seconds
		_glow_left -= seconds
		if _glow_left <= 0.0:
			_end_the_glow()
	elif _words_stand() and not _run_stands():
		_stood += seconds
	_look_for_the_glow()

# ------------------------------------------------------------------------- inside ---

func _run_stands() -> bool:
	return _teach_kind == Teach.RUN and _teach_left > 0.0

func _glow_stands() -> bool:
	return _glow_left > 0.0

func _words_text() -> String:
	if _hint == &"":
		return ""
	return _words.line_for(_hint, _direction, _about)

func _words_stand() -> bool:
	return _words_text() != ""

func _stand_whole() -> void:
	_fading = false
	_fade_left = 0.0

## Whether the thought `hint` about a thing of case `about` asks her for a move (ranks 1 to 5 of the plan's
## section 5.1): turn back, the wrong way, the crosswalk, cross the street, and a thing she passes on her way.
func _asks_a_move(hint: StringName, about: StringName) -> bool:
	for kind: HintKind.Kind in [HintKind.Kind.TURN_BACK, HintKind.Kind.BACK_TO_ROUTE,
			HintKind.Kind.USE_ZEBRA, HintKind.Kind.CROSS_STREET]:
		if hint == HintKind.id_of(kind):
			return true
	return hint == HintKind.id_of(HintKind.Kind.WALK_WIDE) \
			and SeenCase.ends_behind_her(SeenCase.kind_of(about))

## Puts the glow's line up when its moment has come (the class doc).
func _look_for_the_glow() -> void:
	if _glow_stands() or _run_stands() or _lessons_learned or _hint == &"" or _thing == 0 or _fading:
		return
	if not _rims.has(_thing):
		return
	var kind := SeenCase.kind_of(_about)
	if not SeenCase.ends_behind_her(kind):
		return
	var crosses := kind == SeenCase.Kind.CROSS
	var plain_left := _ledger.has_shows_left(GLOW_HINT, GLOW_SHOWS_A_RUN)
	if not (_ledger.has_shows_left(GLOW_CROSS_HINT, GLOW_SHOWS_A_RUN) if crosses else plain_left):
		return
	if _stood < WORDS_FIRST_SECONDS and not _obsolete:
		return
	_glow_ids.clear()
	if crosses:
		_glow_ids.append(GLOW_CROSS_HINT)
	if plain_left:
		_glow_ids.append(GLOW_HINT)
	for id: StringName in _glow_ids:
		_ledger.record_show(id)
	_glow_text = Texts.GLOW_LESSON_CROSS if crosses else Texts.GLOW_LESSON
	_glow_left = GLOW_LINE_SECONDS
	_glow_stood = 0.0
	if is_instance_valid(_bus):
		_bus.glow_line_said.emit(crosses)
	_glow_hint = _hint
	_glow_about = _about
	_glow_thing = _thing

## Ends the glow's line, giving back the shows it counted if it was shown less than `GLOW_COUNTED_AFTER_SECONDS`: the
## seconds it stood under the run lesson are not shown and do not count.
func _end_the_glow() -> void:
	var given_back := _glow_stood < GLOW_COUNTED_AFTER_SECONDS
	if given_back:
		for id: StringName in _glow_ids:
			_ledger.refund_show(id)
	if is_instance_valid(_bus):
		_bus.glow_line_ended.emit(_glow_text == Texts.GLOW_LESSON_CROSS, _glow_stood, given_back)
	_glow_ids.clear()
	_glow_left = 0.0
	_glow_text = ""
