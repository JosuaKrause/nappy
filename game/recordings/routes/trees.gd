extends RefCounted
## Grows the routes of days in the old game and writes down each tree and each lesson walk, in the forms of
## `../facts/routes_file.gd`, for `game/crates/routes/tests/old_game`. The ground of a day is painted as
## `../facts/routes_questions.gd` paints it, with some calm areas used up and sometimes one fenced, so that the tests read
## this set and the large one of `facts` alike.

const RoutesFile := preload("../facts/routes_file.gd")
const Questions := preload("../facts/routes_questions.gd")
## The recorded city and two more, the second of them on streets of other widths (`sizes_of()` says which).
const SEEDS: Array[int] = [4242, 17, 90]
const DAYS: Array[int] = [0, 1, 5, 9, 14]


## The small set keeps of each tree the length and the hash of each field, since whole trees would not fit beside the
## cities. A day 0 is the run's reference tree grown on the finished city. The tree the city was made against is another:
## the maker asks for it midway, before it places a dead end or a big building, and the walk at random then runs over
## another graph.
func record(folder: String, is_large: bool) -> void:
	var writer := RoutesFile.new()
	var list := FileAccess.open(folder.path_join("routes.list"), FileAccess.WRITE)
	var days: Array[int] = DAYS.duplicate()
	if is_large:
		days.assign(range(0, 15))
	for seed_value: int in SEEDS:
		var map := writer.made(seed_value)
		writer.keep(map, seed_value, folder)
		list.store_line("%d %s" % [seed_value, writer.sizes_of(seed_value)])
		var file := FileAccess.open(folder.path_join("routes-%d.json" % seed_value), FileAccess.WRITE)
		var questions := Questions.new(null, map, writer, file, seed_value)
		var laid := TutorialWalks.on(map)
		for walk: DaySpec.TutorialWalk in [DaySpec.TutorialWalk.FIRST, DaySpec.TutorialWalk.SECOND]:
			var route := laid.route_for(walk)
			questions._walks.append(route)
			var said := "null" if route == null else writer.walk(route)
			file.store_line("{\"which\":%d,\"walk\":%s}" % [questions._walks.size(), said])
		for day: int in days:
			var tree: RouteTree
			if day == RouteTree.REFERENCE_DAY:
				tree = RouteTree.for_the_run(map)
			else:
				tree = RouteTree.for_day(map, day, questions._begin(day))
			var ground := _sum(map._tiles.hex_encode())
			var routes := writer.routes(tree)
			if is_large:
				file.store_line("{\"day\":%d,\"tiles\":%s,\"routes\":%s}" % [day, ground, routes])
			else:
				file.store_line("{\"day\":%d,\"tiles\":%s,\"sums\":{%s}}" % [day, ground, _sums(routes)])
		file.close()
	list.close()
	var done := FileAccess.open(folder.path_join("done"), FileAccess.WRITE)
	done.store_line("done")
	done.close()


## The length of a text and its hash, which `base::hash::hash_text()` gives too.
func _sum(text: String) -> String:
	return "[%d,%d]" % [text.length(), text.hash()]


## Each field of an object that `RoutesFile` wrote, as its name with the sum of its value's text. No text in a tree holds
## a comma or a bracket, so a comma outside every bracket ends a field.
func _sums(written: String) -> String:
	var fields: Array[String] = []
	var depth := 0
	var begun := 1
	for at in range(1, written.length()):
		var letter := written[at]
		if letter == "[" or letter == "{":
			depth += 1
		elif letter == "]" or letter == "}":
			depth -= 1
		# The object's own closing bracket ends its last field.
		if (letter == "," and depth == 0) or depth < 0:
			var field := written.substr(begun, at - begun)
			var colon := field.find(":")
			fields.append("%s:%s" % [field.left(colon), _sum(field.substr(colon + 1))])
			begun = at + 1
	return ",".join(fields)
