class_name CarLook
extends AgentLook
## A car's picture: five authored views of three layers, a body tinted per car, and its bob over
## wheels that roll. Its caret is the agent's (`CrowdAgent._draw_mark()`), and the redraw key carries
## the live heading as well as the sector, because the anchor and the shadow read it.

## Which authored view each of `EightDirection`'s eight sectors draws — identical to the walker's
## table, since the crowd car shares the same five projections and the same west-mirror convention
## (`docs/evidence/svg-vehicles-2026-09-10/facings.csv`, the `car` rows).
const VIEW_BY_SECTOR: Array[String] = [
	"side", "front_diagonal", "front", "front_diagonal", "side",
	"back_diagonal", "back", "back_diagonal",
]

## The five authored views, keyed by name the way the walker's tables are. Three layers per view on
## one canvas and one anchor: the body, tinted per car; the trim, glass and lamps, untinted above it;
## and the wheels, untinted above both, which stay on the ground while the body and trim ride
## `bob()`. Front and back are 30x46, side is 52x30, the diagonals are 52x42. The wheels are named
## here as they start; `RollingWheels.picture()` names the picture they have rolled on to.
const BODY_BY_VIEW := {
	"front": "illustrated/crowd-car/car_front_body",
	"back": "illustrated/crowd-car/car_back_body",
	"side": "illustrated/crowd-car/car_side_body",
	"front_diagonal": "illustrated/crowd-car/car_front_diagonal_body",
	"back_diagonal": "illustrated/crowd-car/car_back_diagonal_body",
}

const TRIM_BY_VIEW := {
	"front": "illustrated/crowd-car/car_front_trim",
	"back": "illustrated/crowd-car/car_back_trim",
	"side": "illustrated/crowd-car/car_side_trim",
	"front_diagonal": "illustrated/crowd-car/car_front_diagonal_trim",
	"back_diagonal": "illustrated/crowd-car/car_back_diagonal_trim",
}

## A taxi's body and trim, in the same five views and on the same canvases but for the side, which is two rows taller
## for the sign over the roof's far edge: the body in white for the yellow to tint, and over it everything else on the
## car, the sign, the rails, the mirrors, the glass and the lamps. A taxi draws the same wheels as every car
## (`WHEELS_BY_VIEW`) and casts the same long shadow.
const TAXI_BODY_BY_VIEW := {
	"front": "illustrated/crowd-taxi/taxi_front_body",
	"back": "illustrated/crowd-taxi/taxi_back_body",
	"side": "illustrated/crowd-taxi/taxi_side_body",
	"front_diagonal": "illustrated/crowd-taxi/taxi_front_diagonal_body",
	"back_diagonal": "illustrated/crowd-taxi/taxi_back_diagonal_body",
}

const TAXI_TRIM_BY_VIEW := {
	"front": "illustrated/crowd-taxi/taxi_front_trim",
	"back": "illustrated/crowd-taxi/taxi_back_trim",
	"side": "illustrated/crowd-taxi/taxi_side_trim",
	"front_diagonal": "illustrated/crowd-taxi/taxi_front_diagonal_trim",
	"back_diagonal": "illustrated/crowd-taxi/taxi_back_diagonal_trim",
}

const WHEELS_BY_VIEW := {
	"front": "illustrated/crowd-car/car_front_wheels",
	"back": "illustrated/crowd-car/car_back_wheels",
	"side": "illustrated/crowd-car/car_side_wheels",
	"front_diagonal": "illustrated/crowd-car/car_front_diagonal_wheels",
	"back_diagonal": "illustrated/crowd-car/car_back_diagonal_wheels",
}

## How many of the cars the traffic brings in are taxis, one in so many: the share of `dress()`'s rolls that come out
## a taxi. A taxi is a car in everything but its picture and its paint, so this number moves nothing of how the street
## is driven, and nothing but what she sees.
const TAXI_ONE_IN := 10

## The same hold as `WalkerLook.IDLE_SPEED`. `velocity()` is `heading()` — unit length, cardinal in a
## lane or the tangent of an arc mid-turn — times the actual speed, so a car braked to a stop reads
## as a zero heading rather than whatever axis it last pointed along. Well under
## `Tuning.CAR_STRIKE_MIN_SPEED` (20px/s, the floor below which a car cannot strike anybody) and far
## under `Tuning.CAR_SPEED.x` (130px/s), so only a car actually stopped (a light, a gate, a
## give-way) reads as idle.
const IDLE_SPEED := 5.0

