class_name StreetLoop
extends RefCounted
## **What shuts a street from house to house and never stands still, rendered from a model**, one row a thing (`of()`): how
## long the ground it shuts is along its street, and for each of the four streets it may stand on, one running across the
## screen or up it, with a road or without one, the parts it is drawn in (`Loop.parts()`): what stands still, a picture each or a piece
## of one, and what moves, a loop of pictures no larger than it needs. The pictures are at 25 px to a metre, beside her
## (`art/illustrated/burst-water-main/`; `docs/GRAPHICS.md`, "The burst water main").
##
## **Its place is the middle of the ground it shuts**: a rectangle as wide as its street, from the outer foot of one row of
## barricades to the outer foot of the other (`half_extents()`), so that nobody walks through a barricade.
##
## The pictures that move hold numbers in place of colors (`AtlasLibrary.material_of()`); those that stand still hold
## their colors.
##
## Data, with no scene: the pictures are named and never loaded.

## How long one picture stands: 20 a second, the pace of everything that moves by itself in a model's pictures.
const SECONDS_A_PICTURE := 0.05
const _FOLDER := "illustrated/burst-water-main/"
## How long the ground of the burst water main is, along a street running across and along one running up.
const _MAIN_ACROSS := 226.0
const _MAIN_UP := 146.0
const _WATER_PICTURES := 48
## A row of barricades on a street running across, seen from its end: how wide its canvas is, the line of it on the middle of the
## street, and the lines under the feet of each of its sixteen trestles, two to a barricade, from the upper house down
## (`StreetFilling.one_under_the_other()`).
const _ROW_WIDTH := 23.0
const _MIDDLE_OF_THE_ROW := 148.0
const _UNDER_THE_TRESTLES: Array[float] = [34.0, 61.0, 70.0, 96.0, 106.0, 121.0, 130.0, 145.0, 153.0, 168.0, 177.0, 192.0, 202.0, 228.0,
		237.0, 264.0]


## A part of it that is sorted by itself: one picture that stands still or a piece of one, or the pictures of a round, all of one size.
class Part extends RefCounted:
	var _pictures: Array[String]
	var _middle: Vector2
	var _piece: StreetFilling.Piece
	var _color := Color.WHITE
	var _is_a_shadow := false

	func _init(pictures_of_it: Array[String], on_the_picture: Vector2, piece_of_it: StreetFilling.Piece) -> void:
		_pictures = pictures_of_it
		_middle = on_the_picture
		_piece = piece_of_it

	func pictures() -> Array[String]:
		return _pictures

	## The same part laid in `color`, which its picture is multiplied by.
	func in_the_color(color: Color) -> Part:
		_color = color
		return self

	## The same part as the shadow the thing casts, laid on the ground under everything that stands there.
	func as_a_shadow() -> Part:
		_is_a_shadow = true
		return in_the_color(Palette.SHADOW)

	func color() -> Color:
		return _color

	func is_a_shadow() -> bool:
		return _is_a_shadow

	## The picture at `seconds` on the thing's own clock, from 0.
	func picture_at(seconds: float) -> String:
		return _pictures[posmod(floori(seconds / SECONDS_A_PICTURE), _pictures.size())]

	## The point that lies on the middle of the thing's ground, from the top left of its canvas; off the canvas for a part
	## that stands away from there.
	func middle() -> Vector2:
		return _middle

	## What of its canvas it shows, and how far below the middle of the thing's ground it is sorted against her and everything
	## else that stands on the street.
	func piece() -> StreetFilling.Piece:
		return _piece


## It on one kind of street.
class Loop extends RefCounted:
	var _parts: Array[Part] = []

	func _init(parts_of_it: Array[Part]) -> void:
		_parts = parts_of_it

	## Its parts in the order they are drawn where they are sorted alike.
	func parts() -> Array[Part]:
		return _parts

	## One round of what moves, in seconds.
	func lasts() -> float:
		var most := 0
		for part in _parts:
			most = maxi(most, part.pictures().size())
		return most * SECONDS_A_PICTURE

	## Every picture of it, once.
	func pictures() -> Array[String]:
		var found: Array[String] = []
		for part in _parts:
			for named in part.pictures():
				if not named in found:
					found.append(named)
		return found


