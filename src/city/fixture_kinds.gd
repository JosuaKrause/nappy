class_name FixtureKinds
extends RefCounted
## **What each kind of street fixture is, one row a kind** (`Row`): how large its foot is, how it stands
## behind the road, whether it has a body, what it hides, how many of it a city has, and, for a kind that is drawn,
## which picture it is drawn as for the way it faces and which long shadow it casts. The
## placers that site a fixture (`StreetFixturePlan`, `StreetSpots`) and the node that draws it (`FixtureSprite`) read the
## one row, so the foot that is kept clear and the foot that is drawn are one size.
##
## **Which kinds the game lays is `laid()`**, and a kind's site is there whether or not it is laid: laying one more
## moves nothing that stood.
##
## **Data, with no scene**: the pictures are named and never loaded, so the placer asks it with no page of
## the atlas there. A street tree has no row: its sizes are `TreePictures`'. A foot is given as it lies on the screen on
## a street running across and on one running up, where the same thing turned a quarter is as long as the camera shows it.

## The kinds the game lays. A step that shows a kind adds it here; a suite or a probe hands in every kind.
const _LAID: Array[Fixture.Kind] = [Fixture.Kind.STREET_TREE, Fixture.Kind.STREET_LAMP,
		Fixture.Kind.TRAFFIC_LIGHT, Fixture.Kind.WALK_LIGHT]

## One kind's row: values set once and read through their methods.
class Row extends RefCounted:
	var _foot_across := Vector2.ZERO
	var _foot_up := Vector2.ZERO
	var _behind_across := 0.0
	var _behind_up := 0.0
	var _has_a_body := false
	var _hides := 0.0
	var _how_many := 0
	var _picture := ""
	var _lit_picture := ""
	var _glass_picture := ""
	var _ground_light := ""
	var _on_ground: Dictionary[Vector2i, Vector2] = {}
	var _feet: Dictionary[Vector2i, Vector2] = {}
	var _shadow := ""
	var _shadow_foot := Vector2.ZERO

	## A kind whose foot is `foot_across` px on the screen on a street running across and `foot_up` on one running
	## up, its near face `behind_the_road` px behind the edge of the road.
	func _init(foot_across: Vector2, foot_up: Vector2, behind_the_road: float) -> void:
		_foot_across = foot_across
		_foot_up = foot_up
		_behind_across = behind_the_road
		_behind_up = behind_the_road

	## **A kind that is drawn**: as the region `picture`, casting the region `shadow`, each with `%s` where
	## the word of the way it faces goes; `feet` is where the middle of the foot lies on the picture of each
	## way, and `shadow_foot` where it lies on every shadow, in px from the top left corner. Answers the row,
	## for the one that makes it.
	func drawn_as(picture: String, feet: Dictionary[Vector2i, Vector2], shadow: String,
			shadow_foot: Vector2) -> Row:
		_picture = picture
		_feet = feet
		_shadow = shadow
		_shadow_foot = shadow_foot
		return self

	## **A kind that lights up**: lit, it is drawn as `lit_picture`, with `glass_picture` (the lit glass alone,
	## on the same canvas) over it in its own color, each with `%s` for the way's word, and it lays the region
	## `ground_light` on the ground, its middle `on_ground` px from the fixture's place for each way, which
	## is under its head and not under its foot. Answers the row, for the one that makes it.
	func lights_up(lit_picture: String, glass_picture: String, ground_light: String,
			on_ground: Dictionary[Vector2i, Vector2]) -> Row:
		_lit_picture = lit_picture
		_glass_picture = glass_picture
		_ground_light = ground_light
		_on_ground = on_ground
		return self

	## Whether it lights up (`lights_up()`): only then does it have a lit picture, a glass and a light.
	func has_a_light() -> bool:
		return _ground_light != ""

	## The ground its foot covers on the screen, on a street running up the screen where `runs_up` and across it where
	## not, in px.
	func foot(runs_up: bool) -> Vector2:
		return _foot_up if runs_up else _foot_across

	## The ground between the edge of the road and the near face of the foot, in px.
	func behind_the_road(runs_up: bool) -> float:
		return _behind_up if runs_up else _behind_across

	## Whether she and everybody else go round it: true for what is wider than a post and stands at her height.
	func has_a_body() -> bool:
		return _has_a_body

	## How far up the screen from its foot its picture covers whoever stands there, in px; `0` where it hides nobody.
	func hides() -> float:
		return _hides

	## **How many of it a city has**, a start value: the number of mailboxes and relay mailboxes, which are counted out,
	## and for a hydrant, a stand and a bin, which a spot draws, its weight among the three. `0` for the others, whose
	## number follows from the streets or from another kind's.
	func how_many() -> int:
		return _how_many

	## The region it is drawn as, turned toward `way`, lit or not; lit only for a kind that lights up.
	func picture(way: Vector2i, lit := false) -> StringName:
		return StringName((_lit_picture if lit else _picture) % FixtureKinds.WORDS[way])

	## The region of its lit glass alone, turned toward `way`.
	func glass(way: Vector2i) -> StringName:
		return StringName(_glass_picture % FixtureKinds.WORDS[way])

	## The region of the light it lays on the ground, one for every way.
	func ground_light() -> StringName:
		return StringName(_ground_light)

	## Where the middle of that light lies, in px from the fixture's place, turned toward `way`.
	func light_on_ground(way: Vector2i) -> Vector2:
		return _on_ground[way]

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

