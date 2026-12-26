extends SceneTree
## Grows the routes of days in the old game over made cities, writes each tree and each lesson day's walk down, and asks
## what the game asks of them: `RouteTree`, `Corridor`, `ReachabilityGrid`, `TutorialRoute`, and how the bodies of a
## region's wall are stood. `README.md` beside `facts/` says how it is run.
##
## The words after `--`: the folder the files go to, the seeds, the days (0 is the tree the city was made against), each
## as numbers and spans, `1-24` or `4242,4244`, and how often a question about a chosen place is asked. A city whose seed
## leaves 2 when it is divided by 3 is made on streets whose tiles differ in size from a block's (`UNEVEN`).

const Asking := preload("../base/asking.gd")
const UNEVEN := {"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"}


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var folder := words[0]
	var asking := Asking.new(folder.path_join("routes.answers"), int(words[3]))
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var writer_script: GDScript = load("res://game/recordings/facts/routes_file.gd")
	var questions_script: GDScript = load("res://game/recordings/facts/routes_questions.gd")
	if not writer_script.can_instantiate() or not questions_script.can_instantiate():
		quit(1)
		return
	var writer: RefCounted = writer_script.new()
	var list := FileAccess.open(folder.path_join("routes.list"), FileAccess.WRITE)
	for seed_value in _numbers(words[1]):
		var uneven := seed_value % 3 == 2
		var map: RefCounted = writer.call("made", seed_value, UNEVEN if uneven else {})
		var city := FileAccess.open(folder.path_join("city-%d.json" % seed_value), FileAccess.WRITE)
		city.store_string(str(writer.call("written", map, seed_value)))
		city.close()
		list.store_line("%d %s" % [seed_value, "uneven" if uneven else "even"])
		var days := FileAccess.open(folder.path_join("routes-%d.json" % seed_value), FileAccess.WRITE)
		var questions: RefCounted = questions_script.new(asking, map, writer, days, seed_value)
		questions.call("ask_of_the_city")
		for day in _numbers(words[2]):
			questions.call("ask_of_a_day", day)
		days.close()
	list.close()
	asking.close()
	quit()


func _numbers(written: String) -> Array[int]:
	var found: Array[int] = []
	for part in written.split(","):
		var ends := part.split("-")
		for number in range(int(ends[0]), int(ends[-1]) + 1):
			found.append(number)
	return found
