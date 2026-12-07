extends CanvasLayer
## The clock, the two meter bars and the current optional goal — the whole of the day's HUD.
##
## Meter values arrive over EventBus, so the HUD never holds a reference to the world or
## the event system. The one direct reference is to the Baby, for `stall_reason()` — a
## coaching hint that needs to ask "why", which a value signal cannot answer.
##
## The header (day / act / nerves) and the status line (the baby's state and why sleepiness has
## stalled) are debug output, not the game: between-day summaries already say all of it, and
## during the day it is noise the entity on screen already carries. They draw only in a debug
## build, because the rigs and `tools/shot.sh` read them, and the release build drops them
## silently rather than replacing them with anything.

## Pinned to `ScreenOrientation.DESIGN_SIZE` in `_ready()`, so every child below keeps anchoring
## against the fixed 1280x720 box it is authored for rather than against whatever
## `content_scale_size` currently reports — see `ScreenOrientation.pin_to_design_box()`.
@onready var _root: Control = $Root
@onready var _meters: Control = $Root/Meters
@onready var _sleepiness: MeterBar = $Root/Meters/Sleepiness
@onready var _excitement: MeterBar = $Root/Meters/Excitement
@onready var _state_label: Label = $Root/Meters/State
@onready var _resistance_label: Label = $Root/Meters/Resistance
@onready var _header: Label = $Root/Header
@onready var _clock: Label = $Root/Clock
@onready var _home_arrow: HomeArrow = $Root/HomeArrow
## Second instance of the same class, in red, for the resistance task — see
## `HomeArrow`'s own class doc and `Palette.TASK_ARROW`.
@onready var _task_arrow: HomeArrow = $Root/TaskArrow
@onready var _teach: HelpText = $Root/Teach
## Her thought in words, while the thought bubble over her stands (`_on_thought_put_up()`): a
## second line above the teaching line, which it never shares a label with, since the teaching line
## holds one control lesson on a timer and her thought follows the cloud.
@onready var _thought: HelpText = $Root/Thought

## Whether the debug header and the developer's furniture show — the build's own answer until
## `configure()` hands the run's. A member rather than a read at each use site, so a test can
## configure either HUD shape without needing an actual debug build.
var _debug := OS.is_debug_build()
## `--invincible`, named in the debug header so no capture from such a run reads as a real one.
var _invincible := false

## What the run's configuration decides about this HUD: the debug shape (`false` for a release
## build and for `--player-view`), whether the run is invincible, and whether the ordinary control
## lessons have already been learned (an authored mid-game scene's `tutorial_complete`, which
## `RunFlow.lessons_learned()` answers), so the HUD says none of them: no walking lesson, no pause
## lesson and no run lesson. Danger warnings and the rest of the HUD stay. Called before `_ready()`.
func configure(debug: bool, invincible: bool, lessons_learned: bool) -> void:
	_debug = debug
	_invincible = invincible
	_lessons_learned = lessons_learned
	_taught_pause = lessons_learned
	_taught_run = lessons_learned

## The run whose day, act, nerves and resistance the header and the resistance line read, handed in
## by `use_run()`.
var _run: RunState

## Hands the HUD the run it reads. Called by `main` before the HUD enters the tree, since `_ready()`
## draws both lines at once, and by a test that builds one.
func use_run(run: RunState) -> void:
	_run = run

## Hands the HUD the canvas its words are drawn once through ahead of their labels
## (`_warm_the_words_of_the_touch()`). The HUD makes its own; a suite hands one that writes down
## what it is asked.
func use_scratch_canvas(canvas: ScratchCanvas) -> void:
	_glyphs = GlyphWarmUp.new(canvas)

## Hands the HUD's teaching line the baked atlas pages its symbols are drawn from (`AtlasLibrary`).
## Called by `main` before the HUD enters the tree, so the line acquires on it; a HUD built
## anywhere else leaves the line to make its own.
func use_atlas(atlas: AtlasLibrary) -> void:
	(get_node(^"Root/Teach") as HelpText).use_atlas(atlas)
	(get_node(^"Root/Thought") as HelpText).use_atlas(atlas)

## Whether this device has a touchscreen. Read once from `TouchInput`, the same pattern
## `DaySummary` and `PauseScreen` use. No longer chosen between two wordings for the walking,
## running and pause lessons — those now name the tap on every device, since nothing on screen
## names a key any more — but still drives `_reposition_meters_for_touch()` below.
var _touch := TouchInput.available()

