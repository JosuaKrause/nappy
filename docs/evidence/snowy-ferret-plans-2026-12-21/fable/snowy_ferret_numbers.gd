extends RefCounted
## snowy-ferret, the Fable planner's probe 1: **what the speed rule does to the numbers that mix a length with a
## time**, asked of the game's own formulas (`Tuning`, `StreetLattice`, the catalogue) on the new streets.
## "ground" is a length before the camera shortens it (`UnshortenedGround`): a seen length running up the screen
## divided by 0.643. Not a suite; run by name in a scratch checkout:
##
##     tools/test.sh probes/snowy_ferret_numbers.gd

const K := UnshortenedGround.UP_THE_SCREEN

## A stand-in for the object the plan hands around, to time a method call on it against plain arithmetic.
class Ground:
	extends RefCounted
	var _share := 0.643
	func length(seen: Vector2) -> float:
		return Vector2(seen.x, seen.y / _share).length()

func run(t: TestRunner) -> void:
	var lattice := StreetLattice.of_the_game()
	var up := lattice.up()
	var across := lattice.across()
	var walk := Tuning.WALK_SPEED
	print("\nN1 share %.3f. Walk as seen: across %.1f, up %.1f, 45 deg on the screen %.1f px/s; run %.1f / %.1f / %.1f"
			% [K, walk, walk * K, walk * _pace(Vector2(1, 1)), Tuning.RUN_SPEED, Tuning.RUN_SPEED * K,
			Tuning.RUN_SPEED * _pace(Vector2(1, 1))])
	print("N1 a press 45 deg on the screen heads %.1f deg on the ground; the ground's diagonal is seen at %.1f deg"
			% [rad_to_deg(atan(1.0 / K)), rad_to_deg(atan(K))])
	print("N1 the screen shows %.0f by %.0f px of ground (640 by 360 seen)" % [640.0, 360.0 / K])

	# Periods. `up.period_px()` is along x (streets running up are spaced along x); `across.period_px()` along y.
	var along_x := up.period_px()
	var along_y := across.period_px()
	print("\nN2 period along x %.0f px, along y %.0f px; block %d tiles" % [along_x, along_y, lattice.block()])
	print("N2 today's rule: %.2f s and %.2f s (mean %.2f)" % [along_x / walk, along_y / walk,
			(along_x + along_y) * 0.5 / walk])
	for share: float in [1.0, 0.8, K]:
		for deep: float in [320.0, 368.0, 416.0]:
			var y := across.width_px() + deep
			print("N2 speed share %.3f, blocks %.0f deep: across %.2f s, up %.2f s (mean %.2f s, %.2f of today's 4.87 s, %.2f of the flip's %.2f s); walked, a block and its street are %.0f by %.0f"
					% [share, deep, along_x / walk, y / (walk * share), (along_x / walk + y / (walk * share)) * 0.5,
					(along_x / walk + y / (walk * share)) * 0.5 / 4.87,
					(along_x / walk + y / (walk * share)) / ((along_x + along_y) / walk),
					(along_x + along_y) * 0.5 / walk, along_x, y / share])

	# The horn: she walks the road's width; a road of a street running across is crossed going up the screen.
	print("\nN3 road up %.0f px (crossed sideways), road across %.0f px (crossed up or down the screen)"
			% [up.road_px(), across.road_px()])
	print("N3 horn today: on the road up %.1f s (least fair %.2f), on the road across %.1f s (%.2f); watch %.0f px"
			% [Tuning.car_horn_time(up.road_px()), Tuning.required_horn_time(up.road_px()),
			Tuning.car_horn_time(across.road_px()), Tuning.required_horn_time(across.road_px()),
			Tuning.car_horn_watch(lattice.widest_road_px())])
	var across_ground := across.road_px() / K
	print("N3 horn under the rule: road up %.1f s (%.2f), road across %.1f s (%.2f): its width on the ground is %.0f px"
			% [Tuning.car_horn_time(up.road_px()), Tuning.required_horn_time(up.road_px()),
			Tuning.car_horn_time(across_ground), Tuning.required_horn_time(across_ground), across_ground])
	var longest := maxf(up.road_px(), across_ground)
	var watch := Tuning.car_horn_watch(longest)
	print("N3 the watch on the ground %.0f px: seen %.0f px along a street across, %.0f px along a street up (the screen's half is 320 and 180)"
			% [watch, watch, watch * K])
	print("N3 speeds alone, horn kept: crossing the road across takes %.2f s of the horn's %.1f s (margin %.2f, asked 2)"
			% [across.road_px() / (walk * K), Tuning.car_horn_time(across.road_px()),
			Tuning.car_horn_time(across.road_px()) / (across.road_px() / (walk * K))])

	# The lights: the main road runs up the screen.
	var apart := across.period_px()
	var box := across.width_px()
	print("\nN4 lights today: apart %.0f px, box %.0f px: cycle %.1f s, amber %.1f s, main green %.1f s, side green %.1f s; she waits at most %.1f s"
			% [apart, box, Tuning.signal_cycle_seconds(apart), Tuning.signal_amber_seconds(box),
			Tuning.signal_main_green_seconds(apart, box), Tuning.SIGNAL_SIDE_GREEN_SECONDS,
			Tuning.signal_cycle_seconds(apart) - Tuning.SIGNAL_SIDE_GREEN_SECONDS])
	for share: float in [0.8, K]:
		for deep: float in [320.0, 368.0, 416.0]:
			var apart_ground := (across.width_px() + deep) / share
			var box_ground := box / share
			var travel := Tuning.signal_travel_seconds(apart_ground)
			var amber := Tuning.signal_amber_seconds(box_ground)
			for wave: int in [3, 2]:
				var cycle := 2.0 * wave * travel
				var main_green := cycle - Tuning.SIGNAL_SIDE_GREEN_SECONDS - 2.0 * amber
				print("N4 speed share %.3f, blocks %.0f deep, wave of %d: apart %.0f, box %.0f as driven: cycle %.1f s, amber %.1f s, main green %.1f s (%.0f%%); she waits at most %.1f s"
						% [share, deep, wave, apart_ground, box_ground, cycle, amber, main_green, 100.0 * main_green / cycle,
						cycle - Tuning.SIGNAL_SIDE_GREEN_SECONDS])
	for deep: float in [368.0, 416.0]:
		var apart_flat := across.width_px() + deep
		print("N4 speed share 1, blocks %.0f deep, wave of 3: cycle %.1f s, she waits at most %.1f s"
				% [deep, Tuning.signal_cycle_seconds(apart_flat), Tuning.signal_cycle_seconds(apart_flat) - Tuning.SIGNAL_SIDE_GREEN_SECONDS])
	print("N4 a side street's car crosses the main road's box, %.0f px along x: amber %.1f s either way"
			% [up.width_px(), Tuning.signal_amber_seconds(up.width_px())])
	print("N4 crossing the main road on the side green: %.2f s of %.1f s, unchanged (she walks sideways)"
			% [up.road_px() / walk, Tuning.SIGNAL_SIDE_GREEN_SECONDS])

	# The telegraph contract: she walks out of a field that is seen `reach` of its depth up the screen, at `speed`
	# of her pace there, so the walk out takes `reach / speed` as long as the contract counts.
	var held := 0
	for def in CatalogueRows.every():
		if _is_held_to_the_walk_out(def):
			held += 1
	print("\nN5 the telegraph contract, rows held to the walk out of their field: %d" % held)
	for pair: Vector2 in [Vector2(K, 1.0), Vector2(0.8, 1.0), Vector2(K, 0.8), Vector2(0.9, 1.0), Vector2(K, K), Vector2(1.0, K)]:
		var longer := maxf(1.0, pair.y / pair.x)
		var short: Array[String] = []
		for def in CatalogueRows.every():
			if _is_held_to_the_walk_out(def) and def.warning_time() + 0.001 < def.minimum_telegraph() * longer:
				short.append("%s %.2f of %.2f" % [def.id(), def.warning_time(), def.minimum_telegraph() * longer])
		print("N5 speed share %.3f, reach share %.3f (the walk out up the screen takes %.2f as long): %d rows warn too briefly: %s"
				% [pair.x, pair.y, longer, short.size(), ", ".join(short)])

	# A reach a second of walking long.
	print("\nN6 AHEAD_LEAD_DISTANCE %.0f px is %.2f s of walking: seen %.0f px ahead of her across, %.0f px up; left in px it is %.2f s up"
			% [Tuning.AHEAD_LEAD_DISTANCE, Tuning.AHEAD_LEAD_DISTANCE / walk, Tuning.AHEAD_LEAD_DISTANCE,
			Tuning.AHEAD_LEAD_DISTANCE * K, Tuning.AHEAD_LEAD_DISTANCE / (walk * K)])
	print("N6 just out of sight: %.0f px to the side, %.0f px above or below; on the ground %.0f and %.0f; a thing at 130 px/s arrives in %.2f s and %.2f s (today %.2f and %.2f)"
			% [Tuning.VIEW_HALF_EXTENT.x, Tuning.VIEW_HALF_EXTENT.y, Tuning.VIEW_HALF_EXTENT.x,
			Tuning.VIEW_HALF_EXTENT.y / K, Tuning.VIEW_HALF_EXTENT.x / 130.0, Tuning.VIEW_HALF_EXTENT.y / K / 130.0,
			Tuning.VIEW_HALF_EXTENT.x / 130.0, Tuning.VIEW_HALF_EXTENT.y / 130.0])

	# What a call on a handed object costs beside plain arithmetic.
	var ground := Ground.new()
	var way := Vector2(37.0, -51.0)
	var sum := 0.0
	var rounds := 2_000_000
	var started := Time.get_ticks_usec()
	for i in rounds:
		sum += way.length()
	var plain := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for i in rounds:
		sum += UnshortenedGround.of_seen(way).length()
	var statics := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for i in rounds:
		sum += ground.length(way)
	var handed := Time.get_ticks_usec() - started
	print("\nN7 a length asked %d times: plain %.0f ns, the static %.0f ns, a handed object %.0f ns each"
			% [rounds, 1000.0 * plain / rounds, 1000.0 * statics / rounds, 1000.0 * handed / rounds])
	t.check(sum > 0.0, "ran")

## How far a mover heading `seen` on the screen is seen to go for each px of ground.
func _pace(seen: Vector2) -> float:
	var h := seen.normalized()
	return 1.0 / Vector2(h.x, h.y / K).length()

## Whether `def` is a row the contract holds to the time to walk out of its own field.
func _is_held_to_the_walk_out(def: EventDef) -> bool:
	if def.is_ambient() or def.warns_before_it_exists() or def.pursuit() != null:
		return false
	if not def.telegraphs_its_coming() and def.comes_down_her_line():
		return false
	return def.minimum_telegraph() > 0.0
