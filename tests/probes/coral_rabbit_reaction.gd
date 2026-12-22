extends "res://tests/probes/m207_warning_lead.gd"
## **Who still gets away when she answers late**: every pursuer, met walking into it or standing, and her answer
## made 0.3, 0.5, 0.8 and 1.0 s after the warning goes up, and the same after the thing first shows on the screen, with the
## speed she can change at (`Tuning.ACCELERATION`). A pursuer is answered by running away, the cyclist by
## walking aside. Run on two builds, the tables say what a change of her speeds does to a late answer.
##
##     tools/test.sh probes/coral_rabbit_reaction.gd

const REACTIONS: Array[float] = [0.3, 0.5, 0.8, 1.0]

## Overrides M207Lead.run.
func run(t: TestRunner) -> void:
	print("REACT her walk %.1f, her run %.1f" % [Tuning.WALK_SPEED, Tuning.RUN_SPEED])
	for encounter in gold_encounters():
		_print_one(encounter, encounter["def"], encounter["how"])
	for encounter in encounters():
		var def: EventDef = encounter["def"]
		if def.id() == "cyclist":
			_print_one(encounter, def, encounter["how"])
	for def in _waiting():
		_print_one({"def": def, "heading": Vector2.UP, "waits": def.notice_within()}, def, "waits for her")
		_print_one({"def": def, "heading": Vector2.UP, "waits": def.notice_within(), "back": true}, def,
				"waits for her, she walks back")
	for from_van: String in ["abduction", "night_raid"]:
		var van := Shipped.rows().heated(Shipped.rows().by_id(from_van), Tuning.RESISTANCE_GOAL)
		var man := Shipped.rows().man_out_of(van, DaySpec.for_day(10))
		var gap := PursuitSpec.least_gap_beside_her(man.standoff_reach())
		_print_one({"def": man, "heading": Vector2.UP, "put_down": gap}, man, "out of %s, %.0fpx off" % [from_van, gap])
	t.check(true, "measured")

static func _waiting() -> Array[EventDef]:
	return [Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY + 1),
			Shipped.rows().by_id("alley_robbery"),
			Shipped.rows().heated(Shipped.rows().by_id("roadblock"), Tuning.RESISTANCE_GOAL)]

static func _print_one(encounter: Dictionary, def: EventDef, how: String) -> void:
	for walking: bool in [true, false]:
		if encounter.has("waits") and not walking:
			continue
		for from_sight: bool in [false, true]:
			if from_sight and (encounter.has("waits") or encounter.has("put_down")):
				continue
			var cells: Array[String] = []
			for reaction in REACTIONS:
				cells.append("%.1f: %s" % [reaction, _late(encounter, reaction, walking, from_sight)])
			print("REACT %s, %s, %s, answered after %s | %s" % [def.id(), how,
					"walking into it" if walking else "standing",
					"it shows" if from_sight else "the warning", " | ".join(cells)])

## What becomes of her: `away` with the nearest it came, or `CAUGHT` with when, in seconds from the warning.
static func _late(encounter: Dictionary, reaction: float, walking: bool, from_sight: bool) -> String:
	var def: EventDef = encounter["def"]
	var heading: Vector2 = encounter["heading"]
	var her := Vector2.ZERO
	var velocity := heading * Tuning.WALK_SPEED if walking else Vector2.ZERO
	var hears := WhereSheIs.nowhere()
	var made: Array[EventInstance] = []
	var warning: PendingWarning = null
	var warned_at := INF
	if encounter.has("waits") or encounter.has("put_down"):
		var instance := EventInstance.new()
		var off: float = float(encounter["waits"]) + 60.0 if encounter.has("waits") else float(encounter["put_down"])
		instance.setup(def, heading * off, PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(hears))
		made.append(instance)
		if encounter.has("put_down"):
			warned_at = 0.0
	else:
		var where: Callable = encounter["where"] if encounter.has("where") else func(at: Vector2) -> Vector2:
			return PendingWarning.along_her_heading(null, def, at, heading)
		var arrive := func(place: Vector2, at: Vector2) -> bool:
			var path: PackedVector2Array = (encounter["route"] as Callable).call(place, at) \
					if encounter.has("route") else PackedVector2Array()
			var created := EventInstance.new()
			created.setup(def, place, path, Vector2.RIGHT,
					EventSurroundings.new().reading(Shipped.rows()).hearing(hears))
			created.arrive_from_its_warning()
			if not def.pursues() or def.starts_by(PursuitSpec.Start.ARRIVES_CHASING):
				created.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
			made.append(created)
			return true
		warning = PendingWarning.new(def, where, arrive)
		if not warning.put_up(her):
			return "no badge"
		warned_at = 0.0
	var box := EventFootprints.footprint_of(def)
	var seen_at := INF
	var clock := 0.0
	var closest := INF
	var says := "away"
	while clock < 45.0:
		var since := seen_at if from_sight else warned_at
		if clock >= since + reaction:
			var target := -heading * (Tuning.WALK_SPEED if encounter.has("back") else Tuning.RUN_SPEED)
			if def.id() == "cyclist":
				target = Vector2(-heading.y, heading.x) * Tuning.WALK_SPEED
			velocity = velocity.move_toward(target, Tuning.ACCELERATION * STEP)
		her += velocity * STEP
		clock += STEP
		if made.is_empty():
			warning.tick(STEP, her)
			continue
		var it := made[0]
		hears.tell(her, Vector2.INF, null, velocity.length() > Tuning.WALK_SPEED * 1.05)
		it.step(STEP)
		if warned_at == INF and not it.is_waiting():
			warned_at = clock
		if seen_at == INF and VisibleView.around(her, null).sees_any(Rect2(it.global_position + box.position, box.size)):
			seen_at = clock
		closest = minf(closest, it.global_position.distance_to(her))
		if it.is_lethal_at(her) or it.has_stopped_her():
			says = "CAUGHT %.2f" % (clock - warned_at)
			break
		if it.is_gone() or it.is_on_its_way_out():
			break
		if warned_at < INF and it.is_waiting():
			says = "left alone"
			break
	for one in made:
		one.free()
	return says + (" %.0fpx" % closest if says == "away" else "")
