class_name CityFixtures
extends RefCounted
## **The city's fixtures, laid once from the finished map and asked of this one object**: what stands where for the whole run (a `Fixture` each), and what follows from it, the tiles the
## day is refused, whether something may stand on a piece of ground, what a picture hides, where a walker and a figure
## step aside, the streets that have one of a kind, and which one is nearest a place. The city's
## drawing, the closures, the seals and the ground a row is offered all ask it, so none of them can
## disagree with another about it. It holds the kinds the game lays (`FixtureKinds.laid()`), the street trees, the
## crossings' lamps and the main road's traffic lights and lights for people on foot, and every other kind where a caller hands them in (`CityMap.lay_fixtures()`); a precinct's posts
## are in the map's own record (`CityMap.index_posts()`).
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
## The fixtures with a foot, in the order they were handed in, and which of them a box near it can meet: each is kept by
## the ground of all its answers (`_ground_asked_of()`).
var _footed: Array[Fixture] = []
var _near: RectBuckets
## The ground of every street tree's pit (`has_a_pit_under()`).
var _pits: Array[Rect2] = []
## Which of them a box can meet.
var _pits_near: RectBuckets
## Every curb tile the crowd's walkers step round, as a set.
var _walked_round := {}

## Nothing the day stands or parks comes nearer to a foot than this, in px.
const CLEAR_OF_A_FOOT := 8.0
## From a street tree's trunk to the edge of its pit, in px, as `props/tree_pit` draws it.
const PIT_REACH := 16.0
## How many tiles along from a fixture's body a body of the day keeps that leaves the curb lane open.
const _CLEAR_TILES := 2
## A curb tile is walked round where a body's foot takes this much of it along the side, in px.
const _TOUCHES_BY := 4.0
## How far before a body's foot a figure on a route starts to step aside, and how far after it is back, in px.
const _STEPS_ASIDE_OVER := 24.0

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
		if fixture.foot().has_area():
			_footed.append(fixture)
		if fixture.body() != null:
			_walk_round(fixture, grid)
	var asked: Array[Rect2] = []
	for fixture in _footed:
		asked.append(_ground_asked_of(fixture))
	_near = RectBuckets.new(asked)
	for tree in of_kind(Fixture.Kind.STREET_TREE):
		_pits.append(Rect2(tree.place(), Vector2.ZERO).grow(PIT_REACH))
	_pits_near = RectBuckets.new(_pits)
	for kind: Fixture.Kind in Fixture.Kind.values():
		(_by_kind[kind] as Array).make_read_only()
		(_streets[kind] as Dictionary).make_read_only()
	_refused.make_read_only()
	_walked_round.make_read_only()

## The fixtures of `map`, a finished city, that are of one of `kinds`: each placer is asked once, here.
static func laid_for(map: CityMap, kinds: Array[Fixture.Kind]) -> CityFixtures:
	var planted := StreetTrees.planted(map)
	var standing: Array[Fixture] = []
	if kinds.has(Fixture.Kind.STREET_TREE):
		standing.append_array(planted)
	standing.append_array(StreetFixturePlan.laid_on(map, planted, kinds))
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
## foot here (`FixtureKinds` has no row for it): its ground is refused by tiles, and a vehicle, which lies over several,
## asks for its pit (`has_a_pit_under()`).
func has_a_foot_under(body: Array[StandingPiece]) -> bool:
	for piece in body:
		var shape := piece.ground_shape()
		for index in _near.near(Rect2(piece.center(), Vector2.ZERO).grow(shape.reach())):
			if shape.reaches_over(_footed[index].foot(), piece.center(), piece.axis()):
				return true
	return false

## **The fixtures of `kind` whose foot a piece of `body` reaches over**, in the order their placer laid them.
func under(kind: Fixture.Kind, body: Array[StandingPiece]) -> Array[Fixture]:
	var found: Array[Fixture] = []
	for fixture in of_kind(kind):
		if _reach_over(body, fixture.foot()):
			found.append(fixture)
	return found

## **Whether `ground` lies over a street tree's pit**: what a parked vehicle is asked, which is several tiles long and
## would stand round the trunk of a tree beside the tile it was put on.
func has_a_pit_under(ground: Rect2) -> bool:
	for index in _pits_near.near(ground):
		if _pits[index].intersects(ground):
			return true
	return false

## **Whether `ground` lies over a street tree's pit or a fixture's foot**: what covers a closed street from house to house is asked.
func stand_on(ground: Rect2, grid: TileGrid) -> bool:
	var piece := StandingPiece.new(ground.get_center(), GroundShape.rect(ground.size * 0.5), Vector2.RIGHT, grid)
	return has_a_pit_under(ground) or has_a_foot_under([piece] as Array[StandingPiece])

