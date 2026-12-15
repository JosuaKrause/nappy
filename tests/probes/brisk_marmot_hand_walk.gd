extends RefCounted
## Measurement probe for the design brisk-marmot's "running when the hand goes up": the walking test of
## `tests/test_pursuer_on_foot.gd` (`_test_walking_into_the_van_mans_raised_hand_on_the_real_meter()`) at every
## 8 px of a block in both street orientations, with her reaction swept from 0 to 1.0 s in tenths of a second
## and her answer one of: running away from him when his hand goes up, running at him through the van's
## stop and then away (the case the least gap does not price), or doing nothing. Not a suite: it prints
## numbers rather than asserting, so it lives under `tests/probes/` and runs only by name:
##
##     tools/test.sh probes/brisk_marmot_hand_walk.gd      (prints HAND_WALK lines)
##
## **What a walk is.** The real escape van, whose man comes for her, is sent down the lane toward her from
## out of her view; she walks toward it at `Tuning.WALK_SPEED` (or runs at `Tuning.RUN_SPEED` for the
## running-at-him answer) through its arrival and stop and his raised-hand second; when the hand goes up she
## reacts after `reaction` seconds and turns into a run away from him under `Tuning.ACCELERATION`, a real
## `Baby` on a real `Stroller` stepped on real physics ticks and charged by the van's and the man's own fields.
## The badge's second is not played: the van starts in its lane with her at her place.
##
## **Printed.** Per orientation and answer: the walks, the stops, the walks she was caught in by reaction, the
## least gap seen, the closest he came inside his lunge, how many gave up, the peak meter and the running's
## rise on the meter; then the share of places where the van stopped ahead of her, past her and never
## (`brisk_marmot_van_stops.gd` prints the same share for the taking row); then HAND_WALK_BAR lines for the
## design's bars: never caught at a reaction of `PursuitSpec.PURSUIT_REACTION` or less, he never inside his
## lunge, he gives up, the running costs under 30 points.
##
## The walk is the suite's own, copied with the place a float of pixels: a probe never reads a suite's private
## members, and the suite's places are whole tiles.

const STEP_PX := 8.0
## The block between two junction boxes is tiles 34 to 41 of the drawn street.
const BLOCK_FIRST_TILE := 34
const BLOCK_TILES := 8
const REACTIONS: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
enum Answer { RUN_AWAY, RUN_AT_HIM, DO_NOTHING }

class StreetWorld extends WorldContext:
	var bodies: Array[EventInstance] = []

	## Overrides WorldContext.decay_multiplier.
	func decay_multiplier(_world_position: Vector2) -> float:
		return 1.0

	## Overrides WorldContext.excitement_sources_at.
	func excitement_sources_at(world_position: Vector2) -> Array:
		var sources: Array = []
		for body: EventInstance in bodies:
			if not is_instance_valid(body):
				continue
			var points := body.source().contribution_at(world_position)
			if points > 0.0:
				sources.append([body.source(), points])
		return sources

