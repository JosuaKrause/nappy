class_name LaneBerth
extends RefCounted
## **How far over toward the middle of its road a car keeps, inside its own lane, for somebody who stands at the curb**:
## none, for a car with nobody beside its way, which drives on its lane's line. What it is to keep is told it
## (`keep()`), and it comes to that as a car does, by steering: only while it drives, a little further with every px it
## goes, easing in and out (`drives()`), so a car that stands never slides sideways.
##
## `CarStrategy` holds one, asks how much of it there will be further on when it lays its way (`further_on()`), and says
## how much there is room for.

## The most it goes over for each px it drives: about 14 degrees, which over so few px reads as a car keeping over and
## not as one changing lane.
const SLANTS := 0.25
## How much of that slant it takes on or gives up with each px.
const STEERS := 0.03
## From how far off what it is to keep it begins to straighten, in px across.
const STRAIGHTENS_WITHIN := 3.0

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
func further_on(every: float) -> PackedFloat32Array:
	var places := PackedFloat32Array([_over])
	if _over == _keeps:
		return places
	var ahead := LaneBerth.new()
	ahead._over = _over
	ahead._slant = _slant
	ahead._keeps = _keeps
	while ahead._over != _keeps and places.size() < MOST_PLACES:
		for _part in PARTS:
			ahead.drives(every / PARTS)
		places.append(ahead._over)
	return places

## Whether it is `by` px over by the time it has driven `travel` px.
func comes_over(by: float, travel: float) -> bool:
	var places := further_on(LOOKS_EVERY)
	for i in places.size():
		if places[i] >= by:
			return i * LOOKS_EVERY <= travel
	return false

## How far apart `comes_over()` looks, in px.
const LOOKS_EVERY := 8.0

## How far over it is `travel` px further on.
func over_after(travel: float) -> float:
	var places := further_on(travel / 4.0) if travel > 0.0 else PackedFloat32Array([_over])
	return places[mini(4, places.size() - 1)]

## In how many parts `further_on()` drives from one place to the next, each no longer than a tick's travel at speed.
const PARTS := 2
## More places than any berth takes to come to.
const MOST_PLACES := 16
