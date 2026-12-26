extends SceneTree
## Asks the old game what the blocks, the parks, the tutorial's ground and the fixtures answer, and writes it down for
## `game/crates/facts/tests/old_game_blocks.rs`. `ask_blocks.sh` beside it runs this and says how.


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	# Loaded here and not preloaded, since the game's autoloads are named only once the tree has started.
	var script := load("res://game/recordings/facts/asking_blocks.gd") as GDScript
	var asking := script.new() as RefCounted
	asking.call("ask_all", words[0], int(words[1]), int(words[2]), words[3] == "small")
	quit()