## Hands the screen the run's answer to the touch question (`TouchInput.available(config)`), which
## `--touch` can force. Called by `main` before the screen enters the tree; a screen built anywhere
## else keeps the hardware's own answer.
func use_touch(touch: bool) -> void:
	_touch = touch

var _baby: Baby
var _contact_step := 0
var _announcement := ""
var _announcement_for := 0.0

const _STATE_TEXT := {
	GameEnums.BabyState.AWAKE: "awake",
	GameEnums.BabyState.ASLEEP: "asleep - go home",
	GameEnums.BabyState.CRYING: "crying - day lost",
}

func _ready() -> void:
	ScreenOrientation.pin_to_design_box(_root)
	_sleepiness.use_look(Texts.METER_SLEEPINESS, Color("4a5f9e"), Color("8fb4d9"))

	_excitement.use_look(Texts.METER_EXCITEMENT, Color("d9a648"), Color("cf4436"))
	var thresholds: Array[float] = [Tuning.EXCITEMENT_CALM_THRESHOLD, Tuning.EXCITEMENT_WAKE_THRESHOLD]
	_excitement.use_markers(thresholds)
	_reposition_meters_for_touch()
	# Colored here rather than in the scene so `Palette` stays the one place a runtime color is
	# decided — the same call `_heading.add_theme_color_override()` makes in `DaySummary._ready()`.
	_task_arrow.use_look(Palette.TASK_ARROW, Texts.ARROW_TASK)

	EventBus.sleepiness_changed.connect(_on_sleepiness_changed)
	EventBus.excitement_changed.connect(_on_excitement_changed)
	EventBus.baby_state_changed.connect(_on_baby_state_changed)
	EventBus.nerves_changed.connect(func(_n: int) -> void: _refresh_header())
	EventBus.day_time_changed.connect(_on_day_time_changed)
	EventBus.resistance_progress_changed.connect(func(_v: int) -> void: _refresh_resistance())
	# A pickup grants no progress, so `resistance_progress_changed` never fires for the first
	# mark — `_on_resistance_step_completed()` is what notices *that* completion, lifts the
	# no-hint rule the moment it happens rather than on the next day's first refresh, and
	# announces a mark's own words the instant she touches it.
	EventBus.resistance_step_completed.connect(_on_resistance_step_completed)
	EventBus.resistance_contact_available.connect(_on_contact_available)
	EventBus.city_went_quiet.connect(_on_city_went_quiet)
	EventBus.event_telegraphed.connect(_on_event_telegraphed)
	EventBus.controls_chosen.connect(_on_controls_chosen)
	EventBus.thought_put_up.connect(_on_thought_put_up)
	EventBus.thought_taken_down.connect(_on_thought_taken_down)
	EventBus.thought_leaving.connect(_on_thought_leaving)
	_warm_the_thoughts()

	_baby = get_tree().get_first_node_in_group("baby") as Baby
	if _baby:
		_sleepiness.show_value(_baby.sleepiness_level())
		_excitement.show_value(_baby.excitement_level())
	_refresh_header()
	_refresh_state()
	_refresh_resistance()

## *("let's also move the progress bars to the top for mobile so they're not hidden by the
## finger.")* The two meter bars, the resistance line and the baby's state sit in `hud.tscn`'s
## `Meters` column, anchored bottom-left ending 18px above the bottom edge — exactly where a
## walking thumb rests on a phone, since a press anywhere sets the direction. **The baby's state
## may never be occluded: it is what the whole route decision is read off.**
##
## Touch only, moving the anchors on the one node rather than keeping a second HUD scene that has
## to be changed twice forever — the same shape every other touch difference in this game takes.
## Top left, under the day header (`$Header`, 20px tall from `offset_top=14` to `34`): same 18px
## left inset and the same 280×114 box the bottom column used, just measured from the top instead
## of the bottom, so nothing about the column's own contents changes, only where it sits.
##
## **This does not clear `DangerEdge`.** Its own `MARGIN` (104/116/104/148,
## left/top/right/bottom) was tuned for a HUD with nothing at the top left — "the clock and the
## run header are along the top" is that file's own reasoning for why the *bottom* margin is
## generous instead. Its chevrons ride the edge of a bounds rect starting at `(104, 116)`, so on a
## touch device this column (x 18–298, y 40–154) crosses both edges that meet at that corner: the
## top one along `y=116` for `x` 104–298, and the left one along `x=104` for `y` 116–154. Real
## overlap, not a near miss. `DangerEdge` is `main`'s own layer and out of this item's scope; left
## as a fork for whoever tunes it next — see the report for the full reasoning.
func _reposition_meters_for_touch() -> void:
	if not _touch:
		return
	_meters.anchor_left = 0.0
	_meters.anchor_top = 0.0
	_meters.anchor_right = 0.0
	_meters.anchor_bottom = 0.0
	_meters.offset_left = 18.0
	_meters.offset_top = 40.0
	_meters.offset_right = 298.0
	_meters.offset_bottom = 154.0
	_meters.grow_vertical = Control.GROW_DIRECTION_END

