extends Node2D
## Evidence rig for spotted-moose, a lit lamp's light on the ground: does the rim of what costs her (the one
## glow with a meaning, `EntityHalo`) still read where the light is strongest? It stands a man in the middle of
## a lamp's light with the rim the game draws for 1, 5, 15, 25 and 40 points (`ExcitementHalo`'s own color and
## strength), on road, sidewalk and crosswalk, and measures the rim's color against the ground under it, in the
## light and with no light, on days 1 and 9, at nine moments from the lamp coming on to full dusk. The moments
## are many since the light grows as the day's light goes, and a pale rim is lost where the lit ground passes
## through its color, which may be at any of them.
##
## The contrast is the distance of the two colors in CIELAB (dE, where about 2 is the least an eye tells apart),
## the median over the rim's solid pixels: `middle` those within `MIDDLE` px of the light's middle, `whole` all
## of them, `upper` those in the top two thirds of the outline's height (head, arms and shoulders) and `feet`
## those in the bottom third. `kept` is the share of the upper pixels that read as with no light: at least
## `KEPT` of their own contrast without it, or less than `JUST_SEEN` short of it. Which pixels the rim's are is
## read off one picture with every rim at its strongest.
##
## Not a suite: a headless run makes no pixels, so it runs as a scene in a window:
##
##     LAMP_RIMS_OUT=<folder> "$GODOT" --path . --resolution 1280x720 --disable-vsync \
##         res://tests/probes/spotted_moose_rims_in_the_lamp_light.tscn -- --no-save
##
## `LAMP_RIMS_LIGHTS` names other lights to measure beside the game's own: `name=file.svg=share`, comma
## separated, `share` being what `StreetLamps.GLOW_AT_FIRST` is for it. `LAMP_RIMS_FOOT` is how far below the
## light's middle the man's foot stands, in world px (6 without it). It saves each picture and prints a line a
## rim.

const POINTS: Array[float] = [1.0, 5.0, 15.0, 25.0, 40.0]
const GROUNDS: Array[String] = ["road", "sidewalk", "crosswalk"]
const DAYS: Array[int] = [1, 9]
## The moments, as the percent of the day's light left: from the one the lamps come on at to full dusk.
const LEFT: Array[int] = [50, 40, 30, 25, 20, 15, 10, 5, 0]
const CELL := Vector2(124.0, 118.0)
## How far from the light's middle a pixel counts as in it, in world px.
const MIDDLE := Vector2(18.0, 11.0)
const ZOOM := 2.0
const KEPT := 0.8
const JUST_SEEN := 2.0
const MAN := &"events/yeller_side"

## A light to stand the men in: null for the game's own picture, and how strong it is as the lamp comes on.
class Light:
	var _name: String
	var _picture: Texture2D
	var _at_first: float

	func _init(name: String, picture: Texture2D, at_first: float) -> void:
		_name = name
		_picture = picture
		_at_first = at_first

	func called() -> String:
		return _name

	func picture() -> Texture2D:
		return _picture

	## With `left` of the day's light, a share of it: grown as `StreetLamps` grows the game's own.
	func strength(left: float) -> float:
		return lerpf(_at_first, 1.0, 1.0 - left / StreetLamps.LIT_BELOW_DAYLIGHT)

var _out := OS.get_environment("LAMP_RIMS_OUT")
## How far below the light's middle each man's foot stands, in world px (`LAMP_RIMS_FOOT`).
var _below := OS.get_environment("LAMP_RIMS_FOOT").to_float() \
		if OS.get_environment("LAMP_RIMS_FOOT") != "" else 6.0
var _atlas := AtlasLibrary.new()
var _daylight := CanvasModulate.new()
var _lamps: Array[FixtureSprite] = []
var _pools: Array[Sprite2D] = []
var _rims: Array[EntityHalo] = []
## Where each light's middle lies, cell by cell.
var _middles: Array[Vector2] = []
var _mask: Array[PackedVector2Array] = []
## Each rim pixel's contrast with no light, by day, moment and cell.
var _unlit: Dictionary[String, PackedFloat32Array] = {}

func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_go.call_deferred()

func _go() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	add_child(_daylight)
	_stand_everything()
	await _set_the_rims(true)
	_show_the_rims(false)
	var bare := await _shot(null, false, 0.0, "")
	_show_the_rims(true)
	_find_the_rims(bare, await _shot(null, false, 0.0, ""))
	await _set_the_rims(false)
	for light: Light in _lights():
		for day in DAYS:
			for left in LEFT:
				await _measure(light, day, left)
	get_tree().quit()

