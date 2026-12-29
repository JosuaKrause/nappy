extends RouteRig
## **The rig that walks her, and does not quit the game because a day is over**: the recorder ends a walk itself, which goes
## on past a section of the escape that is lost and until she is in the tunnel or across the bridge. One that finds no way
## or has come to its last target in mid-day quits as ever.
##
## **Four things it can that the old rig cannot**, for a walk to a moment no target word names: a target `tile:97x113`, the
## middle of that tile; one `wait:9`, so many seconds of standing where she is; one `boom:88x107`, standing until the boom at
## that tile goes up; and it leaves her to the walk's own keys (`keys.gd`), after its last target or before.

const Keys := preload("res://game/recordings/steps/heard/keys.gd")

var _keys: Keys


## Overrides RouteRig._try_resolve.
func _try_resolve(delta: float) -> void:
	if _current_word.begins_with("wait:"):
		_resolve_elapsed += delta
		if _resolve_elapsed >= _current_word.trim_prefix("wait:").to_float():
			_advance_target()
		return
	var words := _current_word.get_slice(":", 1)
	var tile := Vector2i(words.get_slice("x", 0).to_int(), words.get_slice("x", 1).to_int())
	if _current_word.begins_with("boom:"):
		for instance: EventInstance in _events.instances():
			if instance.is_a_boom() and _map.world_to_tile(instance.global_position) == tile and instance.is_raised():
				_advance_target()
				return
	elif _current_word.begins_with("tile:"):
		_resolving = false
		_begin_leg(_map.tile_to_world(tile))
	else:
		super(delta)


## Overrides RouteRig._physics_process.
func _physics_process(delta: float) -> void:
	if _keys == null and Keys.are_due():
		_done = true
		_keys = Keys.on(_map.ground_rule().travel())
	if _keys == null:
		super(delta)
	elif _day.is_running() and not _keys.press():
		super._quit()


## Overrides RouteRig._quit.
func _quit() -> void:
	if _day.phase() == GameEnums.DayPhase.OVER:
		return
	_keys = Keys.on(_map.ground_rule().travel())
	if _keys == null:
		super()
