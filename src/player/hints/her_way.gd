class_name HerWay
extends RefCounted
## **The sidewalk she walks for the next ten tiles**, as a line down the middle of it from where she
## stands: the one answer the thoughts about a thing in sight (`SeenThings`) and the cross-the-street
## thought (`CrossStreetWatcher`) judge a thing against. On a day that walks a tutorial route it is the
## route's own line (`RouteLine`); on every other day, and wherever she is off the route's ground, it is
## her own sidewalk continued straight on along her facing, through junction boxes, until a tile that is
## not an open street stops it (`straight_on()`). One rule on every day: no aid exists only in the
## tutorial (merry-wombat #1841).
##
## Made once a look and handed on; a line, never stored by a watcher.

## How many tiles ahead of her the way runs.
const LOOK_TILES := 10
## The same, in pixels.
const LOOK_PX := float(LOOK_TILES * Tuning.TILE_SIZE)
## How finely a straight way is tested for ground, in pixels.
const STEP_PX := 16.0

var _line := PackedVector2Array()
var _length := 0.0
var _is_the_routes := false

## A way along `line`, from her on; `is_the_routes` for the tutorial route's line.
func _init(line: PackedVector2Array, is_the_routes := false) -> void:
	_line = line
	_is_the_routes = is_the_routes
	for i in range(1, line.size()):
		_length += line[i - 1].distance_to(line[i])

## Her own sidewalk continued straight on from `at` along the larger axis of `heading`, down the
## middle of its two lanes where she stands on a street's sidewalk along it and through the junction boxes
## beyond, for `LOOK_TILES` or until a tile that is not an open street.
static func straight_on(map: CityMap, at: Vector2, heading: Vector2) -> HerWay:
	var along_x := absf(heading.x) >= absf(heading.y)
	var axis := Vector2(signf(heading.x), 0.0) if along_x else Vector2(0.0, signf(heading.y))
	if axis == Vector2.ZERO:
		axis = Vector2.DOWN
		along_x = false
	var start := at
	var middle := _middle_of_her_sidewalk(map, map.world_to_tile(at), along_x)
	if middle != INF:
		start = Vector2(at.x, middle) if along_x else Vector2(middle, at.y)
	var walked := 0.0
	while walked < LOOK_PX:
		var next := minf(walked + STEP_PX, LOOK_PX)
		var tile := map.world_to_tile(start + axis * next)
		if not map.is_street(tile) or not map.is_open(tile):
			break
		walked = next
	return HerWay.new(PackedVector2Array([start, start + axis * walked]))

## The coordinate across the street (y for a street along x) of the middle of the two lanes of the
## sidewalk `tile` is on; `INF` where `tile` is no street's sidewalk, or the street runs the other way.
static func _middle_of_her_sidewalk(map: CityMap, tile: Vector2i, along_x: bool) -> float:
	var inward := map.pavement_inward(tile)
	if inward == Vector2i.ZERO or (inward.y != 0) != along_x:
		return INF
	var other := tile + inward
	if map.tile_at(other) != GameEnums.TileType.SIDEWALK:
		other = tile - inward
	if map.tile_at(other) != GameEnums.TileType.SIDEWALK:
		return WorldMap.centre_of(tile).y if along_x else WorldMap.centre_of(tile).x
	var centre := (WorldMap.centre_of(tile) + WorldMap.centre_of(other)) * 0.5
	return centre.y if along_x else centre.x

## The unit step along the axis this way mostly goes in, down the screen or across it (the one fact of which way the street it
## runs along runs, derived here and nowhere else); down the screen for a way with no direction, as `direction_at()` says.
func step_along() -> Vector2i:
	var axis := direction_at(start())
	if absf(axis.y) > absf(axis.x):
		return Vector2i(0, 1 if axis.y > 0.0 else -1)
	return Vector2i(1 if axis.x > 0.0 else -1, 0)

