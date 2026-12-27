extends Node
## Asks the old game what it draws for each of its screens in each of its states, what its screens make of presses and
## what its pure rules answer, and writes it down for the tests of `screens`. `ask.sh` beside it runs this.
##
## The words after `--`: `--no-save`, the folder the files go to, and `small` or `large`, which is how many sessions of
## presses and of the pure rules are asked.
##
## A canvas cannot be asked what it was handed, so what a script draws is heard by `steps/heard/canvas.gd`, and what
## the engine's own controls draw is read from the controls once they are laid out.

const Canvas := preload("res://game/recordings/steps/heard/canvas.gd")
const Sinks := preload("res://game/recordings/street-things/sinks.gd")
const DESIGN := Vector2i(1280, 720)
const UPRIGHT := Vector2i(720, 1280)
const MIDDLE := Vector2(1000.0, 800.0)
const ZOOM := 2.0

var _out: PackedStringArray = []
var _glyphs: Dictionary[String, bool] = {}
var _pictures: Dictionary[String, Vector2] = {}
var _atlas: AtlasLibrary
var _rng := RandomNumberGenerator.new()
var _large := false
var _now := 100.0
var _heard: PackedStringArray = []


func _ready() -> void:
	_ask.call_deferred()


func _ask() -> void:
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		get_tree().quit(1)
		return
	var words := OS.get_cmdline_user_args()
	var folder := words[words.size() - 2]
	_large = words[words.size() - 1] == "large"
	Canvas.listen()
	get_tree().node_added.connect(Canvas.node_came)
	Engine.time_scale = 0.0
	Input.emulate_mouse_from_touch = false
	_atlas = Sinks.NamingLibrary.new()
	for group in AtlasTable.baked().groups():
		_atlas.acquire(group)

	await _window(false)
	await _ask_the_title()
	await _ask_the_pause()
	await _ask_the_summary()
	await _ask_the_hud()
	await _ask_the_badges()
	await _ask_the_save_sign()
	_save(folder, "screens.txt")
	await _ask_the_presses()
	_save(folder, "presses.txt")
	_ask_the_rules()
	_save(folder, "rules.txt")
	for group in AtlasTable.baked().groups():
		_atlas.release(group)
	get_tree().quit()


## The lines gathered, under the letters' widths and the pictures' sizes they were said with.
func _save(folder: String, file: String) -> void:
	var head: PackedStringArray = []
	for glyph: String in _glyphs:
		head.append(glyph)
	for name_of: String in _pictures:
		head.append("region\t%s\t%s\t%s" % [name_of, _bits(_pictures[name_of].x), _bits(_pictures[name_of].y)])
	for surprise: String in Canvas.surprises:
		if not surprise.begins_with("what a ") and not surprise.contains("scratch_canvas"):
			printerr("ask.gd: not heard: %s" % surprise)
	head.append_array(_out)
	var written := FileAccess.open(folder.path_join(file), FileAccess.WRITE)
	written.store_string("\n".join(head) + "\n")
	written.close()
	_out = []
	_glyphs = {}
	_pictures = {}


# ------------------------------------------------------------------------- the words ---

static func _bits(value: float) -> String:
	return PackedFloat32Array([value]).to_byte_array().hex_encode()


static func _wide(value: float) -> String:
	return PackedFloat64Array([value]).to_byte_array().hex_encode()


static func _plain(value: String) -> String:
	return value.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", " ")


func _say(line: Array) -> void:
	var parts: PackedStringArray = []
	for part: Variant in line:
		parts.append(str(part))
	_out.append("\t".join(parts))


func _box(kind: String, box: Rect2, color: Color) -> void:
	_say([kind, _bits(box.position.x), _bits(box.position.y), _bits(box.size.x), _bits(box.size.y), color.to_html(true)])


func _text(words: String, at: Vector2, size: int, color: Color, outline: int, outline_color: Color) -> void:
	if words == "" or color.a8 == 0:
		return
	_learn(words, size)
	var wide := ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_say(["text", _bits(at.x), _bits(at.y), size, color.to_html(true), outline, outline_color.to_html(true), _plain(words),
			_bits(wide)])


## The advance of each letter of `words` at this size.
func _learn(words: String, size: int) -> void:
	for at in words.length():
		var code := words.unicode_at(at)
		var wide := ThemeDB.fallback_font.get_char_size(code, size).x
		_glyphs["glyph\t%d\t%d\t%s" % [size, code, _bits(wide)]] = true


func _picture(name_of: String, native: Vector2, box: Rect2, tint: Color) -> void:
	_pictures[name_of] = native
	_say(["picture", _bits(box.position.x), _bits(box.position.y), _bits(box.size.x), _bits(box.size.y),
			tint.to_html(true), name_of])


func _state(screen: String, name_of: String, args: Dictionary) -> void:
	var line: Array = ["state", screen, name_of]
	for key: String in args:
		var value: Variant = args[key]
		if value is float:
			line.append("%s=%s" % [key, _wide(value as float)])
		elif value is bool:
			line.append("%s=%d" % [key, int(value as bool)])
		else:
			line.append("%s=%s" % [key, _plain(str(value))])
	_say(line)


# ---------------------------------------------------------------- what is on the screen ---

## Everything that `layer` lays, in the order the engine lays it.
func _describe(layer: CanvasLayer) -> void:
	if not layer.visible:
		return
	for child in layer.get_children():
		_describe_item(child, Color.WHITE)


func _describe_item(node: Node, over: Color) -> void:
	var item := node as CanvasItem
	if item == null or not item.visible:
		return
	var through := over * item.modulate
	for child in node.get_children():
		if child is CanvasItem and (child as CanvasItem).show_behind_parent:
			_describe_item(child, through)
	_lay(item, through * item.self_modulate)
	for child in node.get_children():
		if not (child is CanvasItem and (child as CanvasItem).show_behind_parent):
			_describe_item(child, through)


func _lay(item: CanvasItem, tint: Color) -> void:
	var frame := item.get_global_transform()
	if item is ModeButton:
		_lay_a_button(item as ModeButton, tint)
	elif item is ColorRect:
		var rect := item as ColorRect
		if (rect.color * tint).a8 > 0:
			_box("rectangle", frame * Rect2(Vector2.ZERO, rect.size), rect.color * tint)
	elif item is TextureRect:
		var drawn := item as TextureRect
		if drawn.texture != null and tint.a8 > 0:
			var native := drawn.texture.get_size()
			var size := native * minf(drawn.size.x / native.x, drawn.size.y / native.y)
			_picture(Canvas.name_of(drawn.texture, drawn), native, frame * Rect2((drawn.size - size) * 0.5, size), tint)
	elif item is Label:
		_lay_a_label(item as Label, tint)
	elif item is RichTextLabel:
		_lay_a_rich_label(item as RichTextLabel, tint)
	elif item is CheckBox:
		var box := item as CheckBox
		_say(["check", int(box.button_pressed), _plain(box.text)])
		_box("checkbox", frame * Rect2(Vector2.ZERO, box.size), tint)
	elif item is Panel:
		var panel := item as Panel
		var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if style != null:
			_box("frame", frame * Rect2(Vector2.ZERO, panel.size), style.bg_color * tint)
	_lay_the_calls(item, tint)


