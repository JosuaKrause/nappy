class_name TrafficIndex
extends RefCounted
## Where the cars are, lane by lane, so that one of them can ask whether there is room in a lane
## before it turns into it.
##
## **A turn is a placement, and a placement nothing checks is how a car disappears.** `divert()`
## picks an arm at a junction out of the tile map alone, so a car diverting round a closure lands
## wherever the lane happens to be occupied — and separation between bodies is positional, so it is
## resolved by *moving* one of them. Resolving a queue front-to-back cascades, so the car
## behind is teleported back by the shortfall plus everything ahead of it. A probe parked at a
## closure measured a turn landing 66px from another car 152px from the player, and — over ninety
## seconds, ignoring the frame the day is built in and the recycles, which are teleports by design —
## **1627 corrections with a worst of 134px**, two car lengths of road gone in one frame in plain
## sight. With the turn looking first it is 146 corrections and a worst of 66px, which is one car
## easing off another rather than one of them leaving.
##
## The positional resolve is still right and stays exactly as it was. It is the backstop for the
## case it was written for — a car *recycled* into a lane at a point it could not see, which happens
## off screen at the entry band. What it should never have been is the routine outcome of a turn.
##
## Held by every agent the way `CrowdField` is, and for the same two reasons: an agent turns and
## recycles on its own, and a test steps agents by hand with no `Crowd` ticking. It is filled once
## a frame by `Crowd.space_out_the_traffic()`, out of the buckets that pass already sorts, so the
## whole thing costs one extra walk over the cars rather than a search per junction.
##
## It is a frame stale by construction, and that is fine: a car covers three pixels in a frame and
## the question asked of it is about a car's length.

## `lane_key -> PackedFloat32Array` of the queue positions in that lane.
var _lanes: Dictionary = {}

## `junction -> axes` of the boxes cars hold, as `Crowd._give_way_at_junctions()` counts them: 1 for a
## car on the north-south arm, 2 for one on the east-west arm, 3 for a car in a turn (it holds both).
## A car holds a box when its body is inside it or it is too close to stop short of it.
var _boxes: Dictionary = {}

## Replaces the whole index. Called once a frame; nothing incremental, because a car changes lane
## and the old entry would have to be found to remove it.
func rebuild(lanes: Dictionary) -> void:
	_lanes = lanes

## Whether a car could sit at `at` in this lane's queue with `clearance` of road to itself.
##
## `at` is a `CrowdAgent.queue_position()` — signed so that "ahead" is larger — and the comparison
## is absolute, because a car that would land just *behind* another one is as much inside it as one
## that would land just in front.
func room_at(key: int, at: float, clearance: float) -> bool:
	var queue: PackedFloat32Array = _lanes.get(key, PackedFloat32Array())
	for other in queue:
		if absf(other - at) < clearance:
			return false
	return true

## Replaces the boxes held, once a frame, with the ones the junction negotiation has just counted
## (`junction -> axes`). A copy, so a claim made later in the frame never reaches the negotiation's
## own tally.
func rebuild_boxes(held: Dictionary) -> void:
	_boxes = held.duplicate()

## Whether a car on `axis` (1 north-south, 2 east-west) would be placed in a box that cars on the
## crossing arm hold: the pair that cannot be in one box without being inside each other, which no
## brake can undo once it is placed (`Crowd._collide_in_the_box()`).
func box_is_held_across(junction: Vector2i, axis: int) -> bool:
	return (int(_boxes.get(junction, 0)) & (3 - axis)) != 0

## Records that a car on `axis` now holds a box, between one rebuild and the next: the mirror of
## `claim()` for a box, so two placements in one frame (the whole morning is one) see each other.
func hold_box(junction: Vector2i, axis: int) -> void:
	_boxes[junction] = int(_boxes.get(junction, 0)) | axis

## Records that somebody has taken a place in a lane, between one rebuild and the next.
##
## **Because agents move one at a time and the index is built once a frame**, two cars that enter a
## lane in the same frame both read an index that predates both of them, agree that the road is
## clear, and land on each other — which the separation pass then resolves by teleporting one of them
## backwards, exactly as if neither had looked. It is not a rare case: recycling is what happens to
## every car that leaves the box, and the entry band is one stretch of road that all of them aim at.
##
## Claiming is what closes it, and it wants no bookkeeping: the next rebuild replaces the lot, so a
## claim only has to outlive the frame it was made in.
func claim(key: int, at: float) -> void:
	if not _lanes.has(key):
		_lanes[key] = PackedFloat32Array()
	var queue: PackedFloat32Array = _lanes[key]
	queue.append(at)
	_lanes[key] = queue

## Gives one entry back — the mirror of `claim()`, for the one caller that has to ask about a lane
## it has already booked a place in.
##
## **A turning car's own reservation is indistinguishable from somebody else's car**, so the booking
## and the body that takes it up may never both stand in the lane: `CarStrategy._land_the_turn()`
## hands the booking back on the frame it arrives and claims its real position instead, which is the
## same piece of road counted once rather than twice. Left in, it is a phantom standing on the spot
## the car is really on, and every other car that looks at that lane for the rest of the frame reads
## two bodies where there is one — a recycle and a turn both ask, several times a second. Nothing
## else ever takes a claim out: `CarStrategy._claim_the_turn()` writes a fresh one on every frame of a
## manoeuvre.
##
## `CarStrategy._land_the_turn()` is the only caller; the entry nearest `at` is the one dropped, since a claim is
## made at a point rather than by identity and two bookings a hair apart are the same piece of road
## either way.
func give_back(key: int, at: float) -> void:
	var queue: PackedFloat32Array = _lanes.get(key, PackedFloat32Array())
	var nearest := -1
	var closest := INF
	for i in queue.size():
		var distance := absf(queue[i] - at)
		if distance < closest:
			closest = distance
			nearest = i
	if nearest < 0:
		return
	queue.remove_at(nearest)
	_lanes[key] = queue

## The queue position of the last car in a lane, or `INF` if the lane is empty.
##
## "Last" is smallest, because `CrowdAgent.queue_position()` is signed so that ahead is larger. It is
## the one place in a lane that is free by construction, which is what a car with nowhere else to go
## needs — see `CrowdAgent._recycle`.
func rearmost(key: int) -> float:
	var queue: PackedFloat32Array = _lanes.get(key, PackedFloat32Array())
	var lowest := INF
	for at in queue:
		lowest = minf(lowest, at)
	return lowest

## The queue position of the nearest car ahead of `at` in a lane, or `INF` for none.
func next_ahead(key: int, at: float) -> float:
	var queue: PackedFloat32Array = _lanes.get(key, PackedFloat32Array())
	var nearest := INF
	for other in queue:
		if other > at:
			nearest = minf(nearest, other)
	return nearest
