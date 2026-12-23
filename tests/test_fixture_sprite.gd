extends RefCounted
## **A street fixture as it is drawn** (`FixtureSprite`): which picture a lamp shows for the way it faces, lit
## and dark, its lit glass and its light on the ground (`LampShine`), and that it stands on its foot, the long shadow it casts, that it has no body, when it is drawn again, and that a kind with no light has none.
##
## It is handed a lamp made here and a drawer that records what it is told to lay
## (`tests/recording_scenery_drawer.gd`), as the city hands it both. Where the foot lies is judged by the
## pictures' own pixels and never by the table that says it (`FixtureKinds`).

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")
const UI := preload("res://tests/ui_screens.gd")

const WORD_OF: Dictionary[Vector2i, String] = {Vector2i.DOWN: "south", Vector2i.RIGHT: "east",
		Vector2i.UP: "north", Vector2i.LEFT: "west"}
const AT := Vector2(1240, 860)

func run(t: TestRunner) -> void:
	for way in WORD_OF:
		await _test_a_lamp_stands_on_its_foot_turned_its_way(t, way)
	await _test_it_is_drawn_once_while_it_stands(t)
	for way in WORD_OF:
		await _test_lit_it_shows_its_lit_picture(t, way)
	await _test_a_kind_with_no_light_stands_and_never_shines(t)
	await _test_every_lamp_draws_with_the_materials_the_boot_warms(t)
	await _test_polygon_shadows_take_the_shadow_node_away(t)

static func _lamp(way: Vector2i, library: AtlasLibrary, drawer: SceneryDrawer) -> FixtureSprite:
	return FixtureSprite.new(Fixture.in_a_crossing(Fixture.Kind.STREET_LAMP, AT, Vector2i(38, 26), way),
			FixtureKinds.of(Fixture.Kind.STREET_LAMP), library, drawer)

## A hydrant's pictures under a row that says nothing of a light.
static func _hydrant(library: AtlasLibrary, drawer: SceneryDrawer) -> FixtureSprite:
	var row := FixtureKinds.Row.new(Vector2(15.0, 10.0), Vector2(15.0, 10.0), 6.0).drawn_as(
			"illustrated/street-fixtures/hydrant_%s", {Vector2i.DOWN: Vector2(8.0, 20.0)},
			"illustrated/long-shadows/hydrant_%s", Vector2(20.0, 4.0))
	return FixtureSprite.new(Fixture.in_a_crossing(Fixture.Kind.STREET_LAMP, AT, Vector2i(38, 26), Vector2i.DOWN),
			row, library, drawer)

## The picture of its way is laid with its base centered on the place and its lowest solid row within a few px
## of it, the arm reaching over the side it faces; its shadow is that way's and starts at the foot, running west
## and south; and everything drawn lies in the bounds the scenery residency keeps it by.
func _test_a_lamp_stands_on_its_foot_turned_its_way(t: TestRunner, way: Vector2i) -> void:
	var library := ShadowChildren.library()
	var drawer := RecordingSceneryDrawer.new()
	var lamp := _lamp(way, library, drawer)
	t.add_child(lamp)
	await UI.frames(t, 2)
	var name := "illustrated/street-fixtures/street_lamp_%s" % WORD_OF[way]
	t.check(lamp.position == AT, "a lamp stands at its fixture's place")
	t.check(lamp.find_children("*", "CollisionObject2D", true, false).is_empty(), "and has no body")
	var shown := drawer.shown_on(lamp)
	t.check(shown.size() == 1 and shown[0].texture == library.region(StringName(name)),
			"facing %s it shows %s" % [way, name])
	var rect: Rect2 = shown[0].rect
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % name))
	t.check(image != null and rect.size == Vector2(image.get_size()), "at the picture's own size (%s)" % rect)
	var low := _lowest_solid_row(image)
	var below := rect.position.y + float(low)
	t.check(below >= 0.0 and below <= 6.0, "its lowest solid row lies %.1f px below its place (0 to 6)" % below)
	var base := rect.position.x + _middle_of_row(image, low - 2)
	t.check(absf(base) <= 1.5, "and its base is centered %.1f px off it (1.5)" % base)
	var reach := rect.get_center().x
	t.check(absf(reach) <= 1.5 if way.x == 0 else signf(reach) == float(way.x) and absf(reach) > 5.0,
			"the arm reaches toward %s (the picture's middle %.1f px beside the foot)" % [way, reach])
	var shadows := ShadowChildren.of(lamp)
	t.check(shadows.size() == 1
			and library.pictures_asked().has(StringName("illustrated/long-shadows/street_lamp_%s" % WORD_OF[way])),
			"it casts the long shadow of its way")
	var cast := shadows[0].outlines(Vector2.ZERO)
	t.check(cast.size() == 1, "which is one picture")
	var shadow := Rect2(cast[0][0], cast[0][2] - cast[0][0])
	t.check(shadow.position.x < -50.0 and shadow.end.x >= 0.0 and shadow.end.x <= 10.0
			and shadow.position.y >= -8.0 and shadow.position.y <= 0.0 and shadow.end.y > 50.0,
			"starting at the foot and running west and south of it (%s)" % shadow)
	var bounds := lamp.residence().bounds()
	t.check(bounds.encloses(Rect2(rect.position + AT, rect.size))
			and bounds.encloses(Rect2(shadow.position + AT, shadow.size)),
			"and the bounds it is kept by hold the picture and the shadow (%s)" % bounds)
	lamp.free()

