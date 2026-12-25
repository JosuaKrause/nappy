class_name LaneBerth
extends RefCounted
## **How far over toward the middle of its road a car keeps for somebody who stands at the curb**, inside its own lane:
## none, for a car with nobody beside its way, which drives on its lane's line. What it is to keep is told it
## (`keep()`), and it comes to that as a car does, by steering: only while it drives, a little further with every px it
## goes, easing in and out (`drives()`), so a car that stands never slides sideways.
##
## The crowd's cars (`CarStrategy`) and the events' (`EventCarBerth`) each hold one, ask how much there is to keep
## (`beside()`) and lay their way as far over as they will be by then (`lay()`).

## The most it goes over for each px it drives: about 14 degrees, which over so few px reads as a car keeping over and
## not as one changing lane.
const SLANTS := 0.25
## How much of that slant it takes on or gives up with each px.
const STEERS := 0.03
## From how far off what it is to keep it begins to straighten, in px across.
const STRAIGHTENS_WITHIN := 3.0

## The px a car keeping over for somebody leaves between its side and her, where its lane has them: a little more than she
## comes in the time it takes to notice her from a stand.
const KEEPS_CLEAR := 3.0
## And between its other side and the middle of the road.
const OFF_THE_MIDDLE := 1.0
## How long the pieces are that a car's way over is laid in, in px.
const LAID_EVERY := 8.0

## **How far over a car on `vehicle`'s ground keeps for `her` while it drives `runs` px straight on from `at` along
## `heading`**, in the lane `of_a_lane` whose line is at `line` across a street that runs `up` the screen or across it: as
## much as leaves `KEEPS_CLEAR` between its side and her ground however she turns her stroller, and no more than the lane
## has (`_spare_for()`). A lane is half its road and wider than a car, so a car goes by somebody at the curb's very edge whom it would touch
## on its lane's line; only for somebody it would touch even there does it wait (`WayPastHer`). Nothing for her on the road
## past its line or behind its tail. **She counts from where she is and from where she comes to** within
## `VehicleTouch.SEES_HER_COME`, `going` as she does, along the street and across it: it slows for somebody who runs up on it
## before she is level with it, and once it stands it cannot steer, so it goes over before that.
static func beside(her: HerGround, vehicle: VehicleFootprint, of_a_lane: StreetLane, up: bool, line: float, at: Vector2,
		heading: Vector2, runs: float, going := Vector2.ZERO) -> float:
	var ahead := (her.middle() - at).dot(heading)
	var long := vehicle.half_length(up) + her.reach()
	var comes := going * VehicleTouch.SEES_HER_COME
	if runs <= 0.0 or ahead > runs + long or ahead + maxf(0.0, comes.dot(heading)) < -long:
		return 0.0
	var off_the_line := ((her.middle().x if up else her.middle().y) - line) * of_a_lane.curb_side()
	if off_the_line <= 0.0:
		return 0.0
	off_the_line = maxf(0.0, off_the_line + minf(0.0, (comes.x if up else comes.y) * of_a_lane.curb_side()))
	var wide := vehicle.half_width(up)
	return clampf(KEEPS_CLEAR + VehicleTouch.TOUCHES_WITHIN + her.reach() + wide - off_the_line, 0.0, _spare_for(vehicle, of_a_lane, up))

## How far over a car on `vehicle`'s ground may be: as far as its lane has room, and **one wider than the crowd's cars over
## the middle too, by what one of theirs leaves of the other lane**, `OFF_THE_MIDDLE` between the two. A fire truck nearly fills its lane and would have none.
static func _spare_for(vehicle: VehicleFootprint, of_a_lane: StreetLane, up: bool) -> float:
	var in_its_lane := spare_in(of_a_lane, vehicle.half_width(up))
	var theirs := VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_width(up)
	return in_its_lane if vehicle.half_width(up) <= theirs else in_its_lane + spare_in(of_a_lane, theirs) + OFF_THE_MIDDLE

## How far over from its line toward the middle a car that is `half_wide` px from its line to its side may be in `of_a_lane`
## and still be in that lane.
static func spare_in(of_a_lane: StreetLane, half_wide: float) -> float:
	return maxf(0.0, (of_a_lane.band().y - of_a_lane.band().x) * 0.5 - half_wide - OFF_THE_MIDDLE)

## Which way the middle of the road is from the lane of a car heading along `heading`: it drives on the right.
static func toward_the_middle(heading: Vector2) -> Vector2:
	return heading.orthogonal()

var _over := 0.0
var _slant := 0.0
var _keeps := 0.0

## It is to keep `by` px over from here on.
func keep(by: float) -> void:
	_keeps = by

## How far over it is now, in px.
func over() -> float:
	return _over

## It is `over` px over from one tick to the next: on its lane's line again, put somewhere else, or as far over as its turn
## has brought it.
func begin_at(over_by := 0.0) -> void:
	_over = over_by
	_slant = 0.0
	_keeps = 0.0

## It drives `travel` px.
func drives(travel: float) -> void:
	var left := _keeps - _over
	if absf(left) < 0.05 and absf(_slant) <= STEERS:
		_over = _keeps
		_slant = 0.0
		return
	_slant = move_toward(_slant, clampf(left / STRAIGHTENS_WITHIN, -1.0, 1.0) * SLANTS, STEERS * travel)
	_over = maxf(0.0, _over + _slant * travel)

## How far over it is each `every` px further on, from here until it keeps what it is to keep, that included.
func _further_on(every: float) -> PackedFloat32Array:
	var places := PackedFloat32Array([_over])
	if _over == _keeps:
		return places
	var ahead := as_it_is()
	while ahead._over != _keeps and places.size() < MOST_PLACES:
		for _part in PARTS:
			ahead.drives(every / PARTS)
		places.append(ahead._over)
	return places

## Another that is as far over, steers as much and keeps the same.
func as_it_is() -> LaneBerth:
	var same := LaneBerth.new()
	same._over = _over
	same._slant = _slant
	same._keeps = _keeps
	return same

## **Lays `length` px of a lane's line from `from` along `heading` into `way`, as far over as the car will be by then**: a
## piece for every `LAID_EVERY` px while it comes over, each on whichever line of its two ends is nearer the curb. `way` is
## laid from where the car is, so what is in it already is how far on this begins. `side` is -1 for one that drives its lane
## the other way.
func lay(way: DrivenWay, from: Vector2, heading: Vector2, length: float, side := 1.0) -> void:
	var places := _further_on(LAID_EVERY)
	var toward := toward_the_middle(heading) * side
	var on := 0.0
	var i := int(way.length() / LAID_EVERY)
	while i < places.size() - 1 and on <= length:
		var part := minf(LAID_EVERY, length - on)
		way.goes_straight(from + heading * on + toward * minf(places[i], places[i + 1]), heading, part)
		on += LAID_EVERY
		i += 1
	if on <= length:
		way.goes_straight(from + heading * on + toward * places[places.size() - 1], heading, length - on)

## How far over it is `travel` px further on.
func over_after(travel: float) -> float:
	var places := _further_on(travel / 4.0) if travel > 0.0 else PackedFloat32Array([_over])
	return places[mini(4, places.size() - 1)]

## In how many parts `_further_on()` drives from one place to the next, each no longer than a tick's travel at speed.
const PARTS := 2
## More places than any berth takes to come to.
const MOST_PLACES := 16