## How finely the redraw key reads a car's live heading: each component of the unit vector to the
## nearest hundred-and-twenty-eighth. That is at most 1/256 of error per component, so the anchor it
## decides — `26·|heading.y| + 14·|heading.x|`, whose steepest term is the 26 — is held back by at
## most `(26 + 14) / 256`, about a sixth of a world pixel, and the long shadow, which lies on the same
## line (`cast_on()`), by as much. Nothing a screen can show at any zoom the game uses is frozen waiting for a
## step.
##
## **A car in a lane costs nothing for it.** `heading()` there is exactly `(±1, 0)` or `(0, ±1)`,
## built from `_direction` rather than integrated from a float, so the key is the same value every
## tick and no redraw is asked for. Only the seconds a car is on an arc pay.
const HEADING_STEPS := 128.0

## The speed a car's bob reaches its full height at: a car in a turn and every car cruising down a
## lane bob fully, and only a car braking below it settles.
const BOB_FULL_SPEED := Tuning.CAR_TURN_SPEED

## How much empty canvas each authored view leaves below its drawn content, in px — read off
## `facings.csv`'s alpha bounds (`docs/evidence/svg-vehicles-2026-09-10/facings.csv`, the `car`
## rows): the two diagonals draw to y40 of a 42-tall canvas and front and back to y44 of a 46-tall
## one, while the side view's content touches the bottom row. The anchor adds it back, so what lands
## on the ground line is the drawn corner rather than the empty edge above it.
const CANVAS_BOTTOM_MARGIN := {
	"front": 2.0,
	"back": 2.0,
	"side": 0.0,
	"front_diagonal": 2.0,
	"back_diagonal": 2.0,
}

## Where on the canvas of a rendered shadow (50x34) the middle of the car's ground line is, in px. The
## render writes it beside the pictures (`art/illustrated/long-shadows/shadows.json`, its car's
## `anchor`), and a new length moves it.
const GROUND_LINE_ON_THE_SHADOW := Vector2(53.0, 48.0)

## How far below the car's centre the line its picture stands on lies, from the side, on a slant and from an end
## (`RollingWheels.ground_line_at()`), as the render writes it.
const MIDDLE := Vector3(13.93, 22.67, 22.54)

## Whether this car is a taxi, decided when it is dressed and again each time the traffic brings it in.
var _taxi := false

## How much ground this car has covered, wrapped to one `RollingWheels.CYCLE`: how far its wheels have
## rolled, and the phase of the rise and fall its body rides over them. Advanced by distance actually
## covered, once per tick, the way a walker's stride is.
var _travelled := 0.0

## Takes whether this car is a taxi from `roll`, the state of the agent's own random numbers once its paint is rolled.
## **Read and never drawn from**, so that a car that comes out a taxi leaves every other draw of its seed, and every
## other car of the day, exactly where they were. The state's high bits are mixed before they are counted, since the
## low bits of a congruential generator repeat with a short period.
##
## Overrides AgentLook.dress.
func dress(roll: int) -> void:
	_taxi = posmod(hash(roll >> 16), TAXI_ONE_IN) == 0

## A car that the traffic brings in again is a taxi or not afresh, by the state of the agent's random numbers
## at that moment, read as `dress()` reads it and never drawn from.
##
## Overrides AgentLook.come_in_anew.
func come_in_anew(roll: int) -> void:
	dress(roll)

## A taxi is drawn in its yellow, whatever paint it rolled.
##
## Overrides AgentLook.paint.
func paint(rolled: Color) -> Color:
	return Palette.TAXI_PAINT if _taxi else rolled

## Adds the ground this tick covered. Called once per tick, never from the drawing, which a halo
## ring calls several times a frame.
##
## Overrides AgentLook.advance.
func advance(moving: Vector2, delta: float) -> void:
	_travelled = wrapf(_travelled + moving.length() * delta, 0.0, RollingWheels.CYCLE)