var _look: EventDef.Look
## How long its ground is along a street running across and along one running up, in px as seen.
var _long_across: float
var _long_up: float
## Its loops by the street: across, up, across with no road, up with no road.
var _loops: Array[Loop] = []


func _init(look_of_it: EventDef.Look, long_across: float, long_up: float, loops: Array[Loop]) -> void:
	_look = look_of_it
	_long_across = long_across
	_long_up = long_up
	_loops = loops


## A fallen house front (`WallFall`): how long its heap is along a street running across and along one running up, less the bricks that
## lie loose round it, which she steps over; where the middle of the street lies on each heap's picture and on its shadow's, by the wall
## that fell; and how far below that it is sorted. The page all pictures of a fall are on, a house's gap among them.
const FALLS_PAGE := &"house_falls"
const _FALLS_FOLDER := "illustrated/house-falls/"
const _HEAP_ACROSS := 128.0
const _HEAP_UP := 84.0
const _HEAP_FOOT_ACROSS := 118.0
const _HEAP_FOOT_UP := 24.0
const _HEAPS := {
	WallFall.Wall.NORTH: [Vector2(89.0, 124.0), Vector2(90.0, 122.0)],
	WallFall.Wall.SOUTH: [Vector2(88.0, 139.0), Vector2(89.0, 122.0)],
	WallFall.Wall.WEST: [Vector2(146.0, 71.0), Vector2(148.0, 55.0)],
	WallFall.Wall.EAST: [Vector2(146.0, 71.0), Vector2(157.0, 55.0)],
}

static var _every: Dictionary[StringName, StreetLoop] = _make_all()


static func _make_all() -> Dictionary[StringName, StreetLoop]:
	var every: Dictionary[StringName, StreetLoop] = {
		&"burst_water_main": StreetLoop.new(EventDef.Look.BURST_MAIN, _MAIN_ACROSS, _MAIN_UP, [
			_main("across", Vector2(86.0, 67.0), false),
			_main("up", Vector2(63.0, 63.0), true),
			_main("paved_across", Vector2(74.0, 54.0), false),
			_main("paved_up", Vector2(79.0, 64.0), true),
		]),
	}
	for wall: WallFall.Wall in _HEAPS:
		for bricks in Palette.colors_of_brick():
			every[WallFall.heap_of(wall, bricks)] = _a_heap(wall, bricks)
	return every


## The heap of a fallen `wall` in the color `bricks`. It fits only a street that runs before that wall; on the other kind it is the heap
## of the wall that would face it there, so that a row nobody has a house for still shuts either street.
static func _a_heap(wall: WallFall.Wall, bricks: int) -> StreetLoop:
	var is_across := wall in [WallFall.Wall.NORTH, WallFall.Wall.SOUTH]
	var across := _heap_of(wall if is_across else WallFall.Wall.NORTH, bricks, _HEAP_FOOT_ACROSS)
	var up := _heap_of(WallFall.Wall.WEST if is_across else wall, bricks, _HEAP_FOOT_UP)
	return StreetLoop.new(EventDef.Look.COLLAPSED_FRONTAGE, _HEAP_ACROSS, _HEAP_UP, [across, up, across, up])


## Its shadow, its bricks in the color of the wall they come off, and over them everything that is no brick.
static func _heap_of(wall: WallFall.Wall, bricks: int, foot: float) -> Loop:
	var named := "heap_front_" + WallFall.word_for(wall)
	var middle: Vector2 = _HEAPS[wall][0]
	return Loop.new([
		Part.new([_FALLS_FOLDER + named + "_shadow"], _HEAPS[wall][1] as Vector2, _whole(0.0)).as_a_shadow(),
		Part.new([_FALLS_FOLDER + named + "_bricks"], middle, _whole(foot)).in_the_color(Palette.building_wall(bricks)),
		Part.new([_FALLS_FOLDER + named + "_rest"], middle, _whole(foot)),
	])


