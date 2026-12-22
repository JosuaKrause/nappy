class_name GiveWay
extends RefCounted
## **Where a car on a street gives way**: the junction box ahead of it, the red light that holds it
## at the box's entry line, the zebra she waits at that holds it short of the paint, and whether
## that zebra lies past the box. The street lattice's own rules, stateless and asked in plain
## values, so a crowd car (`CarStrategy`, `Crowd._give_way_at_junctions()`) and an event car
## (`EventCarDriving`) read one answer instead of keeping two copies in step by hand. Each keeps
## what is its own: the crowd car its braking curve, its commit rule and its queue at a box, the
## event car its refusal of a step past the line.
##
## Every function takes a position along the street's axis (`along`, `cross`: the coordinate the car
## travels along and the one across it), `vertical` (travelling along y) and `direction` (+1 or -1).
## `crossing` is the section of the streets that cross the car's (`StreetLattice.cross_streets()`),
## which is where the boxes lie along it.
## **A line is a distance from the car's centre along its travel**, `INF` where there is none.
##
## **What drives along a main road does not give way** (`owes_her_way()`): its crossings are the light's to
## keep, so the paint there is a signal's business and not a courtesy, and taking the exemption away makes a
## signal decoration on top of a courtesy that was already enough (the **crowd-traffic** skill). **What turns
## onto it out of a side street does**: it has the side street's green, which is the green she crosses the main
## road on, so no light keeps the two apart.

## How far along the street from the paint somebody may be and still be crossing at it. Whether she wants to is
## `CrosswalkWish`'s answer, and every `her` asked about here is the place it gives, `INF` where she does not.
const CAR_ZEBRA_WAIT_RADIUS := 56.0

## **The junction box a body at `along` travelling `direction` is in or coming to**, as its index
## along the axis: inside a corridor the one it is in, in the block band between two the one that
## lies the way it is pointing.
static func box_index(crossing: StreetSection, along: float, direction: float) -> int:
	var along_tile := crossing.coordinate_at(along)
	var index := crossing.index_at(along_tile)
	if crossing.offset_at(along_tile) < 0 and direction > 0.0:
		index += 1
	return index

## The world coordinate of box `index`'s near edge for a body travelling `direction`: its low edge
## going up the axis, its high edge going down.
static func box_near_edge(crossing: StreetSection, index: int, direction: float) -> float:
	return crossing.start_px(index) if direction > 0.0 else crossing.end_px(index)

## How far from a nose `nose` ahead of its centre at `along` to the near edge of the box it comes
## to (`box_index()`): negative once the nose is inside.
static func distance_to_box(crossing: StreetSection, along: float, direction: float,
		nose: float) -> float:
	return (box_near_edge(crossing, box_index(crossing, along, direction), direction) - along) \
			* direction - nose

## The junction a body in the corridor `corridor` (the street it drives along) comes to at box
## `index`, as `TrafficSignals` and the crowd's holds key it.
static func junction_at(index: int, corridor: int, vertical: bool) -> Vector2i:
	return Vector2i(corridor, index) if vertical else Vector2i(index, corridor)

## Whether the light at `junction` is red for a body travelling along `vertical`: a signalled
## junction whose arm is not green. **Amber is not green**, for a crowd car as for an event car.
## False with no signals at all.
static func is_red(signals: TrafficSignals, junction: Vector2i, vertical: bool) -> bool:
	return signals != null and signals.is_signalled(junction) \
			and not signals.green_for(junction, vertical)

## **The line a car holds at**, for something `distance` ahead of its centre it gives way at: a
## setback short of it (`Tuning.CAR_STOP_LINE_SETBACK`), so the car stops a little before the paint
## or the box rather than on it. Not clamped: one already inside the setback is a negative room.
static func stop_line(distance: float) -> float:
	return distance - Tuning.CAR_STOP_LINE_SETBACK

## **Whether a car at `at` owes her way**: she is somewhere (`her` is not `INF`), the street it
## drives along gives way (not the main road, whose crossings the light keeps, unless it `turns_onto_it` here
## out of the street that crosses it), and she is within half a street of the car's line, so somebody in the
## next street over is not this street's problem. Not about distance: how near she must be to be seen is the
## caller's.
static func owes_her_way(map: WorldMap, vertical: bool, at: Vector2, her: Vector2, turns_onto_it := false) -> bool:
	if her == Vector2.INF:
		return false
	if not turns_onto_it and map.street_kind_at(vertical, map.world_to_tile(at)) == GameEnums.StreetKind.MAIN:
		return false
	var cross := at.x if vertical else at.y
	var hers := her.x if vertical else her.y
	return absf(hers - cross) <= map.lattice().streets(vertical).width_px() * 0.5

