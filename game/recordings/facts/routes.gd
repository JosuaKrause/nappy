extends RefCounted
## Grows the routes of days in the old game over cities it makes, writes each tree and each lesson day's walk down
## (`routes_file.gd`), and asks what the game asks of them (`routes_questions.gd`): `RouteTree`, `Corridor`,
## `ReachabilityGrid`, `TutorialRoute`, and how the bodies of a region's wall are stood. It says how long the old game
## took to grow each day's routes.

const Asking := preload("../base/asking.gd")
const RoutesFile := preload("routes_file.gd")
const Questions := preload("routes_questions.gd")


## Day 0 is the run's reference tree grown on the finished city. The tree the city was made against is another: the maker
## asks for it midway, before it places a dead end or a big building.
func record(folder: String, is_large: bool) -> void:
	var asking := Asking.new(folder.path_join("routes.answers"), 40 if is_large else 12)
	var writer := RoutesFile.new()
	var list := FileAccess.open(folder.path_join("routes.list"), FileAccess.WRITE)
	for seed_value: int in range(1, 25) if is_large else [4245, 4247]:
		var map := writer.made(seed_value)
		writer.keep(map, seed_value, folder)
		list.store_line("%d %s" % [seed_value, writer.sizes_of(seed_value)])
		var days := FileAccess.open(folder.path_join("routes-%d.json" % seed_value), FileAccess.WRITE)
		var questions := Questions.new(asking, map, writer, days, seed_value)
		questions.ask_of_the_city()
		for day: int in range(0, 15) if is_large else [0, 1, 9]:
			questions.ask_of_a_day(day)
		days.close()
	list.close()
	asking.close()
