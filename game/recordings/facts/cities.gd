extends SceneTree
## Makes cities in the old game, writes each to a file in the form of `facts` (`CITY_FORM`), and asks what the game asks of a
## map. `README.md` beside `facts/` says how it is run.
##
## The words after `--`: the folder the files go to, the first seed, how many seeds, and how often a question is asked of
## each city. Every third city is made on streets whose tiles differ in size from a block's (`UNEVEN`).
##
## A city's answers are asked twice: on the day it is made (`cities.answers`) and, of the ground no day may move, on the
## thirteenth (`cities-later.answers`), which the new game answers with the same map.

const Asking := preload("../base/asking.gd")

const UNEVEN := {"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"}


func _initialize() -> void:
	# In a checkout whose atlases are not baked the trees and other things have no body, silently, and every answer
	# about them is wrong.
	var bake := ProjectSettings.globalize_path("res://tools/bake-atlases.sh")
	if OS.execute(bake, ["--check"]) != 0:
		printerr("cities.gd: the atlases are not baked. Run tools/check.sh first. Nothing was written.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	var folder := words[0]
	var asking := Asking.new(folder.path_join("cities.answers"), int(words[3]))
	var later := Asking.new(folder.path_join("cities-later.answers"), int(words[3]))
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var writer_script: GDScript = load("res://game/recordings/facts/city_file.gd")
	var questions_script: GDScript = load("res://game/recordings/facts/city_questions.gd")
	if not writer_script.can_instantiate() or not questions_script.can_instantiate():
		quit(1)
		return
	var writer: RefCounted = writer_script.new()
	var questions: RefCounted = questions_script.new()
	var list := FileAccess.open(folder.path_join("cities.list"), FileAccess.WRITE)
	for number in int(words[2]):
		var seed_value := int(words[1]) + number
		var uneven := number % 3 == 2
		var map: RefCounted = writer.call("made", seed_value, UNEVEN if uneven else {})
		var file := FileAccess.open(folder.path_join("city-%d.json" % seed_value), FileAccess.WRITE)
		file.store_string(str(writer.call("written", map, seed_value)))
		file.close()
		list.store_line("%d %s" % [seed_value, "uneven" if uneven else "even"])
		questions.call("ask_all", asking, map, str(seed_value))
		questions.call("ask_of_a_later_day", later, map, seed_value)
	list.close()
	asking.close()
	later.close()
	quit()
