class_name OpeningShot
extends Node
## Day 1's opening shot (`docs/MECHANICS.md`,
## "The opening shot"): the camera cuts to the tutorial park, rests there once the picture is whole, follows the
## tutorial route back at one speed to her door, along the streets with the corners at its junctions rounded, her door opens, she steps out, and the door shuts behind her
## *(inbox #2081 in dappled-otter: "the door should open, then the player should spawn, and the door
## should close again")*; a tap or a key skips to her stepping out.
## `finished` says when play may begin and the shot has nothing left to do. Flow layer: it moves a camera, stands a focus for the crowd and swings her door, and
## knows nothing of who runs it.
##
## **Her own camera is not moved, and the shot ends on what it shows.** The shot's camera is a plain
## `Camera2D` of its own, made current over hers (hers rests, dormant, where play begins), and retired once she stands
## there (`CameraHandover`), which hands the view back to hers, the way `LossHold` does. It copies hers
## for the zoom, the turn and the limits, so the phone's rotated presentation reads the same through
## it, and its way ends on her camera's own screen centre as it stands when the shot begins, the
## limits already applied: the shot's last frame is the first frame hers draws, to the pixel
## *(inbox #2078 in dappled-otter: "the camera pan doesn't end exactly on the player. there is a jump
## when the player spawns.")*. Hers rests on the spot play begins on, below her door on the sidewalk, with no look-ahead
## (`DoorStepOut.wait_behind()`): the picture comes to rest with her door in it, and stands still from there
## while she walks out to its middle and until she takes a step of her own *(inbox #2099 in tiny-swan: "the camera
## should center that position before the player spawns"; inbox #2742: "and the camera moving a lot from it")*.
##
## **The door is the shot's last part, and it is `DoorOpening`'s, the sequence every day's door
## shares.** When the camera arrives, the door opens (`DoorOpening.begin()`) and the view holds on it,
## she still inside, while it stands open and she walks out of it; once she stands where play begins, the view is handed
## back and `finished` lets it begin, on the picture that stood before it. **A press cuts the way back short**
## (`cut_short`): the view is on her door at once, and she comes out of it as she always does; a press then,
## with the view on her door, ends the rest of it too, and play begins at once.
## **The hand-back is one moment, `_hand_back()`**, so anything that is to
## wrap it, a fade for one, wraps that call and nothing else.
##
## **The crowd's box goes with the camera** (`focus()`, a `CameraFocus`): for the shot's length the
## crowd simulates the streets in the picture, so the cars drive the pan as they do under the title.
## The cars that could still reach the picture the shot ends on are held
## (`_car_patch()`, `Crowd.hold_new_cars_in()`, handed on each tick through `car_patch_changed`): the
## patch is the picture and all the ground the fastest car could drive to it from, by road, in the
## seconds left (`HeldGround`), so a car there that
## nobody can see is parked and none stands in the picture when it comes into view, while a car in view
## is left driving, since nothing vanishes in view; and it shrinks as the hand-over nears, so the rest
## of the city's cars drive the pan.
##
## Lives under `Main` and keeps running while the tree is paused, as the title does. The day's clock
## does not run until `finished`, when she is handed to the day.

## A press has cut the view from somewhere on the way back to her door: what that picture needs is not there yet.
signal cut_short

## The view is hers again and she stands where play begins: it does, and the shot has nothing left
## to do.
signal finished

## The patch of the city the cars are kept out of has changed, as the hand-over came nearer
## (`_car_patch()`); emitted each tick of the way back, after `keep_cars_off()`.
signal car_patch_changed(patch: HeldGround)

## Seconds the camera rests on the park once its picture is whole, before it starts back: the fade in runs
## first and is not counted (`begin()`) *(inbox #2355 in woolly-elk: "after the fade in take a brief pause
## before moving the camera")*.
const REST_SECONDS := 2.0
## How fast the camera travels back, in px a second along the way, so a longer route takes longer *(inbox
## #2493 in mossy-lark: "the travel time shouldn't be fixed -- the speed should be")*. A little over three times
## her walk, the player's pick from two speeds: what stands on the way is in the picture for about a second and a half.
const TRAVEL_SPEED := 300.0
## How wide the camera takes a corner at a junction, in px, and in how many straight pieces.
const CORNER_RADIUS := 120.0
const CORNER_STEPS := 12
## The room kept beyond the ground a car can cover before the hand-over, in world pixels
## (`_car_patch()`), for its length and the tick it takes to be seen to.
const CAR_PATCH_ROOM := 64.0

