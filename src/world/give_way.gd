class_name GiveWay
extends RefCounted
## **Where a car on a street gives way**: the junction box ahead of it, the red light that holds it
## at the box's entry line, and how far short of it. The street lattice's own rules, stateless and asked in plain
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
## What she means to a car at a crosswalk is `WayPastHer`'s, asked of the way it drives.

## How far along the street from the paint somebody may be and still be crossing at it: a third of a second of her run, so
## that a car has as long to stop for her cutting a corner at whatever pace she goes. Whether she wants to is
## `CrosswalkWish`'s answer.
const CAR_ZEBRA_WAIT_RADIUS := Tuning.RUN_SPEED / 3.0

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