## What the item's own script drew, as it was heard.
func _lay_the_calls(item: CanvasItem, tint: Color) -> void:
	var page: Canvas.Page = Canvas.pages.get(item.get_instance_id())
	if page == null:
		return
	var frame := item.get_global_transform()
	for call in page.calls:
		var color := call.tint * tint
		if color.a8 == 0:
			continue
		var box := frame * call.base * call.rect
		# A meter's number is drawn right-aligned in a box of 30 px, and heard by the box's left end.
		if item is MeterBar and call.picture.strip_edges().is_valid_int():
			box.position.x += 30.0 - ThemeDB.fallback_font.get_string_size(call.picture, HORIZONTAL_ALIGNMENT_LEFT, -1,
					int(call.rect.size.y)).x
		if call.picture in [Canvas.FILLED, Canvas.OUTLINE, Canvas.LINE]:
			_box(call.picture, box, color)
		elif call.rect.size.x == 0.0 and call.rect.size.y >= 1.0:
			# A line of text, as `draw_string` was heard.
			_text(call.picture, box.position, int(call.rect.size.y), color, 0, Color(0, 0, 0, 0))
		else:
			_picture(call.picture, _atlas.region(call.picture).get_size(), box, color)


func _lay_a_button(button: ModeButton, tint: Color) -> void:
	var frame := button.get_global_transform()
	var style := button.get_theme_stylebox("normal") as StyleBoxFlat
	_box("disc", frame * Rect2(Vector2.ZERO, button.size), style.bg_color * tint)
	if button.icon != null:
		var native := button.icon.get_size()
		var room := button.size - Vector2(style.content_margin_left + style.content_margin_right,
				style.content_margin_top + style.content_margin_bottom)
		var size := native * minf(room.x / native.x, room.y / native.y)
		_picture(Canvas.name_of(button.icon, button), native, frame * Rect2((button.size - size) * 0.5, size),
				button.get_theme_color("icon_normal_color") * tint)


func _lay_a_label(label: Label, tint: Color) -> void:
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var color := label.get_theme_color("font_color") * tint
	var outline := label.get_theme_constant("outline_size")
	var outline_color := label.get_theme_color("font_outline_color") * tint
	var frame := label.get_global_transform()
	var words := ""
	var box := Rect2()
	for at in label.text.length() + 1:
		var letter := label.get_character_bounds(at) if at < label.text.length() else Rect2()
		var ends := at == label.text.length() or label.text[at] == "\n" \
				or letter.has_area() and words != "" and letter.position.y > box.position.y + 1.0
		if words != "" and ends:
			var lead := words.length() - words.strip_edges(true, false).length()
			var left := box.position.x + lead * font.get_char_size(32, size).x
			_text(words.strip_edges(), frame * Vector2(left, box.position.y + font.get_ascent(size)),
					size, color, outline, outline_color)
			words = ""
		if at < label.text.length() and label.text[at] != "\n":
			if words == "":
				box = letter
			words += label.text[at]


func _lay_a_rich_label(label: RichTextLabel, tint: Color) -> void:
	var font := label.get_theme_font("normal_font")
	var size := label.get_theme_font_size("normal_font_size")
	var color := label.get_theme_color("default_color") * tint
	var outline := label.get_theme_constant("outline_size")
	var outline_color := label.get_theme_color("font_outline_color") * tint
	var frame := label.get_global_transform()
	var text := label.get_parsed_text()
	for number in label.get_line_count():
		var span := label.get_line_range(number)
		var words := text.substr(span.x, span.y - span.x).strip_edges()
		if words == "":
			continue
		var from := (label.size.x - label.get_line_width(number)) * 0.5
		_text(words, frame * Vector2(from, label.get_line_offset(number) + font.get_ascent(size)), size, color,
				outline, outline_color)


# ----------------------------------------------------------------------------- the rig ---

func _window(upright: bool) -> void:
	var size := UPRIGHT if upright else DESIGN
	var root := get_tree().root
	root.content_scale_size = size
	root.size = size
	# On an upright phone the camera turns the world as the layers turn (`ScreenOrientation.apply_to_camera()`).
	var seen := Transform2D(0.0, Vector2(ZOOM, ZOOM), 0.0, ScreenOrientation.DESIGN_SIZE * 0.5 - MIDDLE * ZOOM)
	if upright:
		seen = Transform2D(PI * 0.5, Vector2(ScreenOrientation.ROTATED_SIZE.x, 0.0)) * seen
	root.canvas_transform = seen
	await _frames(2)


func _frames(count: int) -> void:
	for one in count:
		await get_tree().process_frame


func _layer_of(scene: String) -> CanvasLayer:
	return (load(scene) as PackedScene).instantiate() as CanvasLayer


func _retire(node: Node) -> void:
	get_tree().paused = false
	node.queue_free()
	await _frames(2)


func _run_of(day: int, nerves: int, hard: bool) -> RunState:
	var run := RunState.new()
	run.header().set("_day", day)
	run.header().set("_nerves", nerves)
	run.calendar().set("_hard_mode", hard)
	return run


# --------------------------------------------------------------------------- the title ---

func _new_title(touch: bool, run: RunState) -> TitleScreen:
	var title := _layer_of("res://scenes/ui/title_screen.tscn") as TitleScreen
	title.use_atlas(_atlas)
	title.use_platform(touch, false)
	title.use_run(run)
	add_child(title)
	return title


