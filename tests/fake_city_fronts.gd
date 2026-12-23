class_name FakeCityFronts
extends CityFronts
## A stand-in for the building fronts the story changes, handed to what is handed `CityFronts` (the
## resistance's happenings, `ResistanceHappenings.setup()`) in place of the city's, so the check
## builds no city and no building. It records what it is asked to change and changes nothing: her
## street door sealed (`seal_home_door()`), as the raid asks the city's fronts once, the moment it
## arrives, and the neighbor's window boarded (`board_neighbor_window()`), as the happenings ask it
## on each day from day 11, and the city's power switched (`switch_power()`), as the blackout asks it. The real fronts' own logic, the door's picture swapped, is checked with the city's.
## Asked what shows behind a sidewalk (`facade_behind()`), it answers `behind`, whatever the sidewalk.
## A helper, not a suite: the runner loads only `test_*.gd`.

var _seals := 0
## The one front behind every sidewalk, or none.
var behind: BuildingFacade = null
var _boardings := 0
var _powered := true

## Counts the seal and changes nothing.
##
## Overrides CityFronts.seal_home_door.
func seal_home_door() -> void:
	_seals += 1

## How many times her street door has been asked to be sealed.
func seals() -> int:
	return _seals

## Counts the boarding and changes nothing.
##
## Overrides CityFronts.board_neighbor_window.
func board_neighbor_window() -> void:
	_boardings += 1

## How many times the neighbor's window has been asked to be boarded.
func boardings() -> int:
	return _boardings

## Overrides CityFronts.facade_behind.
func facade_behind(_sidewalk: Vector2) -> BuildingFacade:
	return behind

## Keeps the answer and changes nothing.
##
## Overrides CityFronts.switch_power.
func switch_power(on: bool) -> void:
	_powered = on

## Whether the last switch left the houses' lights on.
func are_lit() -> bool:
	return _powered
