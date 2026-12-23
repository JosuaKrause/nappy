extends RefCounted
## A light for people on foot: which picture it shows for the way it is turned and for whether the walk is open, the
## dark one with the power out; when it is drawn again; and that it stands on its post and casts the long shadow of
## its shape; the glow of the lit lamp, laid over it where the day's light does not dim it; and that with the power out
## nothing of it is red or green, neither a glow nor the glass in its picture.
##
## It is handed the drawers, which record what they are told to lay, and signals whose answer a check sets, as the city
## hands it all of them:
## when a walk is open is `TrafficSignals`' (`tests/test_traffic_signals.gd`). Where the post lies is judged by the
## pictures' own pixels and never by the table the light keeps.

const PictureHue := preload("res://tests/picture_hue.gd")
const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")
const RecordingTrafficLightDrawer := preload("res://tests/recording_traffic_light_drawer.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")
const UI := preload("res://tests/ui_screens.gd")

const WORD_OF: Dictionary[Vector2i, String] = {Vector2i.LEFT: "west", Vector2i.RIGHT: "east"}

## Signals whose walks are open or not as a check says, while they have power.
class SetSignals extends TrafficSignals:
	var _open := false

	func _init() -> void:
		super(CityMap.new(Lattices.game()))

	func open_the_walks(open: bool) -> void:
		_open = open

	## Overrides TrafficSignals.walk_is_open.
	func walk_is_open(_junction: Vector2i) -> bool:
		return _open and is_powered()

func run(t: TestRunner) -> void:
	for way in WORD_OF:
		await _test_its_figure_says_whether_the_walk_is_open(t, way)
		await _test_it_stands_on_its_post_with_its_own_shadow(t, way)
		await _test_the_lit_lamp_glows(t, way)

static func _light(way: Vector2i, library: AtlasLibrary, drawer: TrafficLightDrawer, signals: TrafficSignals) -> WalkLight:
	var light := WalkLight.new()
	light.mount(library, drawer, Vector2i.ZERO, signals)
	light.faces(way)
	return light

## The red figure while the walk is shut, the green one while it is open and neither with the power out, each drawn once
## and not again while nothing changes.
func _test_its_figure_says_whether_the_walk_is_open(t: TestRunner, way: Vector2i) -> void:
	var signals := SetSignals.new()
	var drawer := RecordingTrafficLightDrawer.new()
	var light := _light(way, ShadowChildren.library(), drawer, signals)
	t.add_child(light)
	await UI.frames(t, 3)
	_check_shown(t, drawer, way, "stop", "with the walk shut")
	var draws := drawer.heads.size()
	await UI.frames(t, 12)
	t.check(drawer.heads.size() == draws, "nothing is drawn again while the walk stays shut")
	signals.open_the_walks(true)
	await UI.frames(t, 3)
	_check_shown(t, drawer, way, "walk", "with the walk open")
	t.check(drawer.heads.size() == draws + 1, "drawn again once for it")
	signals.use_power(false)
	await UI.frames(t, 3)
	_check_shown(t, drawer, way, "dark", "with the power out")
	var unlit: StringName = drawer.shown().get("picture", &"")
	var hue := PictureHue.most(unlit)
	t.check(hue <= PictureHue.UNLIT, "and no glass in it is red or green (%s holds %d)" % [unlit, hue])
	light.residence().set_resident(false)
	var far := drawer.heads.size()
	signals.use_power(true)
	await UI.frames(t, 3)
	t.check(drawer.heads.size() == far, "far from the view it draws nothing, whatever the signals do")
	light.residence().set_resident(true)
	await UI.frames(t, 3)
	_check_shown(t, drawer, way, "walk", "and near it again shows what they say now")
	light.free()

func _check_shown(t: TestRunner, drawer: RecordingTrafficLightDrawer, way: Vector2i, state: String, when: String) -> void:
	var expected := "illustrated/street-fixtures/walk_%s_%s" % [WORD_OF[way], state]
	t.check(drawer.shown().get("picture") == StringName(expected), "%s it shows %s (%s)" % [when, expected, drawer.shown()])

