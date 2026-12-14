extends RefCounted
## Evidence rig for silver-bison, the unmarked van's body is 46 by 26: draws the van going east,
## south and south-east with its shadow, in the game's own calls (`EventLook.shadow_outlines()`,
## `EventLook.body_anchor()`), once over the body it had (a capsule of a spine of 11 round 14, the
## swapped call) and once over the body it has (`GroundShape.segment(10, 13)`, the row's own),
## before above and after below, large (`LARGE`) and at the size on screen (1). The picture is
## re-rasterised from its authored SVG and stood where the game stands it, as
## `tests/probes/silver_egret_shadow_sheet.gd` does, whose layout this follows.
##
## Not a suite: it saves PNGs and prints where, so it lives under `tests/probes/` and runs by name:
##
##     tools/test.sh probes/silver_bison_van_sheet.gd

const OUT_DIR := "user://silver-bison-van-sheet"
const LARGE := 4.0
const CELL := 84
const GROUND := Color("c9c3b3")
const NODE := Vector2(42.0, 52.0)
## East, south-east and south, as `EightDirection` sectors.
const SECTORS: Array[int] = [0, 1, 2]

var _scale := 1.0

func run(t: TestRunner) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var def := Shipped.rows().by_id("abduction")
	var before := GroundShape.segment(11.0, 14.0)
	for scale: float in [LARGE, 1.0]:
		_scale = scale
		var top := _row(def, before)
		var bottom := _row(def, def.ground_shape())
		var sheet := Image.create(top.get_width(), top.get_height() * 2, false, Image.FORMAT_RGBA8)
		sheet.blit_rect(top, Rect2i(Vector2i.ZERO, top.get_size()), Vector2i.ZERO)
		sheet.blit_rect(bottom, Rect2i(Vector2i.ZERO, bottom.get_size()), Vector2i(0, top.get_height()))
		var name := "van-before-after-%s.png" % ("large" if scale == LARGE else "on-screen")
		sheet.save_png(ProjectSettings.globalize_path(OUT_DIR.path_join(name)))
	print("silver_bison_van_sheet: written under %s" % ProjectSettings.globalize_path(OUT_DIR))
	t.check(true, "silver_bison_van_sheet probe ran")

func _row(def: EventDef, shape: GroundShape) -> Image:
	var side := roundi(CELL * _scale)
	var row := Image.create(side * SECTORS.size(), side, false, Image.FORMAT_RGBA8)
	for i in SECTORS.size():
		var instance := FakeEvent.new()
		instance.heading = Vector2.from_angle(deg_to_rad(SECTORS[i] * 45.0))
		instance.solid_direction = instance.heading
		instance.shape = shape
		var look := instance.look_for(def)
		var view := look.select_view(instance.heading)
		var picture := _picture(EventPictures.UNMARKED_VAN_BY_VIEW[view], look.is_mirrored() \
				!= (view == "side"))
		var anchor := look.body_anchor(view)
		row.blit_rect(_cell(look.shadow_outlines(Vector2.ZERO), picture, anchor),
				Rect2i(0, 0, side, side), Vector2i(i * side, 0))
		instance.free()
	return row

func _svg(region_name: String) -> Image:
	var image := Image.new()
	image.load_svg_from_string(
			FileAccess.get_file_as_string("res://art/%s.svg" % region_name), _scale)
	image.convert(Image.FORMAT_RGBA8)
	return image

func _picture(region_name: String, mirror: bool) -> Image:
	var body := _svg(region_name)
	var wheels := _svg(region_name + "_wheels")
	var size := Rect2i(Vector2i.ZERO, body.get_size())
	var whole := Image.create(body.get_width(), body.get_height(), false, Image.FORMAT_RGBA8)
	if (region_name + "_wheels") in EventPictures.WHEELS_BEHIND_THE_BODY:
		whole.blend_rect(wheels, size, Vector2i.ZERO)
		whole.blend_rect(body, size, Vector2i.ZERO)
	else:
		whole.blend_rect(body, size, Vector2i.ZERO)
		whole.blend_rect(wheels, size, Vector2i.ZERO)
	if mirror:
		whole.flip_x()
	return whole

func _cell(outlines: Array[PackedVector2Array], picture: Image, anchor: Vector2) -> Image:
	var side := roundi(CELL * _scale)
	var cell := Image.create(side, side, false, Image.FORMAT_RGBA8)
	cell.fill(GROUND)
	for y in side:
		for x in side:
			var world := Vector2(float(x) + 0.5, float(y) + 0.5) / _scale - NODE
			for outline in outlines:
				if Geometry2D.is_point_in_polygon(world, outline):
					cell.set_pixel(x, y, cell.get_pixel(x, y).blend(Palette.SHADOW))
	var foot := (NODE + anchor) * _scale
	var at := Vector2i(roundi(foot.x - picture.get_width() * 0.5),
			roundi(foot.y - picture.get_height()))
	cell.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), at)
	return cell
