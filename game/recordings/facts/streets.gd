extends RefCounted
## What the game asks of the street net, the route cells, the crowd's lanes, who may stand where, the chalk marks (those of
## the days after the first too), the lights, the through roads and the list of moves (`street_questions.gd`), over cities
## it makes.

const Asking := preload("../base/asking.gd")
const CityFile := preload("city_file.gd")
const Questions := preload("street_questions.gd")


func record(folder: String, is_large: bool) -> void:
	var asking := Asking.new(folder.path_join("streets.answers"), 200 if is_large else 12)
	var writer := CityFile.new()
	var questions := Questions.new()
	var list := FileAccess.open(folder.path_join("streets.list"), FileAccess.WRITE)
	for seed_value: int in range(1, 25) if is_large else [4242]:
		var map := writer.made(seed_value)
		writer.keep(map, seed_value, folder)
		list.store_line("%d %s" % [seed_value, writer.sizes_of(seed_value)])
		questions.ask_all(asking, map, seed_value)
	list.close()
	asking.close()
