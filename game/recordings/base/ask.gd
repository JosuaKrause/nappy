extends SceneTree
## Asks the old game what every function of `base` answers. `ask.sh` beside it runs this and says how.

const Asking := preload("asking.gd")
const CutLog := preload("cut_log.gd")

## Each writes a file of its own name.
const SUBJECTS: Array[String] = ["numbers", "grounds", "bodies", "constants", "cuts"]


## The subjects are loaded only here, since the old game's classes name `Tuning`, which is not there before.
func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	CutLog.listen()
	for subject in SUBJECTS:
		var asking := Asking.new(words[0].path_join(subject + ".answers"), int(words[1]))
		var questions: GDScript = load("res://game/recordings/base/%s.gd" % subject)
		var asker: RefCounted = questions.new()
		asker.call("ask_all", asking)
		asking.close()
	# A city stands only in a tree that runs.
	process_frame.connect(_ask_cities.bind(words[0], int(words[2]), int(words[3])), CONNECT_ONE_SHOT)


func _ask_cities(folder: String, cities: int, one_in: int) -> void:
	CutLog.write_to(folder.path_join("cities.cuts"), one_in)
	var builder: GDScript = load("res://game/recordings/base/cuts_in_cities.gd")
	builder.call("build", self, cities)
	print("%d cities asked for %d cuts, of which one in %d is written" % [cities, CutLog.close(), one_in])
	quit()
