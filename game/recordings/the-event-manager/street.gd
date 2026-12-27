extends RefCounted
## The old manager on a drawn street, asked what no recorded walk reaches: whether a plan may set off, what comes again,
## how a walk planned whole begins, what the opening shot stands and which rider is the pelican. A number that is no whole
## one is written as its bits. **Each file holds what was done as well as what came of it**, so the new game's test does
## the same from the file and nothing of a question is written twice.

const SEED := 4242

var _tree: SceneTree
var _folder := ""


## Writes one file for each question into `folder`.
func record(tree: SceneTree, folder: String, _scratch: String) -> bool:
	_tree = tree
	_folder = folder
	_set_off()
	_repeats()
	_starts()
	_shot()
	_pelican()
	await tree.process_frame
	return true


func _store(file_name: String, lines: Array[String]) -> void:
	var file := FileAccess.open(_folder.path_join(file_name), FileAccess.WRITE)
	for line in lines:
		file.store_line(line)


func _bits(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return bytes.hex_encode()


## A manager over a drawn street, with a run of `run_seed`, that nothing steps but what is asked here.
func _manager(run_seed: int = SEED, run: RunState = null) -> EventManager:
	if run == null:
		run = RunState.new()
		run.start_run(run_seed)
	var holder := WorldContext.new()
	var surroundings := EventSurroundings.new().in_the_city(StreetMap.full()).drawn_in(holder)
	var manager := EventManager.new(Shipped.rows(), surroundings)
	manager.use_bus(EventBus)
	manager.add_child(holder)
	manager.setup(run, DayStreets.new())
	_tree.root.add_child(manager)
	manager.set_physics_process(false)
	return manager


func _plan(row: String, at: Vector2) -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id(row), at)


## Whether a plan may set off: as it is laid, with no place, spent, once it is in the world, and once its event is over.
func _set_off() -> void:
	var events := _manager()
	var streaming := events._streaming
	var plan := _plan("finale_explosion", Vector2(2000.0, 2000.0))
	var nowhere := _plan("finale_explosion", Vector2.INF)
	var spent := _plan("finale_explosion", Vector2(2200.0, 2000.0))
	spent.spend()
	for one: EventPlan in [plan, nowhere, spent]:
		streaming.add(one)
	var lines: Array[String] = []
	lines.append("laid %d" % int(streaming.may_set_off(plan)))
	lines.append("nowhere %d" % int(streaming.may_set_off(nowhere)))
	lines.append("spent %d" % int(streaming.may_set_off(spent)))
	lines.append("comes %d" % int(streaming.set_off(plan)))
	lines.append("in_the_world %d" % int(streaming.may_set_off(plan)))
	for i in 100:
		for instance: EventInstance in events.world.instances():
			instance.step(0.1)
		events.step_the_repeats(0.1)
	lines.append("over %d %d" % [int(streaming.event_of(plan) == null), int(streaming.may_set_off(plan))])
	lines.append("again %d" % int(streaming.set_off(plan)))
	_store("set_off", lines)
	events.free()


## Two plans that come again, one of them where she stands and off a stretch of ground, through steps with her in and out
## of it and their events taken away now and then. Each line: the step, where she is, which events are taken away before
## it, then for each plan whether its event is in the world, how old it is and where its plan stands.
func _repeats() -> void:
	var events := _manager()
	var streaming := events._streaming
	var her := Node2D.new()
	_tree.root.add_child(her)
	events.use_player(her)
	var vent := _plan("market_stall", Vector2(500.0, 48.0))
	vent.come_again_every(7.0)
	vent.come_first_in(1.0)
	vent.arrive_aged(0.5)
	var bang := EventPlan.new(Shipped.rows().explosion_outside(), Vector2(4000.0, 48.0))
	bang.come_again_every(4.0)
	bang.come_first_in(2.0)
	bang.arrive_aged(0.25)
	bang.come_where_she_stands()
	var off := Rect2(0.0, 0.0, 400.0, 400.0)
	bang.stay_off(off, 1.5)
	streaming.add(vent)
	streaming.add(bang)
	streaming.find_what_repeats()
	var lines: Array[String] = []
	for plan: EventPlan in [vent, bang]:
		var at := plan.placed_at()
		lines.append("plan %s %d %d %s %s %s %d" % [plan.row_id(), int(at.x), int(at.y),
				_bits(plan.comes_again_every()), _bits(plan.first_comes_in()), _bits(plan.arrives_aged()),
				int(plan.comes_where_she_stands())])
	lines.append("off %d %d %d %d %s" % [int(off.position.x), int(off.position.y), int(off.size.x), int(off.size.y),
			_bits(bang.comes_after_it())])
	for step in 90:
		var inside := (step >= 3 and step < 14) or (step >= 24 and step < 31) or (step >= 50 and step < 52) \
				or (step >= 60 and step < 80)
		her.global_position = Vector2(100.0 if inside else 600.0 + step, 48.0)
		var taken := [int(step % 9 == 8), int(step % 7 == 6)]
		var plans: Array[EventPlan] = [vent, bang]
		for i in 2:
			var instance := streaming.event_of(plans[i])
			if taken[i] == 1 and instance != null:
				instance.end_now()
		var delta := 0.45 if step % 4 != 3 else 0.7
		events.step_the_repeats(delta)
		var line := "step %s %d %d %d" % [_bits(delta), int(her.global_position.x), taken[0], taken[1]]
		for plan: EventPlan in plans:
			var instance := streaming.event_of(plan)
			var live := instance != null and not instance.is_gone()
			var age: String = _bits(instance.age()) if live else "-"
			line += " %d %s %d" % [int(live), age, int(plan.placed_at().x)]
		lines.append(line)
	_store("repeats", lines)
	her.free()
	events.free()


