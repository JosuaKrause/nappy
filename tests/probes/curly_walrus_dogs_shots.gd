extends "res://tests/probes/curly_walrus_two_men_shots.gd"
## Evidence probe for curly-walrus, the dogs and the man who walks one in the game: the real game booted on a day with its
## crowd and its cars, the day's other events taken off, and each of them put down by the game itself on a sidewalk of an
## ordinary street with no street tree in view, she beside him.
##
## Not a suite: it draws rather than asserts. `MEN` names the scenes (`dog_walker`, `loose_dog`, `waits`, `comes` and `held`, the
## dog sent at her across a street dug up from side to side, staged with the crowd taken off since nobody drives through it), a
## picture every 50 ms of the game, `WAY` is `-1` for the other way
## along the street, `FOLLOW` cuts each picture round the dog, and without it
## each is the whole screen, and the rest is as in the file this one extends. The log's `AT` lines say where in each picture the dog, or the man, stands.
##
##     SHOTS=<folder> CLIP=4 MEN=dog_walker,loose_dog,waits,comes PLACES=upper,left godot --path . --resolution 1280x720 \
##             --fixed-fps 60 res://tests/tests.tscn -- probes/curly_walrus_dogs_shots.gd

## How far he walks and the dog runs, in px.
const WALKS := 260.0
const RUNS := 560.0
## From how far she walks up to the dog that waits, until it notices her.
const COMES_FROM := 215.0
## How many drawn frames after it sets off she runs from it, a third of a second, as somebody who sees it come.
const HER_ANSWER := 20
## How far she runs from it at the most.
const HER_ESCAPE := 900.0
## Where she stands before the street that is dug up and where the dog is put down beyond it, in px from the works. She is
## turned away, as one walking off, so that neither her stroller nor the dog's head is drawn into the works where it stops.
const SHE_FROM_WORKS := 80.0
const DOG_FROM_WORKS := 180.0
## How far past the middle of the block the works stand, so that the ground they shut reaches a tile further than their
## picture and the dog is held with its head in the open, not under their boards.
const WORKS_PAST := 16.0

