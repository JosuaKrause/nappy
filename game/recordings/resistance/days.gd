extends "res://game/recordings/finding-the-way/ground_file.gd"
## Takes three runs through their days as the suites do (`DayStarts`) and, at the days asked about, writes the ground of
## the day (`ground_file.gd`) and what the old `ResistanceHappenings` then send: at the day's start, at the start again
## with her street shut beside the door, and, on the raid's and the column's days, as she walks from her door toward the
## main road.

const Ways := preload("res://game/recordings/finding-the-way/days.gd")

const SMALL := {4242: [1, 13], 17: [5, 10]}
const LARGE := {4242: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
	90: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
	17: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]}
## A step of her walk, in seconds and in px, how many are taken and how many she stands at her door first.
const STEP := 0.5
const PACE := 45.0
const STEPS := 240
const STANDS := 10
## The owner the bodies that shut her street are given: no plan's number.
const SHUTS := 900001

var _notes: Array = []


func record(tree: SceneTree, folder: String, is_large: bool) -> void:
	var list := FileAccess.open(folder.path_join("days.list"), FileAccess.WRITE)
	var runs: Dictionary = LARGE if is_large else SMALL
	for seed_value: int in runs:
		var days: Array = runs[seed_value]
		var t := Ways.Stand.new()
		tree.root.add_child(t)
		var starts: DayStarts
		if sizes_of(seed_value) == "uneven":
			starts = Ways.Uneven.new()
			starts._build(t, seed_value)
		else:
			starts = DayStarts.of_the_run(t, seed_value)
		var laid := CityGenerator.generate(seed_value, starts.city().map().lattice())
		keep(laid, seed_value, folder)
		for day in range(1, int(days.max()) + 1):
			var fence := starts.run().facts().fenced_park()
			var fence_act := starts.run().facts().fenced_park_act()
			starts.start(day)
			if days.has(day):
				_a_day(starts, laid, day, fence, fence_act, folder.path_join("%d-%d" % [seed_value, day]))
				list.store_line("%d %d %s" % [seed_value, day, sizes_of(seed_value)])
			starts.touch_the_steps_on_offer()
			starts.settle()
			starts.run().calendar().finish_day(GameEnums.DayResult.WON)
		starts.stand_down()
		t.queue_free()
		await tree.process_frame
	list.close()
	var done := FileAccess.open(folder.path_join("done"), FileAccess.WRITE)
	done.store_line("done")
	done.close()


func _a_day(starts: DayStarts, laid: CityMap, day: int, fence: Vector2i, fence_act: int, name: String) -> void:
	var city := starts.city()
	var map := city.map()
	var happenings: ResistanceHappenings = starts.resistance()._happenings
	happenings.use_trace(RunTrace.new(func(_kind: String, text: String) -> void: _notes.append(text)))
	_store(name + "-ground.json",
			ground(city, laid, starts.run().attempt_spend().block_arcs(), starts.run().calendar(), fence, fence_act, []))
	var fields: Array[String] = [_named("start", _a_start(starts, happenings, day))]
	if day < ResistanceSteps.NEIGHBOR_DAY and happenings.morning_neighbor != null:
		var door := map.world_to_tile(map.doorstep_world_position())
		var way := happenings.morning_neighbor._path
		var along := 1 if way[0].x > map.doorstep_world_position().x else -1
		var tiles: Array[Vector2i] = []
		for down in range(-1, 3):
			tiles.append(door + Vector2i(along * 3, down))
		map._blocked.obstruct(SHUTS, tiles, ShutLanes.new(map.lattice()), false)
		fields.append(_named("shut_tiles", _list(tiles, _cell)))
		fields.append(_named("shut", _a_start(starts, happenings, day)))
	if day == ResistanceSteps.NEIGHBOR_DAY or day == ResistanceHappenings.COLUMN_DAY:
		fields.append(_a_walk(starts, happenings, day))
	_store(name + "-answers.json", "{%s}" % ",".join(fields))