## Which way the street this way runs along runs: `Vector2i.DOWN` or `Vector2i.RIGHT`, the axis of `step_along()`, what
## `CityMap.street_runs_along()` answers of a tile of that street.
func street_runs() -> Vector2i:
	return Vector2i.DOWN if step_along().y != 0 else Vector2i.RIGHT

## **This way cut at the corner where `route`'s line turns off it**: the first piece of the route's line whose direction
## has a cosine under `along_cosine` against this way's own, the line turning onto a crossing street. Where the line only
## changes side and goes on along the street (a junction that carries the line from one sidewalk to the other) there is
## no corner and the way is whole. What lies past the corner is the route's own business, not her way along this street.
func until_it_turns_off(route: HerWay, along_cosine: float) -> HerWay:
	var corner := corner_off_by(route, along_cosine)
	if corner == Vector2.INF:
		return self
	var axis := direction_at(start())
	var cut := clampf((corner - start()).dot(axis), 0.0, _length)
	return HerWay.new(PackedVector2Array([start(), start() + axis * cut]), _is_the_routes)

## **The corner where `route`'s line turns off this way** (`until_it_turns_off()`'s test, as a point): `Vector2.INF` where it
## does not.
func corner_off_by(route: HerWay, along_cosine: float) -> Vector2:
	return route._corner_off(direction_at(start()), along_cosine)

## **Whether `route`'s line turns off this way at a corner** (`until_it_turns_off()`'s test): false where the line keeps along
## it, a change of side included, so what stands on this street is on the street her way goes on along.
func is_turned_off_by(route: HerWay, along_cosine: float) -> bool:
	return corner_off_by(route, along_cosine) != Vector2.INF

## Where the line first turns off `axis`, the start of the first piece (of a pixel or more) whose direction's cosine
## against it is under `along_cosine`; `Vector2.INF` for a line that keeps along it.
func _corner_off(axis: Vector2, along_cosine: float) -> Vector2:
	for i in range(0, _line.size() - 1):
		var piece := _line[i + 1] - _line[i]
		if piece.length() >= 1.0 and absf(piece.normalized().dot(axis)) < along_cosine:
			return _line[i]
	return Vector2.INF

## Whether this is the tutorial route's own line.
func is_the_routes() -> bool:
	return _is_the_routes

## Where it starts: the point of the line nearest her.
func start() -> Vector2:
	return _line[0]

## Its length, in pixels.
func length() -> float:
	return _length

## The point of the way nearest `point`.
func nearest_to(point: Vector2) -> Vector2:
	var found := _locate(point)
	return Vector2(found.x, found.y)

## How far `point` is from the way, at its nearest.
func distance_to(point: Vector2) -> float:
	return nearest_to(point).distance_to(point)

## The way's direction, a unit vector, at the point nearest `point`; down for a way with no length.
func direction_at(point: Vector2) -> Vector2:
	if _line.size() < 2:
		return Vector2.DOWN
	var i := clampi(int(_locate(point).w), 0, _line.size() - 2)
	var along := _line[i + 1] - _line[i]
	return along.normalized() if along.length() > 0.0 else Vector2.DOWN

## Whether the way reaches as far as `point`: its nearest point is not the way's far end with the point
## more than a tile beyond it, so a thing farther ahead than the ten tiles is not yet decided.
func covers(point: Vector2) -> bool:
	var found := _locate(point)
	return found.z < _length - 1.0 or Vector2(found.x, found.y).distance_to(point) <= Tuning.TILE_SIZE

## The nearest point on the line to `point` as (x, y, distance along the line, segment index).
func _locate(point: Vector2) -> Vector4:
	var best := INF
	var found := Vector4(_line[0].x, _line[0].y, 0.0, 0.0)
	var walked := 0.0
	for i in range(0, _line.size() - 1):
		var closest := Geometry2D.get_closest_point_to_segment(point, _line[i], _line[i + 1])
		var d := point.distance_to(closest)
		if d < best:
			best = d
			found = Vector4(closest.x, closest.y, walked + _line[i].distance_to(closest), float(i))
		walked += _line[i].distance_to(_line[i + 1])
	return found
