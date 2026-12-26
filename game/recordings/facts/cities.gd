extends RefCounted
## What the game asks of a city's map (`city_questions.gd`), over cities it makes and writes to a file each.
##
## A city's answers are asked twice: on the day it is made (`cities.answers`) and, of the ground no day may move, on the
## thirteenth (`cities-later.answers`), which the new game answers with the same map.

const Asking := preload("../base/asking.gd")
const CityFile := preload("city_file.gd")
const Questions := preload("city_questions.gd")


func record(folder: String, is_large: bool) -> void:
	var cases := 5000 if is_large else 40
	var asking := Asking.new(folder.path_join("cities.answers"), cases)
	var later := Asking.new(folder.path_join("cities-later.answers"), cases)
	var writer := CityFile.new()
	var questions := Questions.new()
	var list := FileAccess.open(folder.path_join("cities.list"), FileAccess.WRITE)
	for seed_value: int in range(1, 25) if is_large else [4242]:
		var map := writer.made(seed_value)
		writer.keep(map, seed_value, folder)
		list.store_line("%d %s" % [seed_value, writer.sizes_of(seed_value)])
		questions.ask_all(asking, map, str(seed_value))
		questions.ask_of_a_later_day(later, map, seed_value)
	list.close()
	asking.close()
	later.close()