# ---------------------------------------------------------------- teaching ---
# Day 1 introduces the arrow keys; day 3 introduces running, which is possible before then and
# never required.
#
# Two lines of text and no tutorial, because **teaching a move before it is ever correct teaches a
# move that is never correct again.** Running is available and wrong from the first morning, so the
# game says nothing about it for two days — and then says it on the frame it becomes the answer.

## How long the day-1 line stays up. Long enough to be read while walking off the doorstep.
const TEACH_SECONDS := 7.0
## How long she has to stand still, having already walked today, before the game mentions that a
## pause exists. Long enough that it is a person stopping rather than a person turning round.
const TEACH_PAUSE_AFTER := 3.0
## And how long the run prompt holds once a pursuit has raised it. A little past the chase, so it
## is still there while she is getting her breath back and can connect the key to the outcome.
const TEACH_RUN_SECONDS := 5.0

var _teach_left := 0.0
## Draws a string once through a label's font, size and outline, so the label's first draw of it
## finds the glyphs cached.
var _glyphs := GlyphWarmUp.new(ScratchCanvas.new())
## The rig, for the one question the pause hint needs: is she standing still. Found the same way
## `_baby` is, and for the same reason — it is a *state* of the player, and no signal carries it.
var _rig: Stroller
## Whether she has moved at all today. The stand on the doorstep at dawn is not a person who has
## stopped, it is a person who has not started, so it does not count.
var _walked_today := false
var _stood_for := 0.0
## Whether the ordinary control lessons were learned before this run began — see `configure()`.
var _lessons_learned := false
## Once per **run**, not once per day. See `_teach_the_pause()`.
var _taught_pause := false
## Once per **run**, and only on `Tuning.RUN_TAUGHT_DAY`. See `_on_event_telegraphed()`.
var _taught_run := false

## Day 1 says how to walk, and nothing else. Every later day says nothing at all until something
## on the street asks for a key she has not needed yet.
func _teach_the_day(day: int) -> void:
	_teach_left = 0.0
	_teach.show_line("")
	_walked_today = false
	_stood_for = 0.0
	if day == 1:
		# One wording for every device — see `Texts.WALKING_LESSON_PAUSE`'s own doc — except that the run
		# half names the run button where the scheme draws one (`_run_phrase()`). The keyboard
		# still walks and runs; nothing on screen names its keys.
		_say_the_walking_lesson(HelpText.joystick_in_force(get_tree()))
	# A nerve is a rewind, not a resource, and a rewound day has not been taught anything: this
	# flag belongs to the *attempt* at the teaching day rather than to the run, and only on this
	# one day, so a lost nerve on `RUN_TAUGHT_DAY` gets the lesson again instead of a HUD that
	# remembers a lesson the player never actually reached. `_taught_pause` keeps the once-per-run
	# shape the comment above it argues for — it is not tied to a day, so whether a rewind should
	# clear it too is a different question and not this one's to answer.
	if day == Tuning.RUN_TAUGHT_DAY and not _lessons_learned:
		_taught_run = false


