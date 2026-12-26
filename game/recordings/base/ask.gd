extends SceneTree
## Asks the old game what every function of `base` answers. `ask.sh` beside it runs this and says how.

const Asking := preload("asking.gd")

## Each writes a file of its own name.
const SUBJECTS: Array[String] = ["numbers", "grounds", "bodies", "constants"]


## The subjects are loaded only here, since the old game's classes name `Tuning`, which is not there before.
func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	for subject in SUBJECTS:
		var asking := Asking.new(words[0].path_join(subject + ".answers"), int(words[1]))
		var questions: GDScript = load("res://game/recordings/base/%s.gd" % subject)
		var asker: RefCounted = questions.new()
		asker.call("ask_all", asking)
		asking.close()
	quit()
