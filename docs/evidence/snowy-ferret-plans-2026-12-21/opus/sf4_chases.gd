extends RefCounted
## snowy-ferret, Opus probe 4: one chase run sideways and up the screen: seconds from his notice to his catch when she
## stands, walks at him and walks away, and to his giving up when she runs, under today, the speeds alone, the rule.
const STEP := 1.0 / 60.0
const ROWS := ["charging_dog", "alley_robbery", "robber_giving_chase", "policeman_giving_chase"]
const MODES := {"today": Vector2(1.0, 1.0), "speeds alone": Vector2(0.643, 1.0), "one rule": Vector2(0.643, 0.643)}

func run(t: TestRunner) -> void:
	for id: String in ROWS:
		var def := Shipped.rows().by_id(id)
		if def == null:
			print("SF4 no row ", id)
			continue
		for mode: String in MODES:
			var m: Vector2 = MODES[mode]
			UnshortenedGround.use(m.x, m.y)
			var line := "SF4 %-23s %-13s" % [id, mode]
			for vertical: bool in [false, true]:
				line += " | up:    " if vertical else " | across:"
				for pace: float in [0.0, -Tuning.WALK_SPEED, Tuning.WALK_SPEED, Tuning.RUN_SPEED]:
					line += " " + _chase(def, pace, vertical)
			print(line, "   (she stands, walks at him, walks off, runs)")
	UnshortenedGround.use(1.0, 1.0)
	t.check(true, "ran")

func _chase(def: EventDef, pace: float, vertical: bool) -> String:
	var where := WhereSheIs.nowhere()
	var e := EventInstance.new()
	var along := Vector2.DOWN if vertical else Vector2.RIGHT
	e.setup(def, Vector2.ZERO, PackedVector2Array(), along,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	var from := def.notice_within() - 10.0 if def.notice_within() > 0.0 else 180.0
	# The same place on the ground where reaches are measured there, the same px where they are plain.
	var her := along * from * (UnshortenedGround.reach_share if vertical else 1.0)
	var clock := 0.0
	var end := "none"
	while clock < 40.0:
		her += along * pace * UnshortenedGround.along(vertical, 1.0) * STEP
		where.tell(her, Vector2.INF, null, pace > Tuning.WALK_SPEED)
		e.step(STEP)
		clock += STEP
		if e.is_lethal_at(her) or e._composed.pursuit().is_at_her():
			end = "caught %.2f" % clock
			break
		if e.has_given_up():
			end = "gave up %.2f" % clock
			break
		if e.is_gone():
			end = "gone %.2f" % clock
			break
	e.free()
	return "%-13s" % end
