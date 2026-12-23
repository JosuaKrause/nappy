class_name TrafficSignals
extends RefCounted
## Which arm of a signalled junction is being let through, and when.
##
## **A signal is a timing problem where a zebra is a gap-hunting one**, and that is the whole
## reason main roads have them. An ordinary street is crossed by watching for a gap and by
## traffic that gives way to somebody standing at the kerb; a main road is crossed by waiting for
## the light. One is a gamble that gets better the longer you look, the other is a wait with a
## known end — and having both is what makes *which street* a question worth asking.
##
## Two things follow from that and neither is decoration:
##
## - **Traffic along a main road gives way at a crosswalk on her green, not for her standing there.** The paint is
##   still where a person on that road is meant to be, and the light says when it is hers: from the green of the
##   street that crosses it, and, once she is on the road with it, until she is at a curb again. With the power out
##   it is never hers there against a car that drives along. A car that turns onto the main road gives way to her
##   whatever the light says, and none that stands sets off into her. `CrosswalkWish` says when a crosswalk is
##   hers, `WayPastHer` what that means to a car.
## - **The clock is simulated, and it starts again with the day.** Running off wall time would
##   make a run irreproducible from its seed, and *not* resetting at dawn breaks the same thing
##   one step along: two attempts at the same day would find the same cars at different lights
##   and diverge on the first frame. What is learnable is not where a cycle happens to be but the
##   pattern — which junctions are signalled, how long a wait is, and that the greens run down the
##   spine as a wave. See `Crowd.start_day`.
##
## The greens run down the spine as a **wave**, and that is not a driver's convenience — it is what
## makes the spine a road rather than a car park. Arbitrary offsets stop a car at every junction it
## comes to: measured at act I density, two thirds of the traffic was stationary at any instant.
##
## **The wave runs one way.** Northbound traffic — the way the offsets count down — meets
## a green at 93% of junctions; southbound meets one at 51%, which is chance. That is not a bug to
## be fixed but an arithmetic fact about this geometry, and `Tuning.SIGNAL_PROGRESSION_BLOCKS`
## carries the derivation and the two alternatives that are worse.

## The four states of a junction, in cycle order. Amber belongs to the arm that is *losing* the
## green — it is a clearance period, so the crossing arm stays red through it.
enum Phase { MAIN_GREEN, MAIN_AMBER, SIDE_GREEN, SIDE_AMBER }

## The ways traffic comes to a junction, one head to each.
const HEADINGS: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]

## One head: its junction, the way the traffic it stops drives, and the place it stands at in px.
class Head extends RefCounted:
	var _junction: Vector2i
	var _heading: Vector2
	var _place: Vector2

	func _init(at_junction: Vector2i, stopping: Vector2, at: Vector2) -> void:
		_junction = at_junction
		_heading = stopping
		_place = at

	func junction() -> Vector2i:
		return _junction

	func heading() -> Vector2:
		return _heading

	func place() -> Vector2:
		return _place

## Simulated seconds since the day began (`Crowd.start_day()` sets it back to zero). **Counted in
## physics ticks**: advanced by the crowd's own physics tick (`Crowd._physics_process()`) by the
## tick's fixed length, so a frame drawn late runs the lights only by the ticks the engine stepped
## and the green wave keeps its timing in ticks on every machine; the lights stop with everything
## else behind the pause screen.
var _elapsed := 0.0

## Whether the lights have power. The blackout (`Blackout`) turns it off, and with it every light on
## the spine goes dark at once: `is_signalled()` answers false everywhere, so the crowd's own
## junction rule negotiates a spine junction exactly as it negotiates a side street's, and every
## `TrafficLight` draws its head with no lamp lit. Nothing about *where* the lights stand changes —
## `has_lights()` is that question, and the answer is the same with the power off.
var _powered := true

## Whether the lights have power (see `_powered`).
func is_powered() -> bool:
	return _powered

## Switches the lights' power: the blackout puts it out and restores it, and a scripted scene puts
## it out before it draws. A light stands where it stood either way (`has_lights()`).
func use_power(on: bool) -> void:
	_powered = on

## Takes the lights back to the top of their cycle, as `Crowd.start_day()` does with the traffic.
func restart_cycle() -> void:
	_elapsed = 0.0

var _map: CityMap
## How far apart two of its junctions lie along the main road, in px: one period of the streets that
## cross it. What the cycle's timing is built out of (`Tuning.signal_travel_seconds()`).
var _apart: float
## How long a junction box is along the main road, in px: as long as the streets that cross it are wide.
## What the amber has to clear (`Tuning.signal_amber_seconds()`).
var _box: float

func _init(map: CityMap) -> void:
	_map = map
	_apart = map.lattice().across().period_px()
	_box = map.lattice().across().width_px()

func advance(delta: float) -> void:
	_elapsed += delta

## Whether a junction has lights standing on it at all: one of the two corridors crossing there is
## a main road. Every junction on the spine has them and no other one does, which is what makes the
## lights a property of the street rather than a scattering of them. A fact about the lattice, so
## the blackout does not change it — see `is_signalled()` for the question the traffic asks.
func has_lights(junction: Vector2i) -> bool:
	return _map.is_main_road(true, junction.x)

## **Every head of the city**, junction by junction down each street with lights and one to each of `HEADINGS`, but
## where the city has no sidewalk under it: what the city draws and what the map's fixtures place the
## lights by (`StreetFixturePlan`). A fact about the lattice, as `has_lights()` is.
func heads() -> Array[Head]:
	var found: Array[Head] = []
	var count := StreetNetwork.junction_count()
	for x in count.x:
		for y in count.y:
			var junction := Vector2i(x, y)
			if not has_lights(junction):
				continue
			for heading in HEADINGS:
				var at := _place_of(_map.lattice(), junction, heading)
				if _map.is_walkable(_map.world_to_tile(at)):
					found.append(Head.new(junction, heading, at))
	return found

