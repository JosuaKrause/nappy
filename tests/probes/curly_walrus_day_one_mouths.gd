extends RefCounted
## Evidence probe for the side streets off day 1's tutorial route, in the running game: the day is booted as the game
## boots it, the crowd is taken off, and she is put before the thing that shuts one of the sidewalks at each of their mouths.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to (`<seed>-<number>-<street>.png`),
## `SEED` the seed (1), `DAY` the day (1), and `ONLY_AHEAD=1` takes only the mouths straight on where the route turns.
##
##     SHOTS=<folder> SEED=1 godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_day_one_mouths.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	var number := maxi(1, int(OS.get_environment("SEED")))
	var day := maxi(1, int(OS.get_environment("DAY")))
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(number))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_day_one_mouths.json",
			["--seed", str(number), "--day", str(day), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var map := city.map()
	var her := Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	her.set_physics_process(false)
	var tutorial := TutorialWalks.on(map).route_for(DaySpec.for_day(day).tutorial_walk())
	var taken := 0
	for mouth in tutorial.side_street_mouths():
		var segment: StreetNetwork.Segment = mouth[0]
		var at_a := bool(mouth[1])
		if OS.get_environment("ONLY_AHEAD") == "1" and not _is_straight_on(tutorial, segment, at_a):
			continue
		var street := map.tile_rect_to_world(segment.tile_rect())
		var inward := (Vector2.RIGHT if segment.horizontal else Vector2.DOWN) * (1.0 if at_a else -1.0)
		var start := street.position if at_a else street.end
		var side := segment.section().sidewalk_middle_px(segment.section().curb_lanes()[1])
		var at := Vector2(start.x, street.position.y + side) if segment.horizontal else Vector2(street.position.x + side, start.y)
		her.reset_at(at - inward * 24.0, inward)
		await _pass(t, 90)
		RunCity.crowd(city).clear()
		await _pass(t, 10)
		await _save(t, "%d-%02d-%s" % [number, taken, "x".join([str(segment.key().x), str(segment.key().y), str(segment.key().z)])])
		var here: Array[String] = []
		for event: EventInstance in RunCity.events(city).instances():
			if street.grow(8.0).has_point(event.global_position):
				here.append("%s at %s" % [event.row_id(), event.global_position - street.position])
		print("MOUTH seed %d %s at_a %s: %s" % [number, segment.key(), at_a, ", ".join(here)])
		taken += 1
	booted.free_all()
	seat.end()
	t.check(taken > 0, "mouths were taken (%d)" % taken)

## Whether `segment` goes straight on where the route turns off at the junction it opens from.
func _is_straight_on(tutorial: TutorialRoute, segment: StreetNetwork.Segment, at_a: bool) -> bool:
	var junction := segment.a if at_a else segment.b
	var ahead := segment.other_end(junction) - junction
	var way := tutorial.junctions()
	var index := way.find(junction)
	return index > 0 and way[index] - way[index - 1] == ahead

func _save(t: TestRunner, named: String) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
		(bubble as CanvasItem).self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), named])

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