## How many cars are seated on the streets of the pan's box, besides the day's own, before the shot's
## first frame (`Crowd.seat_cars_for_the_shot()`), so the pan has cars driving in view for most of
## its travel and not only now and then; and the most it has seated at a time while others are kept coming.
const PAN_CARS := 24

## The span of the shot, from its first frame, the cars seated before it are placed to be in view across
## (`suits_a_car()`): the fade, the rest and the way's beginning, from where the crowd seats others as they are needed.
const CAR_SEATING_SPAN := 5.0

## How far outside the view a car seated while the shot runs stands, so none of its picture is in it
## (`suits_a_car()`).
const CAR_UNSEEN_ROOM := 80.0

## How far inside the view's edge a seated car is to be at the time it is placed for.
const CAR_VIEW_ROOM := 60.0

## Where the shot is: on its way back, at the open door before she steps out, or done.
enum Stage { OVER, TRAVEL, DOOR_OPEN }

var _camera: Camera2D = null
var _focus: CameraFocus = null
var _door_opening: DoorOpening = null
var _line: Array[Vector2] = []
## The distance along `_line` at each of its points, the first 0.
var _reached: Array[float] = []
var _elapsed := 0.0
## Seconds from the shot's first frame to the camera's first move: the fade in, then the rest.
var _still_seconds := REST_SECONDS
var _stage := Stage.OVER
## The picture the shot ends on, whose cars are kept out (`keep_cars_off()`).
var _picture := Rect2()

func _ready() -> void:
	set_physics_process(false)
	set_process_unhandled_input(false)

## The shot's way back for `route`, in world pixels, short of its end: the park, then the junctions
## the route passes from its far end back to the one it leaves the doorstep's street at. Every leg runs along
## one axis, down the middle of its street *(inbox #2579: "it shouldn't go diagonal")*: out of the park it
## goes straight across to the street the route comes in by, and on along that. `begin()` ends it on her view.
static func line_for(route: TutorialRoute, lattice: StreetLattice) -> Array[Vector2]:
	var junctions := route.junctions()
	var grid := lattice.grid()
	var line: Array[Vector2] = [grid.rect_of(lattice.block_rect(route.park_block())).get_center()]
	for i in range(junctions.size() - 1, -1, -1):
		line.append(grid.rect_of(lattice.box_rect(junctions[i])).get_center())
	var runs_up := line.size() < 3 or is_equal_approx(line[1].x, line[2].x)
	line.insert(1, Vector2(line[1].x, line[0].y) if runs_up else Vector2(line[0].x, line[1].y))
	return line

## `line`, whose legs run along the axes, with each corner at a junction a quarter of a circle of
## `CORNER_RADIUS`, or as wide as half its shorter leg allows, so the camera turns and does not jerk. **The last
## corner, from her street to her door, stays square** *(the player, of the camera's way: "don't smooth out the
## turn in the end. go first horizontally to the door -- then vertically")*.
static func _rounded(line: Array[Vector2]) -> Array[Vector2]:
	var rounded: Array[Vector2] = [line[0]]
	for i in range(1, line.size() - 1):
		var corner := line[i]
		var back := corner.direction_to(line[i - 1])
		var on := corner.direction_to(line[i + 1])
		var radius := minf(CORNER_RADIUS, 0.5 * minf(corner.distance_to(line[i - 1]), corner.distance_to(line[i + 1])))
		if i == line.size() - 2 or absf(back.dot(on)) > 0.5 or radius <= 0.0:
			rounded.append(corner)
			continue
		var middle := corner + (back + on) * radius
		for step in CORNER_STEPS + 1:
			var turned := PI * 0.5 * float(step) / float(CORNER_STEPS)
			rounded.append(middle - on * radius * cos(turned) - back * radius * sin(turned))
	rounded.append(line[line.size() - 1])
	return rounded

