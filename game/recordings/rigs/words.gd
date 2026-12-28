extends Node
## **What the old game presses for a word of `--walk`**, tick by tick, or that it names no walk. The words are those that
## people write, broken ones, and drawn ones, right and wrong. A right one is walked with its turns abrupt and smoothed, on
## the ground as it is and on ground that is shortened up the screen. `ask.sh` runs it and sets `RIGS_OUT`, the file.
##
## - `walk`: the word, whether it is smoothed, the share up the screen and the ticks a second; `none` where nothing is held.
## - `held`: for how many ticks she is steered so, by the keys as she reads them, and whether she runs.

const Asking := preload("res://game/recordings/base/asking.gd")
const Book := preload("res://game/recordings/rigs/book.gd")

const WRITTEN: Array[String] = ["north", "south", "east", "west", "1s4@135@", "2s2n2e2w", "1p2s2e2S2E2w2n1p2N2W2s2e",
	"0.5s14w1n1s", "1@135@3@225@", "1.5s2E0.5p3@90@", "2w2n", "2n2s", "2s2e2n", "2S2E", "0.1w0.1n", "2w2N", "1p", "3@45@2@315@",
	"2@359@2@1@", "1.2@20@1.7@70@1.1@110@", "0.123456789012345678s0.3e", "00001s", "1.e", ".5n2e", "1@007@1@400@", "2n2n"]
const BROKEN: Array[String] = ["nort", "North", "s", "1", "1x", "0s", "0.0s", ".s", "1.2.3s", "1@@", "1@9", "1@x@", "1s2",
	"-1s", "+1s", "1@-4@", "1@4.5@", "1P", "1 s", "1s 1e", "1e5s", "1s,1e", "@90@", "p", "."]
const DRAWN_FROM := "nsewNSEWp@@0123456789..x- "
const DRAWN := 400
const SCRIPTS := 40

var _lines: PackedStringArray = []


func _ready() -> void:
	var draws := Asking.Inputs.new("words of --walk")
	var words := WRITTEN + BROKEN
	for i in DRAWN:
		var word := ""
		for letter in draws.whole(1, 8):
			word += DRAWN_FROM[draws.whole(0, DRAWN_FROM.length() - 1)]
		words.append(word)
	for i in SCRIPTS:
		var word := ""
		for step in draws.whole(1, 5):
			word += "%.2f" % draws.between(0.2, 3.0)
			word += "@%d@" % draws.whole(0, 359) if draws.yes() else "nsewNSEWp"[draws.whole(0, 8)]
		words.append(word)
	for word in words:
		for smooth: bool in [false, true]:
			for share: String in ["1", "0.643"]:
				_walk(word, smooth, share)
	var file := FileAccess.open(OS.get_environment("RIGS_OUT"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	get_tree().quit()


func _walk(word: String, smooth: bool, share: String) -> void:
	var flags := ["--screenshot", "unused.png", "--after", "6000", "--walk", word, "--up-the-screen", share, "1"]
	if smooth:
		flags.append("--smooth-walk")
	var config := RunConfig.parse(PackedStringArray(flags), "", true)
	var rig := AutoScreenshot.from_config(config)
	var steps := AutoScreenshot.parse_script(word)
	var named := "%s\t%s\t%s\t%d" % [word, Book.flag(smooth), share, Engine.physics_ticks_per_second]
	if steps.is_empty() and str(rig.get("_holding")) == "":
		_lines.append("walk\t%s\tnone" % named)
		rig.free()
		return
	_lines.append("walk\t%s" % named)
	rig._ready()
	var seconds := 1.0
	for step in steps:
		seconds += float(step["seconds"])
	var delta := 1.0 / Engine.physics_ticks_per_second
	var last := ""
	var for_ticks := 0
	for tick in ceili(minf(seconds, 60.0) / delta):
		var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var held := "%s\t%s" % [Book.place(config.ground_rule().travel().heading_seen(keys)),
				Book.flag(Input.is_action_pressed("run"))]
		if held != last and for_ticks > 0:
			_lines.append("held\t%d\t%s" % [for_ticks, last])
			for_ticks = 0
		last = held
		for_ticks += 1
		rig._physics_process(delta)
		rig._process(delta)
	_lines.append("held\t%d\t%s" % [for_ticks, last])
	rig.free()
	for action: String in ["move_left", "move_right", "move_up", "move_down", "run"]:
		Input.action_release(action)
