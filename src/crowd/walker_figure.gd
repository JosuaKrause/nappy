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
## The first of the frames of somebody standing still, both feet down, and the one a walk stops in: the
## weight on both legs, the chest up and the head ahead. They are the same for both walks, since nothing
## of a walk shows in them.
const STANDING := FRAMES

## The word a picture carries for where the weight is, for the breath and for the head, by
## `StandingMotion.Weight`, by whether the breath is let out and by `StandingMotion.Look`.
const _WEIGHTS: Array[String] = ["stand", "stand_on_left", "stand_on_right"]
const _BREATHS: Array[String] = ["", "_out"]
const _LOOKS: Array[String] = ["", "_looks_left", "_looks_right"]
## The view in which the weight on one leg does not show, since the hips go away from the viewer.
const _NO_WEIGHT_SHOWS := "side"

## The frames there are of one person: their walk's and those of standing still.
const ALL_FRAMES := FRAMES + 18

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
## The ground covered since the walk began, wrapped to one `CYCLE`, and the last tick's share of it.
var _ground := 0.0
var _covered := 0.0
## The ground covered in the frame that is drawn, wrapped the same: at the last tick, or between it and the
## one before.
var _shown := 0.0

## Has this person walk one of the two walks, picked by `roll`, any whole number: evenly split
## between them, and the same walk for the same number.
func take_walk(roll: int) -> void:
	_walk = posmod(hash(roll), WALKS.size())

## Puts the person at the start of their walk.
func restart() -> void:
	_ground = 0.0
	_covered = 0.0
	_shown = 0.0

## Walks the person on by `ground` px, the way they face, in one tick; under nothing, they step back by it.
func cover(ground: float) -> void:
	_covered = ground
	_ground = fposmod(_ground + ground, CYCLE)
	_shown = _ground

## Shows the walk as it is `into_the_tick`, 0 to 1, from the last tick but one to the last, which is where
## the engine draws a body it interpolates.
func show_between_ticks(into_the_tick: float) -> void:
	_shown = fposmod(_ground - _covered * (1.0 - into_the_tick), CYCLE)

## The frame of the walk the ground covered has come to, 0 to `FRAMES - 1`. Each shows from half a
## frame before its own place in the cycle to half a frame after it.
func walking_frame() -> int:
	return _stride.picture_after(_shown)

## The frame of somebody standing still with their weight and their head so, and the breath let out or not.
static func standing_frame(weight: StandingMotion.Weight, breathes_out: bool,
		look: StandingMotion.Look) -> int:
	return STANDING + (weight * _BREATHS.size() + int(breathes_out)) * _LOOKS.size() + look

## How far from where they are the person is drawn facing `sector` at `frame`, in px: walking, to the ground
## the frame shown belongs on, along the way they face and never further than half a frame's ground, and
## standing nothing.
func off_their_ground(sector: int, frame: int) -> Vector2:
	if frame >= STANDING:
		return Vector2.ZERO
	return EightDirection.way(sector) * _stride.to_its_picture(_shown / CYCLE) * CYCLE

## Draws the person onto `canvas` with their ground point `off_their_ground()` from its origin, facing
## `sector` at `frame`, a `walking_frame()` or a `standing_frame()`: the body, authored in white and gray, tinted in
## their `coat`, and over it the trim (the head, the hands, the legs and the shoes) in colors of its own.
## `picture_of` answers a region name with its picture (`AtlasLibrary.region()`). One view, one walk and
## one frame name both, so the coat and the legs are never of two instants. The head is on the trim, and
## one coat serves the head wherever it looks.
func draw_on(canvas: CanvasItem, picture_of: Callable, sector: int, frame: int,
		coat: Color) -> void:
	var at := off_their_ground(sector, frame) + Vector2(0.0, BELOW_THE_GROUND_POINT)
	var flip := EightDirection.is_mirrored(sector)
	var pose := _pose(sector, frame)
	var body: AtlasTexture = picture_of.call(_bodies[pose])
	var trim: AtlasTexture = picture_of.call(_trims[pose])
	Sprites.draw_standing(canvas, body, at, Vector2.ZERO, flip, coat)
	Sprites.draw_standing(canvas, trim, at, Vector2.ZERO, flip)

## Casts onto `shadow` the long shadow of the person `draw_on()` draws at the same `sector` and `frame`,
## rendered from the same model in the same pose, starting at their feet; whoever stands casts one shadow
## whatever they do, since a pixel of the chest does not show in it. Unlike the person, a west
## view's is no mirrored east view (`GroundShadow`).
func cast_on(shadow: GroundShadow, sector: int, frame: int) -> void:
	shadow.cast_picture(_shadows[_pose(sector, frame)],
			off_their_ground(sector, frame) - GROUND_POINT_ON_THE_SHADOW)

## Where in the tables of names the pose facing `sector` at `frame` of this person's walk is.
func _pose(sector: int, frame: int) -> int:
	return (sector * WALKS.size() + _walk) * ALL_FRAMES + frame

## The region names of every pose's body, trim and shadow, by `_pose()`. Worked out once, since each is
## asked for in every drawn frame of everybody who walks on the screen.
static var _bodies := _names("illustrated/crowd-walkers/walker_%s_body_%s", VIEW_BY_SECTOR, true, false)
static var _trims := _names("illustrated/crowd-walkers/walker_%s_trim_%s", VIEW_BY_SECTOR, true, true)
static var _shadows := _names("illustrated/long-shadows/walker_%s_%s", GroundShadow.WAYS, false, false)

## The names `path` makes of the word in `ways` of each sector and the word of each pose: a walk and the
## frame, or a standing one, which both walks share, told apart by the chest and the weight if `moves` and
## by the head if `looks`. **A mirrored view is the walk a step on**: the mirror
## swaps the legs, so half a cycle later it has the same leg forward that the person has, and somebody who
## turns toward the west keeps their step.
static func _names(path: String, ways: Array[String], moves: bool, looks: bool) -> Array[StringName]:
	var made: Array[StringName] = []
	for sector in ways.size():
		var a_step_on := FRAMES >> 1 if EightDirection.is_mirrored(sector) else 0
		for walk in WALKS:
			for frame in FRAMES:
				made.append(StringName(path % [ways[sector], "%s_%d" % [walk, (frame + a_step_on) % FRAMES]]))
			for weight in _WEIGHTS:
				var shown := weight if moves and ways[sector] != _NO_WEIGHT_SHOWS else _WEIGHTS[0]
				for breath in _BREATHS:
					for look in _LOOKS:
						made.append(StringName(path % [ways[sector],
								shown + (breath if moves else "") + (look if looks else "")]))
	return made