func _lights() -> Array[Light]:
	var lights: Array[Light] = [Light.new("none", null, 0.0),
			Light.new("game", null, StreetLamps.GLOW_AT_FIRST)]
	for entry in OS.get_environment("LAMP_RIMS_LIGHTS").split(",", false):
		var parts := entry.split("=")
		var image := Image.new()
		image.load_svg_from_string(FileAccess.get_file_as_string(parts[1]), 1.0)
		lights.append(Light.new(parts[0], ImageTexture.create_from_image(image), parts[2].to_float()))
	return lights

# --------------------------------------------------------------- the stand ---

func _stand_everything() -> void:
	_atlas.acquire(&"events")
	_atlas.acquire(&"ground")
	var camera := Camera2D.new()
	camera.zoom = Vector2(ZOOM, ZOOM)
	camera.position = Vector2(CELL.x * POINTS.size(), CELL.y * GROUNDS.size()) * 0.5
	add_child(camera)
	camera.make_current()
	for row in GROUNDS.size():
		_lay_the_ground(row)
	var standing := Node2D.new()
	standing.y_sort_enabled = true
	DrawLayer.draw_on(standing, DrawLayer.Layer.ENTITIES)
	add_child(standing)
	for row in GROUNDS.size():
		for column in POINTS.size():
			_stand_one(standing, Vector2(column + 0.4, row + 0.74) * CELL)

func _stand_one(standing: Node2D, foot: Vector2) -> void:
	var fixture := Fixture.in_a_crossing(Fixture.Kind.STREET_LAMP, foot, Vector2i.ZERO, Vector2i.RIGHT)
	var lamp := FixtureSprite.new(fixture, FixtureKinds.of(fixture.kind()), _atlas, SceneryDrawer.new())
	standing.add_child(lamp)
	_lamps.append(lamp)
	var middle := foot + FixtureKinds.of(Fixture.Kind.STREET_LAMP).light_on_ground(Vector2i.RIGHT)
	_middles.append(middle)
	var pool := Sprite2D.new()
	pool.position = middle
	var added := CanvasItemMaterial.new()
	added.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	added.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	pool.material = added
	DrawLayer.draw_on(pool, DrawLayer.Layer.GROUND_LIGHT)
	add_child(pool)
	_pools.append(pool)
	var man := Node2D.new()
	man.position = middle + Vector2(0.0, _below)
	var draw_him := func(canvas: CanvasItem) -> void:
		Sprites.draw_standing(canvas, _atlas.region(MAN), Vector2.ZERO)
	man.draw.connect(func() -> void: draw_him.call(man))
	var rim := EntityHalo.new(draw_him, func() -> float: return 0.0)
	man.add_child(rim)
	_rims.append(rim)
	standing.add_child(man)

func _lay_the_ground(row: int) -> void:
	var layers: Array[String] = ["asphalt"]
	if GROUNDS[row] == "sidewalk":
		layers = ["sidewalk"]
	if GROUNDS[row] == "crosswalk":
		layers.append("crossing_up_a")
	var page := _atlas.page_image(&"ground")
	for layer in layers:
		var picture := page.get_region(AtlasTable.baked().region_rect(StringName(GroundKit.FOLDER + layer)))
		var tile := Sprite2D.new()
		tile.texture = ImageTexture.create_from_image(picture)
		tile.centered = false
		tile.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		tile.region_enabled = true
		tile.region_rect = Rect2(Vector2.ZERO, Vector2(CELL.x * POINTS.size() + 80.0, CELL.y))
		tile.position = Vector2(-40.0, row * CELL.y)
		add_child(tile)

# ---------------------------------------------------------------- the rims ---

## Every rim at its strongest, or each at what its column's points give it.
func _set_the_rims(strongest: bool) -> void:
	for i in _rims.size():
		var net := 40.0 if strongest else POINTS[i % POINTS.size()]
		_rims[i].set_glow(ExcitementHalo._magnitude_for(net), ExcitementHalo._colour_for(net))
	await get_tree().create_timer(EntityHalo.FADE_OUT_SECONDS + 0.3).timeout

func _show_the_rims(shown: bool) -> void:
	for rim in _rims:
		rim.dim_to(1.0 if shown else 0.0)

