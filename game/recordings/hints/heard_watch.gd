extends HintWatch
## The old watch, with what it is lent and what it says written down round each step.

const Rec := preload("res://game/recordings/hints/rec.gd")


## The run's trace, with the lines about thoughts written down.
class Trace extends RunTrace:
	## Overrides RunTrace.note.
	func note(kind: String, text: String) -> void:
		if kind == "cue" or kind == "plan":
			Rec.say("trace", [kind, text])
		super(kind, text)


## Overrides HintWatch.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	Rec.watch = self
	var main := get_tree().root.get_node("Record").get("_main") as Node
	var map: CityMap = null
	for watcher in _watchers:
		if watcher is TurnBackWatcher:
			map = watcher.get("_map") as CityMap
	var run := main.get("_run") as RunState
	if not _trace is Trace:
		_trace = Trace.new()
	Rec.begin(map, route, run)
	super(route)


## Overrides HintWatch._physics_process.
func _physics_process(delta: float) -> void:
	if _player == null or _bubble == null or Rec.manager == null:
		return
	var sleeps := false
	var mark := Vector2.INF
	var map: CityMap = null
	for watcher in _watchers:
		if watcher is HeadHomeWatcher:
			sleeps = (watcher.get("_sleeps") as Callable).call()
			map = watcher.get("_map") as CityMap
		elif watcher is ChalkMarkWatcher:
			mark = (watcher.get("_where") as Callable).call()
	Rec.before(_player, delta, sleeps, mark, map)
	Rec.listening = true
	super(delta)
	Rec.listening = false
	Rec.after()
