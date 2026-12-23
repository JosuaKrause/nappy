class_name SidewalkStance
extends RefCounted
## **Where a body stands across its sidewalk and what it leaves free on either side**: the one function of the row,
## the street and the side of it, so the place a body stands (`BodyStance`), whether the row is a wall
## (`EventScheduler.role_for()`), the room kept round her where she is put down
## (`EventScheduler.clearance_around_her()`), the row's own check on load (`EventDef.validate()`) and the lanes the
## crowd's walkers keep off beside a body (`lanes_she_cannot_pass()`) cannot disagree.
##
## **A parked vehicle, and the skip** (`EventDef.Pavement.PARKED`):
##
## - **on a street running up the screen** the middle of the body is on the middle of its sidewalk;
## - **on one running across** it stands low on its sidewalk, `CLEAR_OF_THE_CURB_PX` free in front of it on the upper
##   one and `CLEAR_OF_THE_ROOF_PX` on the lower one (inbox #2554 in fluffy-koala), and the rest behind it, up the
##   screen: a vehicle's drawn body hides that strip and its solid one takes it (`hidden_behind()`), and the skip, which
##   is no vehicle, leaves at most `BEHIND_PX` of it;
## - **never into a house behind it**: where that strip does not fit in front, none lies behind, and a body deeper than
##   its sidewalk is centered on it.
##
## **What backs into a building** (`AGAINST_THE_BUILDING`) stands on the middle of the tile along the houses, and no
## further back than leaves `BEHIND_PX` at its nose, so on a wide sidewalk less of it is in the wall. **A row that leaves
## her a lane on purpose** (`EventDef.leaves_a_lane()`: the food cart at the curb, the poster crew at the wall) stands on
## the middle of the tile it wants, and any other body that stands still (`ANY`) on the middle of its sidewalk.
##
## Numbers alone, in px from the street's low edge (west or north): which ground is a sidewalk today is the map's answer.

## How wide she is, and so the narrowest strip she fits through.
const HER_WIDTH := 2.0 * Tuning.PLAYER_BODY_RADIUS
## The widest strip that shuts her out, in whole px: what the skip leaves behind it and the backing truck at its nose.
const BEHIND_PX := HER_WIDTH - 1.0
## What a parked vehicle leaves free in front of it, down the screen, on a street running across: of the upper sidewalk
## toward the curb, and of the lower one toward the houses, whose roof reaches over their edge of it. A vehicle of any
## depth keeps the strip, and not a distance from the middle; the moving van's middle is then 12 px below its sidewalk's
## on the upper one and 6 px on the lower one, where the player placed it (inbox #2554 in fluffy-koala).
const CLEAR_OF_THE_CURB_PX := 6.5
const CLEAR_OF_THE_ROOF_PX := 12.5

var _middle: float
var _free_low: float
var _free_high: float
## The strip up the screen from a parked vehicle on a street running across, which its drawn body hides and its solid
## one takes (`hidden_behind()`).
var _hidden_behind := 0.0
var _moved: float
var _lanes_shut: Array[int] = []

func _init(middle: float, half: float, low_edge: float, street: StreetSection, tile_middle: float,
		is_solid_behind := false) -> void:
	_middle = middle
	_free_low = middle - half - low_edge
	if is_solid_behind:
		_hidden_behind = maxf(0.0, _free_low)
		_free_low -= _hidden_behind
	_free_high = low_edge + street.sidewalk_px() - middle - half
	_moved = absf(middle - tile_middle)
	for offset in street.sidewalk_lanes():
		var line := street.lane(offset).line()
		if (line >= low_edge and line < middle - half and _free_low < HER_WIDTH) \
				or (line > middle + half and line <= low_edge + street.sidewalk_px() and _free_high < HER_WIDTH):
			_lanes_shut.append(offset)

## How a body of `row` placed on the sidewalk tile at `offset` across `street` stands.
static func of(row: EventDef, street: StreetSection, offset: int) -> SidewalkStance:
	var half := row.body().half_across_its_street(street.runs_up())
	var band := street.sidewalk_px()
	var low_edge := street.sidewalk_middle_px(offset) - band * 0.5
	var tile_middle := (street.px_of(offset) + street.px_of(offset + 1)) * 0.5
	var middle := low_edge + band * 0.5
	match row.sidewalk_lane():
		EventDef.Pavement.PARKED:
			if not street.runs_up() and 2.0 * half < band:
				var in_front := CLEAR_OF_THE_CURB_PX if offset < street.road_start() else CLEAR_OF_THE_ROOF_PX
				var behind := maxf(band - in_front - 2.0 * half, 0.0)
				# The skip is no vehicle, whose solid body takes the strip behind it: it leaves her none to fit through.
				middle = low_edge + half + (behind if row.body().is_a_vehicle() else minf(behind, BEHIND_PX))
		EventDef.Pavement.AGAINST_THE_BUILDING:
			middle = tile_middle
			if not row.leaves_a_lane():
				var from_the_house := maxf(street.frontage_tile_px() * 0.5, band - BEHIND_PX - half)
				middle = low_edge + (from_the_house if offset < street.road_start() else band - from_the_house)
		EventDef.Pavement.AT_THE_KERB, EventDef.Pavement.AT_THE_FRONT:
			middle = tile_middle
	return standing_at(row, street, offset, middle)

