class_name RoofSilhouettes
extends RefCounted
## The shadow each thing that stands on a roof casts on flat ground, as polygons about its foot:
## the outline of its own picture (`AtlasLibrary`'s `buildings` page), pressed flat along the light.
## Worked out once for each kind of thing and kept, since no kind ever changes its picture.
##
## **The light stands to the north-east**, as it does for a building's own shadow
## (`BuildingShadows`): a point `h` px up the picture falls `FALL * h` to the west and as far to the
## south. A duct section is no upright thing but a low box along the roof, so it casts the shadow of
## the ground it covers.

## How far a point falls to the west, and to the south, for each px it stands up the picture. The
## modelled people's long shadow falls half their height each way, and their pictures show 0.766 px
## of height for each of the model's, since their camera looks down 40 degrees
## (`docs/evidence/speckled-magpie-blender-walker-2026-12-13/shadow.py`): 0.5 / 0.766.
const FALL := 0.65

const TILE := float(Tuning.TILE_SIZE)
## How deep a thing is from front to back, in px of its picture: its shadow is its outline's and that of
## everything up to so far behind it, so that a cabinet's falls from its west side as well as from its
## front, and a chimney's is as broad as the chimney.
const DEPTH := 8.0
const ATLAS_GROUP := &"buildings"
## How far the traced outline may stand from the picture's own edge, in px: an outline of a few
## corners in place of one for every pixel.
const OUTLINE_SLACK := 0.75
## How opaque a pixel is to belong to the thing rather than to a soft shade drawn round its foot.
const SOLID_ALPHA := 0.5

## A duct's height on the roof and half its width, in px: the sections `Building.RoofObject` draws are
## 10px across, and a run from west to east covers the 10px north of its foot line.
const DUCT_HEIGHT := 14.0
const DUCT_HALF_WIDTH := 5.0

var _atlas: AtlasLibrary
## Every picture a thing on a roof may show, all of them traced at the first ask, since reading the
## page they share is the dear part.
var _pictures: Array[StringName] = []
var _outlines: Dictionary = {}
var _cast: Dictionary = {}

func _init(atlas: AtlasLibrary, pictures: Array[StringName]) -> void:
	_atlas = atlas
	_pictures = pictures

## The shadow of the thing showing `picture` at `scale`, about its foot. `duct_links` is a duct
## section's neighbors as bits 0 to 3 (west, east, south, north), or -1 for anything else.
func shadow_of(picture: StringName, scale: float, duct_links := -1) -> ShadeArea:
	var key := "%s:%.3f:%d" % [picture, scale, duct_links]
	if not _cast.has(key):
		_cast[key] = _duct_shadow(duct_links) if duct_links >= 0 else _pressed(picture, scale)
	var area: ShadeArea = _cast[key]
	return area

func _pressed(picture: StringName, scale: float) -> ShadeArea:
	if _outlines.is_empty():
		_trace_all()
	var area := ShadeArea.new()
	var outlines: Array[PackedVector2Array] = []
	outlines.assign(_outlines.get(picture, []))
	# The thing stands on its lowest solid row, which a soft shade round its foot can leave above the
	# picture's bottom edge.
	var ground := -INF
	for outline in outlines:
		for at in outline:
			ground = maxf(ground, at.y)
	for outline in outlines:
		var front := PackedVector2Array()
		for at in outline:
			front.append(_where_it_falls(Vector2(at.x, ground) * scale, (ground - at.y) * scale))
		var back := Vector2(0.0, -DEPTH * scale)
		var swept := front
		for i in front.size():
			swept = _joined(swept, PackedVector2Array([front[i - 1], front[i], front[i] + back,
					front[i - 1] + back]))
		area.lay(swept)
	return area

## The outline round `one` and `other`, which overlap or share an edge. A gap closed in by the two is
## filled: a shadow is cut against every roof and every other shadow round it, so it is kept to one
## outline.
static func _joined(one: PackedVector2Array, other: PackedVector2Array) -> PackedVector2Array:
	var largest := one
	for outline in Geometry2D.merge_polygons(one, other):
		if ShadeArea.size_of(outline) > ShadeArea.size_of(largest):
			largest = outline
	return largest

## Where the light drops a point standing `height` over the spot `over`.
static func _where_it_falls(over: Vector2, height: float) -> Vector2:
	return over + Vector2(-FALL, FALL) * height

## Every picture's outline about its foot, the middle of its bottom edge.
func _trace_all() -> void:
	var page := _atlas.page_image(ATLAS_GROUP)
	if page == null:
		return
	for picture in _pictures:
		var rect := AtlasTable.baked().region_rect(picture)
		var solid := BitMap.new()
		solid.create_from_image_alpha(page.get_region(rect), SOLID_ALPHA)
		var foot := Vector2(rect.size.x * 0.5, rect.size.y)
		var outlines: Array[PackedVector2Array] = []
		for outline in solid.opaque_to_polygons(Rect2i(Vector2i.ZERO, rect.size), OUTLINE_SLACK):
			outlines.append(Transform2D(0.0, -foot) * outline)
		_outlines[picture] = outlines

## A duct section's shadow: each of its two runs is a box `DUCT_HEIGHT` tall on the ground it covers.
static func _duct_shadow(links: int) -> ShadeArea:
	var west := (links & 1) != 0
	var east := (links & 2) != 0
	var south := (links & 4) != 0
	var north := (links & 8) != 0
	var half := TILE * 0.5
	var area := ShadeArea.new()
	if north or south:
		var top := -TILE if north else -half
		area.lay(_box_shadow(Rect2(-DUCT_HALF_WIDTH, top, DUCT_HALF_WIDTH * 2.0, -top)))
	if west or east:
		var left := -half if west else -DUCT_HALF_WIDTH
		var right := half if east else DUCT_HALF_WIDTH
		area.lay(_box_shadow(Rect2(left, -DUCT_HALF_WIDTH * 2.0, right - left, DUCT_HALF_WIDTH * 2.0)))
	return area

## The shadow of a box `DUCT_HEIGHT` tall standing on `base`: the ground it covers and everything
## between that and where its top falls.
static func _box_shadow(base: Rect2) -> PackedVector2Array:
	var points := ShadeArea.corners(base)
	for at in ShadeArea.corners(base):
		points.append(_where_it_falls(at, DUCT_HEIGHT))
	var hull := Geometry2D.convex_hull(points)
	hull.remove_at(hull.size() - 1)
	return hull