## Overrides curly_walrus_two_men_shots._man.
func _man(t: TestRunner, events: EventManager, id: String, place: String) -> void:
	var map := _city.map()
	var vertical := place in ["left", "right"]
	var way := -1.0 if OS.get_environment("WAY") == "-1" else 1.0
	var junction := _bare_junction()
	var streets := map.lattice().streets(vertical)
	var crossing := map.lattice().cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var along := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var lane := 0 if place in ["upper", "left"] else streets.width() - 1
	var her_lane := 1 if lane == 0 else lane - 1
	var line := streets.start_px(corridor) + (streets.px_of(lane) + streets.px_of(lane + 1)) * 0.5
	var her_line := streets.start_px(corridor) + (streets.px_of(her_lane) + streets.px_of(her_lane + 1)) * 0.5
	var ahead := _at(vertical, way, 0.0)
	var middle := _at(vertical, along, line)
	var hers := _at(vertical, along, her_line)
	await _stand_her(t, hers, -ahead)
	var kept: Array[EventInstance] = []
	_clear(events, kept)
	var row := Shipped.rows().by_id(id)
	var at := middle
	var path := PackedVector2Array()
	match id:
		"dog_walker":
			at = middle - ahead * WALKS * 0.5
			path = PackedVector2Array([at, middle + ahead * WALKS])
		"loose_dog":
			at = middle - ahead * RUNS * 0.5
			path = PackedVector2Array([at, middle + ahead * RUNS])
		"waits":
			row = Shipped.rows().by_id("charging_dog").for_day(5)
			at = middle - ahead * 40.0
			hers = middle + ahead * (COMES_FROM - 40.0)
			await _stand_her(t, hers, -ahead)
		"comes":
			row = Shipped.rows().lesson_of(Shipped.rows().by_id("charging_dog"))
			at = middle - ahead * RUNS * 0.6
			hers = middle + ahead * 60.0
			await _stand_her(t, hers, -ahead)
		"held":
			row = Shipped.rows().by_id("charging_dog")
			at = hers + ahead * DOG_FROM_WORKS
			hers -= ahead * SHE_FROM_WORKS
			await _stand_her(t, hers, -ahead)
			_crowd.clear()
			# The street dug up from side to side: the works that fill a sidewalk, one beside the other across all of it.
			for tile in range(0, streets.width() - 1, 2):
				var across := streets.start_px(corridor) + (streets.px_of(tile) + streets.px_of(tile + 2)) * 0.5
				var works := _at(vertical, along + way * WORKS_PAST, across)
				kept.append(events.spawn_extra(Shipped.rows().by_id("construction"), works))
	var thing := events.spawn_extra(row, at, path)
	kept.append(thing)
	await _pass(t, 2)
	print("SHOT %s %s at %s, faces %s" % [id, place, thing.global_position, thing.facing_now()])
	var it_ran := 0
	var pictures := maxi(1, int(float(OS.get_environment("CLIP")) * 60.0 / TICKS_A_PICTURE))
	for n in pictures:
		for tick in TICKS_A_PICTURE:
			if id == "waits" and is_instance_valid(thing):
				var toward := "move_down" if vertical else "move_right"
				var back := "move_up" if vertical else "move_left"
				if way < 0.0:
					var other := toward
					toward = back
					back = other
				var comes := thing.is_waiting() and thing.clock() > 1.0
				var comes_at_her := not thing.is_waiting() and not thing.is_telegraphing() and not thing.is_on_its_way_out()
				it_ran += 1 if comes_at_her else 0
				var runs := comes_at_her and it_ran > HER_ANSWER and _her.global_position.distance_to(hers) < HER_ESCAPE
				_her.set_physics_process(comes or runs)
				_hold(back, comes)
				_hold(toward, runs)
				_hold("run", runs)
			# A drawn frame, so that three at `--fixed-fps 60` are 50 ms of the game, the clip's own pace.
			await t.get_tree().process_frame
		if is_instance_valid(thing):
			_clear(events, kept)
		for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
			(bubble as CanvasItem).visible = false
		await RenderingServer.frame_post_draw
		if not is_instance_valid(thing):
			print("SHOT %s gone at picture %d" % [id, n])
			break
		var on_the_screen := Vector2i((t.get_viewport().get_canvas_transform() * thing.global_position).round())
		var cut := Rect2i(Vector2i.ZERO, Vector2i(t.get_viewport().get_visible_rect().size))
		if OS.get_environment("FOLLOW") != "":
			cut = Rect2i(CUT.position + on_the_screen, CUT.size)
		print("AT %s-%s %d %d %d" % [id, place, n, on_the_screen.x - cut.position.x, on_the_screen.y - cut.position.y])
		var whole := t.get_viewport().get_texture().get_image()
		var picture := Image.create_empty(cut.size.x, cut.size.y, false, whole.get_format())
		picture.blit_rect(whole, cut, Vector2i.ZERO)
		picture.save_png("%s/%s-%s-%04d.png" % [OS.get_environment("SHOTS"), id, place, n])
		if OS.get_environment("TELL") != "":
			print("TELL %d at %s she %s faces %s clock %.2f from her %.0f %s%s%s" % [n, thing.global_position.round(),
					_her.global_position.round(), thing.facing_now(), thing.clock(), thing.global_position.distance_to(_her.global_position),
					"waits " if thing.is_waiting() else "", "warns " if thing.is_telegraphing() else "",
					"leaves" if thing.is_on_its_way_out() else ""])
	for left: EventInstance in kept:
		if is_instance_valid(left):
			events.retire(left)
	for action: String in ["move_left", "move_right", "move_up", "move_down", "run"]:
		_hold(action, false)
	_her.set_physics_process(false)
	await _pass(t, 5)

func _hold(action: String, held: bool) -> void:
	if held and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not held and Input.is_action_pressed(action):
		Input.action_release(action)

## Takes off every event of the day but `kept`: the game sends her more as she stands.
func _clear(events: EventManager, kept: Array[EventInstance]) -> void:
	for other: EventInstance in events.instances().duplicate():
		if not kept.has(other):
			events.retire(other)
