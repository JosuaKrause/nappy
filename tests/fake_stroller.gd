class_name FakeStroller
extends Stroller
## A stand-in for her, handed to what is handed a `Stroller` (the day director, an authored scene)
## in place of the real one: it notes where she is put down and which way she faces, and stands
## there. A helper, not a suite: the runner loads only `test_*.gd`. A node: the suite frees it.

var _fake_asked: Array[String]
var _fake_put_at := Vector2.INF
var _fake_facing_when_put := Vector2.ZERO

## Notes her being put down as lines of `asked`, the list a suite shares among its stand-ins.
func _init(asked: Array[String] = []) -> void:
	_fake_asked = asked

## Where she was last put down, `Vector2.INF` before.
func put_at() -> Vector2:
	return _fake_put_at

## Which way she was asked to face when she was put down, `Vector2.ZERO` before.
func facing_when_put() -> Vector2:
	return _fake_facing_when_put

## The heading and speed she was last led by (`lead()`), and how many times she was released.
var _fake_led := Vector2.ZERO
var _fake_faces := Vector2.ZERO
var _fake_led_speed := 0.0
var _fake_releases := 0

## Overrides Stroller.lead.
## Each ask carries her one tick on, as her own physics would.
func lead(heading: Vector2, speed: float) -> void:
	_fake_led = heading.normalized()
	_fake_faces = _fake_led
	_fake_led_speed = speed
	global_position += _fake_led * speed / float(Engine.physics_ticks_per_second)

## Overrides Stroller._physics_process.
## She is moved by what leads her and nothing else: she has no camera or input to step.
func _physics_process(_delta: float) -> void:
	pass

## Overrides Stroller.facing_direction.
## She faces the way she was last led, at once, and the way she is put down before that.
func facing_direction() -> Vector2:
	return _fake_faces if _fake_faces != Vector2.ZERO else super()

## Where her view was last told to rest (`focus_camera_on()`), `Vector2.INF` while it follows her.
var _fake_view_rests_on := Vector2.INF

func view_rests_on() -> Vector2:
	return _fake_view_rests_on

## Overrides Stroller.focus_camera_on.
func focus_camera_on(point: Vector2) -> void:
	_fake_view_rests_on = point

## Overrides Stroller.release_camera_focus.
func release_camera_focus() -> void:
	_fake_view_rests_on = Vector2.INF

## How far into the dark she was last taken (`go_into_the_dark()`), 0 before.
var _fake_dark := 0.0

func dark_share() -> float:
	return _fake_dark

## Overrides Stroller.go_into_the_dark.
func go_into_the_dark(share: float) -> void:
	_fake_dark = clampf(share, 0.0, 1.0)

## Overrides Stroller.release.
func release() -> void:
	_fake_led = Vector2.ZERO
	_fake_releases += 1

## Overrides Stroller.is_led.
func is_led() -> bool:
	return _fake_led != Vector2.ZERO

## The speed she was last led at.
func led_speed() -> float:
	return _fake_led_speed

## How many times she was handed back.
func releases() -> int:
	return _fake_releases

## Whether she is said to be drawn over whatever area is asked about, and the area last asked about.
var _fake_drawn_over := false
var _fake_asked_about := Rect2()

## Says from now on whether she is drawn over an area she is asked about.
func say_drawn_over(over: bool) -> void:
	_fake_drawn_over = over

## The area she was last asked about, empty before.
func asked_about() -> Rect2:
	return _fake_asked_about

## Overrides Stroller.draws_over.
func draws_over(area: Rect2) -> bool:
	_fake_asked_about = area
	return _fake_drawn_over

## Overrides Stroller.use_a_steady_camera.
## She has no camera here, so there is nothing to ease.
func use_a_steady_camera(_steady: bool) -> void:
	pass

## Overrides Stroller.reset_at.
func reset_at(where: Vector2, look: Vector2 = Vector2.DOWN) -> void:
	_fake_put_at = where
	_fake_facing_when_put = look
	position = where
	_fake_asked.append("reset_at %s %s" % [where, look])
