class_name CityFixtures
extends RefCounted
## **The city's fixtures, laid once from the finished map and asked of this one object**: what stands where for the whole run (a `Fixture` each), and what follows from it, the tiles the
## day is refused, the streets that have one of a kind, and which one is nearest a place. The city's
## drawing, the closures, the seals and the ground a row is offered all ask it, so none of them can
## disagree with another about it. It holds the street trees and the crossings' lamps: a precinct's posts
## are in the map's own record (`CityMap.index_posts()`) and the main road's traffic lights are the city's.
##
## **The map makes it and hands it out** (`CityMap.lay_fixtures()`, `WorldMap.fixtures()`); a map that
## is no city answers one that holds nothing. Where a thing stands is its placer's (`StreetTrees`,
## `StreetFixturePlan`), which `laid_for()` asks once; nobody else asks a placer, since a second reading
## would be a second list.
##
## **Nothing here changes after it is made, and a day's answer is never in it**: which tree fell
## this morning is the map's own record (`CityMap.is_tree_pit_emptied()`). So the lists and the sets it
## hands out are the ones it holds, and they are read-only: the engine reports a write to one, and a
## reader that wants to take something out of one duplicates it first.
##
## It keeps the map's grid and not the map, which holds it.

## `Fixture.Kind` -> every fixture of it (`Array[Fixture]`), in the order its placer laid them.
var _by_kind := {}
## `Fixture.Kind` -> the keys of the streets one of it stands on, as a set.
var _streets := {}
## Every tile the day is refused, as a set.
var _refused := {}
## The ground each foot covers, in px, and which of them a box can meet.
var _feet: Array[Rect2] = []
var _feet_by_cell: RectBuckets

## The fixtures `standing`, on the tiles of `grid`.
func _init(standing: Array[Fixture], grid: TileGrid) -> void:
	for kind: Fixture.Kind in Fixture.Kind.values():
		var of_it: Array[Fixture] = []
		_by_kind[kind] = of_it
		_streets[kind] = {}
	for fixture in standing:
		var of_it: Array[Fixture] = _by_kind[fixture.kind()]
		of_it.append(fixture)
		if fixture.is_on_a_street():
			var streets: Dictionary = _streets[fixture.kind()]
			streets[fixture.street()] = true
		_refuse_the_ground_of(fixture, grid)
		var row := FixtureKinds.of(fixture.kind())
		if row != null:
			_feet.append(Rect2(fixture.place() - row.foot_half_extents(), row.foot_half_extents() * 2.0))
	_feet_by_cell = RectBuckets.new(_feet)
	for kind: Fixture.Kind in Fixture.Kind.values():
		(_by_kind[kind] as Array).make_read_only()
		(_streets[kind] as Dictionary).make_read_only()
	_refused.make_read_only()

## The fixtures of `map`, a finished city: each placer is asked once, here.
static func laid_for(map: CityMap) -> CityFixtures:
	var standing := StreetTrees.planted(map)
	standing.append_array(StreetFixturePlan.lamps_at_crossings(map))
	return CityFixtures.new(standing, map.grid())

## The fixtures of a map nothing stands on.
static func none() -> CityFixtures:
	var nothing: Array[Fixture] = []
	return CityFixtures.new(nothing, null)

## Every fixture of `kind`, in the order its placer laid them.
func of_kind(kind: Fixture.Kind) -> Array[Fixture]:
	var found: Array[Fixture] = _by_kind[kind]
	return found

## Every tile a fixture stands on or keeps the day off (`Fixture.refused_extent()`), as a set: the
## ground `RowGround` refuses a candidate row, the same way it refuses a closed street, and the
## ground `SealPlanner` steps its own bodies aside from.
##
## **Every fixture, including a tree today's fallen tree took out of its pit.** An emptied pit is on
## a street that is closed or hard-sealed for the day, so it is already refused by the segment it is
## on; keeping this answer a fact about the *city* rather than about the day is what lets it be asked
## before the day's plan exists.
func refused_tiles() -> Dictionary:
	return _refused

## **Whether a piece of `body` reaches over the foot of a fixture**, in px: what a body wider than the tile it
## was put on is asked (`FixtureGroundRule`), where `refused_tiles()` answers for the tile. A street tree has no
## foot here (`FixtureKinds` has no row for it): its whole ground is refused by tiles.
func has_a_foot_under(body: Array[StandingPiece]) -> bool:
	for piece in body:
		var shape := piece.ground_shape()
		for index in _feet_by_cell.near(Rect2(piece.center(), Vector2.ZERO).grow(shape.reach())):
			if shape.reaches_over(_feet[index], piece.center(), piece.axis()):
				return true
	return false

## The keys of the streets at least one fixture of `kind` stands on, as a set, a thing in a junction's
## box being on none of them (`Fixture.is_on_a_street()`): for the street trees,
## what `ClosurePlanner` and `SealPlanner` read to decide whether a fallen tree may happen on a street
## at all. **A street of a tree-lined run that took no pit is not in it**, and that is the point: a
## fallen tree has to take a pit, so a street with none is not a street a tree can fall on.
func streets_with(kind: Fixture.Kind) -> Dictionary:
	var found: Dictionary = _streets[kind]
	return found

## The fixtures of `kind` on the street `street`, the one nearest `to` first: which tree falls when
## the nearest pit's fallen tree would stand where it may not (`SealPlanner._seal_along_tile()`).
func nearest_first(kind: Fixture.Kind, street: Vector3i, to: Vector2) -> Array[Fixture]:
	var found: Array[Fixture] = []
	for fixture in of_kind(kind):
		if fixture.is_on(street):
			found.append(fixture)
	found.sort_custom(func(a: Fixture, b: Fixture) -> bool:
		return a.place().distance_to(to) < b.place().distance_to(to))
	return found

## The fixture of `kind` on `street` nearest `to`, or null when that street has none: how a planner
## picks which tree fell. Stated as "nearest the thing that felled it" rather than "the first one" so
## that the gap in the row is where the picture is, which is the whole of what the player asked
## for: *"one spot should be empty (the fallen tree's spot)"*.
func nearest(kind: Fixture.Kind, street: Vector3i, to: Vector2) -> Fixture:
	var found := nearest_first(kind, street, to)
	if found.is_empty():
		return null
	return found[0]

## Adds every tile `fixture` refuses the day to `_refused`.
func _refuse_the_ground_of(fixture: Fixture, grid: TileGrid) -> void:
	var low := grid.tile_at(fixture.place() - fixture.refused_extent())
	var high := grid.tile_at(fixture.place() + fixture.refused_extent())
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			_refused[Vector2i(x, y)] = true
