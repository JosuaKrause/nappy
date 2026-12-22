extends RefCounted
## snowy-ferret, Opus probe 1: what walking past a row costs along a street running across and along one running
## up, under today's plain px, the speeds alone, and the one rule for speeds and distances.
const STEP := 1.0 / 60.0
const ROWS := ["homeless_yeller", "dog_walker", "busker", "curfew_announce", "loudspeaker", "protest", "food_cart",
		"cyclist", "loose_dog", "fire_truck", "leaf_blower", "ice_cream_van"]
const MODES := {"today": Vector2(1.0, 1.0), "speeds alone": Vector2(0.643, 1.0), "one rule": Vector2(0.643, 0.643)}

func run(t: TestRunner) -> void:
	for id: String in ROWS:
		var def := Shipped.rows().by_id(id)
		if def == null:
			print("SF1 no row ", id)
			continue
		for mode: String in MODES:
			var m: Vector2 = MODES[mode]
			UnshortenedGround.use(m.x, m.y)
			var out: Array[Vector2] = []
			for vertical: bool in [false, true]:
				var far := 208.0 if vertical else 168.0
				for off: float in [20.0, far]:
					out.append(_pass(def, vertical, off))
			print("SF1 %-16s %-13s across: near %6.1f (%4.1f s) far %6.1f | up: near %6.1f (%4.1f s) far %6.1f"
					% [id, mode, out[0].x, out[0].y, out[1].x, out[2].x, out[2].y, out[3].x])
	print("SF1 the quarter turn: one ground offset, the rule on, across then up")
	UnshortenedGround.use(0.643, 0.643)
	for id: String in ROWS:
		var def := Shipped.rows().by_id(id)
		if def == null:
			continue
		var a := _pass(def, false, 40.0 * 0.643)
		var b := _pass(def, true, 40.0)
		print("SF1 turn %-16s %8.3f %8.3f  seconds %.3f %.3f" % [id, a.x, b.x, a.y, b.y])
	UnshortenedGround.use(1.0, 1.0)
	t.check(true, "ran")

## Net points and seconds inside the row's outer radius, walking at her pace past a real instance, eight beats' mean.
func _pass(def: EventDef, vertical: bool, off: float) -> Vector2:
	var total := Vector2.ZERO
	var span := def.pulses_every() if def.pulses_every() > 0.0 else 1.0
	for i in 8:
		total += _one(def, vertical, off, span * float(i) / 8.0)
	return total / 8.0

func _one(def: EventDef, vertical: bool, off: float, phase: float) -> Vector2:
	var along := Vector2.DOWN if vertical else Vector2.RIGHT
	var side := Vector2.LEFT if vertical else Vector2.DOWN
	var path := PackedVector2Array([-along * 6000.0, along * 6000.0])
	var e := EventInstance.new()
	e.setup(def, path[0], path)
	for i in int(ceil((def.telegraphs_for() + 0.05 + phase) / STEP)):
		e.step(STEP)
	var way := signf(e.facing_now().dot(along))
	if is_zero_approx(way):
		way = 1.0
	var ground := UnshortenedGround.along(vertical, 1.0)
	var her := e.position + along * way * 700.0 * ground + side * off
	var net := 0.0
	var inside := 0.0
	for i in int(1400.0 / Tuning.WALK_SPEED / STEP):
		e.step(STEP)
		her -= along * way * Tuning.WALK_SPEED * ground * STEP
		var got := e.source().contribution_at(her)
		if got > 0.0:
			net += (got - Tuning.EXCITEMENT_DECAY_WALKING) * STEP
			inside += STEP
	e.free()
	return Vector2(net, inside)
