extends "res://game/recordings/resistance/dawns.gd"
## Walks the task days of a run and writes down, step by step, what the old director did: where she stood and what she
## saw, what it asked and was answered, what stood on offer then, what was told and logged, and where its stream of draws
## stood. The run does every task (`done`), or loses each after its mark (`lost`: the thing it rides on is taken away).
## Nothing but the director steps, so whoever stands in the street stands still.

const TASK_DAYS := {
	false: {4242: {"done": [6, 9, 11, 12]}},
	true: {
		4242: {"done": [6, 7, 8, 9, 10, 11, 12, 13, 14], "lost": [6, 7, 8, 10]},
		90: {"done": [6, 7, 8, 9, 10, 11, 12, 13, 14], "lost": [6, 7, 8, 10]},
		17: {"done": [6, 7, 8, 9, 10, 11, 12, 13, 14], "lost": [6, 7, 8, 10]},
	},
}
const STEP := 0.5
## How many steps she stays away once the day's task is touched, in the small set and in the large.
const AFTER_IT := {false: 2, true: 6}
## What the day has farther from her than this, in px, is left out: no task is looked for so far off but the masts,
## which are kept, and those of days 8 and 10, for which all is.
const KEPT_WITHIN := 1500.0

var _steps: Array[String] = []
var _view := VisibleView.new()


func record(tree: SceneTree, folder: String, is_large: bool) -> void:
	var list := FileAccess.open(folder.path_join("walks.list"), FileAccess.WRITE)
	var cities: Dictionary = TASK_DAYS[is_large]
	for seed_value: int in cities:
		var runs: Dictionary = cities[seed_value]
		for answers: String in runs:
			var days: Array = runs[answers]
			var t := Ways.Stand.new()
			tree.root.add_child(t)
			var starts := Watch.new()
			starts._build(t, seed_value)
			starts.director._happenings.use_trace(RunTrace.new())
			starts.player().add_to_group("player")
			var laid := CityGenerator.generate(seed_value, starts.city().map().lattice())
			keep(laid, seed_value, folder)
			var walks: Array[String] = []
			for day in range(1, int(days.max()) + 1):
				var fence := starts.run().facts().fenced_park()
				var fence_act := starts.run().facts().fenced_park_act()
				var used := starts.run().facts().completed_resistance_alley_tiles().duplicate()
				starts.start(day)
				if days.has(day):
					var dawn := _a_dawn(starts, laid, day, fence, fence_act, used)
					_walk(starts, answers == "lost", AFTER_IT[is_large])
					walks.append("{%s,%s}" % [_named("dawn", dawn), _named("steps", "[%s]" % ",\n".join(_steps))])
				else:
					_answer(starts, "done" if answers == "done" else "failed", day)
				starts.settle()
				starts.run().calendar().finish_day(GameEnums.DayResult.WON)
			starts.stand_down()
			t.queue_free()
			await tree.process_frame
			var name := "walks-%d-%s.json" % [seed_value, answers]
			var file := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
			file.store_string("[%s]" % ",\n".join(walks))
			file.close()
			list.store_line("%d %s %s" % [seed_value, answers, sizes_of(seed_value)])
	list.close()
	var done := FileAccess.open(folder.path_join("done"), FileAccess.WRITE)
	done.store_line("done")
	done.close()


func _walk(starts: Watch, is_lost: bool, after_it: int) -> void:
	_steps.clear()
	var director := starts.director
	var map := starts.city().map()
	director.use_player(starts.player())
	director.set_sight(_view)
	director._spawn_siting._view = func() -> VisibleView: return _view
	director.walking = true
	var home := map.doorstep_world_position()
	_stand(starts, home)
	if director.current_step() == null:
		director.walking = false
		return
	if director.current_step().is_pickup:
		# Near another mark, the farthest from the day's: the day's mark comes there, or stays.
		var mark := director.contact().global_position
		var other := mark
		for tile: Vector2i in map.chalk_marks().tiles():
			var at := map.tile_to_world(tile)
			if at.distance_to(mark) > other.distance_to(mark):
				other = at
		_stand(starts, other + Vector2(0.0, 380.0))
		_stand(starts, other + Vector2(330.0, -150.0))
		mark = director.contact().global_position
		for _look in 3:
			_stand(starts, mark + Vector2(90.0, 40.0))
		_stand(starts, mark + Vector2(36.5, 0.0))
		_stand(starts, mark)
	_stand(starts, director._player.global_position)
	if is_lost and director.rider():
		RunCity.events(starts.city()).retire(director.rider())
	if director.current_step() != null:
		var at := director.contact().global_position
		_stand(starts, at + Vector2(400.0, 0.0))
		if director.current_step() != null:
			at = director.contact().global_position
			_stand(starts, at + Vector2(110.0, 0.0))
			_stand(starts, at + Vector2(46.5, 0.0))
			if director.contact().by_crossing:
				_stand(starts, at)
				_stand(starts, director._door_at, true)
			else:
				_stand(starts, at)
				for _more in after_it:
					_stand(starts, at + Vector2(200.0, 0.0))
	director.walking = false


