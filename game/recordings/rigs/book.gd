extends RefCounted
## **What one walk of the old route rig writes down**, a line each, its fields between tabs:
##
## - `walk`: the seed, the day, the words of `--route` and how far round a post nobody stands. Then `ground`, what the day's ground is made from, and what it must come to.
## - What the rig is lent, each line only where it is another than the last: `shut`, `calm`, `bodies` of the map; `plan`, a
##   plan as it was laid or laid again; `plans`, all of them in their order; `today`, what came of one; `row`, what a live
##   event is; `event`, how it stands; `events`, all in their order; `touch`, what her last slide met; `tasks`;
##   `clock`, how long the day is and whether it is `--invincible`.
## - `step`: its number and length, where she is, whether a door holds her, whether the baby sleeps.
## - What it did: `said`, its lines in the run's trace; `held`, how she is steered by the keys it holds and whether she runs;
##   `way`, the places it still walks to; `over`, how the day ended; `done`.
## - What the planner alone is asked beside the walk (`questions.gd`): `ask`, and its answers in `answer`.
##
## Every number of a place or a time is written as its bits.
##
## **Where an event, a plan and a contact stand is written only in the steps in which the rig may look at it**: whenever it
## plans, checks its way or runs from a man (`_looks`).

const DawnFile := preload("res://game/recordings/dawn/dawn_file.gd")
const RowForm := preload("res://game/recordings/dawn/row_form.gd")
const Questions := preload("res://game/recordings/rigs/questions.gd")

static var lines: PackedStringArray = []
## Where the city's own file is written.
static var folder := ""
static var steps := 0
static var asks_every := 0
## What was last written of each thing.
static var _known := {}
static var _ids := {}
static var _questions: Questions = null
static var _day := 0