## The lift this car's body rides right now, the `bob()` `EntityHalo` asks every owner for:
## `RollingWheels.lift()` over the ground it has covered, which moves where the wheels take a step, at
## full height from `BOB_FULL_SPEED` up and fading to nothing as it slows, so a car braking to a light
## settles onto its wheels rather than freezing mid-rise, and a stopped car sits still.
## `CrowdAgent._draw()` lifts the whole drawing by it and `draw_body()` draws the wheels back down by it, which is what lets the halo's ring ride
## the same lift and trace the body where it is drawn. The shadow is the agent's own
## `GroundShadow`, which the lift never reaches.
##
## Overrides AgentLook.bob.
func bob() -> float:
	return RollingWheels.lift(_travelled, _agent.velocity().length() / BOB_FULL_SPEED)

## Overrides AgentLook.carets.
func carets() -> bool:
	return true

## What the car draws at `moving`, its `velocity()`: the sector `draw_body()` draws, the mirror, and
## the drawing its wheels and its bob owe (`RollingWheels.drawing()`): a new one once in
## `RollingWheels.STEP` px of road, and between two of them only as it settles below `BOB_FULL_SPEED`.
## One `velocity()` serves the bob and the sector.
##
## The sector is advanced from the car's velocity alone. There is no cross term
## the way a walker has one: `velocity()` is already the instantaneous line of travel, cardinal in a
## lane and the tangent of the arc mid-turn, so the sector runs through the diagonal for exactly the
## length of a turn and holds at whichever cardinal or diagonal it last pointed while the car is at
## or under `IDLE_SPEED`. A placement leaves the heading exactly on a lane axis, a sector centre 45
## degrees clear of its neighbours and twice the hold's reach, so the ordinary update replaces the
## sector drawn before with no reset.
##
## Overrides AgentLook.picture.
func picture(moving: Vector2) -> Vector3i:
	var third := RollingWheels.drawing(_travelled, moving.length() / BOB_FULL_SPEED)
	view = EightDirection.update(view, moving, IDLE_SPEED)
	return Vector3i(view, 1 if flipped() else 0, third)

## The continuous half of the redraw key: the live heading, quantised. The picture's anchor reads
## the heading rather than the quantised view, because a turn is continuous and the eight views are
## not; keyed on the view alone, a car that has turned would keep the anchor it had at the last
## sector boundary and its picture would sit south of its own body for the rest of its run.
##
## Overrides AgentLook.heading_key.
func heading_key() -> Vector2i:
	return Vector2i((_agent.heading() * HEADING_STEPS).round())

## A car's canvas is anchored south of its own position by `body_anchor()`'s reach, so both its
## overhangs are real and unequal: along a vertical lane the larger of its south reach and the
## rest of its canvas, along a horizontal one half its width. Only the cardinal views are asked,
## since a fresh entry never lands mid-turn.
##
## Overrides AgentLook.entry_clearance.
func entry_clearance(vertical: bool) -> float:
	if vertical:
		var body := AtlasTable.baked().native_size(region_of(BODY_BY_VIEW["front"]))
		var south_reach := MIDDLE.z + float(CANVAS_BOTTOM_MARGIN["front"])
		return maxf(south_reach, float(body.y) - south_reach)
	var side := AtlasTable.baked().native_size(region_of(BODY_BY_VIEW["side"]))
	return float(side.x) * 0.5

## Overrides AgentLook.palette.
func palette() -> Array:
	return Palette.CAR_PAINT

## Where a car's body texture is anchored for `Sprites.draw_standing`, which always bottom-centres a
## texture at the point it is given. Every one of the five views is a standing elevation whose
## bottom row is the car's **nearest ground contact**, so one registration rule holds for the whole
## family, stated over the heading rather than per view: the drawn content's bottom edge lands on the
## southernmost point of the car's body.
##
## That body is `Tuning.CAR_STRIKE_HALF_LENGTH` (26) by `CAR_STRIKE_HALF_WIDTH` (14), centred on the
## node and rotated onto the heading, so its southern reach is `26·|heading.y| + 14·|heading.x|` —
## 26 pointed along a vertical lane, 14 along a horizontal one, `(26 + 14)/sqrt(2)` ≈ 28.28 at
## exactly 45 degrees, and every value between while a car is on an arc.
##
## **Read off the live heading rather than off the quantised view, because a turn is continuous and
## the eight views are not.** `EightDirection` swaps the texture at a sector boundary; if the anchor
## swapped with it the body would jump the whole difference between two views' ground lines in one
## frame. The same arithmetic keeps the long shadow, the debug view's bounding box and the
## picture travelling together for the whole manoeuvre. A standing car's heading is exactly
## cardinal, so this is an exact value there. Because it is read off the heading, the redraw gate
## reads the heading too (`heading_key()`).
static func body_anchor(view_name: String, forward: Vector2) -> Vector2:
	return Vector2(0.0, ground_line(forward) + float(CANVAS_BOTTOM_MARGIN[view_name]))