## Nothing in it moves, so it is laid once while it stands near the view; far away it lays nothing, and back
## near the view it is laid again.
func _test_it_is_drawn_once_while_it_stands(t: TestRunner) -> void:
	var drawer := RecordingSceneryDrawer.new()
	var lamp := _lamp(Vector2i.RIGHT, ShadowChildren.library(), drawer)
	t.add_child(lamp)
	await UI.frames(t, 12)
	t.check(drawer.draws.size() == 1, "standing near the view it is laid once (%d)" % drawer.draws.size())
	lamp.residence().set_resident(false)
	await UI.frames(t, 2)
	t.check(drawer.draws.size() == 1, "far from the view it lays nothing")
	lamp.residence().set_resident(true)
	await UI.frames(t, 2)
	t.check(drawer.draws.size() == 2, "and near it again it is laid again (%d)" % drawer.draws.size())
	lamp.free()

## Lit, it shows the lit picture of its way on the same rectangle, drawn again once, with its glass over it and
## its light on the ground under its head, both in their own colors; told a stronger light it draws nothing
## again; put out, the dark picture and neither; lit while far away, it shows lit when it comes near.
func _test_lit_it_shows_its_lit_picture(t: TestRunner, way: Vector2i) -> void:
	var library := ShadowChildren.library()
	var drawer := RecordingSceneryDrawer.new()
	var lamp := _lamp(way, library, drawer)
	t.add_child(lamp)
	await UI.frames(t, 2)
	var name := "illustrated/street-fixtures/street_lamp_%s" % WORD_OF[way]
	var glass := lamp.get_node("Glass") as LampShine
	var pool := lamp.get_node("GroundLight") as LampShine
	var dark_rect: Rect2 = drawer.shown_on(lamp)[0].rect
	t.check(not glass.visible and not pool.visible, "dark, it shows no glass and lays no light")
	lamp.shine(0.5)
	await UI.frames(t, 2)
	var shown := drawer.shown_on(lamp)
	t.check(shown.size() == 1 and shown[0].texture == library.region(StringName(name + "_lit")),
			"lit, facing %s, it shows %s_lit" % [way, name])
	t.check(shown[0].rect == dark_rect, "on the dark picture's own rectangle (%s)" % shown[0].rect)
	var on_glass := drawer.shown_on(glass)
	t.check(glass.visible and on_glass.size() == 1
			and on_glass[0].texture == library.region(StringName(name + "_glass"))
			and on_glass[0].rect == dark_rect, "with its glass laid over it")
	t.check(_unshaded(glass) and _unshaded(pool), "glass and light not dimmed by the day's light")
	var on_pool := drawer.shown_on(pool)
	t.check(pool.visible and on_pool.size() == 1
			and on_pool[0].texture == library.region(&"props/street_lamp_light"), "and its light on the ground")
	var pool_rect: Rect2 = on_pool[0].rect
	var middle := pool_rect.get_center()
	t.check(Vector2(signf(middle.x), signf(middle.y)) == Vector2(way) and middle.length() > 8.0,
			"under its head, toward %s and not under its foot (%s)" % [way, middle])
	var on_the_layer := Node2D.new()
	DrawLayer.draw_on(on_the_layer, DrawLayer.Layer.GROUND_LIGHT)
	t.check(pool.z_index == on_the_layer.z_index and not pool.z_as_relative, "which lies on the ground's light layer")
	on_the_layer.free()
	t.check(lamp.residence().bounds().encloses(Rect2(pool_rect.position + AT, pool_rect.size)),
			"inside the bounds the lamp is kept by")
	t.check(is_equal_approx(pool.modulate.a, 0.5), "as strong as told (%.2f)" % pool.modulate.a)
	var draws := drawer.draws.size()
	lamp.shine(1.0)
	await UI.frames(t, 4)
	t.check(drawer.draws.size() == draws and is_equal_approx(pool.modulate.a, 1.0),
			"told a stronger light, it is stronger and nothing is drawn again")
	lamp.shine(0.0)
	await UI.frames(t, 2)
	t.check(drawer.shown_on(lamp)[0].texture == library.region(StringName(name))
			and not glass.visible and not pool.visible,
			"put out, it shows the dark picture again, with no glass and no light")
	lamp.residence().set_resident(false)
	lamp.shine(1.0)
	await UI.frames(t, 2)
	var far := drawer.draws.size()
	await UI.frames(t, 4)
	t.check(drawer.draws.size() == far, "lit while far from the view, nothing of it is drawn")
	lamp.residence().set_resident(true)
	await UI.frames(t, 2)
	t.check(drawer.shown_on(lamp)[0].texture == library.region(StringName(name + "_lit"))
			and drawer.draws.size() == far + 3, "and near it again it shows lit, glass and light with it")
	lamp.free()

