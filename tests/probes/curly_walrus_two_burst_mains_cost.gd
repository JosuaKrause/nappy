extends RefCounted
## What two burst water mains in view cost a tick and a frame. Not a suite: it prints. It names only what main has too, so the
## same file measures a checkout of main; run the two in turn, one at a time, in a window.
##
## Two stand on an empty ground, one on a street running across and one on a street running up, drawn from the real pages. For
## `ROUNDS` (5) rounds of 600 frames: the time of one tick's step and of one frame's look at both, and what drawing the picture takes the
## processor and the card (`RenderingServer.viewport_get_measured_render_time_*`), in microseconds, the middle of all frames; then
## the same with none.
##
##     godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/curly_walrus_two_burst_mains_cost.gd

const EastWestStreet := preload("res://tests/east_west_street.gd")
const FRAMES := 600
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	for group in AtlasTable.baked().groups():
		if group in [&"events", &"shadows"] or String(group).begins_with("burst_water_main"):
			atlas.acquire(group)
	var world := WorldContext.new()
	t.add_child(world)
	var viewport := t.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var both: Array[EventInstance] = []
	for vertical: bool in [false, true]:
		var event := EventInstance.new()
		event.setup(Shipped.rows().by_id("burst_water_main"), Vector2(900.0 if vertical else 350.0, 360.0), PackedVector2Array(),
				Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()) \
				.on(EastWestStreet.new() if vertical else WorldMap.open_ground()).drawn_in(world).drawn_from(atlas))
		world.add_entity(event)
		event.set_process(false)
		both.append(event)
	var rounds := maxi(1, int(OS.get_environment("ROUNDS"))) if OS.has_environment("ROUNDS") else 5
	for with_them: bool in [true, false]:
		var step: Array[float] = []
		var look: Array[float] = []
		var cpu: Array[float] = []
		var card: Array[float] = []
		for event in both:
			event.visible = with_them
		for frame in rounds * FRAMES:
			await t.get_tree().process_frame
			if with_them:
				var began := Time.get_ticks_usec()
				for event in both:
					event.step(STEP)
				step.append(float(Time.get_ticks_usec() - began))
				began = Time.get_ticks_usec()
				for event in both:
					event._process(STEP)
				look.append(float(Time.get_ticks_usec() - began))
			cpu.append(1000.0 * RenderingServer.viewport_get_measured_render_time_cpu(viewport))
			card.append(1000.0 * RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		print("COST with %s: step %.1f, look %.1f, drawing %.1f on the processor and %.1f on the card" % ["two" if with_them else "none",
				_middle(step), _middle(look), _middle(cpu), _middle(card)])
		for event in both:
			if with_them:
				event.get_parent().remove_child(event)
	for event in both:
		event.free()
	world.free()
	t.check(true, "ran")

static func _middle(of: Array[float]) -> float:
	if of.is_empty():
		return 0.0
	of.sort()
	return of[of.size() / 2]
