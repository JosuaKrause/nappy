extends RefCounted
## **One thing of a park as it is drawn** (`ParkThing`): its own picture with the middle of its foot on its place, its shadow, what
## of it is solid, that a park's lamp shines as it is told, and that only a fountain has water that runs.
##
## It is handed what stands there as `ParkFurniture` answers it, and a drawer that records what it is told to lay
## (`tests/recording_scenery_drawer.gd`), as the city hands it both.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")
const UI := preload("res://tests/ui_screens.gd")

const AT := Vector2(1240, 860)
const SOLID: Array[StringName] = [&"fountain", &"statue", &"round_bed", &"long_bed", ParkFurniture.BIN, &"swing", &"slide", &"seesaw", &"sandbox"]
## Those of them that are solid as an oval, with the trees: the corners of their foot stop nobody.
const OVAL: Array[StringName] = [&"fountain", &"statue", &"round_bed"]

func run(t: TestRunner) -> void:
	for named in SOLID + ParkThings.TREES:
		await _test_it_stands_on_its_foot_and_is_solid_there(t, named)
	await _test_the_swings_are_drawn_without_the_seat_somebody_has(t)
	await _test_who_plays_in_the_sandbox_is_between_its_planks(t)
	await _test_a_lamp_stops_nobody_and_shines_as_it_is_told(t)

func _stood(t: TestRunner, named: StringName, library: AtlasLibrary, drawer: SceneryDrawer) -> ParkThing:
	var thing := ParkThing.of(library, drawer, _standing(named))
	thing.position = AT + thing.sorts_at()
	t.add_child(thing)
	return thing

## `named` as the park has it.
func _standing(named: StringName) -> ParkFurniture.Standing:
	return ParkFurniture.Planted.new(AT, named) if named in ParkThings.TREES else ParkFurniture.Standing.new(AT, named)

## A tree is solid at its trunk and nowhere else, so that she walks under its crown, and as round as it is there.
func _test_it_stands_on_its_foot_and_is_solid_there(t: TestRunner, named: StringName) -> void:
	var library := ShadowChildren.library()
	library.acquire(ParkThing.PARK_ATLAS)
	var drawer := RecordingSceneryDrawer.new()
	var thing := _stood(t, named, library, drawer)
	await UI.frames(t, 2)
	var standing := _standing(named)
	var picture := ParkBin.PICTURE if named == ParkFurniture.BIN else ParkThings.picture(named)
	var shown := drawer.shown_on(thing)
	t.check(shown.size() == 1 and shown[0].texture == library.region(picture), "a %s shows its picture" % named)
	var rect: Rect2 = shown[0].rect
	var laid := Rect2(rect.position + thing.position, rect.size)
	# The trees share one canvas, with air round the smaller ones.
	t.check(laid.encloses(standing.drawn()) if standing is ParkFurniture.Planted else standing.drawn().grow(1.0).encloses(laid),
			"where the park keeps its ground clear for it (%s, %s)" % [rect, standing.drawn()])
	t.check(ShadowChildren.of(thing).size() == 1, "and casts one shadow")
	var solid := thing.find_children("*", "CollisionShape2D", true, false)
	t.check(solid.size() == 1, "it is solid")
	var shape := solid[0] as CollisionShape2D
	var ground := shape.shape.get_rect()
	ground.position += shape.global_position
	t.check(ground.grow(0.1).encloses(standing.foot()) and standing.foot().grow(0.1).encloses(ground), "on its foot (%s)" % ground)
	var is_oval := named in OVAL or named in ParkThings.TREES
	# Near a corner of the foot: inside a box as large as the foot, outside the oval that fits in it.
	var corner := standing.foot().get_center() + standing.foot().size * 0.45
	t.check(_is_solid_at(shape, corner) != is_oval, "the corner of its foot is %s" % ("clear" if is_oval else "solid"))
	t.check(_is_solid_at(shape, standing.foot().get_center()), "and its middle is solid")
	thing.shine(1.0)
	t.check(thing.find_children("*", "LampShine", true, false).is_empty(), "and has no light")
	var water := thing.get_children().filter(func(child: Node) -> bool: return child is FountainWater)
	t.check(water.size() == (1 if named == &"fountain" else 0), "a fountain has water and a %s %d" % [named, water.size()])
	thing.free()
	library.release(ParkThing.PARK_ATLAS)

## While somebody swings, the swings are drawn without that seat and cast their shadow without it, where they stood and as solid
## as before; and whole again once the seat is free.
func _test_the_swings_are_drawn_without_the_seat_somebody_has(t: TestRunner) -> void:
	var library := ShadowChildren.library()
	library.acquire(ParkThing.PARK_ATLAS)
	var drawer := RecordingSceneryDrawer.new()
	var thing := _stood(t, ParkThing.SWINGS, library, drawer)
	await UI.frames(t, 2)
	var whole: Rect2 = drawer.shown_on(thing)[0].rect
	for is_taken: bool in [true, false]:
		thing.seat_somebody(is_taken)
		await UI.frames(t, 2)
		var shown := drawer.shown_on(thing)
		var picture := ParkSwing.taken() if is_taken else ParkThings.picture(ParkThing.SWINGS)
		t.check(shown.size() == 1 and shown[0].texture == library.region(picture) and shown[0].rect == whole,
				"the swings show %s where they stand" % picture)
		t.check(ShadowChildren.of(thing).size() == 1 and thing.find_children("*", "CollisionShape2D", true, false).size() == 1,
				"with their shadow, and as solid")
	thing.free()
	library.release(ParkThing.PARK_ATLAS)

