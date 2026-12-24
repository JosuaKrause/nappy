extends RefCounted
## Measurement probe for the lead that grows the longer she keeps going one way (the record
## crisp-sparrow, `--lead-grows`): how far the picture reaches ahead of her and behind her once it is
## whole, where that leaves her on the screen, how long a policeman on foot who chases her is in the
## picture, how the view moves at a change, and how far a few short steps to the side move it. Not a
## suite; it asserts nothing and runs only by name:
##
##     tools/test.sh probes/crisp_sparrow_lead_grows.gd
##
## The real `Stroller` and its drawn camera, walked by the movement keys. A `REACH` line is from her
## feet to the picture's edge, after a walk long enough for the lead to be whole, and the seconds from
## the first px of the policeman coming from behind her to his body at hers. A `PLACE` line is over every
## change from one of eight ways to another or to standing: the nearest what is drawn of her and the pram
## comes to a corner the thumbs' controls cover and to an edge of the picture, and the furthest corner of
## the picture from her. A `MOVE` line is the fastest the view moves over her, and changes that speed,
## in the seconds after one change. A `STEPS` line is the furthest the view leaves where it rested while
## she steps aside and back.

const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const STRENGTHS: Array[Vector2] = [Vector2.ZERO, Vector2(80.0, 45.0), Vector2(110.0, 45.0), Vector2(140.0, 45.0)]
## Ticks after which the lead and its easing have come to rest, and the ticks watched after a change.
const SETTLE := 300
const AFTER := 150
const FASTER := 10
const HER_START := Vector2(4000.0, 4000.0)
## What is drawn of her round her feet, and of the pram round its ground point.
const HER_BOX := Rect2(-12.0, -46.0, 24.0, 50.0)
const PRAM_BOX := Rect2(-14.0, -30.0, 28.0, 34.0)

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	for reach in STRENGTHS:
		for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			await _reach(t, reach, way)
		await _place(t, reach)
		for turn: Array in [[Vector2.RIGHT, Vector2.UP], [Vector2.RIGHT, Vector2.DOWN], [Vector2.UP, Vector2.RIGHT],
				[Vector2.RIGHT, Vector2.LEFT], [Vector2.UP, Vector2.DOWN], [Vector2.DOWN, Vector2.UP],
				[Vector2.RIGHT, Vector2.ZERO], [Vector2.UP, Vector2.ZERO], [Vector2.DOWN, Vector2.ZERO],
				[Vector2.ZERO, Vector2.RIGHT]]:
			var from: Vector2 = turn[0]
			var to: Vector2 = turn[1]
			await _turn(t, reach, from, to)
		await _steps(t, reach)
	t.check(true, "a probe asserts nothing")

func _rig(t: TestRunner, reach: Vector2) -> Stroller:
	var stroller: Stroller = STROLLER_SCENE.instantiate()
	(stroller.get_node("Baby") as Baby).use_bus(EventBus)
	stroller.use_lead_growth(reach)
	t.add_child(stroller)
	stroller.camera().make_current()
	stroller.reset_at(HER_START, Vector2.RIGHT)
	return stroller

func _press(way: Vector2) -> void:
	TouchControls.set_axis(&"move_left", &"move_right", way.x)
	TouchControls.set_axis(&"move_up", &"move_down", way.y)

## The view's centre from her, on this tick.
func _view(stroller: Stroller) -> Vector2:
	return stroller.view_place_of_the_tick() - stroller.global_position

func _walk(t: TestRunner, way: Vector2, ticks: int, each := Callable()) -> void:
	_press(way)
	await PhysicsTicks.pass_ticks_faster(t, ticks, FASTER, each)

## Walks `way` until the lead and its easing have come to rest, in ticks three times as long.
func _settle(t: TestRunner, way: Vector2) -> void:
	_press(way)
	await PhysicsTicks.pass_ticks_faster(t, SETTLE / 3, FASTER, Callable(), 3.0)
	await PhysicsTicks.pass_ticks_faster(t, 10, FASTER)

func _reach(t: TestRunner, reach: Vector2, way: Vector2) -> void:
	var stroller := _rig(t, reach)
	await _settle(t, way)
	var from_her := _view(stroller)
	var side := Tuning.VIEW_HALF_EXTENT.x if way.x != 0.0 else Tuning.VIEW_HALF_EXTENT.y
	var behind := side - from_her.dot(way)
	var row := Shipped.rows().by_id("policeman_giving_chase")
	var box := EventFootprints.drawn_box_of(row, true)
	# Coming from below, his head is in the picture before his feet are; from above, his feet come first.
	var toward_her := -box.position.y if way == Vector2.UP else (box.end.y if way == Vector2.DOWN else box.end.x)
	var gap := behind + toward_her - 2.0 * Tuning.PLAYER_BODY_RADIUS
	print("REACH %s %s | ahead %.1f px, behind %.1f px | he is in the picture %.2f s, %.0f px/s to her %.0f" % [
			_named(reach), _word(way), side + from_her.dot(way), behind,
			gap / (row.chase_speed() - Tuning.WALK_SPEED), row.chase_speed(), Tuning.WALK_SPEED])
	_press(Vector2.ZERO)
	stroller.free()

