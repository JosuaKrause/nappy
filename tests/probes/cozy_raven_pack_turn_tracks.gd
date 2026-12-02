extends RefCounted
## **Where each child of a pack is drawn, tick by tick, round a quarter and a half turn**: a real
## schoolchildren instance walked down the two routes `tests/test_event_views.gd`'s turn test walks,
## drawn through a recording drawer on every tick, its children's drawn feet printed in world space.
## One line per child per tick, `TR <turn> <tick> <kind> <x> <y>`, kind `a` or `b` for the two
## children's pictures, and `LD <turn> <tick> <x> <y>` for the leader's own place. What the plot in
## `docs/evidence/cozy-raven-schoolchildren-2026-12-02/` draws. Run with
## `tools/test.sh probes/cozy_raven_pack_turn_tracks.gd`.

const STEP := 1.0 / 60.0
const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

func run(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("schoolchildren")
	var a_pictures: Array[String] = []
	for family: Dictionary in [EventPictures.SCHOOLCHILD_A_BY_VIEW, EventPictures.SCHOOLCHILD_A_BY_VIEW_B]:
		for picture: String in family.values():
			a_pictures.append(picture)
	var b_pictures: Array[String] = []
	for family: Dictionary in [EventPictures.SCHOOLCHILD_B_BY_VIEW, EventPictures.SCHOOLCHILD_B_BY_VIEW_B]:
		for picture: String in family.values():
			b_pictures.append(picture)
	var turns := {
		"quarter": PackedVector2Array([Vector2.ZERO, Vector2(120.0, 0.0), Vector2(120.0, 400.0)]),
		"half": PackedVector2Array([Vector2.ZERO, Vector2(120.0, 0.0), Vector2(-280.0, 0.0)]),
	}
	for turn: String in turns:
		var where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(def, Vector2.ZERO, turns[turn], Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(where) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new())))
		instance.arrive_from_its_warning()
		instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
		t.add_child(instance)
		instance.set_process(false)
		instance.set_physics_process(false)
		where.tell(Vector2(60.0, 160.0))
		for tick in int(round(2.6 / STEP)):
			instance.step(STEP)
			instance.queue_redraw()
			await t.get_tree().process_frame
			print("LD %s %d %.2f %.2f" % [turn, tick, instance.position.x, instance.position.y])
			for entry in DrawnEvent.shown(instance):
				if entry["canvas"] != instance or entry["kind"] != &"stand":
					continue
				var kind := "a" if entry["picture"] in a_pictures \
						else ("b" if entry["picture"] in b_pictures else "")
				if kind == "":
					continue
				var at: Vector2 = instance.position + (entry["foot"] as Vector2)
				print("TR %s %d %s %.2f %.2f" % [turn, tick, kind, at.x, at.y])
		instance.free()
	t.check(true, "the tracks are printed")