func _ask_the_title() -> void:
	# again, new game, mode decided, hard, the checkbox turned over, the button hovered, the button pressed
	var states: Array = [
		[false, true, false, false, false, -1, -1], [false, true, false, false, true, -1, -1],
		[false, true, false, true, false, -1, -1], [false, false, true, false, false, -1, -1],
		[true, false, true, true, false, -1, -1], [true, false, false, false, false, -1, -1],
		[false, true, false, false, false, 1, -1], [false, true, false, false, false, -1, 2],
	]
	for upright: bool in [false, true]:
		await _window(upright)
		for at in states.size():
			var s: Array = states[at]
			var title := _new_title(upright, _run_of(1, 3, s[3] as bool))
			title.open(s[0] as bool, s[1] as bool, s[2] as bool)
			if s[4] as bool:
				title.call("_toggle_hard_mode")
			var buttons := title.call("_buttons") as Array
			if (s[5] as int) >= 0:
				(buttons[s[5] as int] as ModeButton).set_hovered(true)
			if (s[6] as int) >= 0:
				(buttons[s[6] as int] as ModeButton).force_pressed_look()
			(title.get_node(^"Root/Version") as Label).visible = false
			await _frames(3)
			_state("title", "%d%s" % [at, " upright" if upright else ""], {"again": s[0], "new_game": s[1],
					"decided": s[2], "hard": s[3], "toggled": s[4], "hovered": s[5], "pressed": s[6], "touch": upright})
			_describe(title)
			await _retire(title)
	await _window(false)


# --------------------------------------------------------------------------- the pause ---

func _new_pause(touch: bool, run: RunState) -> PauseScreen:
	var pause := _layer_of("res://scenes/ui/pause_screen.tscn") as PauseScreen
	pause.use_atlas(_atlas)
	pause.use_platform(touch, false)
	pause.use_run(run)
	add_child(pause)
	return pause


## Touch controls that say they are a joystick, which is all the words of a lesson ask of them.
func _joystick() -> TouchControls:
	var controls := (load("res://scenes/ui/touch_controls.tscn") as PackedScene).instantiate() as TouchControls
	controls.set("_mode", ControlsMode.Mode.JOYSTICK)
	controls.add_to_group(HelpText.CONTROLS_GROUP)
	controls.visible = false
	controls.process_mode = Node.PROCESS_MODE_DISABLED
	return controls


func _ask_the_pause() -> void:
	# day, nerves, joystick, over a screen, hovered button, seconds the restart is held
	var states: Array = [
		[1, 3, false, false, -1, 0.0], [14, 1, true, false, -1, 0.0], [5, 2, false, true, -1, 0.0],
		[9, 3, true, false, 0, 0.0], [9, 3, false, false, 1, 0.0], [2, 2, false, false, -1, 0.4],
		[2, 2, false, false, -1, 0.85],
	]
	for upright: bool in [false, true]:
		await _window(upright)
		for at in states.size():
			var s: Array = states[at]
			var joystick: TouchControls = null
			if s[2] as bool:
				joystick = _joystick()
				add_child(joystick)
			var pause := _new_pause(upright, _run_of(s[0] as int, s[1] as int, false))
			get_tree().paused = s[3] as bool
			pause.open()
			var buttons: Array = [pause.get_node(^"Root/Center/Lines/Buttons/ContinueColumn/Continue"),
					pause.get_node(^"Root/Center/Lines/Buttons/RestartColumn/Restart")]
			if (s[4] as int) >= 0:
				(buttons[s[4] as int] as ModeButton).set_hovered(true)
			if (s[5] as float) > 0.0:
				var restart := buttons[1] as ModeButton
				restart.use_clock(func() -> float: return _now)
				restart.begin_hold(0)
				_now += s[5] as float
			await _frames(4)
			var standing := (pause.get_node(^"Root/Center/Lines/Standing") as Label).text
			_state("pause", "%d%s" % [at, " upright" if upright else ""], {"standing": standing, "joystick": s[2],
					"over": s[3], "hovered": s[4], "held": s[5], "touch": upright})
			_describe(pause)
			await _retire(pause)
			if joystick != null:
				joystick.free()
	await _window(false)


# ------------------------------------------------------------------------- the summary ---

## The nine things a screen lays out, put into the model that holds them.
func _model(fields: Dictionary) -> SummaryModel:
	var model := SummaryModel.new()
	model.set("_heading", fields.heading)
	model.set("_title", fields.title)
	model.title_is_prose = fields.sentence
	model.set("_note", fields.note)
	model.body_prose = fields.prose
	model.set("_body_shape", "%s%s")
	model.set("_body_fill", [fields.body])
	model.set("_brief", fields.brief)
	model.shows_continue = fields.go_on
	model.set("_tells_a_loss", fields.loss)
	return model


func _fields_of(model: SummaryModel) -> Dictionary:
	return {"heading": model.heading_text(), "title": model.title_text(), "sentence": model.title_is_a_sentence(),
			"note": model.note_text(), "prose": model.body_sentence(), "body": model.body(""),
			"brief": model.brief_text(), "go_on": model.offers_continue(), "loss": model.tells_of_a_loss()}


func _summaries() -> Array:
	var said: Array = []
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		said.append(_fields_of(SummaryModel.brief_for(_run_of(day, 3, false))))
	for which: int in GameEnums.Ending.values():
		said.append(_fields_of(SummaryModel.ending(_run_of(14, 1, false), which as GameEnums.Ending)))
	said.append({"heading": "GAME OVER", "title": "She woke and cried in the middle of Market Street.",
			"sentence": true, "note": "", "prose": "", "body": "day 9 of 14\nnerves **.", "brief": "",
			"go_on": true, "loss": true})
	var longest := ""
	var constants := (Texts as Script).get_script_constant_map()
	for key: String in constants:
		var value: Variant = constants[key]
		if value is String and (value as String).length() > longest.length():
			longest = value
	said.append({"heading": "", "title": longest, "sentence": true, "note": longest, "prose": longest,
			"body": "\n99999999 999:59", "brief": longest, "go_on": true, "loss": false})
	said.append({"heading": "", "title": "Day 12", "sentence": false, "note": "A note. And a second one.",
			"prose": "", "body": "", "brief": "", "go_on": false, "loss": false})
	return said


func _new_summary(touch: bool) -> CanvasLayer:
	var summary := _layer_of("res://scenes/ui/day_summary.tscn")
	summary.call("use_atlas", _atlas)
	summary.call("use_touch", touch)
	add_child(summary)
	return summary


func _ask_the_summary() -> void:
	var said := _summaries()
	for upright: bool in [false, true]:
		await _window(upright)
		for at in said.size():
			# The upright phone lays the same column, so only every seventh and the last three.
			if upright and at % 7 != 0 and at < said.size() - 3:
				continue
			var fields: Dictionary = said[at]
			var summary := _new_summary(upright)
			summary.call("show_summary", _model(fields), 7)
			await _frames(4)
			var args := fields.duplicate()
			args["touch"] = upright
			_state("summary", "%d%s" % [at, " upright" if upright else ""], args)
			_describe(summary)
			await _retire(summary)
	await _window(false)
	await _ask_every_text(said.size())


