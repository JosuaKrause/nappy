class_name OpeningShot
extends Node
## Day 1's opening shot, an experiment the player tries before it is kept (`docs/MECHANICS.md`,
## "The opening shot"): the camera cuts to the tutorial park, rests there, follows the tutorial route
## back at a steady pace to her door, her door opens, she steps out, and the door shuts behind her
## as she walks on *(inbox #2081 in dappled-otter: "the door should open, then the player should
## spawn, and the door should close again")*; a tap or a key skips to her stepping out.
## `finished` says when play may begin, `closed` when the door has shut and the shot has nothing
## left to do. Flow layer: it moves a camera, stands a focus for the crowd and swings her door, and
## knows nothing of who runs it.
##
## **Her own camera is not moved, and the shot ends on what it shows.** The shot's camera is a plain
## `Camera2D` of its own, made current over hers (hers sits on her, dormant), and freed as she steps
## out, which hands the view back to hers, the way `LossHold` does. It copies hers for the zoom, the
## turn and the limits, so the phone's rotated presentation reads the same through it, and its way
## ends on her camera's own screen centre as it stands when the shot begins, her look-ahead and the
## limits already applied: the shot's last frame is the first frame hers draws, to the pixel
## *(inbox #2078 in dappled-otter: "the camera pan doesn't end exactly on the player. there is a jump
## when the player spawns.")*. Whoever hands it her camera settles that camera's look-ahead first
## (`Stroller.settle_the_view()`), so hers does not slide off that place once she is shown.
##
## **The door is the shot's last part.** When the camera arrives, her door opens
## (`City.HomeDoor.swing_open()`) and the view holds on it, she still hidden, for
## `DOOR_OPEN_SECONDS`; then the view is handed back and `finished` lets her step out, and
## `DOOR_CLOSE_SECONDS` later the door shuts (`swing_shut()`) while she is already walking, so the
## door delays no play beyond its open beat. A skip opens the door and hands the view back in the
## same frame, her camera taking it as it stands, and the door still shuts behind her: she has to
## come out of somewhere. **The hand-back is one moment, `_hand_back()`**, so anything that is to
## wrap it, a fade for one, wraps that call and nothing else.
##
## **The crowd's box goes with the camera** (`focus()`, a `CameraFocus`): for the shot's length the
## crowd simulates the streets in the picture, so the cars drive the pan as they do under the title.
## The cars that could still reach the picture the shot ends on are held
## (`_car_patch()`, `Crowd.hold_new_cars_in()`, handed on each tick through `car_patch_changed`): the
## patch is the picture grown by what the fastest car drives in the seconds left, so a car there that
## nobody can see is parked and none stands in the picture when it comes into view, while a car in view
## is left driving, since nothing vanishes in view; and it shrinks as the hand-over nears, so the rest
## of the city's cars drive the pan.
##
## Lives under `Main` and keeps running while the tree is paused, as the title does. The day's clock
## does not run until `finished`: she is handed to the day as she steps out.

## The view is hers again and she steps out of the open door: play begins.
signal finished
## The door has shut behind her: the shot has nothing left to do.
signal closed

## The patch of the city the cars are kept out of has changed, as the hand-over came nearer
## (`_car_patch()`); emitted each tick of the way back, after `keep_cars_off()`.
signal car_patch_changed(patch: Rect2)

## Seconds the camera rests on the park before it starts back.
const REST_SECONDS := 1.0
## Seconds the camera takes along the whole way back, at one pace, whatever the route's length.
const TRAVEL_SECONDS := 5.0
## Seconds her door stands open with the view held on it before she steps out: long enough for the
## open door to be seen as open, short enough to read as one movement with her appearing.
const DOOR_OPEN_SECONDS := 0.5
## Seconds from her stepping out to the door shutting behind her, which play runs through.
const DOOR_CLOSE_SECONDS := 0.6

## The room kept round the ground a car can cover before the hand-over, in world pixels
## (`_car_patch()`), for its length and the tick it takes to be seen to.
const CAR_PATCH_ROOM := 64.0

## How many cars are seated on the streets of the pan's box, besides the day's own, before the shot's
## first frame (`Crowd.seat_cars_for_the_shot()`), so the pan has cars driving in view for most of
## its travel and not only now and then.
const PAN_CARS := 24

## The span of the shot, from its first frame, the seated cars are placed to be in view across
## (`suits_a_car()`): the pan, whose last second the view is on the picture itself.
const CAR_SEATING_SPAN := 5.0

## How far outside the view a car seated while the shot runs stands, so none of its picture is in it
## (`suits_a_car()`).
const CAR_UNSEEN_ROOM := 80.0

## How far inside the view's edge a seated car is to be at the time it is placed for.
const CAR_VIEW_ROOM := 60.0

## Where the shot is: on its way back, at the open door before she steps out, at the door after
## she has stepped out, or done.
enum Stage { OVER, TRAVEL, DOOR_OPEN, DOOR_CLOSING }