func run(t: TestRunner) -> void:
	var man_def := Shipped.rows().man_out_of(Shipped.rows().escape_van(), DaySpec.for_day(10))
	var lunge := man_def.standoff_reach()
	var gap_bar := man_def.gets_out_no_nearer_than()
	var bad := {"caught_in_time": 0, "inside_lunge": 0, "no_give_up": 0, "over_30": 0, "meter_full": 0}
	for vertical: bool in [true, false]:
		var name := "north-south" if vertical else "east-west"
		for answer: Answer in [Answer.RUN_AWAY, Answer.RUN_AT_HIM, Answer.DO_NOTHING]:
			var walks := 0
			var stops := 0
			var ahead := 0
			var behind := 0
			var caught := {}
			var least_gap := INF
			var closest := INF
			var closest_in_time := INF
			var gave_up := 0
			var gave_up_in_time := 0
			var stops_in_time := 0
			var peak := 0.0
			var rise := 0.0
			var reactions: Array[float] = REACTIONS
			if answer == Answer.DO_NOTHING:
				reactions = [0.0]
			for k in int(float(BLOCK_TILES) * Tuning.TILE_SIZE / STEP_PX):
				var along := float(BLOCK_FIRST_TILE) * Tuning.TILE_SIZE + float(k) * STEP_PX
				for reaction: float in reactions:
					var ran := await _street_walk(t, vertical, along, answer, reaction)
					walks += 1
					if not ran["stopped"]:
						continue
					stops += 1
					if ran["behind"]:
						behind += 1
					else:
						ahead += 1
					least_gap = minf(least_gap, float(ran["gap"]))
					closest = minf(closest, float(ran["closest"]))
					gave_up += 1 if ran["gave_up"] else 0
					if reaction <= PursuitSpec.PURSUIT_REACTION + 0.001:
						stops_in_time += 1
						closest_in_time = minf(closest_in_time, float(ran["closest"]))
						gave_up_in_time += 1 if ran["gave_up"] else 0
					peak = maxf(peak, float(ran["meter"]))
					rise = maxf(rise, float(ran["rise"]))
					if ran["caught"]:
						caught[reaction] = int(caught.get(reaction, 0)) + 1
						if answer == Answer.RUN_AWAY and reaction <= PursuitSpec.PURSUIT_REACTION + 0.001:
							bad["caught_in_time"] += 1
					if answer == Answer.RUN_AWAY:
						var in_time := reaction <= PursuitSpec.PURSUIT_REACTION + 0.001
						if in_time and float(ran["closest"]) <= lunge:
							bad["inside_lunge"] += 1
						if in_time and not ran["gave_up"]:
							bad["no_give_up"] += 1
						if float(ran["rise"]) >= 30.0:
							bad["over_30"] += 1
						if float(ran["meter"]) >= Tuning.METER_MAX:
							bad["meter_full"] += 1
			print("HAND_WALK %s street, %s: %d walks, %d stops (%d ahead of her, %d past her); caught by reaction %s; least gap %.0fpx (bar %.0f); closest %.0fpx (%.0fpx at a reaction of %.1fs or less; lunge %.0f); he gave up in %d of %d (%d of %d at %.1fs or less); meter peak %.1f, running rise %.1f at most"
					% [name, Answer.keys()[answer], walks, stops, ahead, behind, _sorted(caught), least_gap, gap_bar,
					closest, closest_in_time, PursuitSpec.PURSUIT_REACTION, lunge, gave_up, stops, gave_up_in_time,
					stops_in_time, PursuitSpec.PURSUIT_REACTION, peak, rise])
	print("HAND_WALK_BAR run away: caught at a reaction of %.1fs or less: %d (bar 0); closer than his lunge: %d (bar 0); he did not give up: %d (bar 0); running cost 30 or more: %d (bar 0); meter filled: %d (bar 0)"
			% [PursuitSpec.PURSUIT_REACTION, bad["caught_in_time"], bad["inside_lunge"], bad["no_give_up"],
			bad["over_30"], bad["meter_full"]])
	t.check(true, "the probe ran")

func _sorted(caught: Dictionary) -> String:
	var keys := caught.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: float in keys:
		parts.append("%.1fs:%d" % [key, caught[key]])
	return "none" if parts.is_empty() else ", ".join(parts)

