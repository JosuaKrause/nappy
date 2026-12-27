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
	for watcher in _watchers:
		if watcher is HeadHomeWatcher:
			sleeps = (watcher.get("_sleeps") as Callable).call()
		elif watcher is ChalkMarkWatcher:
			mark = (watcher.get("_where") as Callable).call()
	for act: String in OS.get_environment("HINTS_ACTS").split(";", false):
		if act.get_slice("@", 0).to_int() == Rec.steps + 1:
			_do(act.get_slice("@", 1))
	Rec.before(_player, delta, sleeps, mark)
	Rec.listening = true
	super(delta)
	Rec.listening = false
	Rec.after()


## What `HINTS_ACTS` does to the run between two steps, and the walk then begun again: a lost day tried again
## (`retry`), a day won (`nextday`), the run saved and opened again (`save`), shows already spent (`know <id> <n>`).
func _do(act: String) -> void:
	var main := get_tree().root.get_node("Record").get("_main") as Node
	var run := main.get("_run") as RunState
	Rec.say("act", [act])
	var word := act.get_slice(" ", 0)
	if word == "retry":
		run.hints().give_back()
	elif word == "nextday":
		run.hints().photograph()
	elif word == "save":
		var text := JSON.stringify(run.hints().to_data())
		run.hints().reset()
		run.hints().restore(JSON.parse_string(text) as Dictionary)
		run.hints().give_back()
	elif word == "know":
		for i in act.get_slice(" ", 2).to_int():
			run.hints().record_show(StringName(act.get_slice(" ", 1)))
		run.hints().photograph()
	super.begin_walk(Rec.route)
