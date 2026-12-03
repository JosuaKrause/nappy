class_name HintPictures
extends RefCounted
## **The one place that says which in-game picture each hint shows**, taken from where the street
## takes it so that the bubble over her shows the thing as she sees it in the street, not an icon in
## its likeness (speckled-elk #1811: "the graphics don't look like the in-game counterparts so that's
## very confusing"). A baked region of the atlas pages (a tree, the closure's barrier and sign, the
## chalk mark, an event's silhouette), or for the crosswalk a glyph of its own on the `ui` page, drawn
## in the crosswalk tile's colours and the pram's (inbox #1952 in woolly-plover: "the zebra
## crossing does not make a good glyph. is there a better way?").
##
## **A subject wins**: the very thing a hint is about, handed as its silhouette (region names, back
## to front, laid over one canvas the way the badge lays a body and its wheels), when the watcher
## has one: the barrier she is against, the thing under the amber caret, the door in sight. With no
## subject, a hint has its fixed picture; a hint with neither has none (null) and no bubble goes up.
##
## *Proposed, not asked for*, open to the player's overturn: the park tree for the way back to the
## route, which has no single thing to show; the pram on a short band of bold stripes between their
## curbs for using the crosswalk, and the same stripes with no pram for crossing the street, whose
## slim arrow lies on them in the pram's place (the pram under the arrow blurs into one shape at
## the bubble's size); and one glyph on every street, a signalled crossing on the main road
## included, since the glyph says *cross here* and not which crossing the street paints.

## How many panels of the closure's barrier the closure picture stands side by side.
const CLOSURE_PANELS := 3
## How far below the middle panel's foot the closure's sign stands, as `ClosureMarker` stands it.
const SIGN_DROP := 2.0
## How much of the chalk mark's region is left out on each side: its drawing stands four pixels in
## from the edge, so this keeps its outer curve and a pixel of margin.
const CHALK_MARGIN := 3.0
## How many times the chalk mark is laid, one over the other.
const CHALK_PASSES := 2
## The crosswalk glyphs, regions of the `ui` page, each drawn for the way its street runs on the
## screen: `UPRIGHT` where the street runs up the screen (she crosses it left or right), `STACKED`
## where it runs across it (she crosses it up or down). The bare stripes between their curbs, and
## the same with the pram standing on them as the game draws it pushed that way.
const CROSSWALK_UPRIGHT := &"ui/hint_crosswalk_upright"
const CROSSWALK_STACKED := &"ui/hint_crosswalk_stacked"
const CROSSWALK_PRAM_UPRIGHT := &"ui/hint_crosswalk_pram_upright"
const CROSSWALK_PRAM_STACKED := &"ui/hint_crosswalk_pram_stacked"

var _atlas: AtlasLibrary

## `atlas` holds the pages the pictures are regions of (acquired by the bubble that lays them).
func _init(atlas: AtlasLibrary) -> void:
	_atlas = atlas

## The picture hint `kind` shows, over `subject` where the watcher has one, each of its layers in the
## colour `tints` gives it (the colour the street draws that body in; white where `tints` is short);
## null where neither answers. `direction` is the way across the street for the two crosswalk hints,
## which lay the crosswalk glyph the way its street runs on the screen: up or down (the street runs
## across the screen) or left or right (it runs up the screen); zero, where none is known, lays it
## upright.
func of(kind: HintKind.Kind, subject: Array[StringName], tints: Array[Color] = [],
		direction := Vector2i.ZERO) -> HintPicture:
	if not subject.is_empty():
		return _silhouette(subject, tints)
	match kind:
		HintKind.Kind.WAY_TO_PARK, HintKind.Kind.BACK_TO_ROUTE:
			return _silhouette([TreePictures.region(0)] as Array[StringName])
		HintKind.Kind.USE_ZEBRA:
			return _silhouette([CROSSWALK_PRAM_STACKED if direction.y != 0
					else CROSSWALK_PRAM_UPRIGHT] as Array[StringName])
		HintKind.Kind.CROSS_STREET:
			return _silhouette([CROSSWALK_STACKED if direction.y != 0
					else CROSSWALK_UPRIGHT] as Array[StringName])
		HintKind.Kind.TURN_BACK:
			return _closure()
		HintKind.Kind.CHALK_MARK:
			return _chalk_mark()
	return null

## The regions `names` laid over one canvas the size of the first, back to front.
func _silhouette(names: Array[StringName], tints: Array[Color] = []) -> HintPicture:
	var body := _atlas.region(names[0])
	if body == null:
		return null
	var picture := HintPicture.new(body.get_size())
	for i in names.size():
		var layer := _atlas.region(names[i])
		if layer == null:
			return null
		picture.with_layer(layer, Rect2(Vector2.ZERO, body.get_size()),
				tints[i] if i < tints.size() else Color.WHITE)
	return picture

## The closure's barrier, `CLOSURE_PANELS` panels edge to edge, with its closed sign standing on
## the middle one.
func _closure() -> HintPicture:
	var panel := _atlas.region(ClosureMarker.FENCE_ACROSS)
	var sign_picture := _atlas.region(ClosureMarker.SIGN)
	if panel == null or sign_picture == null:
		return null
	var foot := maxf(panel.get_size().y, sign_picture.get_size().y - SIGN_DROP)
	var picture := HintPicture.new(Vector2(panel.get_size().x * CLOSURE_PANELS, foot + SIGN_DROP))
	for i in CLOSURE_PANELS:
		picture.with_layer(panel, Rect2(Vector2(panel.get_size().x * i, foot - panel.get_size().y),
				panel.get_size()))
	var middle := panel.get_size().x * (CLOSURE_PANELS / 2) \
			+ (panel.get_size().x - sign_picture.get_size().x) * 0.5
	return picture.with_layer(sign_picture, Rect2(
			Vector2(middle, foot + SIGN_DROP - sign_picture.get_size().y), sign_picture.get_size()))

## The chalk mark alone, the picture the game lays on the alley's floor, in the outline's near-black:
## chalk is off-white and cannot be seen on the bubble's paper, so the layer tint (a multiply) turns
## it to ink, laid twice because one pass at the chalk's own opacity is faint at the bubble's size.
## The picture is the mark's drawing and a pixel of margin, `CHALK_MARGIN` inside the region's own
## edge, so it is fitted by the drawing and not by its empty border.
func _chalk_mark() -> HintPicture:
	var mark := _atlas.region(ContactPoint.MARK)
	if mark == null:
		return null
	var margin := Vector2.ONE * CHALK_MARGIN
	var picture := HintPicture.new(mark.get_size() - margin * 2.0)
	for i in CHALK_PASSES:
		picture.with_layer(mark, Rect2(-margin, mark.get_size()), Palette.OUTLINE)
	return picture
