extends "res://game/recordings/resistance/dawns.gd"
## Walks the task days of a run and writes down, step by step, what the old director did: where she stood and what she
## saw, what it asked and was answered, what stood on offer then, what was told and logged, and where its stream of draws
## stood. The run does every task (`done`), or loses each after its mark (`lost`: the thing it rides on is taken away).
## Nothing but the director steps, so whoever stands in the street stands still, but for the neighbor where he is to be
## home first.
##
## Four more runs stand in the large set alone, each for what no other walk reaches: `swapped` takes day 13's roadblocks
## away, so that the task puts one across a section; `swept` walks long enough for the arrow's sweeps of the city to be
## done, between two places of a task that answers at several; `own_shell` leaves a burnt shell of the run's own on day 5,
## which day 8's task then takes; `home_first` lets day 10's neighbor reach the door before she comes to him.

const TASK_DAYS := {
	false: {4242: {"done": [6, 9, 11, 12]}},
	true: {
		4242: {"done": [6, 7, 8, 9, 10, 11, 12, 13, 14], "lost": [6, 7, 8, 10]},
		90: {"done": [6, 7, 8, 9, 10, 11, 12, 13, 14], "lost": [6, 7, 8, 10]},
		17: {"done": [6, 7, 8, 9, 10, 11, 12, 13, 14], "lost": [6, 7, 8, 10]},
	},
}
## The runs of the large set alone, after those of `TASK_DAYS`.
const MORE_TASK_DAYS := {
	4242: {"swapped": [13], "swept": [6, 11, 13], "own_shell": [8], "home_first": [10]},
	90: {"swapped": [13], "home_first": [10]},
	17: {"swapped": [13], "swept": [6, 11, 13], "own_shell": [8]},
}
const STEP := 0.5
## How many steps she stays away once the day's task is touched, in the small set and in the large.
const AFTER_IT := {false: 2, true: 6}
## What the day has farther from her than this, in px, is left out: no task is looked for so far off but the masts,
## which are kept, and those of days 8 and 10, for which all is.
const KEPT_WITHIN := 1500.0

var _steps: Array[String] = []
var _view := VisibleView.new()
## Which run is being walked: the word of `TASK_DAYS` or of `MORE_TASK_DAYS`.
var _how := ""
## The versions of the day's ground as its shut tiles were last written.
var _blocked_at := Vector2i(-1, -1)


func record(tree: SceneTree, folder: String, is_large: bool) -> void:
	var list := FileAccess.open(folder.path_join("walks.list"), FileAccess.WRITE)
	var shared: Dictionary = TASK_DAYS[is_large]
	var cities: Dictionary = shared.duplicate(true)
	if is_large:
		for seed_value: int in MORE_TASK_DAYS:
			var runs: Dictionary = cities[seed_value]
			var more: Dictionary = MORE_TASK_DAYS[seed_value]
			runs.merge(more)
	for seed_value: int in cities:
		var runs: Dictionary = cities[seed_value]
		for answers: String in runs:
			_how = answers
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
				if day == 5 and answers == "own_shell":
					# As a fire of the run's own on an earlier day leaves it.
					var fronts := starts.director._fronts_a_fire_catches_on()
					var at := starts.city().map().tile_to_world(fronts[fronts.size() / 2])
					starts.run().add_scar("burnt_shell", at)
				if days.has(day):
					var dawn := _a_dawn(starts, laid, day, fence, fence_act, used)
					_walk(starts, answers == "lost", AFTER_IT[is_large], day)
					walks.append("{%s,%s}" % [_named("dawn", dawn), _named("steps", "[%s]" % ",\n".join(_steps))])
				else:
					_answer(starts, "failed" if answers == "lost" else "done", day)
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


func _walk(starts: Watch, is_lost: bool, after_it: int, day: int) -> void:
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
	_blocked_at = Vector2i(-1, -1)
	if _how == "swapped":
		for plan in RunCity.events(starts.city()).plans():
			if plan.row_id() == "roadblock" and not plan.is_door() and not plan.is_in_the_wall():
				plan.spend()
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
	if _how in ["swapped", "swept", "home_first"]:
		_one_of_the_more_walks(starts, home, day)
		director.walking = false
		return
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


## The walk of a run of `MORE_TASK_DAYS`, from the reading of the day's mark on.
func _one_of_the_more_walks(starts: Watch, home: Vector2, day: int) -> void:
	var director := starts.director
	if not _is_open(director):
		_stand(starts, home)
		return
	var ways: Array[Vector2] = [Vector2.LEFT, Vector2.UP, Vector2(0.6, 0.8), Vector2.DOWN]
	var way := ways[day % 4]
	var at := director.contact().global_position
	match _how:
		"swapped":
			for turn in 18:
				_stand(starts, at + way * (300.0 - 20.0 * turn))
				if not _is_open(director):
					break
			_stand(starts, home)
		"home_first":
			var rider := director.rider()
			_stand(starts, at + way * 170.0)
			for _step in 3000:
				if rider.has_parked():
					break
				rider.step(0.1)
			for _more in 3:
				_stand(starts, director.contact().global_position)
				if not _is_open(director):
					break
			_stand(starts, home)
			_stand(starts, home + Vector2(0.0, 900.0))
		"swept":
			_long_between_two(starts, at, way)