## Cuts the view from `drawing`, the current camera showing her now, to the first point of `line`
## and starts the shot, whose way ends on `drawing`'s own screen centre and whose last part is
## `door_opening`, which opens and shuts her door and walks her out (`DoorOpening.stepped_out`
## is the hand-back). `whole_in` is the seconds until the shot's picture is whole, the fade in's; the rest
## is counted from there.
func begin(drawing: Camera2D, line: Array[Vector2], door_opening: DoorOpening, whole_in := 0.0) -> void:
	# Along her own street to her door, then straight to it *(inbox #2579: "it should go up to the position
	# of the door horizontally and then move vertically from there to get to the door")*.
	var her_view := drawing.get_screen_center_position()
	var way := line.duplicate()
	# A way that is level with her door already has no corner to make.
	if not is_equal_approx(line[line.size() - 1].x, her_view.x):
		way.append(Vector2(her_view.x, line[line.size() - 1].y))
	way.append(her_view)
	_line = _rounded(way)
	_reached = [0.0]
	for i in range(1, _line.size()):
		_reached.append(_reached[i - 1] + _line[i - 1].distance_to(_line[i]))
	_door_opening = door_opening
	# Once each: the door opening outlives the shot and runs again at every later day's start.
	_door_opening.stepped_out.connect(_hand_back, CONNECT_ONE_SHOT)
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
	_still_seconds = whole_in + REST_SECONDS
	_stage = Stage.TRAVEL
	set_physics_process(true)
	set_process_unhandled_input(true)

## The shot's camera, current from `begin()` until play begins; null otherwise. Asked for the
## world rect it shows, so the scenery is prepared before the first frame draws.
func camera() -> Camera2D:
	return _camera

## Where the crowd's box stands for the shot's length: the camera's own view.
func focus() -> CameraFocus:
	return _focus

## Whether the shot is running: begun, and play has not. While it is, the window
## losing focus opens no pause over it (`Main._pause_on_focus_lost()`).
func is_running() -> bool:
	return _stage == Stage.TRAVEL or _stage == Stage.DOOR_OPEN

## Seconds from the shot's first frame until the camera has arrived at her door: the stillness, then the
## way at its speed.
func _arrives_at() -> float:
	return _still_seconds + _reached[_reached.size() - 1] / TRAVEL_SPEED

## Whether the camera stands at her door.
func has_arrived() -> bool:
	return _elapsed >= _arrives_at()

## Seconds left until the hand-back: the rest of the way and her door's whole sequence while the shot
## runs, 0 once her camera has the view. What the cars' patch shrinks on (`_car_patch()`).
func _seconds_until_the_hand_over() -> float:
	match _stage:
		Stage.TRAVEL:
			return maxf(_arrives_at() - _elapsed, 0.0) + _door_opening.takes()
		Stage.DOOR_OPEN:
			return _door_opening.seconds_until_she_steps_out()
		_:
			return 0.0

func _physics_process(delta: float) -> void:
	if _picture.has_area() and _stage in [Stage.TRAVEL, Stage.DOOR_OPEN]:
		car_patch_changed.emit(_car_patch(_picture, _seconds_until_the_hand_over()))
	match _stage:
		Stage.TRAVEL:
			_elapsed += delta
			_camera.global_position = _camera_point_at(_elapsed)
			if has_arrived():
				_open_the_door()

## Where the shot's camera is `seconds` into the shot: still for the rest, then along its line.
func _camera_point_at(seconds: float) -> Vector2:
	return _point_at(maxf(seconds - _still_seconds, 0.0) * TRAVEL_SPEED)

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
	var end := _arrives_at() + _door_opening.takes()
	# Its road does not lead to the picture within the time left, whatever it waits at on the way: the
	# ground it can cover at the fastest a car goes (`Tuning.CAR_SPEED`) does not meet the picture.
	var ahead := velocity.normalized() * Tuning.CAR_SPEED.y * (end - now)
	if picture.grow(CAR_VIEW_ROOM).intersects(Rect2(at.min(at + ahead), (ahead).abs()).grow(1.0)):
		return false
	# And it is not one the patch would park before the view reaches it.
	var t := now
	while t <= seconds:
		var then := at + velocity * (t - now)
		if then.distance_to(_camera_point_at(t)) > Tuning.OUT_OF_SIGHT \
				and _car_patch(picture, end - t).covers(then):
			return false
		t += 0.25
	return true

