class_name Fixture
extends RefCounted
## One of the city's fixtures, standing in one place for the whole run: what it is, where it stands, and the ground round it the day is refused. A value the thing's placer fills in once and
## nobody writes again; the one object that holds every one of them is the map's (`CityFixtures`,
## `WorldMap.fixtures()`), and it is asked there.

## What a fixture is. `STREET_TREE` is a tree standing in a pit at the curb (`StreetTrees`); a park's
## own trees are not fixtures, since they are laid anew with the block's dressing. `STREET_LAMP` is a
## street lamp (`StreetFixturePlan`; its sizes and pictures are `FixtureKinds`').
enum Kind { STREET_TREE, STREET_LAMP }

var _kind: Kind
var _place: Vector2
var _tile: Vector2i
var _street: Vector3i
## Whether it stands on a street at all: false for a thing in a crossing (`in_a_crossing()`), whose
## `_street` nobody may read.
var _is_on_a_street := true
var _refused_extent: Vector2
var _faces := Vector2i.ZERO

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