## The day's happenings started over, and what that sends.
func _a_start(starts: DayStarts, happenings: ResistanceHappenings, day: int) -> String:
	var map := starts.city().map()
	var events := RunCity.events(starts.city())
	var door := map.world_to_tile(map.doorstep_world_position())
	var builder := events.plan_builder()
	_notes.clear()
	happenings.start_day(day)
	var fields: Array[String] = [
		_named("room", "[%d,%d]" % [builder.room_along(door, Vector2i.RIGHT), builder.room_along(door, Vector2i.LEFT)]),
		_named("draw_ahead", _bits(UnitDraw.draw_ahead(map.lattice()))),
		_named("neighbor", _an_event(happenings.morning_neighbor, map)),
		_named("notes", _list(_notes, _text)),
		_named("state", _text(str(happenings._rng.state))),
		_named("vans", _list(Array(happenings._raid_vans), _place)),
		_named("beat", _list(Array(happenings._raid_beat), _place)),
	]
	return "{%s}" % ",".join(fields)


## `asked` is where it was asked to be made, where that is not where its body then stands: a van at the kerb is laid
## along it by the event itself.
func _an_event(instance: EventInstance, map: CityMap, asked := Vector2.INF) -> String:
	if instance == null:
		return "null"
	var at := instance.global_position if asked == Vector2.INF else asked
	return "{%s}" % ",".join([
		_named("row", _text(str(instance._def.id()))),
		_named("at", _place(at)),
		_named("facing", _place(PlanBuilder.unplanned_heading(map, instance._def, at))),
		_named("route", _list(Array(instance._path), _place)),
	])


## Her walk from the door toward the main road, level with the door: each step her place, her view round her, which of the
## raid's places the siting refuses, and what the step brought.
func _a_walk(starts: DayStarts, happenings: ResistanceHappenings, day: int) -> String:
	var map := starts.city().map()
	var events := RunCity.events(starts.city())
	var view := events.visible_view()
	var siting := RunCity.spawn_siting(starts.city())
	var rows := Shipped.rows()
	var van := siting.ask_of_drawing(EventFootprints.footprint_of(rows.by_id("night_raid")))
	var car := siting.ask_of_drawing(EventFootprints.footprint_of(rows.by_id("police_patrol")))
	events._warnings.pending_warnings().clear()
	_notes.clear()
	happenings.start_day(day)
	var door := map.doorstep_world_position()
	var to := Vector2(map.lattice().up().middle_px(map.main_road_corridor()), door.y)
	var her := door
	var steps: Array[String] = []
	var trucks := "null"
	for step in STEPS:
		var velocity := Vector2.ZERO
		if step >= STANDS:
			var next := her.move_toward(to, PACE)
			velocity = (next - her) / STEP
			her = next
		view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), view.screen_cover())
		var refused: Array = []
		if day == ResistanceSteps.NEIGHBOR_DAY:
			for at in happenings._raid_vans:
				if not siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, van, at):
					refused.append(at)
			for at in happenings._raid_beat:
				if not siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, car, at):
					refused.append(at)
		var raided := happenings._raid.size()
		var warned := events._warnings.pending_warnings().size()
		var said := _notes.size()
		happenings.tick(STEP, her, velocity)
		var brought: Array[String] = []
		for i in range(raided, happenings._raid.size()):
			var asked := happenings._raid_vans[i] if i < happenings._raid_vans.size() else happenings._raid_beat[0]
			brought.append(_an_event(happenings._raid[i], map, asked))
		var warning := "null"
		if events._warnings.pending_warnings().size() > warned:
			var put: PendingWarning = events._warnings.pending_warnings().back()
			warning = _place(put._place)
			var going := 1.0 if str(_notes.back()).ends_with("south") else -1.0
			trucks = _list(Array(happenings.bring_the_column_at(put._place, going)), _an_event.bind(map))
		steps.append("{%s}" % ",".join([
			_named("her", _place(her)),
			_named("velocity", _place(velocity)),
			_named("refused", _list(refused, _place)),
			_named("raid", "[%s]" % ",".join(brought)),
			_named("warning", warning),
			_named("notes", _list(_notes.slice(said), _text)),
		]))
	return "%s,%s,%s,%s" % [
		_named("steps", "[%s]" % ",".join(steps)),
		_named("state_after", _text(str(happenings._rng.state))),
		_named("trucks", trucks),
		_named("view_half", _place(Tuning.VIEW_HALF_EXTENT)),
	]


func _store(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
