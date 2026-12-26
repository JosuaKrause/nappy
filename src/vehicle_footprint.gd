class_name VehicleFootprint
extends RefCounted
## **The ground a vehicle stands on, and how the screen shows it at every heading**: the one table of the vehicles'
## sizes (`of()`), and the one place that says how long and how wide a vehicle is as seen. Its strike and the caret over
## it, its horn, the gap it keeps in a queue, where it stands before a line, the room it needs past a junction and how
## far off screen it may appear are all read from here.
##
## **A size is written once, long, wide and high, in px of ground before the camera shortens it up the screen**
## (`UnshortenedGround`), as the vehicle's model has it: the crowd's car is 88.5 by 46.4, and is seen 88.5 by 29.8
## heading across the screen and 56.9 by 46.4 heading up it. Between the two its rectangle is seen as a parallelogram:
## `front_covers()` asks that shape itself, by taking the point it is asked about back to the ground, and
## `half_extents()` answers its length along the way it heads and its width across it.
##
## **A vehicle whose model is not in the game yet stands on the shape its row declares** (`drawn_at()`), the same px at
## every heading: that is a ground nothing shortens, so nobody who asks can tell the two apart.
##
## Never changes once made. Numbers only.

## The crowd's car, and the taxi among them, which is the same car in another coat.
const CROWD_CAR := &"crowd_car"
## How long that car is, on the ground.
const CROWD_CAR_LONG := 88.5

## **What every event's vehicle is taken to stand on at a corner of its way** (`WayOn.through()`), whichever row drives it:
## `_AT_A_CORNER`, 52 px long and 28 wide at every heading. It is not the row's own shape, since the rows are drawn from
## 42 px long to 58 and their corners are one circle; each takes its own when its real size is installed.
const EVENTS_VEHICLE_TURNING := &"events_vehicle_turning"
const _AT_A_CORNER := Vector2(12.0, 14.0)

## The repair van with its work site, whichever crew's it is: one body in three coats.
const _REPAIR_VAN := Vector3(196.0, 54.4, 75.0)

## Long, wide and high of every vehicle at its real size beside people, in px of ground, by its name: its model's own
## measures of what stands on the ground or right over its tires, its body, and never of what only hangs out over it, a
## mirror or an open door; the height without a taxi's sign.
const _SIZES: Dictionary[StringName, Vector3] = {
	CROWD_CAR: Vector3(CROWD_CAR_LONG, 46.4, 34.6),
	&"unmarked_van": Vector3(138.0, 52.0, 58.0),
	&"army_truck": Vector3(172.0, 55.0, 71.9),
	&"riot_van": Vector3(148.0, 54.4, 69.0),
	&"delivery_van": Vector3(142.3, 54.7, 62.7),
	&"boxy_truck": Vector3(148.0, 54.2, 80.0),
	&"mail_truck": Vector3(158.0, 54.4, 73.0),
	# The van's with its ramp down.
	&"moving_van": Vector3(220.1, 54.4, 77.3),
	&"ice_cream_truck": Vector3(145.0, 53.6, 71.5),
	# The van and its work site, one behind the other: the sewer crew's, and the cable crew's and the power crew's on the
	# same ground.
	&"repair_van": _REPAIR_VAN,
	&"repair_van_cable": _REPAIR_VAN,
	&"repair_van_power": _REPAIR_VAN,
	# How far the row of cones on the road beside it reaches along the curb and out from it.
	&"repair_van_cones": Vector3(191.8, 8.0, 16.4),
	&"backing_truck": Vector3(176.0, 56.0, 82.2),
	# To the roof of its cab, its lamps and the ladder over them left out.
	&"fire_truck": Vector3(185.0, 56.0, 73.0),
	# Its one measured height has the lamps on its roof in it.
	&"police_car": Vector3(85.5, 41.8, 39.9),
	# A wreck covers what a car does, and stands as high.
	&"burnt_out_car_shut": Vector3(88.5, 46.4, 34.6),
	&"burnt_out_car_hood": Vector3(88.5, 46.4, 34.6),
	&"burnt_out_car_trunk": Vector3(88.5, 46.4, 34.6),
	&"burnt_out_car_rusted": Vector3(88.5, 46.4, 34.6),
}