## The summaries the states above do not reach, made by the model as a day makes them: every reason a day is lost
## for, each with the heaviest run behind it, the two notes of a resumed run and the escape's two ends. So every text
## of a summary stands once as the old screen lays it, line by line. The layout is the same however the phone is
## held, so they are asked flat only.
func _ask_every_text(from: int) -> void:
	var run := _run_of(14, 1, false)
	run.resistance().complete(1, true)
	var reasons: Array = [[GameEnums.DayResult.LOST_TIMEOUT, Texts.DAY_LOST_DUSK],
			[GameEnums.DayResult.LOST_HARD_FAIL, Texts.DAY_LOST_DEFAULT],
			[GameEnums.DayResult.LOST_CRYING, Texts.DAY_LOST_CRYING], [GameEnums.DayResult.WON, ""]]
	for group: String in Texts.CRYING_BY_GROUP.keys():
		reasons.append([GameEnums.DayResult.LOST_CRYING, Texts.CRYING_BY_GROUP[group]])
	for cause: String in Texts.HARD_FAIL_TEXT.keys():
		reasons.append([GameEnums.DayResult.LOST_HARD_FAIL, Texts.HARD_FAIL_TEXT[cause]])
	var said: Array = []
	for one: Array in reasons:
		var end := DayEnd.new(one[0] as GameEnums.DayResult, one[1] as String, 600.0)
		said.append(_fields_of(SummaryModel.day_over(run, end)))
	for note: String in [Texts.RESUMED_DAY_LOST, Texts.RESUMED_LAST_NERVE % 14]:
		said.append(_fields_of(SummaryModel.brief_for(_run_of(9, 2, false), note)))
	for exit: CityExit.Kind in Texts.FINALE_BODY.keys():
		said.append(_fields_of(SummaryModel.epilogue(run, DayEnd.new(GameEnums.DayResult.WON, "", 600.0, exit))))
	for at in said.size():
		var fields: Dictionary = said[at]
		var summary := _new_summary(false)
		summary.call("show_summary", _model(fields), 7)
		await _frames(4)
		var args := fields.duplicate()
		args["touch"] = false
		_state("summary", "%d" % (from + at), args)
		_describe(summary)
		await _retire(summary)


# ----------------------------------------------------------------------------- the HUD ---

## A baby with no stroller, which says what it is told to of why she does not settle.
class Crib extends Baby:
	var stalls := ""

	## Overrides Node._ready.
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_DISABLED

	## Overrides Baby.stall_reason.
	func stall_reason() -> String:
		return stalls

func _new_hud(touch: bool, debug: bool, invincible: bool, run: RunState) -> CanvasLayer:
	var hud := _layer_of("res://scenes/ui/hud.tscn")
	hud.call("configure", debug, invincible, false)
	hud.call("use_run", run)
	hud.call("use_atlas", _atlas)
	hud.call("use_touch", touch)
	add_child(hud)
	return hud


## One picture of the HUD: `steps` is what happens to it, in order, each `[what, ...]`.
func _a_hud(name_of: String, upright: bool, day: int, args: Dictionary, steps: Array) -> void:
	var run := _run_of(day, args.get("nerves", 3) as int, false)
	var progress: int = args.get("progress", 0)
	for done in progress:
		run.resistance().complete(done, true)
	var debug: bool = args.get("debug", false)
	var invincible: bool = args.get("invincible", false)
	# There is always a baby in a day: the HUD's line about her keeps the scene's word without one.
	var baby := Crib.new()
	baby.stalls = args.get("stall", "")
	baby.set("_state", args.get("state", 0))
	add_child(baby)
	baby.add_to_group("baby")
	var walker: Node2D = null
	var her: Vector2 = args.get("her", MIDDLE)
	if args.has("home") or args.has("task"):
		walker = Node2D.new()
		walker.add_to_group("player")
		walker.position = her
		add_child(walker)
	var hud := _new_hud(upright, debug, invincible, run)
	hud.call("set_rotated", upright)
	hud.call("use_the_day", DaySpec.for_day(day))
	var said: Array = []
	for step: Array in steps:
		match str(step[0]):
			"meters":
				EventBus.sleepiness_changed.emit(step[1] as float)
				EventBus.excitement_changed.emit(step[2] as float)
				said.append("meters,%s,%s" % [_wide(step[1] as float), _wide(step[2] as float)])
			"clock":
				EventBus.day_time_changed.emit(step[1] as float, step[2] as float)
				said.append("clock,%s,%s" % [_wide(step[1] as float), _wide(step[2] as float)])
			"thought":
				var arrow: Vector2i = step[2]
				EventBus.thought_put_up.emit(step[1] as StringName, arrow, step[3] as StringName, 0, step[4] as StringName)
				said.append("thought,%s,%d,%d,%s,%s" % [step[1], arrow.x, arrow.y, step[3], step[4]])
			"leaving":
				EventBus.thought_leaving.emit(step[1] as float)
				said.append("leaving,%s" % _wide(step[1] as float))
			"say":
				hud.call("say_once", step[1] as String)
				said.append("say,%s" % (step[1] as String).replace(",", "\\c"))
			"completed":
				EventBus.resistance_step_completed.emit(step[1] as int)
				said.append("completed,%d" % step[1])
			"contact":
				EventBus.resistance_contact_available.emit(step[1] as int)
				said.append("contact,%d" % step[1])
			"quiet":
				EventBus.city_went_quiet.emit()
				said.append("quiet")
			"chosen":
				EventBus.controls_chosen.emit(step[1] as bool, false)
				said.append("chosen,%d" % int(step[1] as bool))
			"home", "task":
				var to: Vector2 = step[1]
				hud.call("set_%s_guidance" % step[0], true, to)
				said.append("%s,%s,%s" % [step[0], _wide(to.x), _wide(to.y)])
	await _frames(4)
	var line := {"day": day, "touch": upright, "debug": debug, "invincible": invincible, "progress": progress,
			"nerves": args.get("nerves", 3), "do": ";".join(PackedStringArray(said)),
			"her": "%s,%s" % [_wide(her.x), _wide(her.y)]}
	if args.has("state"):
		line["state"] = args.state
		line["stall"] = args.get("stall", "")
	_state("hud", name_of + (" upright" if upright else ""), line)
	_describe(hud)
	if walker != null:
		walker.free()
	baby.free()
	await _retire(hud)


