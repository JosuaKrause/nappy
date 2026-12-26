extends RefCounted
## What the game asks of the map of an authored scene (`city_questions.gd`), over the cities of recipes it builds and writes
## to a file each with what the scene shows of it. The large set is every recipe that shows less than its city.
##
## Each scene is asked in three states: `built`, as the recipe's city is handed out; `painted`, after the repaint a city is
## made with; and `dawned`, after the repaint of the scene's own day. And in each of them twice: with the scene's edges on,
## and `whole`, with them off, as a scene's dawn is planned (`CityMap.witness_only()`).

const Asking := preload("../base/asking.gd")
const SceneFile := preload("scene_file.gd")
const Questions := preload("city_questions.gd")
const RECIPES := "res://scene-recipes"

## A stretch and a window.
const OF_THE_SMALL_SET: Array[String] = ["task-12-swing", "trailer-park-circle"]


func record(folder: String, is_large: bool) -> void:
	var scenes := SceneFile.new()
	var questions := Questions.new()
	var asking := Asking.new(folder.path_join("scenes.answers"), 1500 if is_large else 20)
	var list := FileAccess.open(folder.path_join("scenes.list"), FileAccess.WRITE)
	for name: String in scenes.that_show_a_part(RECIPES) if is_large else OF_THE_SMALL_SET:
		var map := scenes.built(RECIPES.path_join(name + ".json"))
		if map == null:
			OS.crash("the game refuses the recipe %s" % name)
		var file := FileAccess.open(folder.path_join("scene-%s.json" % name), FileAccess.WRITE)
		file.store_string(scenes.written(map))
		file.close()
		list.store_line(name)
		_ask(asking, questions, map, name + " built", true)
		questions.paint_the_day(map, 0)
		_ask(asking, questions, map, name + " painted", true)
		questions.paint_the_day(map, scenes.day())
		_ask(asking, questions, map, name + " dawned", false)
	list.close()
	asking.close()


func _ask(asking: Asking, questions: Questions, map: CityMap, label: String, is_laid: bool) -> void:
	questions.ask_of_a_scene(asking, map, label, is_laid)
	questions.ask_all(asking, map, label)
	questions.empty_the_day(map)
	var edges: Array = map.witness_only()
	questions.ask_of_a_scene(asking, map, label + " whole", is_laid)
	questions.ask_all(asking, map, label + " whole")
	map.restore_edges(edges)
