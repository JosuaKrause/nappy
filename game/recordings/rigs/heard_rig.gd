extends RouteRig
## The old route rig, with what it is lent and what it does written down round each step.

const Book := preload("res://game/recordings/rigs/book.gd")


## Overrides RouteRig.setup.
func setup(map: CityMap, events: EventManager, spawn_start: Callable, player: Stroller, baby: Baby,
		resistance: ResistanceDirector, day: DayController, targets: Array[String], run: RunState) -> void:
	super(map, events, spawn_start, player, baby, resistance, day, targets, run)
	_trace = RunTrace.new(func(_kind: String, text: String) -> void: Book.say("said", [text]))


## Overrides RouteRig.start_day.
func start_day(spec: DaySpec) -> void:
	Book.begin(self, spec)
	super(spec)
	Book.after(self)


## Overrides RouteRig._steer_the_walk.
func _steer_the_walk(delta: float) -> void:
	if _done or not _day or not _day.is_running():
		return
	Book.before(self, delta)
	super(delta)
	Book.after(self)


## Overrides RouteRig._on_day_finished.
func _on_day_finished(result: GameEnums.DayResult) -> void:
	if not _done:
		Book.say("over", [GameEnums.DayResult.keys()[result]])
	super(result)
	Book.after(self)