func _ask_the_hud() -> void:
	var clock := ["clock", 210.0, 210.0]
	var long_thought := ["thought", &"walk_wide", Vector2i.ZERO, &"cross", &"yeller"]
	var states: Array = [
		["first", 1, {}, [clock]],
		["meters", 2, {}, [["meters", 37.4, 65.0], ["clock", 59.5, 210.0]]],
		["full", 3, {}, [["meters", 99.9, 100.0], ["clock", 0.0, 210.0]]],
		["over", 4, {}, [["meters", 100.0, 0.4], ["clock", 3599.9, 3600.0]]],
		["last minute", 5, {}, [["meters", 0.0, 99.96], ["clock", 60.0, 210.0]]],
		["debug", 7, {"debug": true, "state": 1, "nerves": 2, "progress": 2}, [clock, ["contact", 3]]],
		["debug invincible", 9, {"debug": true, "invincible": true, "state": 0, "stall": "too fast"}, [clock]],
		["debug crying", 9, {"debug": true, "state": 2, "progress": 6}, [clock]],
		["task", 9, {"progress": 1}, [clock, ["contact", 2]]],
		["task not joined", 9, {}, [clock, ["contact", 2]]],
		["quiet", 8, {"state": 1}, [clock, ["quiet"]]],
		["joystick lesson", 1, {}, [clock, ["chosen", true]]],
		["tap lesson", 1, {}, [clock, ["chosen", false]]],
		["pause lesson", 2, {}, [clock, ["say", Texts.PAUSE_LESSON % Texts.PAUSE_TOKEN]]],
		["run lesson", 3, {}, [clock, ["say", "Hold {run} to run."]]],
		["thought", 2, {}, [clock, long_thought]],
		["thought leaving", 2, {}, [clock, long_thought, ["leaving", 0.4]]],
		["thought and say", 2, {}, [clock, ["say", "A short line."], long_thought]],
		["arrow home", 3, {"home": true}, [clock, ["home", Vector2(1100.0, 850.0)]]],
		["arrow far", 3, {"home": true}, [clock, ["home", Vector2(9000.0, 8000.0)]]],
		["arrow left", 3, {"home": true}, [clock, ["home", Vector2(-3000.0, 800.0)]]],
		["arrow up", 3, {"home": true}, [clock, ["home", Vector2(1000.0, -3000.0)]]],
		["arrow down left", 3, {"home": true}, [clock, ["home", Vector2(100.0, 2500.0)]]],
		["arrow task", 6, {"task": true, "her": Vector2(900.0, 700.0)}, [clock, ["task", Vector2(2500.0, 100.0)]]],
		["both arrows", 6, {"home": true, "task": true},
				[clock, ["home", Vector2(1000.0, 1050.0)], ["task", Vector2(1310.0, 980.0)]]],
		["arrow on her", 6, {"home": true}, [clock, ["home", MIDDLE]]],
	]
	for step: ResistanceSteps.Step in ResistanceSteps.all():
		if step.is_pickup and step.brief != "":
			states.append(["brief %d" % step.index, 9, {}, [clock, ["completed", step.index]]])
	for hint: StringName in [&"use_zebra", &"turn_back", &"back_to_route", &"head_home", &"chalk_mark", &"way_to_park"]:
		states.append(["hint %s" % hint, 2, {}, [clock, ["thought", hint, Vector2i(-1, 0), &"", &""]]])
	states.append_array(_every_line_low_on_the_screen(clock))
	for upright: bool in [false, true]:
		await _window(upright)
		for at in states.size():
			var s: Array = states[at]
			var name_of: String = s[0]
			# The upright phone turns the whole picture, so only what stands elsewhere on it is asked again.
			if upright and at > 2 and not name_of.begins_with("arrow") and not name_of.begins_with("both") \
					and not name_of in ["pause lesson", "thought", "joystick lesson"]:
				continue
			await _a_hud(name_of, upright, s[1] as int, s[2] as Dictionary, s[3] as Array)
	await _window(false)


## Every line her thought can say and every lesson the states above do not say, each as a state of the HUD, so that
## each stands once as the old HUD lays it.
func _every_line_low_on_the_screen(clock: Array) -> Array:
	var states: Array = []
	var words := HintWords.new()
	var called: Array = [&"", WalkThroughHutWatcher.HUT]
	for key: Variant in Texts.THING_NAMES.keys():
		called.append(StringName(str(key)))
	var seen: Dictionary = {}
	for hint: StringName in [&"use_zebra", &"cross_street", &"walk_wide", &"turn_back", &"turn_here", &"way_to_park",
			&"back_to_route", &"walk_through_hut", &"chalk_mark", &"head_home"]:
		for arrow: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			for about: StringName in [&"", BackToRouteWatcher.SHUT_WAY, SeenCase.id_of(SeenCase.Kind.CROSS),
					SeenCase.id_of(SeenCase.Kind.KEEP_AWAY)]:
				for name_of: StringName in called:
					var line: String = words.line_for(hint, arrow, about, name_of)
					if line == "" or seen.has(line):
						continue
					seen[line] = true
					states.append(["line %d" % seen.size(), 2, {}, [clock, ["thought", hint, arrow, about, name_of]]])
	for lesson: String in ["Double tap to run", "Hold {run} or double tap to run", Texts.ESCAPE_BUILDING,
			Texts.ESCAPE_CITY]:
		states.append(["lesson %d" % states.size(), 3, {}, [clock, ["say", lesson]]])
	return states


# -------------------------------------------------------------------------- the badges ---

func _rows() -> EventCatalogue:
	var lattice := StreetLattice.new(CitySizes.of_the_game(), null)
	return EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)


func _ask_the_badges() -> void:
	var announcing: Array = []
	for def: EventDef in _rows().all():
		if def.announces_its_coming(Tuning.WALK_SPEED):
			announcing.append(def)
	var places: Array[Vector2] = [Vector2(2400.0, 800.0), Vector2(-900.0, 300.0), Vector2(1000.0, -2000.0),
			Vector2(1800.0, 1900.0), Vector2(1100.0, 900.0), Vector2(400.0, 1400.0)]
	for upright: bool in [false, true]:
		await _window(upright)
		for at in announcing.size():
			if upright and at % 3 != 0:
				continue
			var chosen: Array = []
			for one in (3 if at == 0 else 1):
				chosen.append([announcing[(at + one) % announcing.size()], places[(at + one) % places.size()]])
			var edge := DangerEdge.new()
			edge.use_atlas(_atlas)
			edge.use_rotated(upright)
			var layer := CanvasLayer.new()
			var root := Control.new()
			ScreenOrientation.pin_to_design_box(root)
			edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			root.add_child(edge)
			layer.add_child(root)
			add_child(layer)
			edge.set_process(false)
			edge.draw.connect(func() -> void:
				for i in range(chosen.size() - 1, -1, -1):
					var def: EventDef = chosen[i][0]
					var place: Vector2 = chosen[i][1]
					edge.call("_draw_arrow", def, place, place.distance_to(MIDDLE), get_tree().root.canvas_transform))
			edge.queue_redraw()
			await _frames(3)
			var said: PackedStringArray = []
			for one: Array in chosen:
				var def: EventDef = one[0]
				var place: Vector2 = one[1]
				said.append("%s,%s,%s,%s" % [def.id(), _wide(place.x), _wide(place.y), _wide(place.distance_to(MIDDLE))])
			_state("badges", "%d%s" % [at, " upright" if upright else ""], {"do": ";".join(said), "touch": upright})
			_describe(layer)
			await _retire(layer)
	await _window(false)