var _camera: Camera2D = null
var _focus: CameraFocus = null
var _door: City.HomeDoor = null
var _line: Array[Vector2] = []
## The distance along `_line` at each of its points, the first 0.
var _reached: Array[float] = []
var _elapsed := 0.0
## Seconds left of the door's stage.
var _left := 0.0
var _stage := Stage.OVER
## Whether a press ended the way back (`_unhandled_input()`) rather than its own length.
var _skipped := false
## The picture the shot ends on, whose cars are kept out (`keep_cars_off()`).
var _picture := Rect2()

func _ready() -> void:
	set_physics_process(false)
	set_process_unhandled_input(false)

## The shot's way back for `route`, in world pixels, short of its end: the park, then the junctions
## the route passes from its far end back to the one it leaves the doorstep's street at. A straight
## line between two points, so it runs down the middle of each street. `begin()` ends it on her view.
static func line_for(route: TutorialRoute) -> Array[Vector2]:
	var junctions := route.junctions()
	var park := Rect2(CityMap.block_rect(route.park_block()))
	var line: Array[Vector2] = [park.get_center() * Tuning.TILE_SIZE]
	for i in range(junctions.size() - 1, -1, -1):
		line.append(_junction_centre(junctions[i]))
	return line

## The middle of the junction's box, in world pixels.
static func _junction_centre(junction: Vector2i) -> Vector2:
	var middle := Vector2(junction * CityMap.period()) + Vector2.ONE * (Tuning.STREET_WIDTH * 0.5)
	return middle * Tuning.TILE_SIZE

## Cuts the view from `drawing`, the current camera showing her now, to the first point of `line`
## and starts the shot, whose way ends on `drawing`'s own screen centre and whose last part opens
## and shuts `door`.
func begin(drawing: Camera2D, line: Array[Vector2], door: City.HomeDoor) -> void:
	_line.clear()
	_line.append_array(line)
	_line.append(drawing.get_screen_center_position())
	_reached = [0.0]
	for i in range(1, _line.size()):
		_reached.append(_reached[i - 1] + _line[i - 1].distance_to(_line[i]))
	_door = door
	_camera = Camera2D.new()
	_camera.name = "ShotCamera"
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_camera.ignore_rotation = drawing.ignore_rotation
	_camera.rotation = drawing.global_rotation
	_camera.limit_left = drawing.limit_left
	_camera.limit_right = drawing.limit_right
	_camera.limit_top = drawing.limit_top
	_camera.limit_bottom = drawing.limit_bottom
	_camera.zoom = drawing.zoom
	_camera.position = _line[0]
	add_child(_camera)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	_focus = CameraFocus.new(_camera)
	_elapsed = 0.0
	_stage = Stage.TRAVEL
	set_physics_process(true)
	set_process_unhandled_input(true)

## The shot's camera, current from `begin()` until she steps out; null otherwise. Asked for the
## world rect it shows, so the scenery is prepared before the first frame draws.
func camera() -> Camera2D:
	return _camera

## Where the crowd's box stands for the shot's length: the camera's own view.
func focus() -> CameraFocus:
	return _focus

## Whether the shot is running: begun, and she has not stepped out yet. While it is, the window
## losing focus opens no pause over it (`Main._pause_on_focus_lost()`).
func is_running() -> bool:
	return _stage == Stage.TRAVEL or _stage == Stage.DOOR_OPEN

## Seconds left until the hand-back: the rest of the way and the door's open beat while the shot
## runs, 0 once her camera has the view. What a veil over the pan's end rises on (`OpeningVeil`).
func seconds_until_the_hand_over() -> float:
	match _stage:
		Stage.TRAVEL:
			return maxf(REST_SECONDS + TRAVEL_SECONDS - _elapsed, 0.0) + DOOR_OPEN_SECONDS
		Stage.DOOR_OPEN:
			return maxf(_left, 0.0)
		_:
			return 0.0

## Whether the view has gone back to her camera: the shot has begun and is past `finished`.
func has_handed_back() -> bool:
	return _stage == Stage.DOOR_CLOSING or (_stage == Stage.OVER and _door != null)

## Whether a press, and not the shot's own length, ended the way back.
func was_skipped() -> bool:
	return _skipped

func _physics_process(delta: float) -> void:
	if _picture.has_area() and _stage in [Stage.TRAVEL, Stage.DOOR_OPEN]:
		car_patch_changed.emit(_car_patch(_picture, seconds_until_the_hand_over()))
	match _stage:
		Stage.TRAVEL:
			_elapsed += delta
			var along := clampf((_elapsed - REST_SECONDS) / TRAVEL_SECONDS, 0.0, 1.0)
			_camera.global_position = _point_at(along * _reached[_reached.size() - 1])
			if _elapsed >= REST_SECONDS + TRAVEL_SECONDS:
				_door.swing_open()
				_stage = Stage.DOOR_OPEN
				_left = DOOR_OPEN_SECONDS
		Stage.DOOR_OPEN:
			_left -= delta
			if _left <= 0.0:
				_hand_back()
		Stage.DOOR_CLOSING:
			_left -= delta
			if _left <= 0.0:
				_door.swing_shut()
				_stage = Stage.OVER
				set_physics_process(false)
				closed.emit()