func _place(t: TestRunner, reach: Vector2) -> void:
	var nearest: Array[float] = [INF, INF, 0.0]
	var said: Array[String] = ["", "", ""]
	# The ways to the left are the ones to the right in a mirror.
	for from: int in [0, 1, 2, 6, 7]:
		for to in 9:
			if from == to:
				continue
			var now := _eighth(from)
			var then := _eighth(to)
			var stroller := _rig(t, reach)
			await _settle(t, now)
			var watch := func(_ran: int) -> void:
				_place_now(stroller, "%s to %s" % [_word(now), _word(then)], nearest, said)
			await _walk(t, then, AFTER, watch)
			_press(Vector2.ZERO)
			stroller.free()
	print("PLACE %s | a thumb's corner %.0f px off (%s), an edge %.0f px off (%s), far corner %.0f px (%s)" % [
			_named(reach), nearest[0], said[0], nearest[1], said[1], nearest[2], said[2]])

func _place_now(stroller: Stroller, word: String, nearest: Array[float], said: Array[String]) -> void:
	var offset := _view(stroller)
	var drawn := HER_BOX.merge(Rect2(PRAM_BOX.position + stroller.pram_draw_offset(), PRAM_BOX.size))
	drawn.position -= offset
	var corner := INF
	for covered: Rect2 in _covered():
		corner = minf(corner, _between(drawn, covered))
	var half := Tuning.VIEW_HALF_EXTENT
	var edge := minf(minf(drawn.position.x + half.x, half.x - drawn.end.x),
			minf(drawn.position.y + half.y, half.y - drawn.end.y))
	var far := (offset.abs() + half).length()
	for i in 3:
		var value: float = [corner, edge, far][i]
		if value < nearest[i] if i < 2 else value > nearest[i]:
			nearest[i] = value
			said[i] = word

static func _covered() -> Array[Rect2]:
	var cover := TouchCover.joystick()
	var scale := Tuning.VIEW_HALF_EXTENT * 2.0 / cover.design_box()
	var covered: Array[Rect2] = []
	for corner: Rect2 in [cover.left_corner(), cover.right_corner()]:
		covered.append(Rect2(corner.position * scale - Tuning.VIEW_HALF_EXTENT, corner.size * scale))
	return covered

## How far apart two rectangles are, in px; 0 where they touch.
static func _between(a: Rect2, b: Rect2) -> float:
	return Vector2(maxf(maxf(b.position.x - a.end.x, a.position.x - b.end.x), 0.0),
			maxf(maxf(b.position.y - a.end.y, a.position.y - b.end.y), 0.0)).length()

func _turn(t: TestRunner, reach: Vector2, from: Vector2, to: Vector2) -> void:
	var stroller := _rig(t, reach)
	await _settle(t, from)
	var seen: Array[Vector2] = [_view(stroller)]
	await _walk(t, to, AFTER, func(_ran: int) -> void: seen.append(_view(stroller)))
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	var top_speed := 0.0
	var top_change := 0.0
	var tenth := roundi(0.1 / tick)
	for i in range(1, seen.size()):
		top_speed = maxf(top_speed, seen[i].distance_to(seen[i - 1]) / tick)
		if i > tenth:
			var now := (seen[i] - seen[i - 1]) / tick
			var before := (seen[i - tenth] - seen[i - tenth - 1]) / tick
			top_change = maxf(top_change, now.distance_to(before))
	print("MOVE %s %s to %s | %.0f px/s at most, by %.0f px/s at most in a tenth of a second" % [_named(reach),
			_word(from), _word(to), top_speed, top_change])
	_press(Vector2.ZERO)
	stroller.free()

## Walking across, then four short steps to the side and back, as round a person.
func _steps(t: TestRunner, reach: Vector2) -> void:
	var stroller := _rig(t, reach)
	await _settle(t, Vector2.RIGHT)
	var rest := _view(stroller)
	var furthest: Array[Vector2] = [Vector2.ZERO]
	var watch := func(_ran: int) -> void:
		furthest[0] = furthest[0].max((_view(stroller) - rest).abs())
	for way: Vector2 in [Vector2(1.0, -1.0).normalized(), Vector2.RIGHT, Vector2(1.0, 1.0).normalized(),
			Vector2.RIGHT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT]:
		await _walk(t, way, 18, watch)
	print("STEPS %s | the view moves %.1f px across and %.1f up or down at most" % [_named(reach),
			furthest[0].x, furthest[0].y])
	_press(Vector2.ZERO)
	stroller.free()

static func _named(reach: Vector2) -> String:
	return "%.0f/%.0f" % [reach.x, reach.y]

static func _eighth(index: int) -> Vector2:
	return Vector2.ZERO if index == 8 else Vector2.RIGHT.rotated(TAU * index / 8.0)

static func _word(way: Vector2) -> String:
	if way == Vector2.ZERO:
		return "stop"
	var up_or_down := "" if absf(way.y) < 0.1 else ("up" if way.y < 0.0 else "down")
	var across := "" if absf(way.x) < 0.1 else ("left" if way.x < 0.0 else "right")
	return "-".join(PackedStringArray([up_or_down, across]).duplicate()).trim_prefix("-").trim_suffix("-")
