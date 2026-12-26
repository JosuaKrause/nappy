extends SceneTree
## Asks the old game what `facts` is held to. The words after `--` are the script of questions beside this one, without
## its ending, the file the answers go to, and how often each question is asked.

const Asking := preload("../base/asking.gd")


func _initialize() -> void:
	# In a checkout whose atlases are not baked the trees and other things have no body, silently, and every answer
	# about them is wrong.
	var bake := ProjectSettings.globalize_path("res://tools/bake-atlases.sh")
	if OS.execute(bake, ["--check"]) != 0:
		printerr("ask.gd: the atlases are not baked. Run tools/check.sh first. Nothing was written.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	var asking := Asking.new(words[1], int(words[2]))
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var questions: GDScript = load("res://game/recordings/facts/%s.gd" % words[0])
	var asker: RefCounted = questions.new()
	asker.call("ask_all", asking)
	asking.close()
	quit()
