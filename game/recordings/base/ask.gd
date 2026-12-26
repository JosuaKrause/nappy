extends SceneTree
## Asks the old game what every function of `base` answers. `ask.sh` beside it runs this and says how.

const Asking := preload("asking.gd")
const Numbers := preload("numbers.gd")


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var folder := words[0]
	var cases := int(words[1])
	var numbers := Asking.new(folder.path_join("numbers.answers"), cases)
	Numbers.new().ask_all(numbers)
	numbers.close()
	quit()
