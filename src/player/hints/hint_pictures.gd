class_name HintPictures
extends RefCounted
## **The one place that says which in-game picture each hint shows**, taken from where the street
## takes it so that the bubble over her shows the thing as she sees it in the street, not an icon in
## its likeness (speckled-elk #1811: "the graphics don't look like the in-game counterparts so that's
## very confusing"). A baked region of the atlas pages (a tree, the closure's barrier and sign, the
## chalk mark, an event's silhouette), or a ground tile of the street's own tile set
## (`GroundTilePictures`: the crosswalk, between its curbs).
##
## **A subject wins**: the very thing a hint is about, handed as its silhouette (region names, back
## to front, laid over one canvas the way the badge lays a body and its wheels), when the watcher
## has one: the barrier she is against, the thing under the amber caret, the door in sight. With no
## subject, a hint has its fixed picture; a hint with neither has none (null) and no bubble goes up.
##
## *Proposed, not asked for*, open to the player's overturn: the park tree for the way back to the
## route, which has no single thing to show, and the crosswalk for crossing the street, which shares
## the crosswalk bubble's picture, and the crosswalk between its curbs (a quarter of plain road past
## each end of the stripes, laid the way its street runs) as the picture that reads at the bubble's
## size.

## How many panels of the closure's barrier the closure picture stands side by side.
const CLOSURE_PANELS := 3
## How far below the middle panel's foot the closure's sign stands, as `ClosureMarker` stands it.
const SIGN_DROP := 2.0
## How much of the chalk mark's region is left out on each side: its drawing stands four pixels in
## from the edge, so this keeps its outer curve and a pixel of margin.
const CHALK_MARGIN := 3.0
## How many times the chalk mark is laid, one over the other.
const CHALK_PASSES := 2
## The crosswalk's width across its street, in tiles: the street's two carriageway tiles.
const CROSSWALK_ACROSS_TILES := 2
## How many crosswalk tiles lie along the street where it runs up the screen, and where it runs across
## the screen (one more, so the stripes are wider than the arrow that lies on them).
const CROSSWALK_ALONG_UP := 2
const CROSSWALK_ALONG_ACROSS := 3
## The part of a tile the curb on each side of the crosswalk shows (the half nearest the road), and
## the plain road past each end of the stripes, both as fractions of a tile.
const CURB_PART := 0.5
const RIM_PART := 0.25

var _atlas: AtlasLibrary
var _ground: GroundTilePictures

## `atlas` holds the pages the pictures are regions of (acquired by the bubble that lays them),
## `ground` answers the street's own tiles.
func _init(atlas: AtlasLibrary, ground: GroundTilePictures) -> void:
	_atlas = atlas
	_ground = ground

## The picture hint `kind` shows, over `subject` where the watcher has one, each of its layers in the
## colour `tints` gives it (the colour the street draws that body in; white where `tints` is short);
## null where neither answers. `direction` is the way across the street for the two crosswalk hints,
## which lay the crosswalk the way its street runs on the screen: up or down (the street runs across
## the screen) or left or right (it runs up the screen); zero, where none is known, lays it upright.
func of(kind: HintKind.Kind, subject: Array[StringName], tints: Array[Color] = [],
		direction := Vector2i.ZERO) -> HintPicture:
	if not subject.is_empty():
		return _silhouette(subject, tints)
	match kind:
		HintKind.Kind.WAY_TO_PARK, HintKind.Kind.BACK_TO_ROUTE:
			return _silhouette([TreePictures.region(0)] as Array[StringName])
		HintKind.Kind.USE_ZEBRA, HintKind.Kind.CROSS_STREET:
			return _crosswalk(direction.y != 0)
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

## **The crosswalk between its two curbs**, laid the way its street runs on the screen, all of it the
## street's own tiles (`GroundTilePictures`): across the street a half curb tile, the crosswalk's
## tiles and a half curb tile; along it a quarter tile of plain road past each end of the stripes.
## `across_the_screen` is a street that runs across the screen (she crosses it up or down), the
## stripes lying stacked between a curb above and one below; otherwise the street runs up the screen
## and the stripes stand upright between a curb on the left and one on the right. Null where the
## street's set lacks one of the tiles.
func _crosswalk(across_the_screen: bool) -> HintPicture:
	var stripes := _ground.tile(
			GroundTiles.CROSSING_H if across_the_screen else GroundTiles.CROSSING_V)
	var road := _ground.tile(GroundTiles.ROAD)
	var first_curb := _ground.tile(
			GroundTiles.SIDEWALK_KERB_S if across_the_screen else GroundTiles.SIDEWALK_KERB_E)
	var last_curb := _ground.tile(
			GroundTiles.SIDEWALK_KERB_N if across_the_screen else GroundTiles.SIDEWALK_KERB_W)
	if stripes == null or road == null or first_curb == null or last_curb == null:
		return null
	var unit := stripes.get_size().x
	var curb := unit * CURB_PART
	var rim := unit * RIM_PART
	var along_tiles := CROSSWALK_ALONG_ACROSS if across_the_screen else CROSSWALK_ALONG_UP
	var across_length := curb * 2.0 + unit * CROSSWALK_ACROSS_TILES
	var along_length := rim * 2.0 + unit * along_tiles
	var picture := HintPicture.new(_oriented(across_the_screen, across_length, along_length))
	var stripes_at := curb
	var last_curb_at := curb + unit * CROSSWALK_ACROSS_TILES
	var y := 0.0
	while y < along_length:
		var length := minf(unit, along_length - y)
		_lay(picture, across_the_screen, first_curb, 0.0, curb, curb, y, length)
		_lay(picture, across_the_screen, last_curb, last_curb_at, curb, 0.0, y, length)
		y += unit
	for i in CROSSWALK_ACROSS_TILES:
		var at := stripes_at + unit * i
		_lay(picture, across_the_screen, road, at, unit, 0.0, 0.0, rim)
		_lay(picture, across_the_screen, road, at, unit, 0.0, along_length - rim, rim)
		for j in along_tiles:
			_lay(picture, across_the_screen, stripes, at, unit, 0.0, rim + unit * j, unit)
	return picture

## A size or position given as (across the street, along it) as it lies on the screen.
func _oriented(across_the_screen: bool, across: float, along: float) -> Vector2:
	return Vector2(along, across) if across_the_screen else Vector2(across, along)

## Lays the part of `tile` that is `across_size` wide across the street, from `part_across` of the
## tile, and `along_size` long along it from the tile's start, at `across_at` and `along_at` of the
## picture.
func _lay(picture: HintPicture, across_the_screen: bool, tile: Texture2D, across_at: float,
		across_size: float, part_across: float, along_at: float, along_size: float) -> void:
	var rect := Rect2(_oriented(across_the_screen, across_at, along_at),
			_oriented(across_the_screen, across_size, along_size))
	var part := Rect2(_oriented(across_the_screen, part_across, 0.0),
			_oriented(across_the_screen, across_size, along_size))
	if part == Rect2(Vector2.ZERO, tile.get_size()):
		part = Rect2()
	picture.with_layer(tile, rect, Color.WHITE, part)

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
