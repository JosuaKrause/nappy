class_name FallenWall
extends Node2D
## **What is left of a house where one of its walls fell into the street** (`WallFall`), laid over the house by the house itself
## (`Building.lose_a_wall()`): the gap in its roof's edge, or, for the wall whose front is seen, the front open floor by floor with
## the empty windows beside it. The heap in the street is no part of it. A roof is drawn as much farther up the screen than the
## ground as the house is high (`docs/VISUALS.md`, "A fallen house front"), so the gap of a west or an east wall lies that much above
## the heap; at three floors its edge is torn all the way down to it.
##
## Each picture is two, cut from one: the bricks, laid in the color of the house's wall, and everything else over them.

const _FOLDER := "illustrated/house-falls/"
## Where on each gap's picture the roof's edge in the middle of the gap lies, by the side of the house.
const _FEET: Dictionary[WallFall.Wall, Vector2] = {
	WallFall.Wall.NORTH: Vector2(74.0, 8.0), WallFall.Wall.WEST: Vector2(4.0, 70.0), WallFall.Wall.EAST: Vector2(58.0, 70.0),
}
## The middle of an open front on its picture, and how far over the head of the wall the picture begins, where the roof is torn back.
const _OPEN_MIDDLE := 100.0
const _OVER_THE_WALL := 40.0
## The floors at which the gap of a side wall and its heap do not meet, so that the edge between them is torn.
const _TORN_AT := 3
## The most floors there is an open front for, and at which a torn edge reaches from the gap down to the heap.
const _MOST_FLOORS := 3
## How far a roof reaches past its lot over the sidewalk behind it, where the gap of a north wall is.
const _PAST_THE_LOT := 16.0

var _atlas: AtlasLibrary
## Its bricks and what lies over them.
var _pictures: Array[StringName]
var _at: Vector2
var _color: Color
## The top left corners of the windows with nothing left in them, in the house's own space.
var _empty: Array[Vector2] = []

## What the house on `footprint`, standing on its own origin at `origin`, shows of `fall`. `empty` are the corners of the windows beside an
## open front.
func _init(fall: WallFall, origin: Vector2, footprint: Vector2, empty: Array[Vector2], library: AtlasLibrary) -> void:
	name = "FallenWall"
	_atlas = library
	_empty = empty
	_color = Palette.building_wall(fall.bricks())
	_pictures = _pictures_of(fall.side(), fall.floors())
	var middle := fall.middle() - origin
	var high := fall.floors() * CityKit.FLOOR
	match fall.side():
		WallFall.Wall.SOUTH:
			_at = Vector2(middle.x - _OPEN_MIDDLE, -high - _OVER_THE_WALL)
		WallFall.Wall.NORTH:
			_at = Vector2(middle.x, -footprint.y - _PAST_THE_LOT) - _FEET[fall.side()]
		_:
			var edge := footprint.x * (0.5 if fall.side() == WallFall.Wall.EAST else -0.5)
			_at = Vector2(edge, middle.y - high) - _FEET[fall.side()]

## Whether there are pictures that show a house of `floors` floors without its `wall`. The gap of a north wall says nothing of how high
## the house is, so that one does for every house.
static func shows(wall: WallFall.Wall, floors: int) -> bool:
	return wall == WallFall.Wall.NORTH or floors <= _MOST_FLOORS

## The name of the picture of the `wall` of a house of `floors` floors, less its folder and which of the two it is.
static func _picture_of(wall: WallFall.Wall, floors: int) -> String:
	if wall == WallFall.Wall.SOUTH:
		return "open_front_%d" % floors
	var torn := wall != WallFall.Wall.NORTH and floors >= _TORN_AT
	return "gap_front_%s%s" % [WallFall.word_for(wall), "_torn" if torn else ""]

## The two pictures of a house of `floors` floors without its `wall`, the bricks and what lies over them, by their names on the page.
static func _pictures_of(wall: WallFall.Wall, floors: int) -> Array[StringName]:
	var named := _FOLDER + _picture_of(wall, floors)
	return [StringName(named + "_bricks"), StringName(named + "_rest")]

func _enter_tree() -> void:
	_atlas.acquire(StreetLoop.FALLS_PAGE)

func _exit_tree() -> void:
	_atlas.release(StreetLoop.FALLS_PAGE)

func _draw() -> void:
	draw_texture(_atlas.region(_pictures[0]), _at, _color)
	draw_texture(_atlas.region(_pictures[1]), _at)
	for n in _empty.size():
		draw_texture(_atlas.region(StringName(_FOLDER + "window_%s" % "abc"[n % 3])), _empty[n])