## The pause exists, and the moment to say so is the first time she stops **of her own accord**.
##
## Four conditions, and each one is a way this would otherwise be noise:
##
## - **Not before she has walked today.** Standing on the doorstep at dawn is not somebody who has
##   stopped, it is somebody who has not started, and every single day would open with it.
## - **Not while something is holding her still.** A zero velocity is not the same claim as "she
##   has stopped": `chatting_mother`'s `detain()` locks her input and lets friction carry her to a
##   standstill, and `HUD` itself keeps running behind the title, the pause and the between-days
##   summary — all three set `get_tree().paused` — so standing behind any of them for
##   `TEACH_PAUSE_AFTER` looks identical to standing on a calm pavement unless this is asked apart
##   from it. Offering the pause key at the exact moment her controls were taken away, or while she
##   is already looking at a screen that has one, is the worst possible reading of "she stopped".
## - **Not over the walking lesson.** One line at a time; the `Teach` label is one label, and a
##   prompt that replaces the instruction she is still following teaches neither.
## - **Once per run.** It is a keybinding, not a warning. A cue that comes back is a cue that gets
##   read once and then ignored — which is the rings' mistake in the smallest possible shape.
##
## It is also, incidentally, the moment the answer is most useful: standing still settles nothing,
## so somebody who has stopped either wants the game to stop with them, or is about to find out
## that waiting is not a plan.
func _teach_the_pause(delta: float) -> void:
	if _taught_pause:
		return
	if not _rig:
		_rig = get_tree().get_first_node_in_group("player") as Stroller
		if not _rig:
			return
	if not _rig.is_idle():
		_walked_today = true
		_stood_for = 0.0
		return
	# Held rather than stopped: reset, don't merely stop adding, so a conversation does not leave
	# her three-quarters of the way to a lesson she never earned.
	if _rig.is_detained() or get_tree().paused:
		_stood_for = 0.0
		return
	if not _walked_today or _teach_left > 0.0:
		return
	_stood_for += delta
	if _stood_for < TEACH_PAUSE_AFTER:
		return
	_taught_pause = true
	# The pause button is an icon, two bars, not a word (`TouchControls._draw_pause_button()`), so
	# the line shows that icon where it says what to press rather than describing it. In every
	# scheme, since the button is always drawn. `Esc` still pauses on a keyboard, but nothing on
	# screen names it.
	_say(Texts.PAUSE_LESSON % Texts.PAUSE_TOKEN, TEACH_SECONDS)

## The run is taught by the thing that requires it, at the moment it requires it — and only for
## that one lesson.
##
## Hung off the telegraph rather than off the day, so the prompt and the dog arrive together: a
## line of text at dawn saying "you can run" is a control list, and a line of text over a dog
## coming at the pram is an instruction. But it is a lesson about the mechanic, not a running
## commentary on it — once `Tuning.RUN_TAUGHT_DAY` has taught the control, a line naming it again
## explains something she has already been made to do, every time something later in the run
## pursues her. So it fires once, for the first pursuit of the day the run is taught, and never
## again this run: the same "once per run" shape as `_teach_the_pause()`, for the same reason —
## it is a keybinding, not a warning, and a cue that keeps coming back is one that gets read once
## and then ignored. One wording for every device, except that the joystick scheme's line shows its
## run button (`_run_phrase()`): `Shift` still holds `run` on a keyboard, but nothing on screen
## names it — see `Texts.WALKING_LESSON_PAUSE`'s own doc.
func _on_event_telegraphed(instance: EventInstance) -> void:
	if _taught_run or not instance.pursues() or _run.header().day() != Tuning.RUN_TAUGHT_DAY:
		return
	_taught_run = true
	var phrase := _run_phrase(HelpText.joystick_in_force(get_tree()))
	_say(phrase[0].to_upper() + phrase.substr(1), instance.telegraphs_for() + TEACH_RUN_SECONDS)

func _say_the_walking_lesson(joystick: bool) -> void:
	if _lessons_learned:
		return
	_say(Texts.WALKING_LESSON % _run_phrase(joystick), TEACH_SECONDS)

## The title opens after day 1 has started, so the lesson said at dawn was worded for whatever
## scheme was in force before the player chose one, and counted down hidden behind the title. Said
## again when the choice is made, in the chosen scheme, for its full length, unless the opening shot
## plays next (`hold_the_walking_line()`), which says it when it ends. Uses the signal's own
## `joystick`: `main` emits this one line *before* it sets the scheme on `TouchControls`, so the
## tree still answers with the old one at this moment.
func _on_controls_chosen(joystick: bool, _by_key: bool) -> void:
	_chosen_joystick = joystick
	if _run.header().day() == 1 and not _walking_line_waits:
		_say_the_walking_lesson(joystick)

## Whether the walking line waits for the opening shot to end, and the scheme the player chose, which
## the line is worded by when it is said then.
var _walking_line_waits := false
var _chosen_joystick := false

