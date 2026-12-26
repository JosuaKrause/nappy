extends SceneTree
## Makes cities in the old game, writes each in the form of `facts` (`city_file.gd`) and asks of each what is asked of its
## streets, its lanes and who moves on them (`street_questions.gd`), for `game/crates/facts/tests/the_streets`.
## `ask_streets.sh` beside this file says how it is run.
##
## The words after `--`: the folder the files go to, the first seed, how many seeds, and how often a question is asked of
## each city. Every third city is made on streets whose tiles differ in size from a block's (`UNEVEN`).

const Asking := preload("../base/asking.gd")

const UNEVEN := {"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"}


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var folder := words[0]
	var asking := Asking.new(folder.path_join("streets.answers"), int(words[3]))
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var writer_script: GDScript = load("res://game/recordings/facts/city_file.gd")
	var questions_script: GDScript = load("res://game/recordings/facts/street_questions.gd")
	if not writer_script.can_instantiate() or not questions_script.can_instantiate():
		quit(1)
		return
	var writer: RefCounted = writer_script.new()
	var questions: RefCounted = questions_script.new()
	var list := FileAccess.open(folder.path_join("streets.list"), FileAccess.WRITE)
	for number in int(words[2]):
		var seed_value := int(words[1]) + number
		var uneven := number % 3 == 2
		var map: RefCounted = writer.call("made", seed_value, UNEVEN if uneven else {})
		# A city already written there is left as it is, so that the small set shares the file of the city's own comparison:
		# nothing asked here reads what else that file holds than the ground and the streets.
		var path := folder.path_join("city-%d.json" % seed_value)
		if not FileAccess.file_exists(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string(str(writer.call("written", map, seed_value)))
			file.close()
		list.store_line("%d %s" % [seed_value, "uneven" if uneven else "even"])
		questions.call("ask_all", asking, map, seed_value)
		print("asked of ", seed_value)
	list.close()
	asking.close()
	quit()
