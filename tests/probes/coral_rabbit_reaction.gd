extends "res://tests/probes/m207_warning_lead.gd"
## **Who still gets away when she answers late**: every pursuer, met walking into it or standing, and her answer
## made 0.3, 0.5, 0.8 and 1.0 s after the warning goes up, and the same after the thing first shows on the screen, with the
## quickness she changes her pace with (`Tuning.quickness()`), and for a pursuer that closes on her first, on the frame it
## lunges and after. A pursuer is answered by running away, the cyclist by
## walking aside. Run on two builds, the tables say what a change of her speeds does to a late answer: whether she
## is caught, how near it comes, how long she runs until it gives up and how far the baby's meter rises from the
## warning on (its field and her running, less what her walk and her run settle).
##
## What she sees is the camera's view, led and trailed as `Stroller` and the scene's camera do it (`Led`), the part of the
## lead that grows whole where she has been walking (`LeadGrowth`), and a sent
## thing is created just out of that view. `CAMERA=smoothing,ease` (per second) asks the same of another camera.
##
##     tools/test.sh probes/coral_rabbit_reaction.gd
##
## **`LAST=1` prints instead the last moment an answer still gets away**, for an answer every thirtieth of a second: how
## long after the warning, and after the thing first shows, she may still turn and run (or step aside).
##
##     LAST=1 tools/test.sh probes/coral_rabbit_reaction.gd

## The game's own physics tick, in seconds.
const TICK := 1.0 / 30.0
const REACTIONS: Array[float] = [0.3, 0.5, 0.8, 1.0]
const REACTIONS_TO_THE_LUNGE: Array[float] = [0.0, 0.1, 0.2, 0.3]

## What her answer is counted from: the warning going up, the thing first showing, or its lunge.
enum From { WARNING, SIGHT, LUNGE }

## Her camera over the probe's steps: the look-ahead eased toward the way she faces, the further reach up the screen
## eased once by itself first, the part that grows the longer she goes one way, and the smoothing chasing the
## place she stood a moment ago, as the drawn camera does (`TutorialWalkRig.FollowCamera`, 1.88 of the game's ticks).
class Led:
	const BEHIND_SECONDS := 1.88 / 30.0
	var _smoothing := Stroller.CAMERA_SMOOTHING
	var _ease := Stroller.CAMERA_LOOK_AHEAD_EASE
	var _offset := Vector2.ZERO
	var _up_reach := Vector2.ZERO
	var _growth := LeadGrowth.new(Tuning.CAMERA_LEAD_GROWS_ACROSS, Tuning.CAMERA_LEAD_GROWS_DOWN, Tuning.CAMERA_LEAD_GROWS_UP)
	var _smoothed := Vector2.ZERO
	var _stood: Array[Vector2] = []
	var _facing: Vector2

	## Settled as after a while of walking at `velocity`, or standing, facing `facing`.
	func _init(her: Vector2, velocity: Vector2, facing: Vector2) -> void:
		var asked := OS.get_environment("CAMERA").split(",", false)
		if asked.size() == 2:
			_smoothing = asked[0].to_float()
			_ease = asked[1].to_float()
		_facing = facing
		_smoothed = her - velocity * 20.0
		_up_reach = _reach_up()
		if velocity != Vector2.ZERO:
			_growth.step(velocity.normalized(), LeadGrowth.WHOLE_AFTER)
		_offset = _lead() + _up_reach + _growth.offset()
		_stood.append(_smoothed)
		while _stood.back() != her:
			var at: Vector2 = _stood.back()
			step(at.move_toward(her, velocity.length() * TICK), velocity)
			if velocity == Vector2.ZERO:
				break

	func _lead() -> Vector2:
		return Stroller.lead_for(_facing, 0.0)

	## The further reach up the screen that way of facing is owed.
	func _reach_up() -> Vector2:
		return Stroller.lead_for(_facing) - _lead()

	func step(her: Vector2, velocity: Vector2) -> void:
		if velocity.length() > 1.0:
			_facing = velocity.normalized()
		_up_reach = _up_reach.lerp(_reach_up(), 1.0 - exp(-_tick_rate(Stroller.CAMERA_UP_REACH_EASE) * TICK))
		_growth.step(velocity.normalized() if velocity.length() > Tuning.WALK_SPEED * Stroller.GOING_AT else Vector2.ZERO, TICK)
		_offset = _offset.lerp(_lead() + _up_reach + _growth.offset(), 1.0 - exp(-_tick_rate(_ease) * TICK))
		_stood.append(her)
		var behind := maxi(_stood.size() - 1 - roundi(BEHIND_SECONDS / TICK), 0)
		_smoothed = _smoothed.lerp(_stood[behind], 1.0 - exp(-_tick_rate(_smoothing) * TICK))

	## The rate that goes as far over a tick of the game as the game's own share of `rate` does.
	static func _tick_rate(rate: float) -> float:
		return -log(1.0 - rate / 30.0) * 30.0

	func centre() -> Vector2:
		return _smoothed + _offset

