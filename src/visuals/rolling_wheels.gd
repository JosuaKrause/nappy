class_name RollingWheels
extends RefCounted
## How the wheels with spokes roll under a vehicle rendered from a model, and when that vehicle is
## drawn again: the same for the crowd's cars and for any vehicle that takes these wheels.
##
## *(2026-12-14, the player: "if you draw the spokes they need to be turning".)* A wheel has
## `PICTURES` pictures, each rolled on by a third of the way from one of its spokes to the next,
## and takes the next one once in `STEP` pixels of road. **The eye joins a spoke to the nearest one in
## the next picture, which is a third ahead and never two thirds behind, so the wheel rolls forward
## at every speed the cars drive at.** Turned by the road it truly covers, the same wheel would flicker or run
## backward, since a picture is drawn again at most once a tick. The faster car steps more often, and
## one that stands covers no road and takes no step. `STEP` is more than any car covers in a tick, so
## no tick skips a step.
##
## **That holds on the screen while the game draws at least as many frames a second as it has ticks**
## (`Engine.physics_ticks_per_second`). A slower game draws two ticks or more in one frame, and a car
## that covers more than `STEP` in that time can take two steps at once. Two steps on look like one
## back, so a fast car's wheels then flicker or seem to roll backward for a moment.
##
## **The body's bob is read on the same steps** (`lift()`), so one drawing serves both and a vehicle
## is drawn again at even stretches of road. Read by its own height instead, the bob asks for three
## drawings close together and then a long wait, on which the wheels would limp.
##
## Kept stateless and static, like `WheelBob`: the ground covered is the caller's own state.

## How much road lies between two drawings of a vehicle that drives on, in world px: eight of them to
## one bob (`WheelBob.WAVELENGTH`).
const STEP := 8.0

## How many pictures a wheel rolls through before it looks as it did at the start.
const PICTURES := 3

## How much road it takes until the wheels and the bob are both back where they started. A caller
## that wraps the ground it has covered wraps it to this, or the wheels jump where it starts over.
const CYCLE := WheelBob.WAVELENGTH * PICTURES

## How finely `drawing()` reads the height of a bob that is settling, in steps to a world pixel: a
## quarter of a pixel, half a screen pixel at the camera's zoom.
const SETTLING_STEPS_PER_PX := 4.0

## The sectors (`EightDirection`) a vehicle is seen in from the front or from behind, where nothing
## of a wheel's inside shows: those views have one picture of the wheels and not `PICTURES`.
const SEEN_FROM_AN_END: Array[int] = [2, 6]

## **How far below the ground under a vehicle's middle the line its picture stands on lies**, heading along `forward`:
## `middle` is that seen from the side, on a slant of 45 degrees and from an end, and between two of them it goes evenly,
## so a car in a turn does not jump where its picture changes.
static func ground_line_at(forward: Vector2, middle: Vector3) -> float:
	var steepness := atan2(absf(forward.y), absf(forward.x)) / (PI * 0.25)
	return lerpf(middle.x, middle.y, steepness) if steepness < 1.0 else lerpf(middle.y, middle.z, steepness - 1.0)

## Which stretch of road, of `STEP` each, a vehicle that has covered `travelled` px is on.
static func _stretch(travelled: float) -> int:
	return floori(travelled / STEP)

## The name of the wheels' picture for a vehicle that has covered `travelled` px and is seen in
## `sector`: `name` as the wheels start, `name` with `_1` or `_2` behind it once they have rolled on.
static func picture(name: String, sector: int, travelled: float) -> String:
	var rolled_on := posmod(_stretch(travelled), PICTURES)
	return name if rolled_on == 0 or sector in SEEN_FROM_AN_END else "%s_%d" % [name, rolled_on]

## The body's vertical offset, `WheelBob.lift()` where the stretch of road under it began, so it
## changes only where the wheels take a step, or as `amplitude` does.
static func lift(travelled: float, amplitude: float = 1.0) -> float:
	return WheelBob.lift(_stretch(travelled) * STEP, amplitude)

## The drawing a vehicle owes, for a redraw key: a number that changes when its wheels take a step
## and, between two steps, when a bob whose `amplitude` grows or fades has moved by a quarter of a
## pixel. At a steady `amplitude` the second never happens, so a vehicle that drives on is drawn
## once in `STEP` px, and one that stands is not drawn at all.
static func drawing(travelled: float, amplitude: float = 1.0) -> int:
	var heights := roundi(WheelBob.HEIGHT * SETTLING_STEPS_PER_PX) + 1
	var risen := roundi(-lift(travelled, amplitude) * SETTLING_STEPS_PER_PX)
	return posmod(_stretch(travelled), roundi(CYCLE / STEP)) * heights + risen
