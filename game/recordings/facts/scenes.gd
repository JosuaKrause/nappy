extends SceneTree
## Builds the cities of authored scenes in the old game, writes each to a file with what the scene shows of it, and asks
## what the game asks of a map. `game/recordings/README.md` says how it is run.
##
## The words after `--`: the folder the files go to, how often a question is asked in each state, and the names of the
## recipes (`scene-recipes/<name>.json`), or none for every recipe that shows less than its city.
##
## Each scene is asked in three states: `built`, as the recipe's city is handed out; `painted`, after the repaint a city is
## made with; and `dawned`, after the repaint of the scene's own day. And in each of them twice: with the scene's edges on,
## and `whole`, with them off, as a scene's dawn is planned (`CityMap.witness_only()`).

const Asking := preload("../base/asking.gd")

const RECIPES := "res://scene-recipes"


func _initialize() -> void:
	# In a checkout whose atlases are not baked the trees and other things have no body, silently, and every answer
	# about them is wrong.
	var bake := ProjectSettings.globalize_path("res://tools/bake-atlases.sh")
	if OS.execute(bake, ["--check"]) != 0:
		printerr("scenes.gd: the atlases are not baked. Run tools/check.sh first. Nothing was written.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var scene_script: GDScript = load("res://game/recordings/facts/scene_file.gd")
	var questions_script: GDScript = load("res://game/recordings/facts/city_questions.gd")
	if not scene_script.can_instantiate() or not questions_script.can_instantiate():
		quit(1)
		return
	var scenes: RefCounted = scene_script.new()
	var questions: RefCounted = questions_script.new()
	var folder := words[0]
	var names := Array(words.slice(2))
	if names.is_empty():
		names = scenes.call("that_show_a_part", RECIPES)
	var asking := Asking.new(folder.path_join("scenes.answers"), int(words[1]))
	var list := FileAccess.open(folder.path_join("scenes.list"), FileAccess.WRITE)
	for name: String in names:
		var map: RefCounted = scenes.call("built", RECIPES.path_join(name + ".json"))
		if map == null:
			quit(1)
			return
		var file := FileAccess.open(folder.path_join("scene-%s.json" % name), FileAccess.WRITE)
		file.store_string(str(scenes.call("written", map)))
		file.close()
		list.store_line(name)
		_ask(asking, questions, map, name + " built", true)
		questions.call("paint_the_day", map, 0)
		_ask(asking, questions, map, name + " painted", true)
		questions.call("paint_the_day", map, scenes.call("day"))
		_ask(asking, questions, map, name + " dawned", false)
	list.close()
	asking.close()
	quit()


func _ask(asking: Asking, questions: RefCounted, map: RefCounted, label: String, is_laid: bool) -> void:
	questions.call("ask_of_a_scene", asking, map, label, is_laid)
	questions.call("ask_all", asking, map, label)
	questions.call("empty_the_day", map)
	var edges: Array = map.call("witness_only")
	questions.call("ask_of_a_scene", asking, map, label + " whole", is_laid)
	questions.call("ask_all", asking, map, label + " whole")
	map.call("restore_edges", edges)
