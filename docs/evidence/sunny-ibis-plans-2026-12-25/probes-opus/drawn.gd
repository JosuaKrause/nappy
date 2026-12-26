extends RefCounted
## Drawn cases: today's WayPastHer beside the shaped form, to the bit, and the shaped form told its own speed, by what the car
## would do. Ways straight, moved over in steps, and round arcs of 24 to 90 px either way; both kinds of brakes; with her stroller
## and without; standing, walking and running; one to three crosswalks. Throwaway.
func run(t: TestRunner) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var counts: Dictionary[String, int] = {}
	var took := PackedInt64Array([0, 0, 0])
	var of_arcs := PackedInt64Array([0, 0, 0, 0])
	for i in 40000:
		var name: StringName = [VehicleFootprint.CROWD_CAR, &"fire_truck", &"police_car", VehicleFootprint.EVENTS_VEHICLE_TURNING][rng.randi() % 4]
		var car := VehicleFootprint.of(name)
		var touch := VehicleTouch.new(car)
		var way := DrivenWay.new()
		var other := PtShaped.Way.new(car)
		other.begin()
		var up := rng.randf() < 0.5
		var heading := (Vector2.UP if up else Vector2.RIGHT) * (1.0 if rng.randf() < 0.5 else -1.0)
		var at := Vector2(1000.0, 1000.0) + Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-40.0, 40.0))
		var side := heading.orthogonal()
		var kind := rng.randi() % 4
		var has_arc := kind >= 2
		if rng.randf() < 0.2:
			way.turns_onto(up)
			other.turns_onto(up)
		if kind == 1:
			for step in 6:
				var from := at + heading * 16.0 * step + side * step
				way.goes_straight(from, heading, 16.0)
				other.goes_straight(from, heading, 16.0)
			at += heading * 96.0 + side * 6.0
		var length := rng.randf_range(0.0, 120.0) if has_arc else rng.randf_range(100.0, 420.0)
		way.goes_straight(at, heading, length)
		other.goes_straight(at, heading, length)
		if has_arc:
			at += heading * length
			var radius := rng.randf_range(24.0, 90.0)
			var turns := 1.0 if rng.randf() < 0.5 else -1.0
			var whole := PI if kind == 3 else PI * 0.5
			var middle := at + side * turns * radius
			if kind == 2:
				way.turns_onto(not up)
				other.turns_onto(not up)
			for step in ceili(whole * radius / DrivenWay.PLACES_EVERY):
				var angle := turns * step * DrivenWay.PLACES_EVERY / radius
				way.passes(middle + (at - middle).rotated(angle), heading.rotated(angle))
				other.passes(middle + (at - middle).rotated(angle), heading.rotated(angle))
			at = middle + (at - middle).rotated(turns * whole)
			heading = heading.rotated(turns * whole)
			way.goes_straight(at, heading, 200.0)
			other.goes_straight(at, heading, 200.0)
		var her_at := Vector2(1000.0, 1000.0) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 320.0)
		var faces := Vector2.from_angle(rng.randf() * TAU)
		var going: Vector2 = [Vector2.ZERO, faces * Tuning.WALK_SPEED, faces * Tuning.RUN_SPEED, Vector2.from_angle(rng.randf() * TAU) * 90.0][rng.randi() % 4]
		var has_pram := rng.randf() < 0.8
		var her := HerGround.new(her_at, her_at + faces * Tuning.PLAYER_BODY_RADIUS, Stroller.PRAM_BODY_RADIUS) if has_pram else HerGround.new(her_at)
		var hers := PtShaped.Her.new(her._at, her._pram_at, her._pram_radius, going)
		var near: Array[HerCrossing] = []
		var grounds: Array[Rect2] = []
		for _one in rng.randi_range(1, 3):
			var runs_up := rng.randf() < 0.5
			var size := Vector2(rng.randf_range(90.0, 130.0), rng.randf_range(32.0, 180.0))
			var from := her_at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 140.0) - size * 0.5
			var steps := rng.randf() < 0.3
			var one := HerCrossing.new(Rect2(from, size if runs_up else Vector2(size.y, size.x)), runs_up,
					[0.0, 0.0, rng.randf() * 0.8, INF][rng.randi() % 4], steps or rng.randf() < 0.2, steps)
			near.append(one)
			grounds.append(one.ground_with(her))
		var is_an_events := rng.randf() < 0.4
		var own := rng.randf_range(74.0, 300.0) if is_an_events else rng.randf_range(Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y)
		var brakes := WayPastHer.Brakes.new(Tuning.CAR_BRAKE, 90.0, 30.0)
		if is_an_events:
			brakes = WayPastHer.StandsAtOnce.new(own / 15.0, 90.0, 30.0) if rng.randf() < 0.5 else WayPastHer.StandsAtOnce.new(own / 15.0)
		var reach := rng.randf_range(20.0, 250.0)
		var w := Time.get_ticks_usec()
		var today := WayPastHer.of(way, touch, brakes, her, going, near)
		today.ask_to_set_off(way, touch, her, going, reach)
		var a := Time.get_ticks_usec()
		var shaped := PtShaped.of(other, brakes, hers, near, grounds)
		shaped.ask_to_set_off(other, hers, reach)
		var b := Time.get_ticks_usec()
		for piece in other._pieces:
			piece._touched = -1.0
		var c := Time.get_ticks_usec()
		var early := PtShaped.of(other, brakes, hers, near, grounds, own)
		early.ask_to_set_off(other, hers, reach)
		var d := Time.get_ticks_usec()
		if has_arc:
			of_arcs[0] += a - w
			of_arcs[1] += b - a
			of_arcs[2] += d - c
			of_arcs[3] += 1
		took[0] += a - w
		took[1] += b - a
		took[2] += d - c
		var what := ("an event's" if is_an_events else "the crowd's") + (", an arc" if has_arc else ", straight")
		var same := today.pace() == shaped.pace() and today.room() == shaped.room() and today.may_set_off() == shaped.may_set_off() \
				and today.holds_before_the_junction() == shaped.holds_before_the_junction()
		var key := what + (": same" if same else ": DIFFERS")
		counts[key] = counts.get(key, 0) + 1
		var as_good := minf(today.pace(), own) == minf(early.pace(), own) and today.room() == early.room() \
				and today.may_set_off() == early.may_set_off() and today.holds_before_the_junction() == early.holds_before_the_junction()
		key = what + (", its speed told: same" if as_good else ", its speed told: DIFFERS")
		counts[key] = counts.get(key, 0) + 1
		if not as_good and counts[key] < 6:
			print("DIFFERS ", [i, today.pace(), early.pace(), own, today.holds_before_the_junction(), early.holds_before_the_junction(), today.room(), early.room()])
		if today.pace() < own or today.room() < INF or today.holds_before_the_junction():
			counts[what + ", something"] = counts.get(what + ", something", 0) + 1
	for key in counts:
		print("DRAWN %s %d" % [key, counts[key]])
	print("DRAWN us each: today %.1f, shaped %.1f, its speed told %.1f" % [took[0] / 40000.0, took[1] / 40000.0, took[2] / 40000.0])
	print("DRAWN us each with an arc: today %.1f, shaped %.1f, its speed told %.1f" % [of_arcs[0] * 1.0 / of_arcs[3], of_arcs[1] * 1.0 / of_arcs[3], of_arcs[2] * 1.0 / of_arcs[3]])
	t.check(true, "ran")