func _is_solid_at(shape: CollisionShape2D, at: Vector2) -> bool:
	var point := CircleShape2D.new()
	point.radius = 0.01
	return shape.shape.collide(shape.global_transform, point, Transform2D(0.0, at))

## The box is sorted by its far edge and its front plank by its near one, so whoever is in it is drawn between the two, and the
## plank lies on the box's own place, with no shadow and nothing solid of its own.
func _test_who_plays_in_the_sandbox_is_between_its_planks(t: TestRunner) -> void:
	var library := ShadowChildren.library()
	library.acquire(ParkThing.PARK_ATLAS)
	var drawer := RecordingSceneryDrawer.new()
	var box := _stood(t, ParkThing.SANDBOX, library, drawer)
	var plank := ParkThing.front_of_the_sandbox(library, drawer)
	plank.position = AT + plank.sorts_at()
	t.add_child(plank)
	await UI.frames(t, 2)
	var inside := ParkFurniture.Standing.new(AT, ParkThing.SANDBOX).foot()
	for spot in Playground.new(Rect2(0.0, 0.0, 256.0, 192.0)).children():
		var at := AT + spot.at() - Playground.new(Rect2(0.0, 0.0, 256.0, 192.0)).place_of(ParkThing.SANDBOX)
		t.check(inside.has_point(at) and box.position.y < at.y and at.y < plank.position.y, "a child at %s is between them" % at)
	var on_box: Rect2 = drawer.shown_on(box)[0].rect
	var on_plank: Rect2 = drawer.shown_on(plank)[0].rect
	t.check(on_box.position + box.position == on_plank.position + plank.position, "the plank lies on the box")
	t.check(plank.find_children("*", "CollisionObject2D", true, false).is_empty() and plank.residence().bounds().has_area(),
			"and stops nobody")
	box.free()
	plank.free()
	library.release(ParkThing.PARK_ATLAS)

## Dark it shows no glass and lays no light; lit, its lit picture, its glass on the same ground and its light round its foot;
## out again, the dark picture.
func _test_a_lamp_stops_nobody_and_shines_as_it_is_told(t: TestRunner) -> void:
	var library := ShadowChildren.library()
	library.acquire(ParkThing.PARK_ATLAS)
	var drawer := RecordingSceneryDrawer.new()
	var lamp := _stood(t, ParkThing.LAMP, library, drawer)
	await UI.frames(t, 2)
	var glass := lamp.get_node("Glass") as LampShine
	var pool := lamp.get_node("GroundLight") as LampShine
	t.check(lamp.find_children("*", "CollisionObject2D", true, false).is_empty(), "a lamp stops nobody")
	t.check(drawer.shown_on(lamp)[0].texture == library.region(ParkThings.picture(ParkThing.LAMP))
			and not glass.visible and not pool.visible, "dark it shows its dark picture and no light")
	lamp.shine(0.5)
	await UI.frames(t, 2)
	t.check(drawer.shown_on(lamp)[0].texture == library.region(ParkThings.picture(&"park_lamp_lit")), "lit, its lit one")
	var on_glass := drawer.shown_on(glass)
	t.check(glass.visible and on_glass[0].texture == library.region(ParkThings.picture(&"park_lamp_glass"))
			and on_glass[0].rect == drawer.shown_on(lamp)[0].rect, "with its glass laid over it")
	var light: Rect2 = drawer.shown_on(pool)[0].rect
	t.check(pool.visible and light.get_center().length() < 1.0 and is_equal_approx(pool.modulate.a, 0.5),
			"and its light round its foot, as strong as told (%s, %.2f)" % [light, pool.modulate.a])
	t.check(lamp.residence().bounds().encloses(Rect2(light.position + AT, light.size)), "inside the bounds it is kept by")
	lamp.shine(0.0)
	await UI.frames(t, 2)
	t.check(drawer.shown_on(lamp)[0].texture == library.region(ParkThings.picture(ParkThing.LAMP))
			and not glass.visible and not pool.visible, "put out, the dark picture and no light")
	lamp.residence().set_resident(false)
	lamp.shine(1.0)
	await UI.frames(t, 2)
	var far := drawer.draws.size()
	lamp.residence().set_resident(true)
	await UI.frames(t, 2)
	t.check(drawer.draws.size() == far + 3 and drawer.shown_on(lamp)[0].texture == library.region(ParkThings.picture(&"park_lamp_lit")),
			"lit while far from the view it is drawn lit once it is near, glass and light with it")
	lamp.free()
	library.release(ParkThing.PARK_ATLAS)