## Shows `light` at `strength` over everything and answers the screen, saved as `file` when it has a name.
func _shot(light: Light, lit: bool, strength: float, file: String) -> Image:
	for i in _lamps.size():
		_lamps[i].shine(strength if lit else 0.0)
		(_lamps[i].get_node("GroundLight") as LampShine).visible = lit and light.picture() == null
		_pools[i].visible = lit and light.picture() != null
		if _pools[i].visible:
			_pools[i].texture = light.picture()
			_pools[i].modulate.a = strength
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	if file != "":
		image.save_png(_out.path_join(file + ".png"))
	return image

func _find_the_rims(bare: Image, full: Image) -> void:
	for middle in _middles:
		var solid := PackedVector2Array()
		var box := Rect2i((middle + Vector2(-34, _below - 66)) * ZOOM + _origin(), Vector2(68, 78) * ZOOM) \
				.intersection(Rect2i(Vector2i.ZERO, bare.get_size()))
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				if _apart(bare.get_pixel(x, y), full.get_pixel(x, y)) > 30.0:
					solid.append(Vector2(x, y))
		_mask.append(solid)

func _origin() -> Vector2:
	return get_viewport().get_canvas_transform().origin

func _measure(light: Light, day: int, left: int) -> void:
	var fraction := left / 100.0
	var dim := Palette.LIGHT_MIDDAY.lerp(Palette.LIGHT_DUSK, 1.0 - fraction)
	var cast := Palette.act_tint(Tuning.act_for_day(day))
	_daylight.color = Color(dim.r * cast.r, dim.g * cast.g, dim.b * cast.b)
	var name := "%s-day%d-%02dleft" % [light.called(), day, left]
	var lit := light.called() != "none"
	_show_the_rims(false)
	var bare := await _shot(light, lit, light.strength(fraction), "")
	_show_the_rims(true)
	var rimmed := await _shot(light, lit, light.strength(fraction), name)
	for i in _rims.size():
		var key := "%d-%d-%d" % [day, left, i]
		var top := INF
		var bottom := -INF
		for pixel in _mask[i]:
			top = minf(top, pixel.y)
			bottom = maxf(bottom, pixel.y)
		var split := top + (bottom - top) * 2.0 / 3.0
		var middle: Array[float] = []
		var whole: Array[float] = []
		var upper: Array[float] = []
		var feet: Array[float] = []
		var kept := 0
		for pixel in _mask[i]:
			var at := Vector2i(pixel)
			var apart := _apart(bare.get_pixelv(at), rimmed.get_pixelv(at))
			whole.append(apart)
			if pixel.y < split:
				upper.append(apart)
				var unlit := apart if not lit else _unlit[key][whole.size() - 1]
				if apart >= unlit * KEPT or apart > unlit - JUST_SEEN:
					kept += 1
			else:
				feet.append(apart)
			var off := ((pixel - _origin()) / ZOOM - _middles[i]).abs()
			if off.x <= MIDDLE.x and off.y <= MIDDLE.y:
				middle.append(apart)
		if not lit:
			_unlit[key] = PackedFloat32Array(whole)
		var spot := Vector2i(_middles[i] * ZOOM + _origin()) + Vector2i(24, 8)
		print("RIM %s %s points=%d middle=%.1f whole=%.1f upper=%.1f kept=%d feet=%.1f pixels=%d ground=%s" % [name,
				GROUNDS[i / POINTS.size()], int(POINTS[i % POINTS.size()]), _median(middle), _median(whole),
				_median(upper), roundi(100.0 * kept / maxi(upper.size(), 1)), _median(feet), middle.size(),
				bare.get_pixelv(spot).to_html(false)])

static func _median(values: Array[float]) -> float:
	if values.is_empty():
		return -1.0
	values.sort()
	return values[values.size() / 2]

# --------------------------------------------------------------- the color ---

static func _apart(one: Color, other: Color) -> float:
	return _lab(one).distance_to(_lab(other))

static func _lab(color: Color) -> Vector3:
	var c := color.srgb_to_linear()
	var x := _curve((0.4124 * c.r + 0.3576 * c.g + 0.1805 * c.b) / 0.95047)
	var y := _curve(0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b)
	var z := _curve((0.0193 * c.r + 0.1192 * c.g + 0.9505 * c.b) / 1.08883)
	return Vector3(116.0 * y - 16.0, 500.0 * (x - y), 200.0 * (y - z))

static func _curve(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