## One step with her at `at`: the director's own, then her touch of what is on offer, or her crossing of the day's door.
func _stand(starts: Watch, at: Vector2, crosses := false) -> void:
	var director := starts.director
	starts.player().global_position = at
	_view.look_from(at)
	director.asked.clear()
	director.notes.clear()
	director.told.clear()
	# The look-alikes stand where they stood as the step began: what the step brings is the director's own.
	var alike: Array = []
	var riding := director.current_step()
	if riding != null and not riding.is_pickup and riding.task_event_id != "":
		for instance in RunCity.events(starts.city()).instances():
			if instance.row_id() == riding.task_event_id and not instance.is_gone() and instance != director.rider():
				alike.append(instance.global_position)
	var burned := starts.run().attempt_spend().scar_position("burnt_shell")
	director.watching = true
	director.tick(STEP)
	if director.contact() and is_instance_valid(director.contact()):
		director.contact()._physics_process(STEP)
	if crosses:
		RunCity.events(starts.city()).door_crossed.emit(director._door_at, director._door_axis, false)
	director.watching = false
	var step := director.current_step()
	var contact := director.contact()
	var mark := director.read_mark()
	var arrow := director.red_arrow_target()
	var placards := director._pointable_objective()
	var rider := director.rider()
	var stands: bool = rider != null and is_instance_valid(rider) and not rider.is_gone()
	var camera := _view.camera_view()
	var fields: Array[String] = [
		_named("her", _place(at)),
		_named("view", _list([camera.position, camera.end], _place)),
		_named("alike", _list(alike, _place)),
		_named("asked", "[%s]" % ",".join(director.asked)),
		_named("notes", "[%s]" % ",".join(director.notes)),
		_named("told", _list(director.told, _whole)),
		_named("step", str(step.index) if step else "null"),
		_named("at", _place(contact.global_position) if step else "null"),
		_named("ground", _cell(director._ground) if step else "null"),
		_named("open", "true" if step and not contact.is_finished() else "false"),
		_named("rider", _place(rider.global_position) if step and stands else "null"),
		_named("read", _place(mark.global_position) if mark else "null"),
		_named("arrow", _place(arrow) if arrow != Vector2.INF else "null"),
		_named("placards", _place(placards) if placards != Vector2.INF else "null"),
		_named("draws", _text(str(director._rng.state))),
	]
	# What the task was placed over, the step it was placed in.
	if step != null and not step.is_pickup and director.told.has(step.index):
		if burned != Vector2.INF:
			fields.append(_named("burned", _place(burned)))
		var map := starts.city().map()
		var is_kept := func(place: Vector2) -> bool:
			return step.target_kind in [ResistanceSteps.TargetKind.NEIGHBOR, ResistanceSteps.TargetKind.SCAR] \
					or place.distance_to(at) <= KEPT_WITHIN
		var shut := director._reach().shut().keys().filter(
				func(tile: Vector2i) -> bool: return is_kept.call(map.tile_to_world(tile)))
		fields.append(_named("shut", _list(shut, _cell)))
		var plans: Array[String] = []
		for plan in RunCity.events(starts.city()).plans():
			if plan.is_placed() and not plan.is_spent() and (plan.mast_id() != "" or is_kept.call(plan.placed_at())):
				plans.append("[%s,%s,%s,%s,%s]" % [_text(plan.row_id()), _place(plan.placed_at()), _place(plan.faces()), _text(plan.mast_id()), _list(plan.walks(), _place)])
		fields.append(_named("plans", "[%s]" % ",".join(plans)))
		if step.target_kind == ResistanceSteps.TargetKind.SCAR and rider != null:
			fields.append(_named("fronts", _list(director._fronts_a_fire_catches_on(), _cell)))
			fields.append(_named("way_in", _place(director._fronts.way_in_behind(rider.global_position))))
		if step.target_kind == ResistanceSteps.TargetKind.NEIGHBOR:
			fields.append(_named("starts", _list(director.starts_offered, _cell)))
			fields.append(_named("standing", _list(director.standing, _cell)))
		if step.target_kind == ResistanceSteps.TargetKind.DOOR:
			var doors: Array[String] = []
			for segment in director._region_plan().door_segments():
				doors.append(_cell(segment.tile_rect().get_center()))
			fields.append(_named("doors", "[%s]" % ",".join(doors)))
			var bodies: Array[String] = []
			for plan in director._region_plan().door_plans():
				bodies.append("[%s,%s,%s]" % [_text(plan.row_id()), _place(plan.placed_at()), _place(plan.faces())])
			fields.append(_named("bodies", "[%s]" % ",".join(bodies)))
	_steps.append("{%s}" % ",".join(fields))
