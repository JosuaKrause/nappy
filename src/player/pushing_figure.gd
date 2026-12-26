class_name PushingFigure
extends ParentFigure
## The run's parent pushing the stroller, as rendered from their models: the parent (`ParentFigure`), which picture
## of the stroller the ground they have covered comes to, where the stroller stands before
## the parent, and which of the two is nearer the viewer. Walking, the two are drawn off their ground together.
##
## **Their run is not planted**, so a standing foot strays about 11 px going sideways in it: it has 8 pictures, and
## drawing the parent and the stroller on each one's own ground would move the two in steps of 9.5 px.
##
## The stroller in these pictures is one solid thing that turns with the parent, both hands where its
## bar is in every one of them: going south the bar is left out and they rest on the hood. The hands
## and the bar meet only where the two pictures show the same way and the stroller stands at that way's
## own place, so the way they are drawn, and never the angle the parent is turning through, is what
## every answer here is asked by.

## The pictures of the run, evenly spaced over its two steps (`Stride`), and the ground one cycle of it covers, in
## px: the ground the run is posed for, 2.97 cycles a second at `Tuning.RUN_SPEED`.
const RUN_PICTURES := 8
const RUN_CYCLE := 76.364

## How far below the ground point each figure's pictures end, in px. The ground is in the middle of
## every picture across.
const PARENT_BELOW_THE_GROUND := 6.0
const STROLLER_BELOW_THE_GROUND := 7.0

## Where the ground under the middle of the stroller is from the parent's, in px, for each of
## `SixteenDirection`'s sectors, as rendered: 27px ahead as the camera of the pictures sees it, and 2px
## up the screen. The camera looks down a little, so wheels on the parent's own line would end under
## the shoes; 2px up, the near ones and the shoes end on one height from the side, as the player asked
## (PLAYTEST-65).
const STROLLER_PLACES: Array[Vector2] = [
	Vector2(27.0, -2.0), Vector2(25.0, 3.0), Vector2(19.0, 6.0), Vector2(10.0, 9.0),
	Vector2(0.0, 10.0), Vector2(-10.0, 9.0), Vector2(-19.0, 6.0), Vector2(-25.0, 3.0),
	Vector2(-27.0, -2.0), Vector2(-25.0, -6.0), Vector2(-19.0, -10.0), Vector2(-10.0, -12.0),
	Vector2(0.0, -13.0), Vector2(10.0, -12.0), Vector2(19.0, -10.0), Vector2(25.0, -6.0),
]

## The sectors the stroller is seen in from the front or from behind, where nothing of a wheel's inside shows and one
## picture is all there is. In the ways beside them the spokes show, and they roll.
const SEEN_FROM_AN_END: Array[int] = [4, 12]

## The ground the stroller has rolled over, in px, wrapped where its wheels start over
## (`RollingWheels.CYCLE`).
var _rolled := 0.0

func _init(father: bool) -> void:
	super(father, "father" if father else "mother", PARENT_BELOW_THE_GROUND, Stride.new(RUN_PICTURES, RUN_CYCLE), false)

## Overrides ParentFigure.way_facing.
func way_facing(heading: Vector2) -> int:
	return SixteenDirection.nearest(heading)

## Overrides ParentFigure.way_after.
func way_after(current: int, heading: Vector2) -> int:
	return SixteenDirection.update(current, heading)

## Overrides ParentFigure.way_name.
func way_name(way: int) -> String:
	return SixteenDirection.WAYS[way]

## Puts the parent at the start of a step, and the wheels with them.
## Overrides ParentFigure.restart.
func restart() -> void:
	super()
	_rolled = 0.0

## Moves the parent on, and rolls the stroller over the same ground.
## Overrides ParentFigure.cover.
func cover(moved: Vector2, went: Vector2, runs: bool, travel: UnshortenedGround) -> void:
	super(moved, went, runs, travel)
	_rolled = fposmod(_rolled + travel.length(moved), RollingWheels.CYCLE)

## Where the middle of the lower edge of the stroller's picture stands from where the parent is, facing `sector` at
## `speed`, in px.
func stroller_foot(sector: int, speed: float, runs: bool) -> Vector2:
	return off_their_ground(speed, runs) + stroller_place(sector) + Vector2(0.0, STROLLER_BELOW_THE_GROUND)

## The region of the stroller facing `sector`, its wheels rolled on by the ground covered as the
## crowd's cars' are (`RollingWheels`): by a third of the way from one spoke to the next in
## `RollingWheels.STEP` px, and not by the road they truly cover, which at a run would take them on by
## more than half a spoke in a tick and read as flicker or as rolling backward. The stroller is drawn
## once a tick and a run covers less than one step in it, so no picture is skipped.
func stroller_picture(sector: int) -> String:
	var region := stroller_region(sector)
	return region if sector in SEEN_FROM_AN_END else RollingWheels.rolled(region, _rolled)

## The region of the stroller facing `sector` with its wheels as they start.
static func stroller_region(sector: int) -> String:
	return "illustrated/stroller/%s" % SixteenDirection.WAYS[sector]

## Where the stroller stands before a parent drawn facing `sector`.
static func stroller_place(sector: int) -> Vector2:
	return STROLLER_PLACES[sector]

## Whether the stroller is the farther of the two from the viewer, and so drawn first: going up the
## screen, where it stands higher on it than from the side. Every other way it is drawn over the
## parent, and its pictures leave a gap where each hand is before it.
static func is_stroller_farther(sector: int) -> bool:
	return STROLLER_PLACES[sector].y < STROLLER_PLACES[0].y