## Holds day 1's walking line back until `say_the_walking_line()`: the opening shot is about to play
## over the title's choice, and the line said behind it would run out unseen. Called by `main` before
## it announces the choice.
func hold_the_walking_line() -> void:
	_walking_line_waits = true

## Says the walking line held back, in the scheme chosen: the opening shot has ended or been skipped
## and she is about to walk.
func say_the_walking_line() -> void:
	_walking_line_waits = false
	if _run.header().day() == 1:
		_say_the_walking_lesson(_chosen_joystick)

## How the run lessons put it. *(2026-10-04, the player, inbox #533: "joystick run should now say
## hold <run button> or double tap to run where it makes sense".)* The joystick scheme draws a run
## button from the first frame of play, so there the line shows it; the tap scheme draws none, so
## there it stays "double tap to run" — a symbol for a button that is not on screen would point at nothing.
func _run_phrase(joystick: bool) -> String:
	if joystick:
		return Texts.RUN_JOYSTICK
	return Texts.RUN_TAP

func _say(line: String, seconds: float) -> void:
	_teach.show_line(line)
	_teach_left = seconds

# ------------------------------------------------------------------ her thought ---
# The thought bubble over her, said in words: `HintWatch` reports what the cloud says
# (`EventBus.thought_put_up`, `thought_taken_down`), `HintWords` picks the line, this shows it.
# The line mirrors the cloud and nothing else: no timer of its own, no tail, and no dependence on the
# control lessons being learned, since the bubble is rationed by the run's `HintLedger`.

## Which hint's bubble stands, as the last report said (`&""` for none), and the way its arrow points
## in the world, which on a turned screen is the way the player sees it point too: the HUD and the
## world turn by the same quarter.
var _thought_hint := &""
var _thought_direction := Vector2i.ZERO
## The case of the thing the standing thought is about (`SeenCase.id_of()`), empty for none.
var _thought_about := &""
var _words := HintWords.new()
## Where the line stands over the teaching line, as it was last placed: the teaching line's top while
## it says something, its own bottom edge otherwise, so the thought never covers the lesson.
var _thought_edge := INF
## How long her words still fade, and how long the fade is in all, in seconds (`_on_thought_leaving()`).
var _thought_fade_left := 0.0
var _thought_fade_total := 1.0
## Whether a fade has begun for the thought standing: a report of the same hint again (its arrow turning
## or coming off) does not bring its words back.
var _thought_fading := false

func _on_thought_put_up(hint: StringName, direction: Vector2i, about: StringName, _thing: int) -> void:
	var fading_on := _thought_fading and hint == _thought_hint and about == _thought_about
	_thought_hint = hint
	_thought_direction = direction
	_thought_about = about
	if not fading_on:
		_stand_the_thought_whole()
	_say_the_thought()

func _on_thought_taken_down() -> void:
	_thought_hint = &""
	_thought_direction = Vector2i.ZERO
	_thought_about = &""
	_stand_the_thought_whole()
	_say_the_thought()

## The cloud begins to fade over its last `seconds`: her words fade over the same ones.
func _on_thought_leaving(seconds: float) -> void:
	_thought_fade_total = maxf(seconds, 0.001)
	_thought_fade_left = seconds
	_thought_fading = true

## Her words at full strength, no fade under way.
func _stand_the_thought_whole() -> void:
	_thought_fading = false
	_thought_fade_left = 0.0
	_thought.modulate.a = 1.0

## Fades her words while the cloud over her fades, so the two leave together.
func _fade_the_thought(delta: float) -> void:
	if _thought_fade_left <= 0.0:
		return
	_thought_fade_left = maxf(0.0, _thought_fade_left - delta)
	_thought.modulate.a = _thought_fade_left / _thought_fade_total

## Shows the line the standing thought says, or none.
func _say_the_thought() -> void:
	_thought.show_line(_words.line_for(_thought_hint, _thought_direction, _thought_about) \
			if _thought_hint != &"" else "")

## Stands the line directly above the teaching line while that says something, and in its place when
## it is empty. The teaching line grows upward when its text wraps, so its top is read each frame.
func _stack_the_thought() -> void:
	var bottom := _root.size.y - _TEACH_BOTTOM_MARGIN
	var edge := bottom if _teach.get_parsed_text().is_empty() else _teach.position.y
	if is_equal_approx(edge, _thought_edge):
		return
	_thought_edge = edge
	_thought.offset_bottom = edge - _root.size.y
	_thought.offset_top = _thought.offset_bottom - _THOUGHT_BOX_HEIGHT