## Where the shot's camera is `seconds` into the shot: still for the rest, then along its line.
func camera_point_at(seconds: float) -> Vector2:
	var along := clampf((seconds - REST_SECONDS) / TRAVEL_SECONDS, 0.0, 1.0)
	return _point_at(along * _reached[_reached.size() - 1])

## **Whether a car at `at` driving `velocity` is one to seat on the pan** (`Crowd.seat_cars_for_the_shot()`):
## going straight on, it is in view (`CAR_VIEW_ROOM` inside the edge) `lead` seconds from now (and, with
## `unseen`, not in view now), its road does not lead to `picture`, the picture the shot ends on, in
## the time left, and the patch (`_car_patch()`) never parks it before the view has it. So the cars seated are in view one after
## another across the pan, and none of them drives into the home block's picture.
func suits_a_car(at: Vector2, velocity: Vector2, lead: float, picture: Rect2, unseen: bool) -> bool:
	var now := _elapsed
	var seconds := now + lead
	# A car seated while the shot runs is not on the screen, nor its picture.
	if unseen and _view_at(now).grow(CAR_UNSEEN_ROOM).has_point(at):
		return false
	if not _view_at(seconds).grow(-CAR_VIEW_ROOM).has_point(at + velocity * lead):
		return false
	var end := REST_SECONDS + TRAVEL_SECONDS + DOOR_OPEN_SECONDS
	# Its road does not lead to the picture within the time left, whatever it waits at on the way: the
	# ground it can cover at the fastest a car goes (`Tuning.CAR_SPEED`) does not meet the picture.
	var ahead := velocity.normalized() * Tuning.CAR_SPEED.y * (end - now)
	if picture.grow(CAR_VIEW_ROOM).intersects(Rect2(at.min(at + ahead), (ahead).abs()).grow(1.0)):
		return false
	# And it is not one the patch would park before the view reaches it.
	var t := now
	while t <= seconds:
		var then := at + velocity * (t - now)
		if then.distance_to(camera_point_at(t)) > Tuning.OUT_OF_SIGHT \
				and _car_patch(picture, end - t).has_point(then):
			return false
		t += 0.25
	return true

## Where the shot's camera is `lead` seconds from now.
func camera_point_in(lead: float) -> Vector2:
	return camera_point_at(_elapsed + lead)

func _view_at(seconds: float) -> Rect2:
	return Rect2(camera_point_at(seconds) - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)

## Keeps the cars that could still reach `picture`, the view the shot ends on, out of it: from here each
## tick of the way back says the patch to hold (`car_patch_changed`).
func keep_cars_off(picture: Rect2) -> void:
	_picture = picture
	car_patch_changed.emit(_car_patch(picture, seconds_until_the_hand_over()))

## **The patch of the city the opening shot keeps its cars out of**: `picture`, the view the shot ends
## on, grown by the farthest the fastest car drives (`Tuning.CAR_SPEED`) in `seconds_to_go` and
## `CAR_PATCH_ROOM`. A car outside it cannot be in the picture by the hand-over, and one inside it
## that nobody can see is parked (`Crowd.hold_new_cars_in()`).
static func _car_patch(picture: Rect2, seconds_to_go: float) -> Rect2:
	return picture.grow(Tuning.CAR_SPEED.y * maxf(seconds_to_go, 0.0) + CAR_PATCH_ROOM)

## The point `distance` px along the line, the last point past its end.
func _point_at(distance: float) -> Vector2:
	for i in range(1, _line.size()):
		if distance <= _reached[i]:
			var length := _reached[i] - _reached[i - 1]
			if length <= 0.0:
				return _line[i]
			return _line[i - 1].lerp(_line[i], (distance - _reached[i - 1]) / length)
	return _line[_line.size() - 1]

## A tap or a key skips to her stepping out: the door opens, if the camera has not reached it yet,
## and the view is handed back at once; the press is not passed on to what is under it. The press
## that dismissed the title is not its skip: the title starts the run two frames after the press and
## a key's own press is held (an echo) or handled by then.
func _unhandled_input(event: InputEvent) -> void:
	if not is_running() or event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch \
			or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		_skipped = true
		if _stage == Stage.TRAVEL:
			_door.swing_open()
		_hand_back()

## **The hand-back**: the view goes back to her camera and she steps out of the open door, and the
## door's last stage starts.
func _hand_back() -> void:
	set_process_unhandled_input(false)
	# The focus reads the camera once more, so it keeps where the view ended, and freeing the current
	# camera hands the view back to hers.
	_focus.where()
	_camera.free()
	_camera = null
	_stage = Stage.DOOR_CLOSING
	_left = DOOR_CLOSE_SECONDS
	finished.emit()
