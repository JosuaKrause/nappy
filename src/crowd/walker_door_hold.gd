class_name WalkerDoorHold
extends RefCounted
## One checkpoint hut, as the crowd sees it: where it stands, who is inside it, and who is queued
## for it.
##
## A region door stands a hut on each sidewalk and a boom over the road (`RegionPlan.
## door_plans()`), and an alley door a single guard at each mouth. The boom is the cars' —
## `Crowd._stop_for_gates()` raises and lowers it — and this is the sidewalk's own equivalent: the
## shared state a queue of walkers needs, which is exactly *one body may be inside at a time* and
## *these are the people waiting*.
##
## **Held on the hut's own ground point and on nothing else.** Not on the `checkpoint_hut` row's
## hold reach (`HoldSpec.past_its_edge()`, 48px past its edge, the reach at which the *player* is detained) and not on `EventInstance`'s
## detention, which teleports her, hides her, eases the camera onto the door and charges her meter.
## A walker is not the one being looked for; what it shares with her is the shape of the wait, not
## the machinery of it.
##
## `Crowd` builds one of these per detaining door body every morning and hands them to the walkers
## by geometry; a walker keeps a reference to the one it has committed to. There is no reverse
## lookup and nothing here knows what a `CrowdAgent` is beyond identity, which is what keeps the two
## scripts from referring to each other in a circle.

## The hut's own ground point, in world space — the same position its `checkpoint_hut` (or
## `checkpoint_post`) instance stands at, and what `Crowd` measures a walker's distance from.
var position := Vector2.ZERO

## The walker inside the hut right now, or `null`. One at a time, so the queue behind it is the
## whole of what a door's line ever is.
var _inside: Node2D = null

## The walkers that have committed to this hut and have not been let in yet, in the order they
## committed — which is the order they stand in, since each is given a stopping place one spacing
## further back than the one in front. A walker joins at the moment its own lookahead first sees
## the door, seven tiles off, rather than on arrival: a queue that is only counted at the hut is a
## queue nobody could have decided against in time.
var queue: Array[Node2D] = []

## **How far a hut may stand off a body's line and still be on it**, in px: what makes a door's two
## huts one each rather than both belonging to everybody, and leaves the boom to the cars. A hut stands on the
## middle line of its sidewalk and a walker's lane runs half a tile and `CrowdLanes.SIDEWALK_LANE_SPREAD` off it:
## 26px on a sidewalk of two 36px tiles and 28px on one of two 40px ones. The boom, on the middle of the road, is
## 58px or more off the lane nearest to it.
const LANE_TOLERANCE := 32.0

var _lattice: StreetLattice
var _seen_from: float

## Handed how the city's streets are laid out, which says whether the hut stands in one
## (`in_front_of()`) and how far off it is seen (`seen_from()`).
func _init(lattice: StreetLattice) -> void:
	_lattice = lattice
	_seen_from = LaneMover.lookahead(lattice)

## How far off a body walking toward the hut sees it, in px: the crowd's own look-ahead
## (`LaneMover.lookahead()`).
func seen_from() -> float:
	return _seen_from

## **How far ahead of `place` this hut stands as the hut in front of a body walking along `forward`**,
## or `INF` where it is not in front: behind it, past `reach`, further than `LANE_TOLERANCE` off its
## line, or not in a corridor. `vertical` says the body travels north or south, so which coordinate
## is across its line. **The one place the question is answered**, for a crowd walker and for an event
## figure that queues as a walker does.
##
## **The hut has to stand in a corridor** (`StreetSection.offset_at()` of the tile across the body's
## line). An alley door's guards stand at the alley's two mouths, inside the block rather than on the
## street, a tile past the corridor's own edge, which is also about a tile from the nearest sidewalk
## lane: without this test a guard at an alley mouth stops the people walking past it on the street
## outside, who are not crossing anything.
func in_front_of(place: Vector2, forward: Vector2, vertical: bool, reach: float) -> float:
	var offset := position - place
	var along := offset.dot(forward)
	if along < 0.0 or along > reach:
		return INF
	if (offset - forward * along).length() > LANE_TOLERANCE:
		return INF
	var street := _lattice.streets(vertical)
	if street.offset_at(street.coordinate_at(position.x if vertical else position.y)) < 0:
		return INF
	return along

## Where the hut stands, in world space.
func stands_at() -> Vector2:
	return position

## Stands the hut at `at`.
func stand_at(at: Vector2) -> void:
	position = at

## Puts a walker at the back of the line, if it is not already in it or inside.
func join(walker: Node2D) -> void:
	if walker == _inside or queue.has(walker):
		return
	queue.append(walker)

## Where in the line a walker stands, or -1 for somebody who is not in it.
func place_of(walker: Node2D) -> int:
	return queue.find(walker)

## Lets the walker at the front in, and says whether it went. Refused while somebody is inside and
## refused to anybody who is not at the front, which is the two halves of *one at a time, in order*
## in the one place both are decided.
func admit(walker: Node2D) -> bool:
	if _inside != null or queue.is_empty() or queue[0] != walker:
		return false
	queue.remove_at(0)
	_inside = walker
	return true

## Lets go of a walker, wherever it stood. **Called for every way a walker can stop existing where
## it was** — coming out of the hut, recycling at the edge of the crowd's field, being streamed out
## — because a hut left occupied by somebody who is no longer there never takes anybody again, and
## nothing about a walker walking away from a door would say so.
func release(walker: Node2D) -> void:
	if _inside == walker:
		_inside = null
	var at := queue.find(walker)
	if at >= 0:
		queue.remove_at(at)

## How many walkers this hut has altogether — inside and waiting. **The quantity the queue cap is
## stated over**, rather than the waiting line alone: before anybody has been let in, the line
## *is* everybody, and a cap that only counted the waiters would let an unbounded number commit in
## the first frame a door is seen and then discover the crowd afterwards.
func committed() -> int:
	return queue.size() + (1 if _inside != null else 0)

## Lets go of everybody at once — what `Crowd.clear()` does when a day's whole crowd stops
## existing. Without it a hut holds references to freed nodes, which are not `null` and are not
## valid either, and the first thing that asks whether somebody is inside gets the worst of both.
func empty() -> void:
	_inside = null
	queue.clear()