# ----------------------------------------------------------------------- the save sign ---

func _ask_the_save_sign() -> void:
	var states: Array = [
		[["begin", 1]], [["begin", 1], ["settle", 1, false]], [["begin", 1], ["settle", 1, true], ["step", 1.75]],
		[["begin", 1], ["settle", 1, false], ["step", 10.5]],
	]
	for upright: bool in [false, true]:
		await _window(upright)
		for at in states.size():
			var sign_of := SaveIndicator.new()
			sign_of.use_atlas(_atlas)
			add_child(sign_of)
			sign_of.set_process(false)
			var said: PackedStringArray = []
			for step: Array in states[at]:
				match str(step[0]):
					"begin":
						sign_of.call("_begin", step[1] as int)
						said.append("begin,%d" % step[1])
					"settle":
						sign_of.call("_settle", step[1] as int, step[2] as bool)
						said.append("settle,%d,%d" % [step[1], int(step[2] as bool)])
					"step":
						sign_of.call("_process", step[1] as float)
						said.append("step,%s" % _wide(step[1] as float))
			sign_of.call("_apply")
			await _frames(3)
			_state("save", "%d%s" % [at, " upright" if upright else ""], {"do": ";".join(said), "touch": upright})
			_describe(sign_of)
			await _retire(sign_of)
	await _window(false)


# -------------------------------------------------------------------------- the presses ---

func _key(code: Key, pressed: bool, echo: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	return event


## A place near one of `spots` or anywhere, in the design box.
func _somewhere(spots: Array[Vector2]) -> Vector2:
	if _rng.randf() < 0.75:
		var spot := spots[_rng.randi() % spots.size()]
		return (spot + Vector2(_rng.randf_range(-75.0, 75.0), _rng.randf_range(-75.0, 75.0))).round()
	return Vector2(_rng.randf_range(0.0, 1280.0), _rng.randf_range(0.0, 720.0)).round()


## One thing that happens: the event it is to the old game, and how it is written.
func _happens(spots: Array[Vector2], upright: bool) -> Array:
	var roll := _rng.randf()
	if roll < 0.2:
		return [null, "wait,%s" % _wide(0.25 * (1 + _rng.randi() % 4))]
	if roll < 0.42:
		var keys: Array = [KEY_SPACE, KEY_ENTER, KEY_ESCAPE, KEY_R, KEY_H, KEY_W, KEY_A, KEY_UP, KEY_LEFT, KEY_X, KEY_Q]
		var names: Array = ["space", "enter", "escape", "R", "H", "W", "A", "up", "left", "X", "Q"]
		var which := _rng.randi() % keys.size()
		var pressed := _rng.randf() < 0.85
		var echo := pressed and _rng.randf() < 0.15
		return [_key(keys[which] as Key, pressed, echo), "key,%s,%d,%d" % [names[which], int(pressed), int(echo)]]
	var at := ScreenOrientation.to_presented_space(_somewhere(spots), upright)
	var written := "%s,%s" % [_wide(at.x), _wide(at.y)]
	var down := _rng.randf() < 0.65
	if roll < 0.66:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = at
		mouse.pressed = down
		return [mouse, "mouse,%d,%s" % [int(down), written]]
	if roll < 0.82:
		var motion := InputEventMouseMotion.new()
		motion.position = at
		return [motion, "hover," + written]
	var touch := InputEventScreenTouch.new()
	touch.index = _rng.randi() % 2
	touch.position = at
	touch.pressed = down
	return [touch, "touch,%d,%d,%s" % [touch.index, int(down), written]]


static func _look_of(button: ModeButton) -> String:
	var style := button.get_theme_stylebox("normal") as StyleBoxFlat
	if style.bg_color == Palette.BUTTON_PRESSED:
		return "P"
	return "H" if style.bg_color == Palette.BUTTON_HOVER else "n"


func _ask_the_presses() -> void:
	_rng.seed = 2897
	var sessions := 900 if _large else 150
	for session in sessions:
		var kind: String = ["title", "pause", "summary"][session % 3]
		var upright := _rng.randf() < 0.35
		var touch := upright or _rng.randf() < 0.15
		await _window(upright)
		var screen: CanvasLayer
		var buttons: Array = []
		var spots: Array[Vector2] = []
		var args := {"touch": touch, "upright": upright}
		match kind:
			"title":
				var new_game := _rng.randf() < 0.7
				var hard := _rng.randf() < 0.3
				var title := _new_title(touch, _run_of(1, 3, hard))
				title.open(false, new_game, false)
				title.start_requested.connect(func(mode: ControlsMode.Mode, by_key: bool, side: ControlsMode.Side) -> void:
					_heard.append("begin %d %d %d %d" % [mode, int(by_key), side, int(title.hard_mode_checked())]))
				screen = title
				args.merge({"new_game": new_game, "hard": hard})
				buttons = title.call("_buttons")
				spots = [TouchControls.FOCUS_LEFT, TitleScreen.TAP_BUTTON_CENTRE, TouchControls.FOCUS_RIGHT,
						Vector2(640.0, 658.0), Vector2(560.0, 645.0)]
			"pause":
				var pause := _new_pause(touch, _run_of(3, 2, false))
				pause.open()
				pause.restart_requested.connect(func() -> void: _heard.append("restart"))
				screen = pause
				buttons = [pause.get_node(^"Root/Center/Lines/Buttons/ContinueColumn/Continue"),
						pause.get_node(^"Root/Center/Lines/Buttons/RestartColumn/Restart")]
			"summary":
				var summary := _new_summary(touch)
				var go_on := _rng.randf() < 0.75
				summary.call("show_summary", _model({"heading": "", "title": "Day 3", "sentence": false, "note": "",
						"prose": "", "body": "Twelve minutes.", "brief": "", "go_on": go_on, "loss": false}), 7)
				summary.connect("continued", func(raised: int) -> void: _heard.append("go_on %d" % raised))
				summary.connect("restart_requested", func() -> void: _heard.append("restart"))
				screen = summary
				args["go_on"] = go_on
				buttons = [summary.get_node(^"Root/Center/Lines/Buttons/ContinueColumn/Continue"),
						summary.get_node(^"Root/Center/Lines/Buttons/RestartColumn/Restart")]
		await _frames(3)
		for button: ModeButton in buttons:
			button.use_clock(func() -> float: return _now)
			if kind != "title" and button.is_visible_in_tree():
				spots.append(button.get_global_transform() * (button.size * 0.5))
		if spots.is_empty():
			spots = [Vector2(640.0, 360.0)]
		_state("presses", "%s %d" % [kind, session], args)
		for step in 14:
			var happening := _happens(spots, upright)
			var event: InputEvent = happening[0]
			var written: String = happening[1]
			_heard = []
			if event != null:
				screen.call("_unhandled_input", event)
			else:
				_now += written.get_slice(",", 1).hex_decode().decode_double(0)
			await _frames(4)
			var looks := ""
			for button: ModeButton in buttons:
				looks += _look_of(button)
			var is_open := bool(screen.call("is_showing")) if kind == "summary" else bool(screen.call("is_open"))
			var checked := int(kind == "title" and (screen as TitleScreen).hard_mode_checked())
			_say(["do", written, int(is_open), checked, looks, ";".join(_heard)])
			if not is_open:
				break
		await _retire(screen)
	await _window(false)


# ------------------------------------------------------------------------ the pure rules ---

func _ask_the_rules() -> void:
	_rng.seed = 991
	_ask_the_hint_words()
	_ask_the_flashes()
	_ask_the_meter()
	_ask_the_badge_model()
	_ask_the_hud_lines()
	_ask_the_save_timeline()
	_ask_the_sentences()
	_ask_the_rims()
	_ask_the_rim_ways()
	_ask_the_picks()


func _ask_the_hint_words() -> void:
	var words := HintWords.new()
	var called: Array = [&"", &"nobody", WalkThroughHutWatcher.HUT]
	for key: Variant in Texts.THING_NAMES.keys():
		called.append(StringName(str(key)))
	var hints: Array = [&"use_zebra", &"cross_street", &"walk_wide", &"turn_back", &"turn_here", &"way_to_park",
			&"back_to_route", &"walk_through_hut", &"chalk_mark", &"head_home", &"unknown"]
	var arrows: Array = [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1)]
	var seen: Dictionary = {}
	for hint: StringName in hints:
		for arrow: Vector2i in arrows:
			for about: StringName in [&"", SeenCase.id_of(SeenCase.Kind.CROSS), SeenCase.id_of(SeenCase.Kind.KEEP_AWAY),
					BackToRouteWatcher.SHUT_WAY]:
				for name_of: StringName in called:
					var line: String = words.line_for(hint, arrow, about, name_of)
					var key := "%s|%s|%s" % [hint, line, about]
					if seen.has(key) and _rng.randf() < 0.93:
						continue
					seen[key] = true
					_say(["words", hint, arrow.x, arrow.y, about, name_of, _plain(line)])
	var every: PackedStringArray = []
	for line: String in words.every_line():
		every.append(_plain(line))
	_say(["every", "|".join(every)])


