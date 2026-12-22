class_name WalkerFigure
extends RefCounted
## One of the city's ordinary people as they are drawn: the pictures rendered from the modelled
## pedestrian, the walk this person keeps, and how far into it the ground they covered has brought
## them. The crowd's walkers (`WalkerLook`) and the people walking out of a closed park
## (`ParkLeaver`) are each drawn by one, so they are the same people.
##
## **The stride is ground, never time**: whoever moves the person hands the pixels covered to
## `cover()`, so a slow walker steps slowly and one held still does not step at all.

## The two walks there are pictures of, by the word their files carry: one posed by hand and one
## fitted from a motion library. A person keeps one for as long as they wear one coat (`take_walk()`).
const WALKS: Array[String] = ["by_hand", "library"]
## The pictures of one walk, evenly spaced over its two steps, so over `CYCLE`.
const FRAMES := 8
## The frame of somebody standing still, both feet down: one picture a view, the same for both walks,
## since nothing of a walk shows in it.
const STANDING := FRAMES

## The ground one walking cycle, two steps, covers, in px: the same whichever way the person is
## headed, so the cadence goes with the speed alone, 0.9 to 1.4 cycles a second over
## `Tuning.PEDESTRIAN_SPEED` (46 to 74 px/s), and 1.7 at `Tuning.WALK_SPEED`, a cadence the player
## picked by eye (2026-12-13: "1.7 (b) looks good"). It is more ground than the models' legs cover (the
## mother's own cycle is `PushingFigure.MOTHERS_WALK_CYCLE`, 47px), so the foot on the ground slides.
const CYCLE := 54.0

## Which view each of `EightDirection`'s eight sectors draws. Sectors 3 (SW), 4 (W) and 5 (NW) mirror
## their partner (`EightDirection.is_mirrored()`).
const VIEW_BY_SECTOR: Array[String] = [
	"side", "front_diagonal", "front", "front_diagonal", "side",
	"back_diagonal", "back", "back_diagonal",
]

## How far below the person's ground point the canvas ends, in px. A walking foot lands south of the
## point the body stands on, so every picture is 26x42 with that point at (13, 35), seven rows up.
const BELOW_THE_GROUND_POINT := 7.0

## Where on the canvas of a rendered shadow (38x31) the person's ground point is, in px: most of the
## canvas is west and south of it. The render writes it beside the pictures
## (`art/illustrated/long-shadows/shadows.json`, its walker's `anchor`), and a new length moves it.
const GROUND_POINT_ON_THE_SHADOW := Vector2(26.0, 7.0)

## The two walks as pictures, the same for both.
var _stride := Stride.new(FRAMES, CYCLE)
var _walk := 0
## The ground covered since the walk began, wrapped to one `CYCLE`.
var _ground := 0.0

## Has this person walk one of the two walks, picked by `roll`, any whole number: evenly split
## between them, and the same walk for the same number.
func take_walk(roll: int) -> void:
	_walk = posmod(hash(roll), WALKS.size())

## Puts the person at the start of their walk.
func restart() -> void:
	_ground = 0.0

## Walks the person on by `ground` px.
func cover(ground: float) -> void:
	_ground = fposmod(_ground + ground, CYCLE)

## The frame of the walk the ground covered has come to, 0 to `FRAMES - 1`. Each shows from half a
## frame before its own place in the cycle to half a frame after it.
func walking_frame() -> int:
	return _stride.picture_after(_ground)

## Draws the person onto `canvas` with their ground point at its origin, facing `sector` at `frame`, a
## `walking_frame()` or `STANDING`: the body, authored in white and gray, tinted in their `coat`, and
## over it the trim (the head, the hands, the legs and the shoes) in colors of its own. `picture_of`
## answers a region name with its picture (`AtlasLibrary.region()`). One view, one walk and one frame
## name both, so the coat and the legs are never of two instants.
func draw_on(canvas: CanvasItem, picture_of: Callable, sector: int, frame: int,
		coat: Color) -> void:
	var at := Vector2(0.0, BELOW_THE_GROUND_POINT)
	var flip := EightDirection.is_mirrored(sector)
	var body: AtlasTexture = picture_of.call(_region("body", sector, frame))
	var trim: AtlasTexture = picture_of.call(_region("trim", sector, frame))
	Sprites.draw_standing(canvas, body, at, Vector2.ZERO, flip, coat)
	Sprites.draw_standing(canvas, trim, at, Vector2.ZERO, flip)

## Casts onto `shadow` the long shadow of the person `draw_on()` draws at the same `sector` and `frame`,
## rendered from the same model in the same pose, starting at their feet. Unlike the person, a west
## view's is no mirrored east view (`GroundShadow`).
func cast_on(shadow: GroundShadow, sector: int, frame: int) -> void:
	shadow.cast_picture(StringName("illustrated/long-shadows/walker_%s_%s"
			% [GroundShadow.WAYS[sector], _pose(frame)]), -GROUND_POINT_ON_THE_SHADOW)

## The region name of this person's `layer`, "body" or "trim".
func _region(layer: String, sector: int, frame: int) -> StringName:
	return StringName("illustrated/crowd-walkers/walker_%s_%s_%s"
			% [VIEW_BY_SECTOR[sector], layer, _pose(frame)])

## The word of the pose at `frame` in the name of every picture of it: this person's walk and the
## frame, or the standing one, which both walks share.
func _pose(frame: int) -> String:
	return "stand" if frame == STANDING else "%s_%d" % [WALKS[_walk], frame]
