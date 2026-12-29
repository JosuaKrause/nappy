extends BuildingWalker
## The rig that walks her out of the escape's building, until the walk's own keys take over (`keys.gd`).

const Keys := preload("res://game/recordings/steps/heard/keys.gd")

var _keys: Keys


## Overrides BuildingWalker._physics_process.
func _physics_process(delta: float) -> void:
	if _keys == null and Keys.are_due():
		_keys = Keys.on(_map.ground_rule().travel())
	if _keys == null:
		super(delta)
	elif _day.is_running() and not _keys.press():
		get_tree().quit()