## **The near edge of the first zebra ahead that she waits at**, as a world coordinate along the
## axis, or `INF`: the whole run of paint the car meets, not the tile she stands on (a zebra is
## two tiles deep on an ordinary street and six where a road crosses a pedestrianised one), and the
## first tile of it within `CAR_ZEBRA_WAIT_RADIUS` along of her. **The scan runs tile by
## tile from the car's own tile**, so a car stopped a few pixels from the paint, or already on it,
## still finds it; sampling points every 32px aliases, and the way it fails is a car that decides
## there is nothing to give way to and pulls away with somebody on the zebra.
##
## Callers ask `owes_her_way()` first, and cut the scan to what they can see: the crowd to the cars
## `Crowd` has told where she is, the event car to `Tuning.CAR_ZEBRA_SIGHT` from her. The distance
## to the edge is `(edge - along) * direction`, which is negative for a nose already past it — the
## commit rule's business, which is the caller's own.
static func zebra_edge_ahead(map: WorldMap, at: Vector2, vertical: bool, direction: float,
		her: Vector2) -> float:
	var along_axis := map.grid().axis(vertical)
	var waiting_along := her.y if vertical else her.x
	var step := Vector2i(0, signi(int(direction))) if vertical else Vector2i(signi(int(direction)), 0)
	var here := map.world_to_tile(at)
	# The first tile of the run of paint being walked, or -1 between runs.
	var run_start := -1
	for k in range(0, map.grid().most_tiles_in(Tuning.CAR_ZEBRA_SIGHT) + 1):
		var at_tile := here + step * k
		var along_index: int = at_tile.y if vertical else at_tile.x
		if not map.is_crossing(at_tile):
			run_start = -1
			continue
		if run_start < 0:
			run_start = along_index
		# Distance along the street, not straight-line: somebody at the far kerb of a wide
		# corridor is beside the crossing, not two tiles from it.
		if absf(waiting_along - along_axis.start_of(along_index)) > CAR_ZEBRA_WAIT_RADIUS:
			continue
		# The near edge of the run: its lowest coordinate going one way and its highest going the
		# other, since the scan starts at the end nearest the car.
		return along_axis.start_of(run_start + (0 if direction > 0.0 else 1))
	return INF

## **Whether a zebra edge lies past the box ahead**: further along than the box's near edge `near`
## by more than half a pixel, so a car stopped a setback short of that paint would stand inside the
## box. **Nothing enters a box it cannot leave** (the **crowd-traffic** skill): the car holds at the
## box's entry line instead, as at a red light.
static func lies_past_the_box(edge: float, near: float, direction: float) -> bool:
	return (edge - near) * direction > 0.5

## **Whether she waits at the zebra on the far side of box `index`** (travelling `direction`,
## in the street `cross` along): at either tile of the sidewalk-deep paint that side of the box,
## within `CAR_ZEBRA_WAIT_RADIUS` along of it. Decided wherever she is along the paint, not
## within a sight circle of the zebra: any later the nose is already in the box.
static func waits_past_the_box(map: WorldMap, index: int, direction: float, cross: float,
		vertical: bool, her: Vector2) -> bool:
	var her_along := her.y if vertical else her.x
	var crossing := map.lattice().cross_streets(vertical)
	var first := crossing.start_of(index) + (crossing.road_end() if direction > 0.0 else 0)
	var lane_index := map.grid().axis(not vertical).index_at(cross)
	for k in map.lattice().sidewalk():
		var zebra := Vector2i(lane_index, first + k) if vertical \
				else Vector2i(first + k, lane_index)
		if map.is_crossing(zebra) \
				and absf(her_along - crossing.px_of(first + k)) <= CAR_ZEBRA_WAIT_RADIUS:
			return true
	return false

## **Whether a car owes her the crosswalk it goes over as it leaves junction `box`**, which it does at `at` along
## `heading`: straight on, or on the street its turn lands in. The one question, whichever arm it leaves by: it is asked
## of the street it goes on along and never of the one it leaves, and whether it `turns_onto_it` there.
static func owes_her_the_crosswalk_past(map: WorldMap, box: Vector2i, at: Vector2, heading: Vector2, her: Vector2,
		turns_onto_it: bool) -> bool:
	var vertical := absf(heading.y) > absf(heading.x)
	return owes_her_way(map, vertical, at, her, turns_onto_it) and waits_past_the_box(map, box.y if vertical else box.x,
			signf(heading.y if vertical else heading.x), at.x if vertical else at.y, vertical, her)