## Overrides M207Lead.run.
func run(t: TestRunner) -> void:
	for heading: Vector2 in [Vector2.UP, Vector2.RIGHT]:
		var steady := Led.new(Vector2.ZERO, heading * Tuning.WALK_SPEED, heading)
		print("REACT the camera leads her by %.1f px, walking %s" % [steady.centre().length(), _axis(heading)])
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

## The longest she may wait after `from` and still get away, in seconds, every shorter wait getting away too; under 0
## where none does.
static func _last_answer(encounter: Dictionary, walking: bool, from: From) -> float:
	for ticks in 90:
		if _late(encounter, ticks / 30.0, walking, from).begins_with("CAUGHT"):
			return (ticks - 1) / 30.0
	return INF

static func _print_one(encounter: Dictionary, def: EventDef, how: String) -> void:
	for walking: bool in [true, false]:
		if encounter.has("waits") and not walking:
			continue
		for from: From in [From.WARNING, From.SIGHT, From.LUNGE]:
			if from == From.SIGHT and (encounter.has("waits") or encounter.has("put_down")):
				continue
			if from == From.LUNGE and (not def.pursues() or encounter.has("waits") or encounter.has("put_down") \
					or def.starts_by(PursuitSpec.Start.ARRIVES_CHASING)):
				continue
			var asked := "%s, %s, %s" % [def.id(), how, "walking into it" if walking else "standing"]
			if not OS.get_environment("LAST").is_empty():
				if from != From.LUNGE:
					print("LAST %s, after %s | %.2f s" % [asked, ["the warning", "it shows"][from],
							_last_answer(encounter, walking, from)])
				continue
			var cells: Array[String] = []
			for reaction in REACTIONS_TO_THE_LUNGE if from == From.LUNGE else REACTIONS:
				cells.append("%.1f: %s" % [reaction, _late(encounter, reaction, walking, from)])
			print("REACT %s, answered after %s | %s" % [asked,
					["the warning", "it shows", "it lunges"][from], " | ".join(cells)])

## What becomes of her: `away` with the nearest it came, how long she ran and the meter's rise, or `CAUGHT` with when, in seconds from the warning.
static func _late(encounter: Dictionary, reaction: float, walking: bool, from: From) -> String:
	var def: EventDef = encounter["def"]
	var heading: Vector2 = encounter["heading"]
	var her := Vector2.ZERO
	var velocity := heading * Tuning.WALK_SPEED if walking else Vector2.ZERO
	var hears := WhereSheIs.nowhere()
	var made: Array[EventInstance] = []
	var warning: PendingWarning = null
	var warned_at := INF
	var camera := Led.new(her, velocity, heading)
	if encounter.has("waits") or encounter.has("put_down"):
		var instance := EventInstance.new()
		var off: float = float(encounter["waits"]) + 60.0 if encounter.has("waits") else float(encounter["put_down"])
		instance.setup(def, heading * off, PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(hears))
		made.append(instance)
		if encounter.has("put_down"):
			warned_at = 0.0
	else:
		var ahead: Callable = encounter["where"] if encounter.has("where") \
				else PendingWarning.kept_down_her_heading(null, def, heading, func() -> VisibleView: return null)
		# A siting asked with no view looks from the place it is handed: the camera's, along her heading.
		var where := func(at: Vector2) -> Vector2:
			return ahead.call(at + (camera.centre() - at).project(heading))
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
	var lunged_at := INF
	var ran := 0.0
	var meter := 0.0
	var rise := 0.0
	var clock := 0.0
	var closest := INF
	var says := "away"
	while clock < 45.0:
		var since: float = [warned_at, seen_at, lunged_at][from]
		if clock >= since + reaction:
			var target := -heading * (Tuning.WALK_SPEED if encounter.has("back") else Tuning.RUN_SPEED)
			if def.id() == "cyclist":
				target = Vector2(-heading.y, heading.x) * Tuning.WALK_SPEED
			velocity = velocity.move_toward(target, Tuning.quickness(velocity, target) * TICK)
		her += velocity * TICK
		camera.step(her, velocity)
		clock += TICK
		if made.is_empty():
			warning.tick(TICK, her)
			continue
		var it := made[0]
		hears.tell(her, Vector2.INF, null, velocity.length() > Tuning.WALK_SPEED * 1.05)
		it.step(TICK)
		if warned_at == INF and not it.is_waiting():
			warned_at = clock
		if seen_at == INF and VisibleView.around(camera.centre(), null).sees_any(Rect2(it.global_position + box.position, box.size)):
			seen_at = clock
		if lunged_at == INF and not it.is_waiting() and not it.is_telegraphing():
			lunged_at = clock
		var over := maxf(velocity.length() - Tuning.WALK_SPEED, 0.0) / (Tuning.RUN_SPEED - Tuning.WALK_SPEED)
		ran += TICK if over > 0.001 else 0.0
		meter += (it.source().contribution_at(her) + Baby.EXCITEMENT_FROM_RUNNING * over
				- (Baby.EXCITEMENT_DECAY_RUNNING if over > 0.001 else 0.0 if velocity.length() < 1.0
				else Tuning.EXCITEMENT_DECAY_WALKING)) * TICK
		rise = maxf(rise, meter)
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
	return says + (" %.0fpx, ran %.2f s, +%.1f" % [closest, ran, rise] if says == "away" else "")
