extends RefCounted
## **The turn-back cloud is the one thing the watch shows for the barrier she is pressed against, whichever press
## it was**: the real `HintWatch` over the real `TurnBackWatcher` at the hand-drawn sealed mouth of
## `test_hint_watchers.gd`, her walked through frames the way the game walks her. **A combined suite, for one stated
## reason**: the guarantee spans two objects, that the arrow and the words the watch reports are the ones the watcher
## judges (`is_over()`) and states (`way()`) for the press standing, and a fake watcher cannot be wrong in the way the
## real one is, since the way a second press states while its cloud is still up is the watcher's own state
## (`HintWatch`'s suite holds the watch over fakes, the watchers' suite the watcher over a fake watch). The mouth, its
## events and the way back are the watchers' suite's fakes, handed in as they are there; the bubble and the pictures are
## fakes that record nothing but what the report says.
##
## Main is the measure: pressed into a second barrier while the cloud of the first stands, the arrow and her words
## follow the second press (a side press has no arrow, a head-on press the way back), and the arrow comes off when
## the way back stops being true.

const _Watchers := preload("res://tests/test_hint_watchers.gd")
const _BUS := preload("res://src/autoload/event_bus.gd")

## The pictures of the hints: one of its own for every kind.
class _Pictures extends HintPictures:
	func _init() -> void:
		super(null)

	## Overrides HintPictures.of.
	func of(_kind: HintKind.Kind, _subject: ThoughtPicture, _across := Vector2i.ZERO) -> HintPicture:
		return HintPicture.new(Vector2.ONE)

## A bubble that draws nothing, so the watch can be run with no scene around it.
class _Bubble extends ThoughtBubble:
	## Overrides ThoughtBubble._enter_tree.
	func _enter_tree() -> void:
		pass

	## Overrides ThoughtBubble._exit_tree.
	func _exit_tree() -> void:
		pass

	## Overrides ThoughtBubble.put_up.
	func put_up(_picture: HintPicture, _beside: HintSign) -> void:
		pass

	## Overrides ThoughtBubble.take_down.
	func take_down() -> void:
		pass

	## Overrides ThoughtBubble.fade_to.
	func fade_to(_share: float) -> void:
		pass

## How fast she walks round the body's corner, in px/s, as she walks in play.
const WALK_SPEED := 92.0

func run(t: TestRunner) -> void:
	await _test_a_second_press_under_the_standing_cloud_is_the_one_the_cloud_follows(t)

## What the cloud has said, in order: each hint and arrow it went up with, and "down" when it came down.
func _listened_to(bus: _BUS, told: Array[String]) -> void:
	bus.thought_put_up.connect(func(hint: StringName, direction: Vector2i, _about: StringName, _thing: int,
			_called: StringName) -> void:
			told.append("up %s %s" % [hint, direction]))
	bus.thought_taken_down.connect(func() -> void: told.append("down"))

func _her(t: TestRunner) -> Stroller:
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var her: Stroller = packed.instantiate()
	her.name = "Her"
	t.add_child(her)
	return her

## Holds her at `at` facing `heading` for `seconds` of physics frames.
func _stand(t: TestRunner, her: Stroller, at: Vector2, heading: Vector2, seconds: float) -> void:
	for i in int(ceil(seconds * float(Engine.physics_ticks_per_second))):
		her.reset_at(at, heading)
		await t.get_tree().physics_frame

## Walks her from `from` to `to` at `WALK_SPEED`, facing the way she goes.
func _walk(t: TestRunner, her: Stroller, from: Vector2, to: Vector2) -> void:
	var heading := (to - from).normalized()
	var frames := int(ceil(from.distance_to(to) / WALK_SPEED * float(Engine.physics_ticks_per_second)))
	for i in frames:
		her.reset_at(from.lerp(to, float(i + 1) / float(frames)), heading)
		await t.get_tree().physics_frame

## **Pressed into the body's side and then head-on, and head-on and then its side, under one cloud**: the cloud
## follows the second press. Her walk round the body's corner is the seal's mouth of the watchers' suite, a body
## whose street runs up the screen with the way back up it; the side press names no way, the head-on press the way
## back. The first order ends with the U-turn arrow and the words that go with it, the second with no arrow, and
## in neither does the cloud come down early.
func _test_a_second_press_under_the_standing_cloud_is_the_one_the_cloud_follows(t: TestRunner) -> void:
	for order: String in ["side then head-on", "head-on then side"]:
		var mouth := _Watchers._SealedMouth.new()
		var body: Vector2 = mouth.bodies[0]
		var stop_at := _Watchers._SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS
		var head_on := body + Vector2.UP * stop_at
		var side_on := body + Vector2.RIGHT * stop_at + Vector2.DOWN * 3.0
		var way := _Watchers._Way.new(Vector2i.DOWN, Vector2i.UP)
		var watcher := TurnBackWatcher.new(mouth.map, mouth.events, way)
		watcher.begin_walk(_Watchers._Route.new(-1, Rect2i()))
		var told: Array[String] = []
		var bus := _BUS.new()
		_listened_to(bus, told)
		var watch := HintWatch.new()
		watch.name = "HintWatch"
		watch.use_bus(bus)
		watch.setup(HintLedger.new(), [watcher] as Array[HintWatcher], _Pictures.new(), HintSigns.new(),
				_Bubble.new())
		t.add_child(watch)
		var her := _her(t)
		watch.use_player(her)
		var first_at := side_on if order == "side then head-on" else head_on
		var second_at := head_on if order == "side then head-on" else side_on
		var first_heading := Vector2.LEFT if order == "side then head-on" else Vector2.DOWN
		var second_heading := Vector2.DOWN if order == "side then head-on" else Vector2.LEFT
		await _stand(t, her, first_at, first_heading, TurnBackWatcher.PRESS_SECONDS + 0.2)
		var first_arrow := Vector2i.ZERO if order == "side then head-on" else Vector2i.UP
		t.check(told == ["up turn_back %s" % first_arrow],
				"%s: the first press puts the cloud up with its own arrow (%s)" % [order, told])
		await _walk(t, her, first_at, second_at)
		await _stand(t, her, second_at, second_heading, TurnBackWatcher.PRESS_SECONDS + 0.2)
		var second_arrow := Vector2i.UP if order == "side then head-on" else Vector2i.ZERO
		t.check(not told.has("down"), "%s: the cloud stands the whole time (%s)" % [order, told])
		t.check(told.back() == "up turn_back %s" % second_arrow,
				"%s: the second press's arrow and words are the cloud's (%s)" % [order, told])
		watch.free()
		her.free()
		bus.free()
		mouth.free_all()
