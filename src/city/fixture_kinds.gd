class_name FixtureKinds
extends RefCounted
## **What each kind of street fixture is, one row a kind** (`Row`): how large its foot is, how it stands
## behind the road, which picture it is drawn as for the way it faces and which long shadow it casts. The
## placer that sites a fixture (`StreetFixturePlan`) and the node that draws it (`FixtureSprite`) read the
## one row, so the foot that is kept clear and the foot that is drawn are one size.
##
## **Data, with no scene**: the pictures are named and never loaded, so the placer asks it with no page of
## the atlas there. A street tree has no row: its sizes are `TreePictures`'.

## One kind's row: values set once and read through their methods.
class Row extends RefCounted:
	var _foot := Vector2.ZERO
	var _behind_the_road := 0.0
	var _picture := ""
	var _lit_picture := ""
	var _feet: Dictionary[Vector2i, Vector2] = {}
	var _shadow := ""
	var _shadow_foot := Vector2.ZERO

	## A kind whose foot is `foot` px across and deep, standing `behind_the_road` px behind the edge of a road,
	## drawn as the region `picture`, or `lit_picture` while it is lit, and casting the region `shadow`, each
	## with `%s` where the word of the way it faces goes; `feet` is where the middle of the foot lies on the
	## picture of each way, lit or not, and `shadow_foot` where it lies on every shadow, in px from the top
	## left corner.
	func _init(foot: Vector2, behind_the_road: float, picture: String, lit_picture: String,
			feet: Dictionary[Vector2i, Vector2], shadow: String, shadow_foot: Vector2) -> void:
		_foot = foot
		_behind_the_road = behind_the_road
		_picture = picture
		_lit_picture = lit_picture
		_feet = feet
		_shadow = shadow
		_shadow_foot = shadow_foot

	## Half the foot's width and half its depth on the ground, in px.
	func foot_half_extents() -> Vector2:
		return _foot * 0.5

	## The ground between the edge of the road and the near edge of the foot, in px.
	func behind_the_road() -> float:
		return _behind_the_road

	## The region it is drawn as, turned toward `way`, lit or not.
	func picture(way: Vector2i, lit := false) -> StringName:
		return StringName((_lit_picture if lit else _picture) % FixtureKinds.WORDS[way])

	## Where the middle of its foot lies on that picture, in px from the picture's top left corner.
	func foot_on_picture(way: Vector2i) -> Vector2:
		return _feet[way]

	## The region of the long shadow it casts, turned toward `way`.
	func shadow(way: Vector2i) -> StringName:
		return StringName(_shadow % FixtureKinds.WORDS[way])

	## Where the middle of its foot lies on a shadow's picture, in px from the top left corner.
	func foot_on_shadow() -> Vector2:
		return _shadow_foot

## The word of each way in a picture's name: down the screen is south, toward the viewer.
const WORDS: Dictionary[Vector2i, String] = {
	Vector2i.DOWN: "south",
	Vector2i.RIGHT: "east",
	Vector2i.UP: "north",
	Vector2i.LEFT: "west",
}

## Where the middle of a street lamp's foot lies on its picture of each way.
const _LAMP_FEET: Dictionary[Vector2i, Vector2] = {
	Vector2i.DOWN: Vector2(9.0, 82.0),
	Vector2i.RIGHT: Vector2(9.0, 86.0),
	Vector2i.UP: Vector2(9.0, 93.0),
	Vector2i.LEFT: Vector2(26.0, 86.0),
}

## The row of `kind`, or null for a kind that has none, a street tree. Made anew for whoever asks, so a
## reader that asks it often keeps the one it got.
static func of(kind: Fixture.Kind) -> Row:
	return _street_lamp() if kind == Fixture.Kind.STREET_LAMP else null

## **The street lamp**: a foot of 12 by 8 px under a shaft that rises 83, its arm reaching out to the side it
## faces. 6 px behind the road's edge it stands on the sidewalk's outer rim, where her path and the
## walkers' lanes leave it beside them. No yellow or orange is in its dark picture, so it is not read as a mark;
## its lit picture differs from it in the glass alone, on the same canvas.
static func _street_lamp() -> Row:
	return Row.new(Vector2(12.0, 8.0), 6.0, "illustrated/street-fixtures/street_lamp_%s",
			"illustrated/street-fixtures/street_lamp_%s_lit", _LAMP_FEET,
			"illustrated/long-shadows/street_lamp_%s", Vector2(69.0, 4.0))
