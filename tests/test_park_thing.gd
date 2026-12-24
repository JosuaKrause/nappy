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
const SOLID: Array[StringName] = [&"fountain", &"statue", &"round_bed", &"long_bed", ParkFurniture.BIN]

func run(t: TestRunner) -> void:
	for named in SOLID:
		await _test_it_stands_on_its_foot_and_is_solid_there(t, named)
	await _test_a_lamp_stops_nobody_and_shines_as_it_is_told(t)

func _stood(t: TestRunner, named: StringName, library: AtlasLibrary, drawer: SceneryDrawer) -> ParkThing:
	var thing := ParkThing.of(library, drawer, ParkFurniture.Standing.new(AT, named))
	thing.position = AT
	t.add_child(thing)
	return thing

func _test_it_stands_on_its_foot_and_is_solid_there(t: TestRunner, named: StringName) -> void:
	var library := ShadowChildren.library()
	library.acquire(ParkThing.PARK_ATLAS)
	var drawer := RecordingSceneryDrawer.new()
	var thing := _stood(t, named, library, drawer)
	await UI.frames(t, 2)
	var standing := ParkFurniture.Standing.new(AT, named)
	var picture := ParkBin.PICTURE if named == ParkFurniture.BIN else ParkThings.picture(named)
	var shown := drawer.shown_on(thing)
	t.check(shown.size() == 1 and shown[0].texture == library.region(picture), "a %s shows its picture" % named)
	var rect: Rect2 = shown[0].rect
	t.check(standing.drawn().grow(1.0).encloses(Rect2(rect.position + AT, rect.size)),
			"where the park keeps its ground clear for it (%s, %s)" % [rect, standing.drawn()])
	t.check(ShadowChildren.of(thing).size() == 1, "and casts one shadow")
	var solid := thing.find_children("*", "CollisionShape2D", true, false)
	t.check(solid.size() == 1, "it is solid")
	var shape := solid[0] as CollisionShape2D
	var ground := shape.shape.get_rect()
	ground.position += shape.global_position
	t.check(ground.grow(0.1).encloses(standing.foot()) and standing.foot().grow(0.1).encloses(ground), "on its foot (%s)" % ground)
	thing.shine(1.0)
	t.check(thing.find_children("*", "LampShine", true, false).is_empty(), "and has no light")
	var water := thing.get_children().filter(func(child: Node) -> bool: return child is FountainWater)
	t.check(water.size() == (1 if named == &"fountain" else 0), "a fountain has water and a %s %d" % [named, water.size()])
	thing.free()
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