## **How a body of `row` whose middle stands `middle` px into `street` stands across the sidewalk of the tile at
## `offset`**, wherever across it that is: what a body already stood on its street leaves
## (`BodyStance.lanes_beside_it_she_cannot_pass()`), read with the numbers `of()` reads where it puts one.
static func standing_at(row: EventDef, street: StreetSection, offset: int, middle: float) -> SidewalkStance:
	var band := street.sidewalk_px()
	return SidewalkStance.new(middle, row.body().half_across_its_street(street.runs_up()),
			street.sidewalk_middle_px(offset) - band * 0.5, street, (street.px_of(offset) + street.px_of(offset + 1)) * 0.5,
			row.body().is_a_vehicle() and not street.runs_up())

## **Every way a body of `row` may stand on a sidewalk of its streets**: on both directions of street and both sidewalks,
## from each tile across them the row may be placed on.
static func every_one_of(row: EventDef) -> Array[SidewalkStance]:
	var found: Array[SidewalkStance] = []
	for street: StreetSection in [row.lattice().up(), row.lattice().across()]:
		for offset in _offered(row, street):
			found.append(of(row, street, offset))
	return found

## **Why a body of `row` may not stand on a sidewalk as it would**, in words, or `""` where it may: what
## `EventDef.validate()` refuses a row on as it loads, on both kinds of street and both sidewalks. A body she cannot
## walk through either says it leaves her a lane (`EventDef.leaves_a_lane()`) and leaves one she fits through, or shuts
## the sidewalk. **A person is asked less**: one stands in the middle of his sidewalk and may leave her a strip on either
## side where his noise is what shuts it (`EventDef.reaches_the_far_lane()`, the man with the leaf blower).
static func refusal_of(row: EventDef) -> String:
	if row.moves() or row.obstructs_within() <= 0.0 or row.spans_the_street():
		return ""
	var stands_as_parked := row.sidewalk_lane() == EventDef.Pavement.PARKED
	if not row.stands_on(GameEnums.TileType.SIDEWALK) and not stands_as_parked:
		return ""
	if row.is_parked_along_its_street() and not stands_as_parked:
		return "is a vehicle parked along its street and does not stand as one (`in_the_lane(Pavement.PARKED)`)"
	var shut_by_its_noise := row.body().is_somebody() and row.reaches_the_far_lane()
	for stance in every_one_of(row):
		if row.leaves_a_lane() and stance.shuts_the_sidewalk():
			return "says it leaves her a lane and leaves %.1fpx, under the %.0f she is wide" \
					% [stance.widest_free(), HER_WIDTH]
		if not row.leaves_a_lane() and not stance.shuts_the_sidewalk() and not shut_by_its_noise:
			return "leaves %.1fpx of its sidewalk free, where she fits through %.0f, and does not say it leaves a lane" \
					% [stance.widest_free(), HER_WIDTH]
	return ""

## The sidewalk tiles across `street` a row may be placed on, by the lane it wants.
static func _offered(row: EventDef, street: StreetSection) -> Array[int]:
	match row.sidewalk_lane():
		EventDef.Pavement.PARKED, EventDef.Pavement.AT_THE_KERB:
			return street.curb_lanes()
		EventDef.Pavement.AGAINST_THE_BUILDING, EventDef.Pavement.AT_THE_FRONT:
			return [0, street.width() - 1]
	return street.sidewalk_lanes()

## Where the middle of the body is, in px from the street's low edge.
func middle_px() -> float:
	return _middle

## How much is free between the body and the low edge of its sidewalk, the one up the screen or to the left, in px; under
## zero where the body reaches past it.
func free_low() -> float:
	return _free_low

## The same toward the high edge, down the screen or to the right.
func free_high() -> float:
	return _free_high

## The wider of the two strips the body leaves, in px.
func widest_free() -> float:
	return maxf(_free_low, _free_high)

## Whether she fits past the body on neither side.
func shuts_the_sidewalk() -> bool:
	return widest_free() < HER_WIDTH

## **The lanes of its sidewalk whose line lies in a strip it leaves free that is narrower than she is**, as offsets
## across the street: lanes the crowd's walkers keep off beside it, so that they turn round where she has to. A lane
## whose line the body covers is not among them, since that is the body's own ground (`GroundShape.tiles_under()`).
## On a street running across, a parked vehicle's solid body takes all that is up the screen of it (`hidden_behind()`), and
## the lane in that strip is shut: the one along the houses on the upper sidewalk, the one at the curb on the lower. A body
## that leaves a lane she fits through (`EventDef.leaves_a_lane()`) shuts none.
func lanes_she_cannot_pass() -> Array[int]:
	return _lanes_shut

## **How far up the screen its solid body reaches past its footprint**: on a street running across, all a parked vehicle
## leaves behind it, to the wall on the upper sidewalk and to the curb on the lower one, since its drawn body hides that
## strip and nobody is to squeeze through where nothing shows a way. 0 for every other body.
func hidden_behind() -> float:
	return _hidden_behind

## How far the body stands from the middle of the tile it was placed on, in px.
func moved_px() -> float:
	return _moved