## One walk, answered `{stopped, gap, caught, closest, gave_up, behind, meter, rise}`; see the suite's
## `_street_walk()`, of which this is a copy with `along` the place along the block in pixels.
func _street_walk(t: TestRunner, vertical: bool, along: float, answer: Answer, reaction: float) -> Dictionary:
	var map := _drawn_street(vertical)
	var van_row := Shipped.rows().escape_van()
	var man_def := Shipped.rows().man_out_of(van_row, DaySpec.for_day(10))
	var axis := Vector2.DOWN if vertical else Vector2.RIGHT
	var cross := Vector2.RIGHT if vertical else Vector2.DOWN
	var across := (float(Lattices.up().width() - Lattices.game().sidewalk()) + 0.5) * Tuning.TILE_SIZE
	var lane := CrowdLanes.lane_centre(Lattices.game().streets(vertical), 0, CrowdLanes.road_lane(Lattices.game().streets(vertical), 1.0))
	var path := PackedVector2Array([cross * lane + axis * (along - 420.0), cross * lane + axis * (along + 200.0)])
	var world := StreetWorld.new()
	t.add_child(world)
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	rig.set_physics_process(false)
	var baby := Baby.new()
	baby.name = "Baby"
	rig.add_child(baby)
	baby.set_world(world)
	var where := WhereSheIs.nowhere()
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(map) \
			.drawn_from(atlas).drawing_through(EventDrawer.new(atlas))
	var van := EventInstance.new()
	van.setup(van_row, path[0], path, axis, surroundings)
	t.add_child(van)
	van.set_process(false)
	van.lets_out_as(man_def)
	world.bodies.append(van)
	var view := VisibleView.new()
	var approach := Tuning.RUN_SPEED if answer == Answer.RUN_AT_HIM else Tuning.WALK_SPEED
	var state := {"her": cross * across + axis * along, "speed": -approach, "since_hand": 0.0, "man": null, "stopped": false, "gap": INF,
			"caught": false, "closest": INF, "gave_up": false, "behind": false, "meter": 0.0, "at_run": -1.0, "rise": 0.0}
	var each := func(_ticks: int) -> bool:
		var dt := Engine.time_scale / float(Engine.physics_ticks_per_second)
		var man: EventInstance = state["man"]
		var her: Vector2 = state["her"]
		var wanted := -approach
		if man != null and answer != Answer.DO_NOTHING and float(state["since_hand"]) >= reaction \
				and not man.is_on_its_way_out():
			var away := 1.0 if (her - man.global_position).dot(axis) >= 0.0 else -1.0
			wanted = away * Tuning.RUN_SPEED
		state["speed"] = move_toward(float(state["speed"]), wanted, Tuning.ACCELERATION * dt)
		her += axis * float(state["speed"]) * dt
		state["her"] = her
		rig.global_position = her
		rig.velocity = axis * float(state["speed"])
		view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		where.tell(her, Vector2.INF, view, absf(float(state["speed"])) > Tuning.WALK_SPEED)
		van.step(dt)
		if man == null and van.officers_owed() > 0:
			var places := van.where_its_officer_may_get_out(man_def, 0, 1)
			var at := places[0]
			man = EventInstance.new()
			man.setup(man_def, at, PackedVector2Array(), (her - at).normalized(), surroundings)
			t.add_child(man)
			man.set_process(false)
			van.let_out(man)
			world.bodies.append(man)
			state["man"] = man
			state["stopped"] = true
			var nearest := INF
			for feet: Vector2 in places:
				nearest = minf(nearest, feet.distance_to(her))
			state["gap"] = nearest
			state["behind"] = (at - her).dot(axis) > 0.0
		if man != null:
			man.step(dt)
			state["since_hand"] = float(state["since_hand"]) + dt
			state["closest"] = minf(float(state["closest"]), man.global_position.distance_to(her))
			if man.is_lethal_at(her):
				state["caught"] = true
			state["gave_up"] = man.has_given_up()
		if absf(float(state["speed"])) > Tuning.WALK_SPEED and float(state["at_run"]) < 0.0:
			state["at_run"] = baby.excitement_level()
		state["meter"] = maxf(float(state["meter"]), baby.excitement_level())
		if float(state["at_run"]) >= 0.0:
			state["rise"] = maxf(float(state["rise"]), baby.excitement_level() - float(state["at_run"]))
		var passed_by := man == null and (van.global_position - her).dot(axis) > 300.0
		return state["caught"] or (man != null and man.is_on_its_way_out()) or van.is_gone() or passed_by
	await PhysicsTicks.pass_ticks_faster(t, int(14.0 * 60.0), PhysicsTicks.FASTER, each)
	var result := {"stopped": state["stopped"], "gap": state["gap"], "caught": state["caught"],
			"closest": state["closest"], "gave_up": state["gave_up"], "behind": state["behind"], "meter": state["meter"],
			"rise": state["rise"]}
	rig.free()
	if state["man"] != null and is_instance_valid(state["man"]):
		(state["man"] as EventInstance).free()
	van.free()
	world.free()
	atlas.release(&"events")
	return result

func _drawn_street(vertical: bool) -> CityMap:
	var length := 84
	var size := Vector2i(Lattices.up().period(), length)
	var map := CityMap.new(Lattices.game(), size if vertical else Vector2i(size.y, size.x))
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	var bands: Array[Array] = [
		[0, Lattices.game().sidewalk(), GameEnums.TileType.SIDEWALK],
		[Lattices.game().sidewalk(), Lattices.up().width() - 2 * Lattices.game().sidewalk(), GameEnums.TileType.ROAD],
		[Lattices.up().width() - Lattices.game().sidewalk(), Lattices.game().sidewalk(), GameEnums.TileType.SIDEWALK]]
	for band in bands:
		var from: int = band[0]
		var wide: int = band[1]
		var kind: GameEnums.TileType = band[2]
		map.fill_rect(Rect2i(from, 0, wide, length) if vertical else Rect2i(0, from, length, wide), kind)
	return map