static var _made := _make_all()

## Half the length and half the width of what is not rounded, on the ground, and the rounding round it.
var _core: Vector2
var _rounding: float
var _high: float
var _ground: UnshortenedGround
## `shape()` across the screen and up it, made once.
var _lies_across: GroundShape
var _lies_up: GroundShape

func _init(core: Vector2, rounding: float, high: float, ground: UnshortenedGround) -> void:
	_core = core
	_rounding = rounding
	_high = high
	_ground = ground
	_lies_across = shape(false)
	_lies_up = shape(true)

## The footprint of the vehicle named `vehicle`, a name of the table.
static func of(vehicle: StringName) -> VehicleFootprint:
	return _made[vehicle]

static func _make_all() -> Dictionary[StringName, VehicleFootprint]:
	var made: Dictionary[StringName, VehicleFootprint] = {}
	for vehicle: StringName in _SIZES:
		var size := _SIZES[vehicle]
		made[vehicle] = VehicleFootprint.new(Vector2(size.x, size.y) * 0.5, 0.0, size.z,
				UnshortenedGround.new(Tuning.PICTURES_UP_THE_SCREEN))
	made[EVENTS_VEHICLE_TURNING] = drawn_at(GroundShape.segment(_AT_A_CORNER.x, _AT_A_CORNER.y))
	return made

## The footprint of a vehicle that is still drawn at a size of its own, `shape` at every heading.
static func drawn_at(shape: GroundShape) -> VehicleFootprint:
	return VehicleFootprint.new(Vector2(shape.spine_half_length(), 0.0), shape.rounding_radius(), 0.0,
			UnshortenedGround.new(1.0))

## The ground it covers in px before the camera shortens it, long by wide.
func on_the_ground() -> Vector2:
	return (_core + Vector2(_rounding, _rounding)) * 2.0

## How high it stands, in px of the ground's measure; 0 where its height is not measured.
func high() -> float:
	return _high

## How far up the screen its roof is seen over the ground under it.
func high_as_seen() -> float:
	return _high * _HEIGHTS_SHOWN

## The box the vehicle named `vehicle` is in her view by, seen from the side: its length, and its body no higher than its
## roof is seen over the ground, the roof itself left out.
static func seen_from_the_side(vehicle: StringName) -> Vector2:
	return Vector2(of(vehicle).on_the_ground().x, of(vehicle).high_as_seen())

## How much of a height the cars' camera shows, looking down at the slant that shows `Tuning.PICTURES_UP_THE_SCREEN` of
## the ground running up the screen.
const _HEIGHTS_SHOWN := 0.766

## How much of its way on the ground goes up or down the screen, heading along `heading`: 0 across it, 1 up it, a half
## with as much of the one as of the other.
func heading_up(heading: Vector2) -> float:
	var on_the_ground := _ground.of_seen(heading).normalized()
	return on_the_ground.y * on_the_ground.y

# ------------------------------------------------------------------------------------ as seen ---

## From its middle to its bumper along `heading`, and from its line to its side across it, as seen: what a vehicle
## driving along `heading` sweeps, exactly, at any heading.
func half_extents(heading: Vector2) -> Vector2:
	return core_extents(heading) + Vector2(_rounding, _rounding)

## The part of `half_extents()` inside its rounding, which `rounding()` goes round.
func core_extents(heading: Vector2) -> Vector2:
	var pace := _ground.pace(heading)
	return Vector2(_core.x * pace, _core.y * _ground.seen_length(true, 1.0) / pace)

func rounding() -> float:
	return _rounding

## From its middle to its bumper as seen, running up the screen where `vertical` and across it otherwise.
func half_length(vertical: bool) -> float:
	return _ground.seen_length(vertical, _core.x) + _rounding

## And from its line to its side.
func half_width(vertical: bool) -> float:
	return _ground.seen_length(not vertical, _core.y) + _rounding

## The furthest any of its ground is seen from its middle, at whichever heading.
func reach() -> float:
	return _core.length() + _rounding

## How far below its middle its ground is seen to reach, heading along `heading`: the line its nearest wheel stands on.
func southern_reach(heading: Vector2) -> float:
	var on_the_ground := _ground.of_seen(heading).normalized()
	return _ground.seen_length(true, _core.x * absf(on_the_ground.y) + _core.y * absf(on_the_ground.x)) + _rounding