func _ask_the_flashes() -> void:
	for night in 6:
		var rhythm := FlashRhythm.new()
		var seed_of := night * 77 + 3
		rhythm.start_the_night(seed_of)
		_say(["rhythm"])
		_say(["night", seed_of])
		var steps := 2000 if _large else 200
		for step in steps:
			var roll := _rng.randf()
			if roll < 0.04:
				rhythm.flash_for_a_bang()
				_say(["bang"])
			elif roll < 0.045:
				rhythm.stop_the_night()
				_say(["stop"])
			elif roll < 0.05:
				rhythm.start_the_night(seed_of + step)
				_say(["night", seed_of + step])
			var delta: float = [1.0 / 60.0, 1.0 / 30.0, 0.2, 0.05, 1.5][_rng.randi() % 5]
			rhythm.step(delta)
			_say(["light", _wide(delta), _wide(rhythm.light())])


func _ask_the_meter() -> void:
	for value: float in [0.0, 0.4, 0.999, 1.0, 37.5, 99.0, 99.4, 99.999, 100.0, 100.5, -2.0, 250.0]:
		_say(["meter", _wide(value), MeterBar.displayed_value(value), _wide(MeterBar.displayed_fraction(value, 100.0))])


func _ask_the_badge_model() -> void:
	var all: Array = _rows().all()
	var announcing: Array = []
	for def: EventDef in all:
		if def.announces_its_coming(Tuning.WALK_SPEED):
			announcing.append(def)
	var sessions := 200 if _large else 14
	for session in sessions:
		var model := BadgeModel.new()
		var chosen: Array = []
		for one in 4:
			var pool: Array = announcing if _rng.randf() < 0.8 else all
			chosen.append([pool[_rng.randi() % pool.size()], 100 + one])
		_say(["model"])
		var live: Array = [false, false, false, false]
		var places: Array[Vector2] = []
		for one in 4:
			places.append(Vector2(_rng.randf_range(-900.0, 900.0), _rng.randf_range(-900.0, 900.0)).round())
		var here := Vector2.ZERO
		for step in 8:
			here += Vector2(_rng.randf_range(-60.0, 60.0), _rng.randf_range(-60.0, 60.0)).round()
			var subjects: Array = []
			var said: PackedStringArray = []
			for one in 4:
				if _rng.randf() < 0.25:
					continue
				live[one] = live[one] or _rng.randf() < 0.3
				var shown := _rng.randf() < 0.15
				var def: EventDef = chosen[one][0]
				var subject := DangerEdge.subject_for_def(def)
				subject.position = places[one]
				var left := _rng.randf_range(-0.5, 9.0)
				if live[one]:
					subject.key = chosen[one][1]
					subject.warned = true
					subject.shown = shown
				else:
					subject.pending = true
					subject.left = left
				subjects.append(subject)
				said.append("%s,%d,%d,%s,%s,%s" % [def.id(), one if live[one] else -1, int(shown),
						_wide(places[one].x), _wide(places[one].y), _wide(left)])
			model.step(here, subjects)
			var came: PackedStringArray = []
			for badge: EdgeBadges.Badge in model.announcing():
				came.append(badge.logged_name())
			var drawn: PackedStringArray = []
			for badge: BadgeModel.Drawn in model.drawn():
				var def: EventDef = badge.row()
				drawn.append("%s,%s,%s,%s" % [def.id(), _wide(badge.distance()), _wide(badge.points_at().x),
						_wide(badge.points_at().y)])
			_say(["step", _wide(here.x), _wide(here.y), ";".join(said), ";".join(drawn)])


