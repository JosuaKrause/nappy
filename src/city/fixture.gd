class_name Fixture
extends RefCounted
## One of the city's fixtures, standing in one place for the whole run: what it is, where it stands, and the ground round it the day is refused. A value the thing's placer fills in once and
## nobody writes again; the one object that holds every one of them is the map's (`CityFixtures`,
## `WorldMap.fixtures()`), and it is asked there.

## What a fixture is. `STREET_TREE` is a tree standing in a pit at the curb (`StreetTrees`); a park's
## own trees are not fixtures, since they are laid anew with the block's dressing. `STREET_LAMP` is a
## street lamp at a crossing and `SIDE_LAMP` the same lamp along a side; `TRAFFIC_LIGHT` is a head at the main road
## and `WALK_LIGHT` a light for people on foot there. The rest stand in a spot (`StreetSpots`): `HYDRANT` with its
## two posts, `RELAY_BOX` the mailbox with no slot, `NEWS_BOXES` three boxes in a row, `BIKE_STAND` an empty bicycle
## stand and `BICYCLE` one with a bicycle. What each is, and which the game lays, is `FixtureKinds`'.
enum Kind { STREET_TREE, STREET_LAMP, SIDE_LAMP, TRAFFIC_LIGHT, WALK_LIGHT, HYDRANT, MAILBOX, RELAY_BOX,
		NEWS_BOXES, BIKE_STAND, BICYCLE, BIN }

var _kind: Kind
var _place: Vector2
var _tile: Vector2i
var _street: Vector3i
## Whether it stands on a street at all: false for a thing in a crossing (`in_a_crossing()`), whose
## `_street` nobody may read.
var _is_on_a_street := true
var _refused_extent: Vector2
var _faces := Vector2i.ZERO
## The ground its foot covers, in px: an empty rect for a street tree, whose whole ground is refused by tiles.
var _foot := Rect2()
## The ground its picture covers behind it (`hides()`).
var _hides := Rect2()
## Its body, null for a thing she walks through (`body()`).
var _body: GroundShape = null
## The side it stands on, null for a street tree and for a thing in a crossing.
var _side: StreetSide = null

## A fixture on the street `on_street`. One in a crossing is `in_a_crossing()`'s.
func _init(of_kind: Kind, at: Vector2, on_tile: Vector2i, on_street: Vector3i,
		refusing: Vector2) -> void:
	_kind = of_kind
	_place = at
	_tile = on_tile
	_street = on_street
	_refused_extent = refusing

## **A fixture in a junction's box, which belongs to no street**, turned toward `facing` (`faces()`)
## and refusing the day the one tile it stands on.
static func in_a_crossing(of_kind: Kind, at: Vector2, on_tile: Vector2i, facing: Vector2i) -> Fixture:
	var made := Fixture.new(of_kind, at, on_tile, Vector3i.ZERO, Vector2.ZERO)
	made._is_on_a_street = false
	made._faces = facing
	var size := FixtureKinds.of(of_kind).foot(false)
	made._foot = Rect2(at - size * 0.5, size)
	return made

## **A fixture on one side of a street**, its foot covering `foot`, turned toward `facing`. One with a body refuses
## the day every tile its foot touches, and any other the tile it stands on.
static func on_a_side(of_kind: Kind, foot_ground: Rect2, side: StreetSide, facing: Vector2i) -> Fixture:
	var row := FixtureKinds.of(of_kind)
	var at := foot_ground.get_center()
	var made := Fixture.new(of_kind, at, side.tile_at(at), side.street(),
			foot_ground.size * 0.5 if row.has_a_body() else Vector2.ZERO)
	made._foot = foot_ground
	made._side = side
	made._faces = facing
	if row.hides() > 0.0:
		made._hides = Rect2(foot_ground.position - Vector2(0.0, row.hides()), Vector2(foot_ground.size.x, row.hides()))
	if row.has_a_body():
		var half := foot_ground.size * 0.5
		var round_by := minf(half.x, half.y)
		made._body = GroundShape.segment(maxf(half.x, half.y) - round_by, round_by)
	return made

func kind() -> Kind:
	return _kind

## The world point it stands at, where its feet are drawn.
func place() -> Vector2:
	return _place

## The tile it stands on.
func tile() -> Vector2i:
	return _tile

## Whether it stands on a street. False for one in a junction's box, which is no street's ground.
func is_on_a_street() -> bool:
	return _is_on_a_street

## Whether it stands on the street `key`; false for every street where it stands in a junction's box.
func is_on(key: Vector3i) -> bool:
	return _is_on_a_street and _street == key

## The key of the street it stands on (`StreetNetwork.Segment.key()`). Asked only of one that stands on
## a street (`is_on_a_street()`): a thing in a junction's box has no key to give.
func street() -> Vector3i:
	assert(_is_on_a_street, "a fixture in a junction's box stands on no street")
	return _street

## Which way it is turned, as a step on the grid: the side of its foot a lamp's arm reaches out to. Zero
## for a thing that has no front, a tree.
func faces() -> Vector2i:
	return _faces

## How far from its place the ground goes that the day is refused, in px, to either side (`x`) and
## up and down (`y`): as far as the widest crown's ground shape for a street tree. Zero refuses the one
## tile it stands on.
func refused_extent() -> Vector2:
	return _refused_extent

## The ground its foot covers, in px: an empty rect for a street tree, whose whole ground is refused by tiles
## (`refused_extent()`).
func foot() -> Rect2:
	return _foot

## **Its body, or null for a thing she walks through**: its foot as drawn, rounded at its two ends so that she slides
## off it, lying along `lies_along()` with its middle at `place()`.
func body() -> GroundShape:
	return _body

## The way its foot is longer, along which its body lies.
func lies_along() -> Vector2:
	return Vector2.RIGHT if _foot.size.x >= _foot.size.y else Vector2.DOWN

## The ground its picture covers behind it, up the screen from its foot, where nothing that stands still is put: an
## empty rect for a thing low or thin enough to hide nobody.
func hides() -> Rect2:
	return _hides

## The side of the street it stands on, null for a street tree and for a thing in a crossing.
func side() -> StreetSide:
	return _side