## How far below the car's centre its picture meets the ground, heading along `forward`: the
## southern reach of its body, `26·|heading.y| + 14·|heading.x|` (`body_anchor()` says why that is
## the line every view stands on). Where its wheels touch the road, so where its shadow lies
## (`cast_on()`).
static func ground_line(forward: Vector2) -> float:
	return RollingWheels.ground_line_at(forward, MIDDLE)

## One oval per wheel pair (`GroundShape.paired_shadow_ovals()`), the pairs at the two ends of its
## capsule along the live heading, the nearer one on its picture's ground line (`ground_line()`), so
## they lie under its tyres and never above its roof.
##
## Overrides AgentLook.shadow_ovals.
func shadow_ovals(at: Vector2) -> Array[Rect2]:
	var forward := _agent.heading()
	return _agent.shape().paired_shadow_ovals(at, forward, ground_line(forward))

## The long shadow rendered from the car's model, of the sector `draw_body()` draws and registered as
## its picture is: the point of the shadow's canvas the car's picture stands on lies on
## `ground_line()`, so the shadow starts under the wheels and moves with the picture through a turn.
##
## Overrides AgentLook.cast_on.
func cast_on(shadow: GroundShadow) -> void:
	var drawn := picture(_agent.velocity())
	shadow.cast_picture(StringName("illustrated/long-shadows/car_%s" % GroundShadow.WAYS[drawn.x]),
			Vector2(0.0, ground_line(_agent.heading())) - GROUND_LINE_ON_THE_SHADOW)

## Draws the body, trim and wheels onto `canvas`. **Both callers have already lifted the canvas by
## `bob()`**, so what stays on the ground, a car's wheels, is drawn back down by the same amount
## here, and the body and the trim are drawn where the lift puts them. That split is the whole of
## the bob: the wheels never leave the road, the paint and the glass above them rise and fall about a
## pixel. The wheels roll on through their own pictures (`RollingWheels.picture()`).
## Reads the agent's library's `region()`, which is null with an engine error the moment
## `crowd` is not acquired; `Crowd.start_day()` acquires it before an agent exists to draw.
##
## Overrides AgentLook.draw_body.
func draw_body(canvas: CanvasItem) -> void:
	var drawn := picture(_agent.velocity())
	var flip := drawn.y == 1
	var forward := _agent.heading()
	var grounded := Vector2(0.0, -bob())
	var view_name: String = VIEW_BY_SECTOR[drawn.x]
	# The same heading the debug view's bounding box is drawn on, so the picture cannot register
	# against a car that is not there.
	var anchor := body_anchor(view_name, forward)
	var bodies := TAXI_BODY_BY_VIEW if _taxi else BODY_BY_VIEW
	var trims := TAXI_TRIM_BY_VIEW if _taxi else TRIM_BY_VIEW
	var body := _agent.picture_region(region_of(bodies[view_name]))
	var trim := _agent.picture_region(region_of(trims[view_name]))
	var wheels := _agent.picture_region(region_of(
			RollingWheels.picture(WHEELS_BY_VIEW[view_name], drawn.x, _travelled)))
	Sprites.draw_standing(canvas, body, anchor, Vector2.ZERO, flip, _agent.clothing_colour())
	Sprites.draw_standing(canvas, trim, anchor, Vector2.ZERO, flip)
	# Last: each tyre is drawn over the paint.
	Sprites.draw_standing(canvas, wheels, anchor + grounded, Vector2.ZERO, flip)