func _ask_the_hud_lines() -> void:
	var sessions := 400 if _large else 20
	for session in sessions:
		var lines := HudLines.new()
		lines.begin_day()
		_say(["lines"])
		for step in 30:
			var roll := _rng.randi() % 7
			var said := ""
			match roll:
				0:
					var seconds: float = [0.25, 1.0, 3.0][_rng.randi() % 3]
					var run := _rng.randf() < 0.3
					lines.say("say %d" % step, seconds, HudLines.Teach.RUN if run else HudLines.Teach.PLAIN)
					said = "say,say %d,%s,%d" % [step, _wide(seconds), int(run)]
				1:
					var called: StringName = [&"yeller", &"", &"nobody"][_rng.randi() % 3]
					lines.the_thought_stands(&"walk_wide", Vector2i.ZERO, &"cross", 3, called)
					said = "stands,%s" % called
				2:
					lines.the_thought_is_down()
					said = "down"
				3:
					var seconds: float = [0.0, 0.4, 2.0][_rng.randi() % 3]
					lines.the_cloud_is_leaving(seconds)
					said = "leaving,%s" % _wide(seconds)
				4:
					if _rng.randf() < 0.3:
						lines.begin_day()
						said = "day"
					else:
						said = "none"
				_:
					var seconds: float = [0.1, 0.25, 0.9, 2.0][_rng.randi() % 4]
					lines.step(seconds)
					said = "step,%s" % _wide(seconds)
			_say(["line", said, int(lines.is_free()), _plain(lines.teaching_line()), _wide(lines.teaching_alpha()),
					_plain(lines.words_line()), _wide(lines.words_alpha())])


func _ask_the_save_timeline() -> void:
	var sessions := 400 if _large else 20
	for session in sessions:
		var showing := SaveIndicator.Showing.new()
		_say(["save"])
		var next := 1
		for step in 30:
			var roll := _rng.randi() % 5
			var said := ""
			if roll == 0:
				showing.begin(next)
				said = "begin,%d" % next
				next += 1
			elif roll == 1:
				var which := 1 + _rng.randi() % next
				var kept := _rng.randf() < 0.6
				showing.settle(which, kept)
				said = "settle,%d,%d" % [which, int(kept)]
			else:
				var seconds: float = [0.1, 0.5, 1.0, 1.5, 4.0, 11.0][_rng.randi() % 6]
				showing.advance(seconds)
				said = "step,%s" % _wide(seconds)
			_say(["shows", said, _wide(showing.alpha()), int(showing.struck), int(showing.is_idle())])


func _ask_the_sentences() -> void:
	var constants := (Texts as Script).get_script_constant_map()
	var texts: Array[String] = []
	for key: String in constants:
		var value: Variant = constants[key]
		if value is String and (value as String).contains(". "):
			texts.append(value)
	texts.append("One two. It is 1.5 m! At 3:05.7 it was. Home? Yes")
	var at := 0
	for text in texts:
		for size: int in [17, 22, 40]:
			for widest: float in [300.0, 900.0]:
				at += 1
				if not _large and at % 7 != 0:
					continue
				var broken: String = (load("res://src/ui/sentence_lines.gd") as GDScript).call(&"_wrap", text, size, widest)
				_learn(text, size)
				_say(["broken", size, _wide(widest), _plain(text), _plain(broken)])


func _ask_the_rims() -> void:
	for tenth in range(-20, 460, 7):
		var net := tenth / 10.0
		var strength: float = (load("res://src/ui/excitement_halo.gd") as GDScript).call(&"_magnitude_for", net)
		var color: Color = (load("res://src/ui/excitement_halo.gd") as GDScript).call(&"_colour_for", net)
		_say(["rim", _wide(net), _wide(strength), color.to_html(true)])


## One rim as the old game holds it and lets it go (`SourceRim` over an `EntityHalo` stepped by hand): picked with a net,
## or told that it is not, picture after picture.
func _ask_the_rim_ways() -> void:
	var halo_script := load("res://src/ui/excitement_halo.gd") as GDScript
	for way in (40 if _large else 6):
		var rim := SourceRim.new(func() -> EntityHalo:
			return EntityHalo.new(func(_canvas: CanvasItem) -> void: pass, func() -> float: return 0.0))
		_say(["rimway"])
		var picked := true
		var net := 20.0
		for step in 60:
			if _rng.randf() < 0.2:
				picked = not picked
			if _rng.randf() < 0.15:
				net = _rng.randf_range(0.0, 60.0)
			var delta: float = [1.0 / 60.0, 0.05, 0.1, 0.3, 1.0][_rng.randi() % 5]
			if picked:
				rim.set_strength(halo_script.call(&"_magnitude_for", net) as float,
						halo_script.call(&"_colour_for", net) as Color)
			else:
				rim.set_strength(0.0, Palette.HALO_WEAK)
			var halo := rim.held_halo()
			var alpha := 0.0
			var color := Color.BLACK
			if halo != null:
				halo._process(delta)
				alpha = halo.get("_alpha") as float
				color = halo.get("_colour") as Color
			_say(["rimstep", int(picked), _wide(net), _wide(delta), _wide(alpha), _bits(color.r), _bits(color.g),
					_bits(color.b)])
		rim.release()


## A source that gives what it is told to at every place.
class Giver extends ExcitementSource:
	var gives := 0.0
	var is_out := false
	var number := 0

	func _init() -> void:
		super(null)

	## Overrides ExcitementSource.contribution_at.
	func contribution_at(_at: Vector2) -> float:
		return gives

	## Overrides ExcitementSource.is_outranked.
	func is_outranked() -> bool:
		return is_out


## Which of the sources in a list the old halo picks, and in what order, ties among them.
func _ask_the_picks() -> void:
	var halo_script := load("res://src/ui/excitement_halo.gd") as GDScript
	var levels: Array[float] = [0.0, 0.5, 1.0, 1.0001, 2.0, 5.0, 5.0, 9.0, 9.0, 40.0]
	for turn in (3000 if _large else 120):
		var candidates: Array = []
		var written: PackedStringArray = []
		for at in _rng.randi() % 21:
			var one := Giver.new()
			one.number = at
			one.gives = levels[_rng.randi() % levels.size()]
			one.is_out = _rng.randf() < 0.1
			candidates.append(one)
			written.append("%s,%d" % [_wide(one.gives), int(one.is_out)])
		var picked: PackedStringArray = []
		for source: Giver in halo_script.call(&"_select_sources", candidates, Vector2.ZERO) as Array:
			picked.append(str(source.number))
		_say(["picks", ";".join(written), ",".join(picked)])
