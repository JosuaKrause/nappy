extends Node
## Counts who of the crowd stands still in a running game, where, how long and why: an autoload named in a worktree's own
## git-ignored `override.cfg`, and never the game's (the README has the lines). It watches `STANDS_TICKS` ticks, prints one
## `STANDS` line and ends the game. A walker is on the screen while they are within the 640x360 px round her.

const REACH := Vector2(320.0, 180.0)

var _tick := 0
## For every walker who stands now, the tick they began and whether they were on the screen.
var _since: Dictionary[CrowdAgent, int] = {}
var _seen: Dictionary[CrowdAgent, bool] = {}
var _why: Dictionary[CrowdAgent, String] = {}
var _walker_ticks := 0
var _seen_ticks := 0
var _standing_ticks := 0
var _most_seen := 0
var _most_at := 0
## The seconds of every stand on the screen, by why.
var _stands: Dictionary[String, Array] = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 10000

func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or get_tree().paused:
		return
	_tick += 1
	var standing_now := 0
	for node in player.get_parent().get_children():
		var walker := node as CrowdAgent
		if walker == null or walker.is_car():
			continue
		if not walker.visible:  # inside a hut
			if _since.has(walker):
				_ends(walker)
			continue
		var away := (walker.position - player.position).abs()
		var on_screen := away.x < REACH.x and away.y < REACH.y
		_walker_ticks += 1
		_seen_ticks += int(on_screen)
		var picture: Vector3i = walker.get("_picture")
		if picture.z >= 32:
			if not _since.has(walker):
				_since[walker] = _tick
				_seen[walker] = false
				var strategy: Object = walker.get("_strategy")
				var door: int = strategy.get("_door_state")
				var yields: float = strategy.get("_yield_left")
				_why[walker] = "at a hut" if door == 1 else ("lets somebody by" if yields > 0.0 else "held")
			_seen[walker] = _seen[walker] or on_screen
			_standing_ticks += int(on_screen)
			standing_now += int(on_screen)
		elif _since.has(walker):
			_ends(walker)
	if standing_now > _most_seen:
		_most_seen = standing_now
		_most_at = _tick
	if _tick >= int(OS.get_environment("STANDS_TICKS")):
		for walker: CrowdAgent in _since.keys():
			_ends(walker)
		var told := {}
		for why: String in _stands:
			var seconds: Array = _stands[why]
			seconds.sort()
			told[why] = {"stands": seconds.size(), "median": seconds[seconds.size() / 2], "longest": seconds[-1],
					"over 1.5 s": seconds.filter(func(s: float) -> bool: return s > 1.5).size()}
		print("STANDS ", JSON.stringify({"ticks": _tick, "walkers on the screen": snappedf(float(_seen_ticks) / _tick, 0.1),
				"standing on the screen": snappedf(float(_standing_ticks) / _tick, 0.01), "at once at most": _most_seen, "at tick": _most_at, "why": told}))
		get_tree().quit()

func _ends(walker: CrowdAgent) -> void:
	if _seen[walker]:
		var list: Array = _stands.get_or_add(_why[walker], [])
		list.append(snappedf((_tick - _since[walker]) / 30.0, 0.1))
	_since.erase(walker)
	_seen.erase(walker)
	_why.erase(walker)