## Draws every line a thought can say once, ahead of its first show, through the font, size and
## outline the thought line draws with, so its first show costs no long frame (`GlyphWarmUp`).
func _warm_the_thoughts() -> void:
	var oversampling := get_viewport().get_oversampling()
	for line in _words.every_line():
		_glyphs.draw_once(_thought.get_theme_font("normal_font"), line,
				_thought.get_theme_font_size("normal_font_size"),
				_thought.get_theme_constant("outline_size"), oversampling)

## The gap between the teaching line's bottom edge and the screen's, and the height of the box the
## thought line stands in, as `hud.tscn` lays the two labels out.
const _TEACH_BOTTOM_MARGIN := 146.0
const _THOUGHT_BOX_HEIGHT := 60.0

## The escape's two hint lines — *"Escape the building"* and *"Escape the city"*, each section's own
## words (`DaySpec.title()`) — said by `main` every time a section is engaged, a first entry, a retry
## and a resumed one alike. Public because neither hangs off a telegraph; it is the same one-line
## lesson `_teach_the_day()` gives on day 1, for the same length of time.
func say_once(line: String) -> void:
	_say(line, TEACH_SECONDS)

## Whether the clock reads to the hundredth, as the day being walked says
## (`DaySpec.clock_hundredths`, the escape's). The only thing it changes is the format — *"in
## addition to minutes and seconds the timer also shows milliseconds. this makes the timer appear
## faster than just the seconds alone which adds additional tension"*, tried as hundredths
## (inbox #746 in woolly-penguin) — so it is a flag on the one function that draws the clock rather
## than a second clock or a second label, read off the spec of each day or section as it begins.
var _hundredths := false

## The day or section about to be walked (`RunFlow.day_started`, which `main` connects), before
## anything is placed in it: the clock's format read off its spec, the header, the lessons its day
## number gives, and yesterday's contact cleared.
func use_the_day(spec: DaySpec) -> void:
	_on_thought_taken_down()
	_hundredths = spec.counts_in_hundredths()
	_refresh_header()
	_teach_the_day(spec.day_number())
	_contact_step = 0
	_refresh_resistance()

func _process(delta: float) -> void:
	_stack_the_thought()
	_fade_the_thought(delta)
	_teach_the_pause(delta)
	if _teach_left > 0.0:
		_teach_left = maxf(0.0, _teach_left - delta)
		# Fades out over its last second rather than blinking off, so it leaves the way a
		# subtitle does and not the way an alarm does.
		_teach.modulate.a = clampf(_teach_left, 0.0, 1.0)
		if _teach_left <= 0.0:
			_teach.show_line("")
	_refresh_state()
	if _announcement_for > 0.0:
		_announcement_for = maxf(0.0, _announcement_for - delta)

func _on_sleepiness_changed(value: float) -> void:
	_sleepiness.show_value(value)

func _on_excitement_changed(value: float) -> void:
	_excitement.show_value(value)

func _on_baby_state_changed(_state: GameEnums.BabyState) -> void:
	_refresh_state()

## The status line. An announcement always uses it — "The loudspeakers cut out mid-sentence." has
## nowhere else to go — but the baby's state and `stall_reason()` are debug-only: the state is
## already visible on the pram itself.
##
## **Re-asks the group every call until it gets an answer**, rather than trusting the one lookup
## `_ready()` made. In the escape `main` builds this HUD before the building or the city — and so
## before the `Baby` it goes looking for even exists — so `_ready()`'s own
## `get_first_node_in_group("baby")` comes back empty, and a label that stopped asking would show
## `hud.tscn`'s own placeholder text, "awake", for the section's whole life while the pram's own
## picture (`Stroller._draw_baby_cue()`, reading `Baby.cue()`, which follows the same state) drew
## whatever she actually was.
func _refresh_state() -> void:
	if not _baby:
		_baby = get_tree().get_first_node_in_group("baby") as Baby
	if not _baby:
		return
	if _announcement_for > 0.0:
		_state_label.text = _announcement
		return
	if not _debug:
		_state_label.text = ""
		return
	var text: String = _STATE_TEXT.get(_baby.condition(), "?")
	var reason := _baby.stall_reason()
	if reason != "":
		text += "   (not settling: %s)" % reason
	_state_label.text = text