## **Where the head stands that faces `heading`** at `at_junction` of `lattice`, in px: the middle of the
## sidewalk tile against the curb at the driver's right, the first tile out of the junction box along
## `heading`, so the post stands on the sidewalk by the curb and not against the frontage. The box's edge
## along `heading` is the width of the street that crosses it; the road across is the one `heading` runs
## along. Tiles are not all one size, so the tile is found and its middle taken. `heading` is one of the
## four axis directions.
static func _place_of(lattice: StreetLattice, at_junction: Vector2i, heading: Vector2) -> Vector2:
	var vertical := heading.x == 0.0
	var right := Vector2(-heading.y, heading.x)
	var half := lattice.cross_streets(vertical).width_px() * 0.5
	var curb := lattice.streets(vertical).road_px() * 0.5
	var grid := lattice.grid()
	var middle := grid.rect_of(lattice.box_rect(at_junction)).get_center()
	# Half a px past the box's edge and past the curb: inside the tile the head stands on.
	return grid.middle_of(grid.tile_at(middle - heading * (half + 0.5) + right * (curb + 0.5)))

## Whether a light is deciding this junction right now: it has lights, and they have power.
##
## **A dark light decides nothing**, so a spine junction in the blackout is a junction of two
## streets with nobody deciding it, and the crowd's own give-way rule — nearest first, then right
## before left — takes it, exactly as it takes every side street's. The spine's traffic still does
## not give way at a zebra (that is the street's kind, not its light), so what keeps a crossing of
## it fair in the dark is the side street's contract, the painted carriageway and the horn; see
## `tests/test_tuning_fairness.gd`'s signals check.
func is_signalled(junction: Vector2i) -> bool:
	return _powered and has_lights(junction)

## Which axis is the *main* arm of a junction — the one that gets the long green. Always the
## north-south one, because there is one main road and it runs north to south. Kept as a function
## rather than folded away because everything below reads better stated over an arm than over an
## axis, and because a city with a second spine would change this and nothing else.
func main_arm_is_vertical(_junction: Vector2i) -> bool:
	return true

func _phase_of(junction: Vector2i) -> Phase:
	var main_green := Tuning.signal_main_green_seconds(_apart, _box)
	var side_green := Tuning.SIGNAL_SIDE_GREEN_SECONDS
	var amber := Tuning.signal_amber_seconds(_box)
	var at := fposmod(_elapsed + _offset(junction), Tuning.signal_cycle_seconds(_apart))
	if at < main_green:
		return Phase.MAIN_GREEN
	if at < main_green + amber:
		return Phase.MAIN_AMBER
	if at < main_green + amber + side_green:
		return Phase.SIDE_GREEN
	return Phase.SIDE_AMBER

## Whether one arm of a junction has green right now. Amber is not green: a car far enough out to
## stop must stop for it, which is what `stopping_for` decides.
func green_for(junction: Vector2i, vertical: bool) -> bool:
	var main := main_arm_is_vertical(junction) == vertical
	var phase := _phase_of(junction)
	return phase == Phase.MAIN_GREEN if main else phase == Phase.SIDE_GREEN

## **Whether the walk over the main road at a junction is open to people on foot**: while the street that crosses it has
## its green, which is while the main road's cars are held. What the light for people on foot shows (`WalkLight`). It
## closes with that green and not when the cars go: they stand on through the amber, which is the time somebody who set
## out in the last moment has to get over. Never open with the power out.
func walk_is_open(junction: Vector2i) -> bool:
	return is_signalled(junction) and green_for(junction, not main_arm_is_vertical(junction))

## In how many seconds one arm of a junction has green next: nothing while it has, and never (`INF`) where no light
## decides. What a car that comes to a crosswalk she waits at for her light has to know before the light changes
## (`HerCrossing`).
func seconds_until_green(junction: Vector2i, vertical: bool) -> float:
	if not is_signalled(junction):
		return INF
	if green_for(junction, vertical):
		return 0.0
	var begins := 0.0
	if main_arm_is_vertical(junction) != vertical:
		begins = Tuning.signal_main_green_seconds(_apart, _box) + Tuning.signal_amber_seconds(_box)
	return fposmod(begins - _elapsed - _offset(junction), Tuning.signal_cycle_seconds(_apart))

## Whether the light is telling this arm to stop — red, or the amber that precedes its own red.
## Split out from `green_for` because a car and a person want opposite halves of it: a driver on
## amber may carry on if it cannot stop, and a person must never step out on one.
func amber_for(junction: Vector2i, vertical: bool) -> bool:
	var main := main_arm_is_vertical(junction) == vertical
	var phase := _phase_of(junction)
	return phase == Phase.MAIN_AMBER if main else phase == Phase.SIDE_AMBER

## How far along the wave a junction sits: one junction's travelling time per junction down the
## spine. See `Tuning.SIGNAL_PROGRESSION_BLOCKS` for which direction that serves — one of them,
## not both — and what happens without it: two thirds of the traffic standing still, measured.
##
## The index is the one the main arm travels along, so the wave runs down the spine and the side
## streets take what they are given.
func _offset(junction: Vector2i) -> float:
	var along := junction.y if main_arm_is_vertical(junction) else junction.x
	return fposmod(float(along) * Tuning.signal_travel_seconds(_apart),
			Tuning.signal_cycle_seconds(_apart))