## Where the ground under a street lamp's head lies from its foot, for the way its arm reaches: the head
## hangs 17 px out over the side it faces, seen as 17 across the screen and 11 up or down it, where the
## pictures show it.
const _LAMP_LIGHT_ON_GROUND: Dictionary[Vector2i, Vector2] = {
	Vector2i.DOWN: Vector2(0.0, 11.0),
	Vector2i.RIGHT: Vector2(17.0, 0.0),
	Vector2i.UP: Vector2(0.0, -11.0),
	Vector2i.LEFT: Vector2(-17.0, 0.0),
}

## Where the middle of a street lamp's foot lies on its picture of each way.
const _LAMP_FEET: Dictionary[Vector2i, Vector2] = {
	Vector2i.DOWN: Vector2(9.0, 82.0),
	Vector2i.RIGHT: Vector2(9.0, 86.0),
	Vector2i.UP: Vector2(9.0, 93.0),
	Vector2i.LEFT: Vector2(26.0, 86.0),
}

## How near the road a thing at the curb stands, in px: the near face of its foot this far behind the road's edge.
const _BEHIND_THE_ROAD := 6.0
## How far behind the road's edge the middle of a bin's foot lies, so that its trash lies on the sidewalk.
const _BINS_MIDDLE_BEHIND := 14.0
## How far a box as high as a mailbox covers behind it.
const _HIDDEN_BEHIND_A_BOX := 20.0

## The kinds the game lays.
static func laid() -> Array[Fixture.Kind]:
	return _LAID

## The row of `kind`, or null for a kind that has none, a street tree. Made anew for whoever asks, so a
## reader that asks it often keeps the one it got. **Each foot is what the kind's picture covers below her head.**
static func of(kind: Fixture.Kind) -> Row:
	match kind:
		Fixture.Kind.STREET_LAMP, Fixture.Kind.SIDE_LAMP:
			return _street_lamp()
		Fixture.Kind.TRAFFIC_LIGHT, Fixture.Kind.WALK_LIGHT:
			return Row.new(Vector2(10.0, 6.0), Vector2(10.0, 6.0), _BEHIND_THE_ROAD)
		Fixture.Kind.HYDRANT:
			return _body(Vector2(50.0, 10.0), Vector2(15.0, 32.0), 50)
		Fixture.Kind.MAILBOX:
			return _body(Vector2(15.0, 10.0), Vector2(16.0, 10.0), 25, _HIDDEN_BEHIND_A_BOX)
		Fixture.Kind.RELAY_BOX:
			return _body(Vector2(15.0, 9.0), Vector2(14.0, 10.0), 12, _HIDDEN_BEHIND_A_BOX)
		Fixture.Kind.NEWS_BOXES:
			return _body(Vector2(36.0, 7.0), Vector2(11.0, 23.0), 0, _HIDDEN_BEHIND_A_BOX)
		Fixture.Kind.BIKE_STAND:
			return _body(Vector2(24.0, 3.0), Vector2(4.0, 16.0), 43)
		Fixture.Kind.BICYCLE:
			return _body(Vector2(44.0, 8.0), Vector2(12.0, 28.0), 0)
		Fixture.Kind.BIN:
			var bin := _body(Vector2(15.0, 10.0), Vector2(15.0, 10.0), 50)
			bin._behind_across = _BINS_MIDDLE_BEHIND - 5.0
			bin._behind_up = _BINS_MIDDLE_BEHIND - 7.5
			return bin
	return null

## A kind with a body, `how_many` of it a city, its picture covering `hides` px behind it.
static func _body(foot_across: Vector2, foot_up: Vector2, how_many: int, hides := 0.0) -> Row:
	var row := Row.new(foot_across, foot_up, _BEHIND_THE_ROAD)
	row._has_a_body = true
	row._how_many = how_many
	row._hides = hides
	return row

## **The street lamp**: a foot of 12 by 8 px under a shaft that rises 83, its arm reaching out to the side it
## faces. 6 px behind the road's edge it stands on the sidewalk's outer rim, where her path and the
## walkers' lanes leave it beside them. No yellow or orange is in its dark picture, so it is not read as a mark;
## its lit picture differs from it in the glass alone, on the same canvas, and the glass picture is those
## pixels of it by themselves.
static func _street_lamp() -> Row:
	return Row.new(Vector2(12.0, 8.0), Vector2(12.0, 8.0), _BEHIND_THE_ROAD).drawn_as(
			"illustrated/street-fixtures/street_lamp_%s", _LAMP_FEET,
			"illustrated/long-shadows/street_lamp_%s", Vector2(69.0, 4.0)).lights_up(
			"illustrated/street-fixtures/street_lamp_%s_lit",
			"illustrated/street-fixtures/street_lamp_%s_glass",
			"props/street_lamp_light", _LAMP_LIGHT_ON_GROUND)