## How a walk that was planned whole begins: the escape's, which records no body as it starts, and a scene's recipe, which
## does. Each plan's line: whether its event is in the world, and whether the ground at its place is shut.
func _starts() -> void:
	var lines: Array[String] = []
	for records_its_bodies: bool in [false, true]:
		var events := _manager()
		var near := _plan("market_stall", Vector2(1000.0, 48.0))
		var far := _plan("market_stall", Vector2(2500.0, 48.0))
		var later := _plan("market_stall", Vector2(1100.0, 48.0))
		later.come_again_every(9.0)
		later.come_first_in(2.0)
		var plans: Array[EventPlan] = [near, far, later]
		var spec := DaySpec.for_day(2)
		var walk := DayPlanner.Plan.new(plans, null, PackedVector2Array(), false)
		var focus := Vector2(950.0, 48.0)
		events._begin(spec)
		events._take(spec, walk, focus, records_its_bodies)
		lines.append("walk %d %d" % [int(records_its_bodies), int(focus.x)])
		var map: CityMap = events.world.city_map()
		for plan: EventPlan in plans:
			var at := plan.placed_at()
			lines.append("plan %d %d %d %d %d" % [int(at.x), int(at.y), int(plan.comes_again_every()),
					int(events.event_of(plan) != null), int(map.is_obstructed(map.grid().tile_at(at)))])
		# What comes again comes by its clock.
		for i in 5:
			events.step_the_repeats(0.5)
		lines.append("after %d" % int(events.event_of(later) != null))
		events.free()
	_store("starts", lines)


## The opening shot's figures, as a camera goes east past six plans, one of them in the world already.
func _shot() -> void:
	var events := _manager()
	var streaming := events._streaming
	var rows: Array[String] = ["market_stall", "moving_van", "market_stall", "moving_van", "market_stall", "moving_van"]
	var places: Array[float] = [100.0, 620.0, 1490.0, 1500.0, 2900.0, 4200.0]
	var lines: Array[String] = []
	for i in rows.size():
		var plan := _plan(rows[i], Vector2(places[i], 48.0))
		streaming.add(plan)
		if i == 0:
			streaming.stream_in(plan)
		lines.append("plan %s %d %d" % [rows[i], int(places[i]), int(i == 0)])
	var way: Array[Vector2] = [Vector2(0.0, 48.0), Vector2(6400.0, 48.0)]
	var gone: Array[float] = [0.0]
	var pace := 400.0
	var delta := 0.25
	var camera_in := func(lead: float) -> Vector2:
		return way[0].move_toward(way[1], gone[0] + lead * pace)
	events.show_along(way, camera_in)
	lines.append("way %d %s %s" % [int(way[1].x), _bits(pace), _bits(delta)])
	lines.append(_figures(events))
	for step in 64:
		gone[0] += pace * delta
		events._shot_events.step(delta)
		lines.append(_figures(events))
	events.show_no_more()
	lines.append(_figures(events))
	_store("shot", lines)
	events.free()


func _figures(events: EventManager) -> String:
	var line := "figures"
	for figure: EventInstance in events._shot_events._figures:
		line += " %d" % int(figure.global_position.x)
	return line


## Which of a run's riders are drawn as the pelican: from the first, and as the run is taken up again after some.
func _pelican() -> void:
	var lines: Array[String] = []
	var cyclist := Shipped.rows().by_id("cyclist")
	for run_seed: int in [4242, 17, 90]:
		for drawn: int in [0, 437]:
			var run := RunState.new()
			run.start_run(run_seed)
			for i in drawn:
				run.pelican().count_a_draw()
			var events := _manager(run_seed, run)
			var line := "bag %d %d 1500" % [run_seed, drawn]
			for i in 1500:
				if events._spawner.rolls_a_pelican(cyclist):
					line += " %d" % i
			lines.append(line)
			events.free()
	_store("pelican", lines)