## To the thing on offer, and to a second one of its kind, in legs short enough that the arrow's sweeps of the city are
## done, never at either.
func _long_between_two(starts: Watch, at: Vector2, way: Vector2) -> void:
	var director := starts.director
	var step := director.current_step()
	if not ResistanceSteps.answers_at_several_places(step):
		return
	var second := Vector2.INF
	if step.target_kind == ResistanceSteps.TargetKind.MAST:
		for one in director._arrow_candidates(step):
			var place: Vector2 = one["at"]
			if place != at and place.distance_to(at) < second.distance_to(at):
				second = place
	else:
		second = _on_the_ground_near(starts.city().map(), at + Vector2(900.0, 500.0))
		RunCity.events(starts.city()).spawn_extra(Shipped.rows().by_id(step.task_event_id), second)
	for _wait in 90:
		_stand(starts, at + way * 200.0)
	for leg in 41:
		_stand(starts, (at + way * 200.0).lerp(second + way * 200.0, leg / 40.0))
	for _wait in 60:
		_stand(starts, second + way * 200.0)
	for leg in 41:
		_stand(starts, (second + way * 200.0).lerp(at + way * 200.0, leg / 40.0))
	for _wait in 60:
		_stand(starts, at + way * 190.0)


func _is_open(director: Watched) -> bool:
	return director.current_step() != null and not director.contact().is_finished()


func _on_the_ground_near(map: CityMap, at: Vector2) -> Vector2:
	var best := Vector2.INF
	for tile: Vector2i in map.tiles_of_type(GameEnums.TileType.SIDEWALK):
		var place := map.tile_to_world(tile)
		if place.distance_to(at) < best.distance_to(at) and not map.obstructed_tiles().has(tile):
			best = place
	return best


## Every section beside her routes with what is built on its road tiles until one stands over no foot: what the task
## would be answered where it put a roadblock across one of them.
func _sections(starts: Watch) -> String:
	var map := starts.city().map()
	var walk := RunCity.events(starts.city()).walk_events()
	var row := Shipped.rows().by_id("roadblock").for_day(13)
	var rule := FixtureGroundRule.new(map)
	var lines: Array[String] = []
	for section: Location in walk.locations().sections_in(PlacementView.View.ROUTE_ADJACENT):
		var tiles := section.tiles()
		var middle := map.world_to_tile(section.centre())
		var tried: Array[String] = []
		if not EventScheduler.is_on_the_main_road(map, section):
			var roads: Array[Vector2i] = []
			for y in range(tiles.position.y, tiles.end.y):
				for x in range(tiles.position.x, tiles.end.x):
					if map.tile_at(Vector2i(x, y)) == GameEnums.TileType.ROAD:
						roads.append(Vector2i(x, y))
			roads.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				var da := (a - middle).length_squared()
				var db := (b - middle).length_squared()
				return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
			for tile in roads:
				var plan := starts.director._builder.build(row, tile, RandomNumberGenerator.new())
				if plan == null:
					continue
				tried.append("[%s,%s,%s]" % [_cell(tile), _place(plan.placed_at()), _place(plan.faces())])
				if not rule.stands_over_a_foot(plan.row(), plan.placed_at(), plan.faces()):
					break
		lines.append("[%s,%s,%s,[%s]]" % [_cell(tiles.position), _cell(tiles.size), _place(section.centre()), ",".join(tried)])
	return "[%s]" % ",".join(lines)


## How a plan is a fixed part of the day, for the runs that put one across a section.
func _fixed_as(plan: EventPlan) -> int:
	return 1 if plan.is_door() else 2 if plan.is_in_the_wall() else 3 if plan.is_a_fixed_part() else 0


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
	var sections := _sections(starts) if _how == "swapped" else ""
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
	if _how in ["swapped", "swept"]:
		var guard := director._task_guard
		fields.append(_named("guard", _place(guard.global_position) if guard and is_instance_valid(guard) else "null"))
	if _how == "swept":
		var map := starts.city().map()
		var now := Vector2i(map.day_record_version(), map.obstruction_version())
		fields.append(_named("versions", _cell(now)))
		# The ground a sweep of the city goes over, written again where it may have changed.
		if step != null and not step.is_pickup and now != _blocked_at:
			_blocked_at = now
			var shut_now: Array = []
			var ground := WalkField.ground_for(map)
			for index in ground.size():
				if ground[index] == WalkField.BLOCKED:
					shut_now.append(Vector2i(index % map.size_in_tiles().x, index / map.size_in_tiles().x))
			fields.append(_named("blocked", _list(shut_now, _cell)))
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
				var words: Array[String] = [_text(plan.row_id()), _place(plan.placed_at()), _place(plan.faces()), _text(plan.mast_id()), _list(plan.walks(), _place)]
				if _how == "swapped":
					words.append(str(_fixed_as(plan)))
				plans.append("[%s]" % ",".join(words))
		if sections != "":
			fields.append(_named("sections", sections))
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
