extends SceneTree
## Makes the cities of a set in the old game. `ask.sh` beside it says how it is run. The words after `--`: the file its lines
## go to, `small` or `large`, and `--no-save`, which keeps the game off the player's save.

## Seeds of the small set, each with the name of its sizes in `making.gd`. The third is content with its third try and the
## fourth with its second.
const SMALL := [[1000, "even"], [4244, "uneven"], [88109, "wide"], [48514, "narrow"], [8919, "large"]]


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/city-making/making.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var making: RefCounted = script.new()
	var file := FileAccess.open(words[0], FileAccess.WRITE)
	var is_large := words[1] == "large"
	var asked: Array = SMALL
	if is_large:
		asked = []
		for index in 200:
			asked.append([1000 + index * 7919, "even"])
		for sizes: String in ["uneven", "shallow", "wide", "narrow", "large"]:
			for index in 24:
				asked.append([1000 + index * 7919, sizes])
	for each: Array in asked:
		var lines: Array[String] = making.call("of_a_seed", each[0], each[1])
		for line in lines:
			file.store_line(line)
		print("ask.gd: seed %d on %s, %d tries" % [each[0], each[1], lines.size()])
	for pins: Dictionary in _pinned(making, is_large):
		file.store_line(str(making.call("one", int(pins["context_seed"]), "even", pins)))
	file.close()
	quit()


## The pins of two cities made up for this, and in the large set those of every authored scene that fixes a city.
func _pinned(making: RefCounted, is_large: bool) -> Array[Dictionary]:
	var constants := (making.get_script() as GDScript).get_script_constant_map()
	var found: Array[Dictionary] = [constants["EVERY_PIN"], constants["A_DOOR_ELSEWHERE"]]
	if is_large:
		for name in DirAccess.get_files_at("res://scene-recipes"):
			if not name.ends_with(".json"):
				continue
			var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scene-recipes/" + name))
			var pins: Dictionary = recipe.get("city", {})
			var extent: Dictionary = recipe.get("extent", {})
			if extent.get("scope", "") != "stretch" and not pins.is_empty():
				found.append(pins)
	return found
