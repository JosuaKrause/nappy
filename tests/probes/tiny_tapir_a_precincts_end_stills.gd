extends RefCounted
## Evidence probe for tiny-tapir: the real game booted on a day, her standing at the end of a precinct, the day's crowd
## started round it, the events hidden, and a picture of the precinct's end every `GAP` seconds, `frame-<n>.png` in the
## folder `STILLS_OUT` names, with a `STILL` line saying how many walkers stand on a road tile in it. The same probe on
## two checkouts shows the same ground at the same seconds.
##
## Not a suite: it draws rather than asserts, and wants a window, so it runs by name under a display:
##
##     STILLS_OUT=/tmp/out godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/tiny_tapir_a_precincts_end_stills.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const _SCRATCH_SAVE := "user://tiny_tapir_a_precincts_end_stills.json"
const SEED := 7132
const DAY := 2
const CROP := Vector2i(900, 700)
const GAP := 1.5
const FRAMES := 16
const SETTLE := 4.0
const TICKS_PER_SECOND := 60

func run(t: TestRunner) -> void:
	var out := OS.get_environment("STILLS_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED), "--day", str(DAY), "--invincible"])
	var main := booted.main
	for layer: Node in main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var city := Boot.city(main)
	var map := city.map()
	var at := _an_end(map)
	# She stands on the far sidewalk of that junction, out of the way of whoever comes out of the precinct on the other side.
	Boot.player(main).reset_at(at, Vector2.DOWN)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	RunCity.crowd(city).start_day(DAY, rng, at)
	RunCity.crowd(city).set_gates(city.streets().region_plan().gate_states())
	print("STILL precincts %s, their end at %s" % [map.precinct_stretches(), at])
	var taken := 0
	for tick in roundi((SETTLE + GAP * FRAMES) * TICKS_PER_SECOND):
		await t.get_tree().physics_frame
		if float(tick) / TICKS_PER_SECOND < SETTLE + GAP * taken or taken >= FRAMES:
			continue
		for event in RunCity.events(city).instances():
			event.visible = false
		await DrawnFrame.wait(t.get_tree())
		var transform := t.get_viewport().get_canvas_transform()
		var frame := Rect2i(Vector2i(transform * at) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, t.get_viewport().get_visible_rect().size))
		t.get_viewport().get_texture().get_image().get_region(frame).save_png("%s/frame-%d.png" % [out, taken])
		var on_the_road := 0
		for walker: Node in main.find_children("*", "CrowdAgent", true, false):
			var agent := walker as CrowdAgent
			on_the_road += int(not agent.is_car() and frame.has_point(Vector2i(transform * agent.position))
					and map.tile_type_at_world(agent.position) == GameEnums.TileType.ROAD)
		print("STILL frame-%d at %.1fs: %d walkers on the road" % [taken, float(tick) / TICKS_PER_SECOND, on_the_road])
		taken += 1
	booted.free_all()
	seat.end()
	t.check(taken == FRAMES, "every still was taken (%d)" % taken)

## The far sidewalk of the junction past a precinct's last block, or before its first where the street does not go on:
## the end of the first precinct that has one with a road beyond.
func _an_end(map: CityMap) -> Vector2:
	for span in map.precinct_stretches():
		var vertical := span.x == 1
		var street := map.lattice().streets(vertical)
		var crossing := map.lattice().cross_streets(vertical)
		for junction: int in [span.w + 1, span.z]:
			var beyond := crossing.end_of(junction) + 2 if junction > span.z else crossing.start_of(junction) - 3
			var over := street.start_of(span.y) + street.road_start()
			var tile := Vector2i(over, beyond) if vertical else Vector2i(beyond, over)
			if map.in_bounds(tile) and map.tile_at(tile) == GameEnums.TileType.ROAD:
				var along := crossing.end_px(junction) - 24.0 if junction > span.z else crossing.start_px(junction) + 24.0
				var side := street.start_px(span.y) + street.px_of(0) + 24.0
				return Vector2(side, along) if vertical else Vector2(along, side)
	return Vector2.INF
