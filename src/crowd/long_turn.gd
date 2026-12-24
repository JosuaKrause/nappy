class_name LongTurn
extends RefCounted
## **How a vehicle longer than a road is wide goes round a corner**: a circle between two lanes (`CarTurn`) is far too
## tight for it, so it turns as a long truck does. It goes on further, swings out over the far lane, comes round with its
## back inside its front and straightens out in its lane, on the whole road of both streets while it is in the junction and in
## its own lane before and after it (over the middle by less than a car in the other lane leaves), with no part of it
## over a sidewalk.
##
## **Its wheels at the back roll where they point**, `BACK` px of ground behind its middle, and the turn is the way of that
## place: a run of circles, each going on where the last one points (`_ROUND`). Its middle goes round further out than they do,
## and faces from them to it (`TrailingBack`, which reads that off the way of the middle alone).
##
## **The circles are found and not worked out**: the gentlest the junction of these streets has room for with the longest
## vehicle there is, the fire truck, `docs/evidence/golden-pelican-the-fire-truck-at-real-size-2026-12-24/long_turns.py`
## looks for them and `tests/test_long_turn.gd` holds that they keep it on the road. A shorter one that rolls on wheels as far
## behind its middle covers less ground on the same way, so it needs none of its own.

## How far behind its middle a long vehicle's back wheels roll, in px of ground.
const BACK := 30.0
## How far on, and round by how much at the most, one place of the way is from the next, in px of ground and in radians.
const _PLACES_EVERY := 12.0
const _TURNS_EVERY := PI / 45.0

## The circles its back wheels go round, by whether it comes up or down the screen and whether it turns over the far lane:
## by how many degrees, less than nothing away from the corner, and its radius in px of ground.
const _ROUND: Dictionary[Vector2i, Array] = {
	Vector2i(1, 0): [Vector2(-19.5, 500.0), Vector2(94.0, 53.0), Vector2(6.5, 456.0), Vector2(9.0, 54.0)],
	Vector2i(0, 0): [Vector2(-21.0, 184.0), Vector2(111.0, 55.0)],
	Vector2i(1, 1): [Vector2(12.5, 498.0), Vector2(60.5, 121.0), Vector2(14.0, 923.0), Vector2(3.0, 120.0)],
	Vector2i(0, 1): [Vector2(22.0, 178.0), Vector2(41.0, 71.0), Vector2(18.4, 408.0), Vector2(8.6, 1542.0)],
}

var _points := PackedVector2Array()

## Whether `vehicle` is one of them on the streets of `lattice`: longer than their narrower road is wide.
static func is_for(vehicle: VehicleFootprint, lattice: StreetLattice) -> bool:
	var ground := lattice.ground_rule().drawn()
	var narrower := minf(ground.length_of_seen(false, lattice.streets(true).road_px()),
			ground.length_of_seen(true, lattice.streets(false).road_px()))
	return vehicle.on_the_ground().x > narrower

## The turn out of a street running up the screen where `vertical`, or across it, driven along it by `direction` on the line
## `cross` px across the map, into the lane whose line is at `joins` along that street, off it by `turning` (+1 or -1), on the
## `ground` the cars' pictures show; `over_the_far_lane` for the way away from its own curb.
func _init(ground: UnshortenedGround, vertical: bool, direction: float, cross: float, joins: float, turning: float,
		over_the_far_lane: bool) -> void:
	var back := Vector2.ZERO
	var heading := 0.0
	# On from where it begins and over toward the side it turns to, on the ground.
	var middles := PackedVector2Array([Vector2(BACK, 0.0)])
	for circle: Vector2 in _ROUND[Vector2i(int(vertical), int(over_the_far_lane))]:
		var by := deg_to_rad(circle.x)
		var parts := ceili(maxf(absf(by) * circle.y / _PLACES_EVERY, absf(by) / _TURNS_EVERY))
		var chord := 2.0 * circle.y * sin(absf(by) / parts * 0.5)
		for _part in parts:
			back += Vector2.from_angle(heading + by / parts * 0.5) * chord
			heading += by / parts
			middles.append(back + Vector2.from_angle(heading) * BACK)
	var begins := joins - direction * ground.seen_length(vertical, back.x)
	for middle in middles:
		_points.append(CarTurn.world(vertical, begins + direction * ground.seen_length(vertical, middle.x),
				cross + turning * ground.seen_length(not vertical, middle.y)))
	# On the lane's own line, so the straight after it is straight to the last digit.
	var last := _points[_points.size() - 1]
	_points[_points.size() - 1] = Vector2(last.x, joins) if vertical else Vector2(joins, last.y)

## The places its middle goes through, as seen: the first where it leaves the line it came along, the last on the line it joins.
func points() -> PackedVector2Array:
	return _points