## **Whether what the day stands or parks may stand on `ground`**, the pieces it covers: it comes no nearer to a foot
## than `CLEAR_OF_A_FOOT`. **One that is a body** (`has_a_body`) also shares no cross-section of the sidewalk with a
## fixture's body, so nobody is left less than one of them leaves, and where it leaves the lane against the curb
## open it stands two clear tiles along from it, so a walker who goes round the one is back before the other.
func may_stand(ground: Array[StandingPiece], has_a_body: bool) -> bool:
	for piece in ground:
		var box := Rect2(piece.center(), Vector2.ZERO).grow(piece.ground_shape().reach() + CLEAR_OF_A_FOOT)
		for index in _near.near(box):
			var fixture := _footed[index]
			if _reach_over(ground, fixture.foot().grow(CLEAR_OF_A_FOOT)):
				return false
			if not has_a_body or fixture.body() == null:
				continue
			var keeps_open := not _reach_over(ground, fixture.side().curb_lane())
			if _reach_over(ground, fixture.side().cross_section(fixture.foot(), _CLEAR_TILES if keeps_open else 0)):
				return false
	return true

## Whether somebody standing at `place` stands behind a fixture's picture (`Fixture.hides()`).
func hides(place: Vector2) -> bool:
	for index in _near.near(Rect2(place, Vector2.ZERO)):
		if _footed[index].hides().has_point(place):
			return true
	return false

## **The tiles the crowd's walkers step round**, as a set: every tile of the lane against the curb a body's foot takes
## `_TOUCHES_BY` px or more of along the side. The tiles whose middle a body covers (`GroundShape.tiles_under()`)
## are fewer: a hydrant's two posts stand in two tiles and cover the middle of one.
func tiles_walked_round() -> Dictionary:
	return _walked_round

## **How far a figure `radius` px round at `place` on a sidewalk steps aside for a fixture's body**, in px and
## toward the houses: as far as carries it past the foot while it is beside it, rising to that over
## `_STEPS_ASIDE_OVER` px along before it and falling again after it. Zero away from a body, and off its sidewalk. It
## follows from the place alone, so a figure on a route is as far aside whichever way it comes.
func step_aside(place: Vector2, radius: float) -> Vector2:
	var aside := Vector2.ZERO
	var furthest := 0.0
	for index in _near.near(Rect2(place, Vector2.ZERO)):
		var fixture := _footed[index]
		if fixture.body() == null or not fixture.side().ground().has_point(place):
			continue
		var foot := fixture.foot()
		var toward := Vector2(fixture.side().toward_the_road())
		var off := place - foot.get_center()
		var half := foot.size * 0.5
		var along := (absf(off.y) - half.y if fixture.side().runs_up() else absf(off.x) - half.x) - radius
		var short := absf(toward.dot(half)) + radius + toward.dot(off)
		if short <= 0.0 or along >= _STEPS_ASIDE_OVER:
			continue
		var far := short * (1.0 - maxf(along, 0.0) / _STEPS_ASIDE_OVER)
		if far > furthest:
			furthest = far
			aside = -toward * far
	return aside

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

## Adds every tile `fixture` refuses the day to `_refused`: a foot that ends on the line between two tiles is in the
## first alone.
func _refuse_the_ground_of(fixture: Fixture, grid: TileGrid) -> void:
	var low := grid.tile_at(fixture.place() - fixture.refused_extent())
	var end := fixture.place() + fixture.refused_extent()
	var high := grid.tile_at(end)
	if fixture.body() != null:
		var starts := grid.start_of(high)
		high -= Vector2i(1 if starts.x >= end.x else 0, 1 if starts.y >= end.y else 0)
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			_refused[Vector2i(x, y)] = true

## Adds the curb tiles the walkers leave for the body of `fixture` to `_walked_round`.
func _walk_round(fixture: Fixture, grid: TileGrid) -> void:
	var curb := fixture.side().curb_lane()
	var beside := fixture.side().cross_section(fixture.foot()).intersection(curb)
	var low := grid.tile_at(beside.position)
	var high := grid.tile_at(beside.end - Vector2.ONE * 0.5)
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var shared := grid.rect_of(Rect2i(x, y, 1, 1)).intersection(beside)
			if (shared.size.y if fixture.side().runs_up() else shared.size.x) >= _TOUCHES_BY:
				_walked_round[Vector2i(x, y)] = true

## Whether a piece of `body` reaches over `ground`.
static func _reach_over(body: Array[StandingPiece], ground: Rect2) -> bool:
	return body.any(func(piece: StandingPiece) -> bool:
		return piece.ground_shape().reaches_over(ground, piece.center(), piece.axis()))

## The foot of `fixture` and what its picture hides.
static func _covers(fixture: Fixture) -> Rect2:
	return fixture.foot().merge(fixture.hides()) if fixture.hides().has_area() else fixture.foot()

## All the ground on which an answer here can turn on `fixture`: what it covers and, for a body, the cross-sections of
## its side a body or a figure is kept from.
static func _ground_asked_of(fixture: Fixture) -> Rect2:
	var ground := _covers(fixture)
	if fixture.body() != null:
		ground = ground.merge(fixture.side().cross_section(fixture.foot(), _CLEAR_TILES))
	return ground