func _on_day_time_changed(remaining: float, total: float) -> void:
	# A day reads to the second (`RunState.format_clock_seconds()`, shared with the day summary's
	# elapsed-time line) and the escape reads to the hundredth (`RunState.format_clock_hundredths()`),
	# which its `DayController` feeds on every frame (`DaySpec.clock_hundredths`). The ending
	# screens' run length keeps the millisecond (`RunState.format_clock()`): it is a still number.
	_clock.text = RunState.format_clock_hundredths(remaining) if _hundredths \
			else RunState.format_clock_seconds(remaining)
	# The last minute is the one worth panicking about.
	var urgent := remaining < 60.0 and total > 0.0
	_clock.modulate = Color("e5765f") if urgent else Color(1, 1, 1)

func _on_contact_available(step: int) -> void:
	_contact_step = step
	_warm_the_words_of_the_touch(ResistanceSteps.by_index(step))
	_refresh_resistance()

## **A mark's touch puts two lines on screen that no draw has shown yet, and the first draw of a
## line rasterizes its glyphs in the physics step's flush: 6 to 10 ms in a window.** The touch puts
## the mark's long message on the teaching line (`_on_resistance_step_completed()`) and the task it
## unlocks on the resistance line (`_refresh_resistance()`), so both are drawn once here, when the
## mark is offered at the dawn, through the font, size and outline each label draws with. Only a
## mark has words to say at its touch (`Step.brief` is "" for every other step); a perform step's own line is shown the moment it is
## offered, and is cached by then when its mark has warmed it.
func _warm_the_words_of_the_touch(step: ResistanceSteps.Step) -> void:
	if step == null or step.brief == "":
		return
	var oversampling := get_viewport().get_oversampling()
	_glyphs.draw_once(_teach.get_theme_font("normal_font"),
			step.brief, _teach.get_theme_font_size("normal_font_size"),
			_teach.get_theme_constant("outline_size"), oversampling)
	var task := ResistanceSteps.by_index(step.index + 1)
	if task:
		_glyphs.draw_once(_resistance_label.get_theme_font("font"), _task_text(_named(task)),
				_resistance_label.get_theme_font_size("font_size"),
				_resistance_label.get_theme_constant("outline_size"), oversampling)

## What the resistance line calls `step`: its header, or its title where it has none.
func _named(step: ResistanceSteps.Step) -> String:
	return step.header if step.header != "" else step.title

## The task is announced at the mark and nowhere else (`docs/TODO.md`, M181, the resistance has a
## reason, and a task is one day). A completed pickup's own `brief` words flash on the same
## teaching line day 1's walking lesson uses — the one place text already appears over the
## world — for `TEACH_SECONDS`; a completed perform step or the finale says nothing here, since a
## finished task is shown by the world and never by text (M182).
##
## **`_contact_step` is cleared here, not left for the next contact to overwrite** (fluffy-alpaca,
## "the bottom left text with the current task should disappear when the task is complete" —
## *"this is not an onscreen text that shows up so it fits the rule still. but it is helpful as
## indication that the task was completed correctly"*): a perform step's own completion, or the
## finale's, is the last `_begin_step()` of the day, so nothing else ever overwrites
## `_resistance_label`'s "out there:" line on its own, and clearing it here is what keeps
## it from naming an already-finished task for the rest of the day. `_refresh_resistance()` still
## runs for every completion, pickup or perform. A pickup's own follow-up perform is activated in the
## same call that completes the mark (`ResistanceDirector._begin_step()` then announces it through
## `_on_contact_available()`), so its line replaces this one before a frame is drawn and no blank
## is ever shown between them.
func _on_resistance_step_completed(step_index: int) -> void:
	var step := ResistanceSteps.by_index(step_index)
	if step and step.is_pickup and step.brief != "":
		# The mark's long message: broken between sentences where it must wrap, never mid-sentence.
		_say(SentenceLines.break_for_help(step.brief, _teach), TEACH_SECONDS)
	_contact_step = 0
	_refresh_resistance()

