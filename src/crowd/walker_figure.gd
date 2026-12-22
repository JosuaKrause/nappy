class_name WalkerFigure
extends RefCounted
## One of the city's ordinary people as they are drawn: the pictures rendered from the modelled
## pedestrian, the walk this person keeps, and how far into it the ground they covered has brought
## them. The crowd's walkers (`WalkerLook`) and the people walking out of a closed park
## (`ParkLeaver`) are each drawn by one, so they are the same people.
##
## **The stride is ground, never time**: whoever moves the person hands the ground covered to
## `cover()`, so a slow walker steps slowly and one held still does not step at all.
##
## **They are drawn where the picture that shows belongs** (`off_their_ground()`), so that a foot going
## sideways stays where it was put down until it lifts: *"with the speed of people walking and the player
## walking I don't think we need to have any sliding at all"* (inbox #2499). The engine draws them between
## two ticks, and more than one picture goes by in a tick, so whoever draws them picks the picture for the
## moment that is drawn (`show_between_ticks()`). Up and down the screen the camera shortens a step and the
## foot slides a little (*"with vertical movement the planting requirements are less strict"*, inbox #2515).

## The two walks there are pictures of, by the word their files carry: one posed by hand and one
## fitted from a motion library. A person keeps one for as long as they wear one coat (`take_walk()`).
const WALKS: Array[String] = ["by_hand", "library"]
## The pictures of one walk, evenly spaced over its two steps, so over `CYCLE`.
const FRAMES := 32
## The frame of somebody standing still, both feet down: one picture a view, the same for both walks,
## since nothing of a walk shows in it.
const STANDING := FRAMES

## The ground one walking cycle, two steps, covers, in px: what the model's own legs cover, as the
## pictures show it from the side, so that the foot on the ground can stay there. It is the same whichever
## way the person is headed, so the cadence goes with the speed alone, 1.3 to 2.1 cycles a second over
## `Tuning.PEDESTRIAN_SPEED` (46 to 74 px/s). The pictures show 27px of it on a diagonal and 22 up or down
## the screen, and the foot slides by the difference while it stands.
const CYCLE := 34.907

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
## The ground covered since the walk began, wrapped to one `CYCLE`, and the last tick's share of it, with
## the way it went.
var _ground := 0.0
var _moved := Vector2.ZERO
## How far into the cycle, 0 to 1, the walk is in the frame that is drawn: at the last tick, or between
## it and the one before.
var _shown := 0.0

## Has this person walk one of the two walks, picked by `roll`, any whole number: evenly split
## between them, and the same walk for the same number.
func take_walk(roll: int) -> void:
	_walk = posmod(hash(roll), WALKS.size())

## Puts the person at the start of their walk.
func restart() -> void:
	_ground = 0.0
	_moved = Vector2.ZERO
	_shown = 0.0

## Walks the person on by `moved` px of ground in one tick.
func cover(moved: Vector2) -> void:
	_moved = moved
	_ground = fposmod(_ground + moved.length(), CYCLE)
	_shown = _ground / CYCLE

## Shows the walk as it is `into_the_tick`, 0 to 1, from the last tick but one to the last, which is where
## the engine draws a body it interpolates.
func show_between_ticks(into_the_tick: float) -> void:
	_shown = fposmod(_ground - _moved.length() * (1.0 - into_the_tick), CYCLE) / CYCLE

## The frame of the walk the ground covered has come to, 0 to `FRAMES - 1`. Each shows from half a
## frame before its own place in the cycle to half a frame after it.
func walking_frame() -> int:
	return _stride.picture_at(_shown)

## How far from where they are the person is drawn at `frame`, in px: walking, to the ground the frame
## shown belongs on, along the way they go and never further than half a frame's ground, and standing
## nothing.
func off_their_ground(frame: int) -> Vector2:
	if frame == STANDING:
		return Vector2.ZERO
	return _moved.normalized() * _stride.to_its_picture(_shown) * CYCLE

## Draws the person onto `canvas` with their ground point `off_their_ground()` from its origin, facing
## `sector` at `frame`, a `walking_frame()` or `STANDING`: the body, authored in white and gray, tinted in
## their `coat`, and over it the trim (the head, the hands, the legs and the shoes) in colors of its own. `picture_of`
## answers a region name with its picture (`AtlasLibrary.region()`). One view, one walk and one frame
## name both, so the coat and the legs are never of two instants.
func draw_on(canvas: CanvasItem, picture_of: Callable, sector: int, frame: int,
		coat: Color) -> void:
	var at := off_their_ground(frame) + Vector2(0.0, BELOW_THE_GROUND_POINT)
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
			% [GroundShadow.WAYS[sector], _pose(sector, frame)]),
			off_their_ground(frame) - GROUND_POINT_ON_THE_SHADOW)

## The region name of this person's `layer`, "body" or "trim".
func _region(layer: String, sector: int, frame: int) -> StringName:
	return StringName("illustrated/crowd-walkers/walker_%s_%s_%s"
			% [VIEW_BY_SECTOR[sector], layer, _pose(sector, frame)])

## The word of the pose at `frame` in the name of every picture of it: this person's walk and the
## frame, or the standing one, which both walks share. **A mirrored view is the walk a step on**: the
## mirror swaps the legs, so half a cycle later it has the same leg forward that the person has, and
## somebody who turns toward the west keeps their step.
func _pose(sector: int, frame: int) -> String:
	if frame == STANDING:
		return "stand"
	var drawn := frame
	if EightDirection.is_mirrored(sector):
		drawn = (frame + _stride.pictures_of_a_step()) % FRAMES
	return "%s_%d" % [WALKS[_walk], drawn]
