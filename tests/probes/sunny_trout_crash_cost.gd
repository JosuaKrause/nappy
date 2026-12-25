extends RefCounted
## What two car crashes cost a tick and a frame, in view and out of it. Not a suite: it prints. It names only what main had with the
## drawn crash too, so the same file measures a checkout of either; run the two in turn, one at a time, in a window.
##
## Two stand on an empty ground, one on a street running across and one on a street running up, drawn from the real pages. For
## `ROUNDS` (5) rounds of 600 frames: the time of one tick's step and of one frame's look at both, the middle and the mean of all
## frames, of what lays the pictures again that have changed likewise, and what drawing the picture takes the processor and the
## card (`RenderingServer.viewport_get_measured_render_time_*`), in microseconds, the middle of all frames; then the same with both
## far out of view, and with none. How many nodes were drawn again a second of the game's time is said too.
##
##     godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/sunny_trout_crash_cost.gd

const EastWestStreet := preload("res://tests/east_west_street.gd")
const FRAMES := 600
const STEP := 1.0 / 60.0
const FAR_OFF := Vector2(6000.0, 0.0)

var _redrawn := 0

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	for group in AtlasTable.baked().groups():
		if group in [&"events", &"shadows", &"car_crash"]:
			atlas.acquire(group)
	var viewport := t.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var rounds := maxi(1, int(OS.get_environment("ROUNDS"))) if OS.has_environment("ROUNDS") else 5
	for case: String in ["in view", "out of view", "none"]:
		var world := WorldContext.new()
		t.add_child(world)
		var both: Array[EventInstance] = []
		for vertical: bool in [false, true]:
			if case == "none":
				break
			var event := EventInstance.new()
			event.setup(Shipped.rows().by_id("car_accident"), Vector2(900.0 if vertical else 350.0, 360.0)
					+ (FAR_OFF if case == "out of view" else Vector2.ZERO), PackedVector2Array(),
					Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()) \
					.on(EastWestStreet.new() if vertical else WorldMap.open_ground()).drawn_in(world).drawn_from(atlas).shown_by(DrawnView.on(world)))
			world.add_entity(event)
			event.set_process(false)
			both.append(event)
		await t.get_tree().process_frame
		_redrawn = 0
		for node: CanvasItem in world.find_children("*", "CanvasItem", true, false):
			node.draw.connect(func() -> void: _redrawn += 1)
		var step: Array[float] = []
		var look: Array[float] = []
		var cpu: Array[float] = []
		var card: Array[float] = []
		var laid: Array[float] = []
		for frame in rounds * FRAMES:
			await t.get_tree().process_frame
			var began := Time.get_ticks_usec()
			for event in both:
				event.step(STEP)
			step.append(float(Time.get_ticks_usec() - began))
			began = Time.get_ticks_usec()
			for event in both:
				event._process(STEP)
			look.append(float(Time.get_ticks_usec() - began))
			# What was asked to be drawn again is, between here and the picture.
			began = Time.get_ticks_usec()
			await RenderingServer.frame_pre_draw
			laid.append(float(Time.get_ticks_usec() - began))
			cpu.append(1000.0 * RenderingServer.viewport_get_measured_render_time_cpu(viewport))
			card.append(1000.0 * RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		print("COST two %s: step %.1f (mean %.1f), look %.1f (mean %.1f), laid again %.1f (mean %.1f), drawing %.1f on the processor and %.1f on the card, %.1f nodes drawn again a second" % [
				case, _middle(step), _mean(step), _middle(look), _mean(look), _middle(laid), _mean(laid), _middle(cpu), _middle(card),
				_redrawn / (rounds * FRAMES * STEP)])
		for event in both:
			event.get_parent().remove_child(event)
			event.free()
		world.free()
	t.check(true, "ran")

static func _middle(of: Array[float]) -> float:
	of.sort()
	return of[of.size() / 2]

static func _mean(of: Array[float]) -> float:
	var sum := 0.0
	for one in of:
		sum += one
	return sum / of.size()