## A kind whose row has no light stands as its picture and its shadow, near the view, far from it and back, and
## told to shine it shows what it showed, drawing nothing again.
func _test_a_kind_with_no_light_stands_and_never_shines(t: TestRunner) -> void:
	var library := ShadowChildren.library()
	var drawer := RecordingSceneryDrawer.new()
	var hydrant := _hydrant(library, drawer)
	t.add_child(hydrant)
	await UI.frames(t, 2)
	var picture := library.region(&"illustrated/street-fixtures/hydrant_south")
	var shown := drawer.shown_on(hydrant)
	t.check(shown.size() == 1 and shown[0].texture == picture, "a hydrant shows its own picture")
	t.check(ShadowChildren.of(hydrant).size() == 1, "and casts its shadow")
	t.check(hydrant.find_children("*", "LampShine", true, false).is_empty(), "with no glass and no light")
	hydrant.shine(1.0)
	await UI.frames(t, 2)
	t.check(drawer.draws.size() == 1, "told to shine it is not drawn again (%d)" % drawer.draws.size())
	hydrant.residence().set_resident(false)
	hydrant.residence().set_resident(true)
	await UI.frames(t, 2)
	shown = drawer.shown_on(hydrant)
	t.check(shown[0].texture == picture and drawer.draws.size() == 2, "and back near the view it is the same")
	hydrant.free()

## The boot draws `LampShine.warm_materials()` once, so that no shader is built in the frame the first lamp
## comes on: that holds only while they are the very ones every lamp's glass and light are drawn with.
func _test_every_lamp_draws_with_the_materials_the_boot_warms(t: TestRunner) -> void:
	var warmed := LampShine.warm_materials()
	var used: Array[Material] = []
	for way: Vector2i in [Vector2i.RIGHT, Vector2i.UP]:
		var lamp := _lamp(way, ShadowChildren.library(), RecordingSceneryDrawer.new())
		t.add_child(lamp)
		await UI.frames(t, 1)
		for part: String in ["Glass", "GroundLight"]:
			used.append((lamp.get_node(part) as LampShine).material)
		lamp.free()
	t.check(warmed.size() == 2 and warmed[0] != warmed[1], "the boot warms two materials")
	t.check(used == [warmed[0], warmed[1], warmed[0], warmed[1]],
			"and every lamp's glass and light are drawn with those")

static func _unshaded(item: CanvasItem) -> bool:
	var material := item.material as CanvasItemMaterial
	return material != null and material.light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED

func _test_polygon_shadows_take_the_shadow_node_away(t: TestRunner) -> void:
	var lamp := _lamp(Vector2i.UP, ShadowChildren.library(true), RecordingSceneryDrawer.new())
	t.add_child(lamp)
	await UI.frames(t, 2)
	t.check(ShadowChildren.of(lamp).is_empty(), "drawn as polygons a lamp has no shadow node")
	lamp.free()

## The lowest row of `image` with a solid pixel (alpha over half).
static func _lowest_solid_row(image: Image) -> int:
	for y in range(image.get_height() - 1, -1, -1):
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				return y
	return -1

## The middle of the solid pixels of `row`, in px from the picture's left edge.
static func _middle_of_row(image: Image, row: int) -> float:
	var first := -1
	var last := -1
	for x in image.get_width():
		if image.get_pixel(x, row).a > 0.5:
			first = x if first < 0 else first
			last = x
	return float(first + last + 1) * 0.5