## The glow of the figure that is lit is shown and the other's is not, neither with the power out. It lies on the post's
## own canvas rectangle in its own colors, is laid again only when a figure changes, and not at all far from the view.
func _test_the_lit_lamp_glows(t: TestRunner, way: Vector2i) -> void:
	var signals := SetSignals.new()
	var library := ShadowChildren.library()
	var post := RecordingTrafficLightDrawer.new()
	var drawer := RecordingSceneryDrawer.new()
	var light := _light(way, library, post, signals)
	light.shines_through(drawer)
	t.add_child(light)
	await UI.frames(t, 3)
	var stop := light.get_node("GlowStop") as LampShine
	var walk := light.get_node("GlowWalk") as LampShine
	var foot: Vector2 = post.shown().get("foot", Vector2.ZERO)
	var name := "illustrated/street-fixtures/walk_%s" % WORD_OF[way]
	t.check(stop.visible and not walk.visible, "with the walk shut the red figure's glow shows alone")
	_check_glow(t, drawer, stop, library.region(StringName(name + "_stop_glow")), foot, "the red figure's")
	signals.open_the_walks(true)
	await UI.frames(t, 3)
	t.check(walk.visible and not stop.visible, "with the walk open the green figure's glow shows alone")
	_check_glow(t, drawer, walk, library.region(StringName(name + "_walk_glow")), foot, "the green figure's")
	var draws := drawer.draws.size()
	await UI.frames(t, 12)
	t.check(drawer.draws.size() == draws, "nothing of a glow is laid again while the figure stays")
	signals.use_power(false)
	await UI.frames(t, 3)
	t.check(not stop.visible and not walk.visible, "with the power out nothing glows")
	light.residence().set_resident(false)
	draws = drawer.draws.size()
	signals.use_power(true)
	await UI.frames(t, 3)
	t.check(drawer.draws.size() == draws, "far from the view nothing of a glow is laid")
	light.residence().set_resident(true)
	await UI.frames(t, 3)
	t.check(walk.visible and not stop.visible, "near it again the lit one shows")
	_check_glow(t, drawer, walk, library.region(StringName(name + "_walk_glow")), foot, "the green figure's, near again,")
	light.free()

## `glow` lies on the post's own picture, in `picture`, and the day's light does not dim it.
func _check_glow(t: TestRunner, drawer: RecordingSceneryDrawer, glow: LampShine, picture: Texture2D, foot: Vector2,
		whose: String) -> void:
	var laid := drawer.shown_on(glow)
	t.check(laid.size() == 1 and laid[0].texture == picture and laid[0].rect == Rect2(-foot, picture.get_size()),
			"%s glow lies on the post's picture (%s)" % [whose, laid])
	var material := glow.material as CanvasItemMaterial
	t.check(material != null and material.light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED,
			"%s glow is not dimmed by the day's light" % whose)

## The picture stands with the middle of its base on the light's place, the lit side toward the way it is turned; the one
## shadow is that way's and runs west and south from the post; and the bounds it is kept by hold both.
func _test_it_stands_on_its_post_with_its_own_shadow(t: TestRunner, way: Vector2i) -> void:
	var library := ShadowChildren.library()
	var drawer := RecordingTrafficLightDrawer.new()
	var light := _light(way, library, drawer, SetSignals.new())
	light.position = Vector2(1240, 860)
	t.add_child(light)
	await UI.frames(t, 2)
	t.check(light.find_children("*", "CollisionObject2D", true, false).is_empty(), "it has no body")
	var foot: Vector2 = drawer.shown().get("foot", Vector2.ZERO)
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % drawer.shown().get("picture", "")))
	var low := _lowest_solid_row(image)
	var below := float(low) - foot.y
	t.check(below >= 0.0 and below <= 5.0, "its lowest solid row lies %.1f px below its place (0 to 5)" % below)
	var base := _middle_of_row(image, low - 2) - foot.x
	t.check(absf(base) <= 1.5, "its base is centered %.1f px off its place (1.5)" % base)
	t.check(signf(float(image.get_width()) * 0.5 - foot.x) == float(way.x), "its lamps reach out the way it is turned")
	var shadows := ShadowChildren.of(light)
	t.check(shadows.size() == 1 and library.pictures_asked().has(
			StringName("illustrated/long-shadows/walk_%s" % WORD_OF[way])), "it casts the long shadow of its way")
	var cast := shadows[0].outlines(Vector2.ZERO)
	var shadow := Rect2(cast[0][0], cast[0][2] - cast[0][0])
	t.check(shadow.position.x < -30.0 and shadow.end.x >= 0.0 and shadow.end.x <= 10.0
			and shadow.position.y >= -8.0 and shadow.position.y <= 0.0 and shadow.end.y > 30.0,
			"starting at the post and running west and south of it (%s)" % shadow)
	var bounds := light.residence().bounds()
	t.check(bounds.encloses(Rect2(light.position - foot, image.get_size()))
			and bounds.encloses(Rect2(shadow.position + light.position, shadow.size)),
			"and its bounds hold the picture and the shadow (%s)" % bounds)
	light.free()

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