## The burst water main on the street `named`: the hole it washed out, whose picture has the middle of the shut ground at
## `middle`, the water in it, and the two rows of barricades. The hole and its water lie flat, so they are sorted from where
## their picture begins. A row across a street that runs up stands on a line; one along the screen's height goes away from the
## camera and she comes to it from the side, so each of its trestles stands at its own feet, before her or behind her.
static func _main(named: String, middle: Vector2, runs_up: bool) -> Loop:
	var water: Array[String] = []
	for n in _WATER_PICTURES:
		water.append("%s%s_%02d" % [_FOLDER, named, n])
	var parts: Array[Part] = [_still(named + "_hole", middle, _whole(-middle.y)), Part.new(water, middle, _whole(-middle.y))]
	if runs_up:
		parts.append(_still("barrier_above", Vector2(144.0, 108.0), _whole(-67.0)))
		parts.append(_still("barrier_below", Vector2(144.0, -26.0), _whole(68.0)))
	else:
		parts.append_array(_a_row("barrier_left", 115.0))
		parts.append_array(_a_row("barrier_right", -92.0))
	return Loop.new(parts)


static func _still(named: String, middle: Vector2, piece: StreetFilling.Piece) -> Part:
	return Part.new([_FOLDER + named], middle, piece)


## The whole of a picture, sorted `foot` below the middle of the ground.
static func _whole(foot: float) -> StreetFilling.Piece:
	return StreetFilling.Piece.new([Rect2()], foot)


## The row of barricades `named` on a street running across, a part a trestle; the middle of the ground is `middle` to the right of
## its canvas's left edge.
static func _a_row(named: String, middle: float) -> Array[Part]:
	var trestles: Array[Part] = []
	for piece in StreetFilling.one_under_the_other(Vector2(0.0, _ROW_WIDTH), _UNDER_THE_TRESTLES, _MIDDLE_OF_THE_ROW):
		trestles.append(_still(named, Vector2(middle, _MIDDLE_OF_THE_ROW), piece))
	return trestles


## The row named `thing`.
static func of(thing: StringName) -> StreetLoop:
	return _every[thing]


## Every picture `look_of_it` is drawn from in the street, whichever of its rows stands there.
static func pictures_of(look_of_it: EventDef.Look) -> Array[String]:
	var found: Array[String] = []
	for loop: StreetLoop in _every.values():
		if loop._look == look_of_it:
			for named in loop._pictures_in_the_street():
				if not named in found:
					found.append(named)
	return found


## The row the game draws `look_of_it` from, the first of them where it has several, or null for a look that is drawn another way.
static func drawn_as(look_of_it: EventDef.Look) -> StreetLoop:
	for thing in _every:
		if _every[thing]._look == look_of_it:
			return _every[thing]
	return null


## Half its ground as seen, along its street by across it, on a street `street_px` wide from house to house that runs up
## the screen where `runs_up`.
func half_extents(runs_up: bool, street_px: float) -> Vector2:
	return Vector2(_long_up if runs_up else _long_across, street_px) * 0.5


## Its pictures on a street running up the screen where `runs_up`, one with no road where `is_paved`.
func on_a_street(runs_up: bool, is_paved: bool) -> Loop:
	return _loops[(1 if runs_up else 0) + (2 if is_paved else 0)]


## The picture that stands for it in a thought bubble and in a badge: the hole with its water, in its colors on the events'
## own page. Those lay every picture as it is on its page, and no picture of numbers is one that can be laid so.
func icon() -> String:
	return (_FALLS_FOLDER if _look == EventDef.Look.COLLAPSED_FRONTAGE else _FOLDER) + "icon"


## Every picture it is drawn from in the street.
func _pictures_in_the_street() -> Array[String]:
	var found: Array[String] = []
	for loop in _loops:
		found.append_array(loop.pictures())
	return found