static func num(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	bytes.reverse()
	return bytes.hex_encode()


## A place's two numbers have 32 bits each.
static func place(value: Vector2) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_float(0, value.y)
	bytes.encode_float(4, value.x)
	bytes.reverse()
	return bytes.hex_encode()


static func flag(value: bool) -> String:
	return "1" if value else "0"


static func say(kind: String, parts: Array) -> void:
	var all := PackedStringArray([kind])
	for part: Variant in parts:
		all.append(str(part))
	lines.append("\t".join(all))


## Says it only where it is another than what was last said under `key`.
static func say_new(key: String, kind: String, parts: Array) -> void:
	var said := str(parts)
	if _known.get(key, "") != said:
		_known[key] = said
		say(kind, parts)


static func cells(tiles: Array) -> String:
	var parts := PackedStringArray()
	for tile: Vector2i in tiles:
		parts.append("%d %d" % [tile.x, tile.y])
	return " ".join(parts)


static func id_of(thing: Object) -> int:
	var key := thing.get_instance_id()
	if not _ids.has(key):
		_ids[key] = _ids.size() + 1
	return _ids[key]


static func begin(rig: RouteRig, spec: DaySpec) -> void:
	var map := rig.get("_map") as CityMap
	var file := DawnFile.new()
	_day = spec.day_number()
	var laid := CityGenerator.generate(map.city_seed(), map.lattice())
	file.keep(laid, map.city_seed(), folder)
	say("walk", [map.city_seed(), _day, ",".join(rig.get("_targets") as Array[String]), 
			num(Prop.bollard_shape().rounding_radius())])
	var changed: Array = []
	var types := map.tile_types()
	var before := laid.tile_types()
	for index in types.size():
		if types[index] != before[index]:
			changed.append(Vector2i(index, types[index]))
	var arcs := (rig.get("_run") as RunState).attempt_spend().block_arcs()
	var fenced := map.fenced_park_block()
	var fields: Array[String] = [
		file._named("state", JSON.stringify(arcs.snapshot())),
		file._named("fenced", file._cell(fenced) if fenced != Vector2i(-1, -1) else "null"),
		file._named("fenced_act", str(map.fenced_park_act())),
		file._named("changed", file._list(changed, file._cell)),
		file._named("calm", file._list(map.calm_blocks_now(), file._cell)),
	]
	say("ground", ["{%s}" % ",".join(fields)])
	_known["calm"] = str([JSON.stringify(arcs.snapshot()), cells(map.calm_blocks_now())])
	_the_ground(rig)
	_the_plans(rig)
	_the_events(rig)
	_the_tasks(rig)
	_questions = Questions.new(rig)
	say("start", [place((rig.get("_player") as Stroller).global_position)])


static func before(rig: RouteRig, delta: float) -> void:
	steps += 1
	var her := rig.get("_player") as Stroller
	if _looks(rig, delta):
		_the_ground(rig)
		_the_plans(rig)
		_the_events(rig)
		_the_touch(rig, her)
	_the_tasks(rig)
	var day := rig.get("_day") as DayController
	say_new("clock", "clock", [num(day.seconds_total()), flag(day.is_invincible())])
	say("step", [steps, num(delta), place(her.global_position), flag(her.is_detained()),
			flag((rig.get("_baby") as Baby).is_asleep())])


## Whether the rig may ask where a thing stands in the step that begins.
static func _looks(rig: RouteRig, delta: float) -> bool:
	if steps == 1 or asks_every > 0 and steps % asks_every == 1:
		return true
	var her := rig.get("_player") as Stroller
	var here := her.global_position
	var last: Vector2 = rig.get("_last_position")
	var is_put := last != Vector2.INF and here.distance_to(last) > Tuning.TILE_SIZE
	var way: Array[Vector2] = rig.get("_waypoints")
	if is_put or her.is_detained() or way.is_empty() or rig.get("_flees_from") != null:
		return true
	for state: String in ["_resolving", "_held"]:
		var is_so: bool = rig.get(state)
		if is_so:
			return true
	for event: EventInstance in (rig.get("_events") as EventManager).instances():
		if event.is_warning_by_his_raised_hand_alone():
			return true
	var waits: bool = rig.get("_waiting")
	var waited: float = rig.get("_wait_elapsed")
	var tries: bool = rig.get("_unsticking")
	var anchor: Vector2 = rig.get("_unstick_anchor")
	var looked: float = rig.get("_replan_elapsed")
	# Two steps of the clock, since a place passed runs it a second time in the same step.
	return waits and waited + delta >= RouteRig._STUCK_WAIT_SECONDS \
			or tries and here.distance_to(anchor) >= RouteRig._UNSTICK_CLEAR_DISTANCE \
			or looked + 3.0 * delta >= RouteRig._REPLAN_INTERVAL


static func after(rig: RouteRig) -> void:
	var her := rig.get("_player") as Stroller
	say_new("held", "held", [place(her.input_she_moves_by()), flag(Input.is_action_pressed("run"))])
	var way := PackedStringArray()
	for point: Vector2 in rig.get("_waypoints") as Array[Vector2]:
		way.append(place(point))
	# A place passed is taken off the front, which the next line of the way would only say again.
	var said := " ".join(way)
	var was: String = _known.get("way", "")
	_known["way"] = said
	if said != was and not (said != "" and was.ends_with(" " + said)):
		say("way", [said])
	elif said != was:
		say("passed", [way.size()])
	if rig.get("_done") as bool:
		say_new("done", "done", [])
	elif asks_every > 0 and steps % asks_every == 1:
		_questions.ask(rig)


static func _the_ground(rig: RouteRig) -> void:
	var map := rig.get("_map") as CityMap
	say_new("shut", "shut", [cells(map.closed_tile_set().keys()), cells((map.get("_fenced_tiles") as Dictionary).keys()),
			cells(map.soft_sealed_tiles().keys())])
	var arcs := JSON.stringify((rig.get("_run") as RunState).attempt_spend().block_arcs().snapshot())
	say_new("calm", "calm", [arcs, cells(map.calm_blocks_now())])
	say_new("bodies", "bodies", [cells(map.obstructed_tiles().keys())])


static func _the_plans(rig: RouteRig) -> void:
	var file := DawnFile.new()
	var catalogue := (rig.get("_events") as EventManager).world.rows()
	var order := PackedStringArray()
	for plan in (rig.get("_events") as EventManager).plans():
		var id := id_of(plan)
		order.append(str(id))
		if _known.get("laid %d" % id, -1) != plan.line_version():
			_known["laid %d" % id] = plan.line_version()
			var rows := RowForm.new(catalogue)
			var row := "{%s}" % ",".join(rows.written(file, plan, _day))
			if not rows.fault().is_empty():
				row = " ".join(_made(plan.get("_declared") as EventDef))
			say("plan", [id, row, place(plan.placed_at()), place(plan.faces()), flag(plan.is_door()),
					flag(plan.gate() != null), flag(plan.is_in_the_wall())])
		var is_in := plan.is_in_the_world()
		say_new("today %d" % id, "today", [id, flag(is_in), flag(plan.is_spent()), flag(is_in and plan.its_event_is_gone()),
				place(plan.where_it_stands_now()) if is_in else "-", place(plan.faces_now()) if is_in else "-"])
	say_new("plans", "plans", [" ".join(order)])


static func _the_events(rig: RouteRig) -> void:
	var order := PackedStringArray()
	var events := rig.get("_events") as EventManager
	for event: EventInstance in events.instances():
		var id := id_of(event)
		order.append(str(id))
		if not _known.has("row %d" % id):
			_known["row %d" % id] = ""
			_the_row(events, event, id)
		var stance := event.stance()
		var laid := "-" if stance == null else "%s %s %s %s" % [place(stance.get("_center") as Vector2),
				flag(stance.get("_vertical") as bool), flag(stance.get("_side_on") as bool),
				place(stance.get("_facing") as Vector2)]
		var is_known := not event.is_gone()
		say_new("event %d" % id, "event", [id, 7 if event.is_gone() else 6 if event.is_on_its_way_out() else 2,
				place(event.global_position), place(event.facing_now()), flag(event.is_solid()),
				flag(is_known and event.is_warning_by_his_raised_hand_alone()), flag(event.has_given_up()), laid])
	say_new("events", "events", [" ".join(order)])


## What a live event is: the plan it came of; or its row as it stands on its street, `wide` for one put down as the
## catalogue has it, as long as the longest vehicle it may be; or, for one the catalogue makes on the side, its name and
## how far it is heard and shuts the ground.
static func _the_row(events: EventManager, event: EventInstance, id: int) -> void:
	for plan in events.plans():
		var standing: Object = plan.get("_standing")
		if plan.is_in_the_world() and standing.get("_of") == event:
			say("row", [id, "of", id_of(plan)])
			return
	var def := event.get("_def") as EventDef
	var rows := RowForm.new(events.world.rows())
	var row := rows.written(DawnFile.new(), EventPlan.new(def, event.global_position), _day)
	if rows.fault().is_empty():
		var is_fitted := def.on_the_street_at(event.global_position) == def
		say("row", [id, "as" if is_fitted else "wide", "{%s}" % ",".join(row), place(event.global_position)])
	else:
		say("row", [id, "made"] + _made(def))


## A row the catalogue makes on the side: its name and how far it is heard and shuts the ground.
static func _made(def: EventDef) -> Array:
	return [def.id(), num(def.heard_within()), num(def.catch_shuts_within())]


static func _the_touch(rig: RouteRig, her: Stroller) -> void:
	var met := PackedStringArray()
	for i in her.get_slide_collision_count():
		var hit := her.get_slide_collision(i)
		var body := rig.call("_event_owning", hit.get_collider()) as EventInstance
		met.append("%s %s %s" % [str(id_of(body)) if body != null else "-", place(hit.get_position()),
				place(hit.get_normal())])
	say_new("touch", "touch", [";".join(met)])


static func _the_tasks(rig: RouteRig) -> void:
	var resistance := rig.get("_resistance") as ResistanceDirector
	if resistance == null:
		return
	var step := resistance.current_step()
	var offer := "-" if step == null else "%d %s %s %s" % [step.index, flag(step.is_pickup), flag(step.is_one_place),
			step.task_event_id if step.task_event_id != "" else "-"]
	var done := PackedStringArray()
	for index in (rig.get("_run") as RunState).resistance().completed_steps():
		done.append(str(index))
	say_new("tasks", "tasks", [offer, place(resistance.contact_position()), " ".join(done)])