## Where the shot's camera is `lead` seconds from now.
func camera_point_in(lead: float) -> Vector2:
	return _camera_point_at(_elapsed + lead)

func _view_at(seconds: float) -> Rect2:
	return Rect2(_camera_point_at(seconds) - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)

## Keeps the cars that could still reach `picture`, the view the shot ends on, out of it: from here each
## tick of the way back says the patch to hold (`car_patch_changed`).
func keep_cars_off(picture: Rect2) -> void:
	_picture = picture
	car_patch_changed.emit(_car_patch(picture, _seconds_until_the_hand_over()))

## **The patch of the city the opening shot keeps its cars out of**: `picture`, the view the shot ends
## on, and every place within the farthest the fastest car drives (`Tuning.CAR_SPEED`) in
## `seconds_to_go` and `CAR_PATCH_ROOM` of it, by road. A car outside it cannot be in the picture by the
## hand-over, and one inside it
## that nobody can see is parked (`Crowd.hold_new_cars_in()`).
static func _car_patch(picture: Rect2, seconds_to_go: float) -> HeldGround:
	return HeldGround.new(picture, Tuning.CAR_SPEED.y * maxf(seconds_to_go, 0.0) + CAR_PATCH_ROOM)

## The point `distance` px along the line, the last point past its end.
func _point_at(distance: float) -> Vector2:
	for i in range(1, _line.size()):
		if distance <= _reached[i]:
			var length := _reached[i] - _reached[i - 1]
			if length <= 0.0:
				return _line[i]
			return _line[i - 1].lerp(_line[i], (distance - _reached[i - 1]) / length)
	return _line[_line.size() - 1]

## A tap or a key skips: on the way back, to her door, which opens; there, to play, the view handed
## back at once. The press is not passed on to what is under it. **One tap is one press**: a phone sends a mouse
## click of its own beside every touch (the emulated device, `InputEvent.DEVICE_ID_EMULATION`), which is no
## second press, and of a mouse's buttons only the left one presses, not a notch of its wheel. The press
## that dismissed the title is not its skip: the title starts the run two frames after the press and
## a key's own press is held (an echo) or handled by then.
func _unhandled_input(event: InputEvent) -> void:
	if not is_running() or event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey or event is InputEventScreenTouch or event is InputEventJoypadButton \
			or _is_a_click_of_the_mouses_own(event):
		get_viewport().set_input_as_handled()
		if _stage == Stage.TRAVEL:
			_cut_to_her_door()
		else:
			_door_opening.step_out_now()

## Whether `event` is a mouse's left button and no touch's stand-in for one.
static func _is_a_click_of_the_mouses_own(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	return click != null and click.button_index == MOUSE_BUTTON_LEFT \
			and click.device != InputEvent.DEVICE_ID_EMULATION

## The view is on her door now, wherever on the way it was, and the door opens.
func _cut_to_her_door() -> void:
	_elapsed = maxf(_elapsed, _arrives_at())
	_camera.global_position = _camera_point_at(_elapsed)
	_camera.reset_physics_interpolation()
	_camera.force_update_scroll()
	cut_short.emit()
	_open_the_door()

## The camera has arrived: the door opens and the view holds on it until she has walked out.
func _open_the_door() -> void:
	_stage = Stage.DOOR_OPEN
	_door_opening.begin()

## **The hand-back**: the view goes to her camera, which shows what the shot's last frame showed, once she
## stands where play begins (the door opening says so, `DoorOpening.stepped_out`).
func _hand_back() -> void:
	set_process_unhandled_input(false)
	# The focus reads the camera once more, so it keeps where the view ended.
	_focus.where()
	CameraHandover.retire(_camera)
	_camera = null
	_stage = Stage.OVER
	set_physics_process(false)
	finished.emit()