## Deliberately terse. There is no quest log — the subquest is chalk on a wall.
##
## The release line is the current optional goal and no count: the progress dots are how far in you
## are, the same category as the header's `nerves ***` and read between days rather than during one.
## A debug build keeps the `resistance ***..` prefix the rigs and `tools/shot.sh` were built against.
##
## **`out there:` stays**, because it is what makes a header a goal. Without it the line is a bare
## fragment — `a chalk mark` — which says a noun rather than *go and find this*; it is the shortest
## prefix that still says so, since this line is the short version and never wraps.
##
## **The goal itself is silent until the first mark has been touched** (`CLAUDE.md`, "no quest
## log or marker for the resistance": *the first encounter comes with no hint at all*). A pickup
## grants no progress, so the run's `resistance().completed_steps()` rather than
## `has_joined_resistance()` is the test — it is non-empty the instant step 1 is touched, which
## is the pick-up itself rather than the perform half a day later.
##
## **While a perform step is on offer this names the mark's own words, never the step's title.**
## *(Playtest 69: "note for a stranger contains less information than won't stop shouting which
## can be easily missed when progressing to the next day.")* `Step.title` ("A note for a
## stranger") is what the progress dots would use if they ever named a step; the header uses
## `Step.header` instead ("the one who won't stop shouting") — see that field's own doc for the
## wording rule. A pickup on offer still names its bare `title` ("Another mark"): there is
## nothing to leak yet, since a pickup's whole content is the finding of it.
func _refresh_resistance() -> void:
	var step: ResistanceSteps.Step = null
	if _contact_step > 0 and not _run.resistance().completed_steps().is_empty():
		step = ResistanceSteps.by_index(_contact_step)
	var named := ""
	if step:
		named = _named(step)

	if not _debug:
		_resistance_label.text = _task_text(named) if step else ""
		return

	if not _run.has_joined_resistance() and _contact_step == 0:
		_resistance_label.text = ""
		return

	var marks := "*".repeat(_run.resistance().progress()) \
			+ ".".repeat(maxi(0, Tuning.RESISTANCE_GOAL - _run.resistance().progress()))
	var line := "resistance %s" % marks
	if step:
		line += "   " + _task_text(named)
	_resistance_label.text = line

## The task line: always one short line, never wrapped. It is the short version of what the mark
## said big (`Step.header`, not `Step.brief`), and `tests/test_hud.gd` checks every step's fits.
func _task_text(named: String) -> String:
	return Texts.TASK_LINE % named.to_lower()

## Forwarded from `main._apply_orientation()`. `HomeArrow` is the one child here that computes a
## screen position from a world one every frame rather than sitting still under `_root`'s own
## pinned anchors, so it needs to know when to correct for the rotation the same way `DangerEdge`
## does — see `ScreenOrientation`'s class doc. Both instances need it, home and task alike.
func set_rotated(rotate: bool) -> void:
	_home_arrow.use_rotated(rotate)
	_task_arrow.use_rotated(rotate)

## The one moment the game says something out loud.
## Shown only while she is carrying a sleeping baby home.
func set_home_guidance(showing: bool, home: Vector2) -> void:
	if showing:
		_home_arrow.show_toward(home)
	else:
		_home_arrow.hide_arrow()

## The red arrow: shown from the moment a task's own mark is touched until the task is done —
## every task, and the last night's from dawn — at whatever
## `ResistanceDirector.red_arrow_target()` answers: the task's own rider when it has one (the van's
## body, not the touch point beside it), the bare contact point when it does not, for day 8 the
## burnt building's door, where that task's contact stands, and where several places answer (any
## man shouting, any roadblock, any live mast) the closest of them on foot. That function is the
## one place that decides where it points and whether there is a task to point at.
func set_task_guidance(showing: bool, at: Vector2) -> void:
	if showing:
		_task_arrow.show_toward(at)
	else:
		_task_arrow.hide_arrow()

func _on_city_went_quiet() -> void:
	_announcement = Texts.CITY_WENT_QUIET
	_announcement_for = 7.0
	_refresh_state()

## Debug-only: day, act and nerves are all read between days already, and during the day this is
## the header the rigs and `tools/shot.sh` were built against, not something the release build owes
## the player.
func _refresh_header() -> void:
	if not _debug:
		_header.text = ""
		return
	var text := "day %d / %d      act %d      nerves %s" % [
		_run.header().day(), Tuning.RUN_LENGTH_DAYS, _run.calendar().current_act(),
		# `Texts.nerve_stars()` — every screen that shows a nerve count reads through it rather
		# than repeating this line.
		Texts.nerve_stars(_run.header().nerves()),
	]
	# So no capture from an --invincible run reads as a real one — appended to the same debug
	# label rather than a mark of its own, since the cues vocabulary is for the world she is
	# walking through, not for developer furniture.
	if _invincible:
		text += "      INVINCIBLE"
	_header.text = text
