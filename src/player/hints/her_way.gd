class_name HerWay
extends RefCounted
## **The sidewalk she walks for the next ten tiles**, as a line down the middle of it from where she
## stands: the one answer the thoughts about a thing in sight (`SeenThings`) and the cross-the-street
## thought (`CrossStreetWatcher`) judge a thing against: her own sidewalk continued straight on along her
## facing, through junction boxes, until a tile that is not an open street stops it (`straight_on()`). **A
## street she has not turned into is no part of it**, whatever the tutorial route does next (inbox #2578); on a
## walk with a route it ends where the route's ground does (`as_far_as_on()`), since what stands beyond is on
## no way of hers. One rule on every day: no aid exists only in the tutorial (merry-wombat #1841).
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

## A way along `line`, from her on.
func _init(line: PackedVector2Array) -> void:
	_line = line
	for i in range(1, line.size()):
		_length += line[i - 1].distance_to(line[i])

## Her own sidewalk continued straight on from `at` along the larger axis of `heading`, down the
## middle of its two lanes and through the junction boxes beyond, for `LOOK_TILES` or until a tile that is not an
## open street. In a junction box, where no sidewalk runs her way, the middle is that of the sidewalk
## she comes to next, so a way that starts on a corner square lies where the sidewalk beyond it does.
static func straight_on(map: CityMap, at: Vector2, heading: Vector2) -> HerWay:
	var axis := axis_of(heading)
	var along_x := axis.x != 0.0
	var start := at
	var middle := _middle_ahead(map, at, axis, along_x)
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

## The street line she faces along with `heading`: the larger of its two parts, as one of the four screen directions, and down for
## no heading at all.
static func axis_of(heading: Vector2) -> Vector2:
	if heading == Vector2.ZERO:
		return Vector2.DOWN
	return Vector2(signf(heading.x), 0.0) if absf(heading.x) >= absf(heading.y) else Vector2(0.0, signf(heading.y))

## `_middle_of_her_sidewalk()` at `at`, or, in a junction box, at the first tile past the box along `axis`.
static func _middle_ahead(map: CityMap, at: Vector2, axis: Vector2, along_x: bool) -> float:
	var walked := 0.0
	while walked < LOOK_PX:
		var tile := map.world_to_tile(at + axis * walked)
		if map.junction_box_at(tile) == SeenThings.NO_BOX:
			return _middle_of_her_sidewalk(map, tile, along_x)
		walked += STEP_PX
	return INF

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
		return map.tile_to_world(tile).y if along_x else map.tile_to_world(tile).x
	var centre := (map.tile_to_world(tile) + map.tile_to_world(other)) * 0.5
	return centre.y if along_x else centre.x

## The unit step along the axis this way mostly goes in, down the screen or across it (the one fact of which way the street it
## runs along runs, derived here and nowhere else); down the screen for a way with no direction, as `direction_at()` says.
func _step_along() -> Vector2i:
	var axis := direction_at(start())
	if absf(axis.y) > absf(axis.x):
		return Vector2i(0, 1 if axis.y > 0.0 else -1)
	return Vector2i(1 if axis.x > 0.0 else -1, 0)

## Which way the street this way runs along runs: `Vector2i.DOWN` or `Vector2i.RIGHT`, the axis of `_step_along()`, what
## `CityMap.street_runs_along()` answers of a tile of that street.
func street_runs() -> Vector2i:
	return Vector2i.DOWN if _step_along().y != 0 else Vector2i.RIGHT

## **This way as far as `route` runs**, whole where she stands off the route: past the first tile that is not
## the route's, straight on is a street the route turns away from.
func as_far_as_on(route: TutorialRoute, map: CityMap) -> HerWay:
	if not route.runs_over(map.world_to_tile(start())):
		return self
	var axis := direction_at(start())
	var walked := 0.0
	while walked < _length:
		var next := minf(walked + STEP_PX, _length)
		if not route.runs_over(map.world_to_tile(start() + axis * next)):
			break
		walked = next
	return HerWay.new(PackedVector2Array([start(), start() + axis * walked]))

## **Where along it the first street's sidewalk begins**: its start on a street's sidewalk, and from a junction
## box the point where the sidewalk past the box does; `Vector2.INF` where it comes to none.
func first_sidewalk(map: CityMap) -> Vector2:
	var axis := direction_at(start())
	var walked := 0.0
	while walked <= _length:
		var at := start() + axis * walked
		if map.pavement_inward(map.world_to_tile(at)) != Vector2i.ZERO:
			return at
		walked += STEP_PX
	return Vector2.INF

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