## Its ground as a shape as seen, for what is asked of shapes, running up the screen where `vertical`.
func shape(vertical: bool) -> GroundShape:
	if _rounding > 0.0:
		return GroundShape.segment(_core.x, _rounding)
	return GroundShape.rect(Vector2(half_length(vertical), half_width(vertical)))

## Its ground as a shape as seen heading along `heading`, a rectangle lying along it: the same one shape each time it is
## asked across the screen, and up it, and one of its own in a turn between.
func shape_along(heading: Vector2) -> GroundShape:
	if _rounding > 0.0:
		return shape(false)
	if is_zero_approx(heading.y):
		return _lies_across
	if is_zero_approx(heading.x):
		return _lies_up
	return GroundShape.rect(half_extents(heading))

## Where a place of its ground is seen from its middle, heading along `heading`: `share` of the way to its bumper and to
## its side, each from -1 to 1.
func place_in_it(heading: Vector2, share: Vector2) -> Vector2:
	var forward := _ground.of_seen(heading).normalized()
	var to_it := (_core + Vector2(_rounding, _rounding)) * share
	return _ground.seen(forward * to_it.x + forward.orthogonal() * to_it.y)

## **How far `here` is from its ground, exactly as seen at any heading**, with its middle at `at`, heading along `heading`;
## less than nothing inside it, by how far the nearest side is. Between up the screen and across it that ground is a
## parallelogram, whose corners come up to 7 px further than the rectangle of `half_extents()` and elsewhere stay as much
## inside it: what a turn between two curbs has to be asked by.
func distance_to(at: Vector2, heading: Vector2, here: Vector2) -> float:
	var forward := _ground.of_seen(heading).normalized()
	var long := _ground.seen(forward * _core.x)
	var wide := _ground.seen(forward.orthogonal() * _core.y)
	var corners := PackedVector2Array([long + wide, long - wide, -long - wide, -long + wide])
	var offset := here - at
	var nearest := INF
	for i in 4:
		nearest = minf(nearest, offset.distance_to(Geometry2D.get_closest_point_to_segment(offset, corners[i], corners[(i + 1) % 4])))
	return (-nearest if Geometry2D.is_point_in_polygon(offset, corners) else nearest) - _rounding

# ------------------------------------------------------------------------- what its length asks ---

## **The least gap between two of them in a queue, middle to middle**: its own length and a nose
## (`Tuning.CAR_QUEUE_NOSE`).
func least_gap(vertical: bool) -> float:
	return 2.0 * half_length(vertical) + Tuning.CAR_QUEUE_NOSE

## How far before a line its middle comes to rest, so that its nose stands a little short of it
## (`Tuning.CAR_STOP_LINE_SPARE`).
func stop_line_setback(vertical: bool) -> float:
	return half_length(vertical) + Tuning.CAR_STOP_LINE_SPARE

# --------------------------------------------------------------------------- the box in front ---

## **Whether the front half of its ground, `widths` times as wide, covers `here`** with its middle at `at`, heading
## along `heading`: exact at every heading, since both are asked on the ground. Behind its middle it drives away from
## whoever stands there.
func front_covers(at: Vector2, heading: Vector2, here: Vector2, widths: float) -> bool:
	var offset := _ground.of_seen(here - at)
	var forward := _ground.of_seen(heading).normalized()
	var along := offset.dot(forward)
	if along < 0.0 or along > _core.x + _rounding:
		return false
	return absf(offset.dot(forward.orthogonal())) <= (_core.y + _rounding) * widths

## Whether that front half comes over `here` within `drives` px of its way straight on along `heading`, covering it
## already included: never for somebody behind its middle, whom it drives away from.
func front_comes_over(at: Vector2, heading: Vector2, here: Vector2, drives: float) -> bool:
	var offset := _ground.of_seen(here - at)
	var forward := _ground.of_seen(heading).normalized()
	var along := offset.dot(forward)
	if along < 0.0 or absf(offset.dot(forward.orthogonal())) > _core.y + _rounding:
		return false
	return along - _core.x - _rounding <= drives / _ground.pace(heading)
