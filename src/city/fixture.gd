class_name Fixture
extends RefCounted
## One fixed thing of the city, standing in one place for the whole run: what it is, where it
## stands, and the ground round it the day is refused. A value the thing's placer fills in once and
## nobody writes again; the one object that holds every one of them is the map's (`CityFixtures`,
## `WorldMap.fixtures()`), and it is asked there.

## What a fixture is. `STREET_TREE` is a tree standing in a pit at the curb (`StreetTrees`); a park's
## own trees are not fixtures, since they are laid anew with the block's dressing.
enum Kind { STREET_TREE }

var _kind: Kind
var _place: Vector2
var _tile: Vector2i
var _street: Vector3i
var _refused_extent: Vector2

func _init(of_kind: Kind, at: Vector2, on_tile: Vector2i, on_street: Vector3i,
		refusing: Vector2) -> void:
	_kind = of_kind
	_place = at
	_tile = on_tile
	_street = on_street
	_refused_extent = refusing

func kind() -> Kind:
	return _kind

## The world point it stands at, where its feet are drawn.
func place() -> Vector2:
	return _place

## The tile it stands on.
func tile() -> Vector2i:
	return _tile

## The key of the street it stands on (`StreetNetwork.Segment.key()`).
func street() -> Vector3i:
	return _street

## How far from its place the ground goes that the day is refused, in px, to either side (`x`) and
## up and down (`y`): as far as the widest crown's ground shape for a street tree. Zero refuses the one
## tile it stands on.
func refused_extent() -> Vector2:
	return _refused_extent
