extends Node
## Looks at the men who stand at the barriers of a running game: an autoload named in a worktree's own git-ignored
## `override.cfg`, and never the game's. `WHO` is `posted` (the men at a roadblock), `hut` (a checkpoint's guard) or `robber`.
## Once the day runs it puts the camera where most of them stand together, prints one `MEN` line with their places, and from
## then on counts how often each is drawn and how long each frame takes, from one to the next; at tick `UNTIL` (1500) it prints one
## `DRAWN` line and, with `QUITS=1`, ends the game. `TURNS=1` stops the men's motion and lets it go on in turn, 60 frames each, by a
## static switch `ModelledFigure.stands_still` that is put into the worktree for the measurement alone.

const FROM := 120
## What a view of the game holds, in px, less a man at its edge.
const VIEW := Vector2(560.0, 280.0)

var _camera: Camera2D
var _tick := 0
var _men: Dictionary[CanvasItem, Vector2] = {}
var _draws: Dictionary[CanvasItem, int] = {}
var _last := 0
## How long each frame took, in ms, with the motion stopped and with it.
var _took: Array[PackedFloat64Array] = [PackedFloat64Array(), PackedFloat64Array()]
var _frames := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 10000

func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or get_tree().paused:
		return
	_tick += 1
	if _tick == FROM:
		_find(player.get_parent())
	var until := maxi(int(OS.get_environment("UNTIL")), 0)
	if _tick == (until if until > 0 else 1500):
		var seconds := float(_tick - FROM) / Engine.physics_ticks_per_second
		var each: Array[String] = []
		for man in _draws:
			each.append("%.2f" % (_draws[man] / seconds))
		print("DRAWN %d men, times a second each: %s; the middle frame %.3f ms stopped (%d), %.3f ms moving (%d)"
				% [_draws.size(), ", ".join(each), _middle(0), _took[0].size(), _middle(1), _took[1].size()])
		if OS.get_environment("QUITS") == "1":
			get_tree().quit()

func _process(_delta: float) -> void:
	if _camera != null:
		_camera.make_current()
		var now := Time.get_ticks_usec()
		var moves := 1
		if OS.get_environment("TURNS") == "1":
			moves = (_frames / 60) % 2
			(load("res://src/world/modelled_figure.gd") as GDScript).set("stands_still", moves == 0)
		# The first frames after a turn belong to neither.
		if _frames % 60 > 2:
			_took[moves].append((now - _last) / 1000.0)
		_last = now
		_frames += 1

func _middle(which: int) -> float:
	var sorted := _took[which].duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0

func _find(world: Node) -> void:
	var who := OS.get_environment("WHO")
	for node in world.get_children():
		var event := node as EventInstance
		if node is RoadblockLook.PostedGuard and who == "posted":
			_men[node as Node2D] = (node as Node2D).global_position
		elif event != null and who == "hut" and event.row().look().picture() == EventDef.Look.CHECKPOINT_HUT:
			_men[event] = event.its_guards_feet()
		elif event != null and who == "robber" and event.row_id() == "alley_robbery":
			_men[event] = event.global_position
	var best := Vector2.INF
	var most := 0
	for one: Vector2 in _men.values():
		for other: Vector2 in _men.values():
			var middle := (one + other) * 0.5
			var here := _men.values().filter(func(at: Vector2) -> bool: return _is_seen(at, middle)).size()
			if here > most:
				most = here
				best = middle
	print("MEN %d, %d in one view at %s, from picture %d: %s" % [_men.size(), most, best, Engine.get_process_frames(), _men.values()])
	if best == Vector2.INF:
		return
	for man: CanvasItem in _men:
		if _is_seen(_men[man], best):
			_draws[man] = 0
			man.draw.connect(func() -> void: _draws[man] += 1)
	_camera = Camera2D.new()
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_camera.zoom = get_viewport().get_camera_2d().zoom
	_camera.position = best
	world.add_child(_camera)

static func _is_seen(at: Vector2, middle: Vector2) -> bool:
	var away := (at - middle).abs() * 2.0
	return away.x <= VIEW.x and away.y <= VIEW.y
