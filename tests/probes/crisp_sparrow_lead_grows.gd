extends RefCounted
## Measurement probe for the lead that grows the longer she keeps going one way (the record
## crisp-sparrow, `--lead-grows`): how far the picture reaches ahead of her and behind her once it is
## whole, where that leaves her on the screen, how long a policeman on foot who chases her is in the
## picture, how the view moves at a change, and how far a few short steps to the side move it. Not a
## suite; it asserts nothing and runs only by name:
##
##     tools/test.sh probes/crisp_sparrow_lead_grows.gd
##     CRISP_SPARROW_REACH=1 tools/test.sh probes/crisp_sparrow_lead_grows.gd    (one of `STRENGTHS`)
##
## The real `Stroller` and its drawn camera, walked by the movement keys. A `REACH` line is from her
## feet to the picture's edge, after a walk long enough for the lead to be whole, and the seconds from
## the first px of the policeman coming from behind her to his body at hers. A `PLACE` line is over every
## change from one of eight ways to another or to standing: the nearest what is drawn of her and the pram
## comes to a corner the thumbs' controls cover, to an edge of the picture and to its bottom edge, and the
## furthest corner of the picture from her. A `MOVE` line is the fastest the view moves over her, and changes that speed,
## in the seconds after one change. A `STEPS` line is the furthest the view leaves where it rested while
## she steps aside and back.

const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const STRENGTHS: Array[Vector2] = [Vector2.ZERO, Vector2(80.0, 45.0), Vector2(110.0, 45.0), Vector2(125.0, 45.0)]
## Ticks after which the lead and its easing have come to rest, and the ticks watched after a change.
const SETTLE := 180
const AFTER := 150
## Ticks of one short step aside, a third of a second.
const STEP_TICKS := 10
const FASTER := 10
const HER_START := Vector2(4000.0, 4000.0)
## What is drawn of her round her feet, and of the pram round its ground point.
const HER_BOX := Rect2(-12.0, -46.0, 24.0, 50.0)
const PRAM_BOX := Rect2(-14.0, -30.0, 28.0, 34.0)

## Each change whose movement is printed, from a way to a way (`_eighth()`): across to up, across to down, up to
## across, about, up to down, down to up, and to a stop from across, up and down.
const MOVES: Array[Vector2i] = [Vector2i(0, 6), Vector2i(0, 2), Vector2i(6, 0), Vector2i(0, 4), Vector2i(6, 2),
		Vector2i(2, 6), Vector2i(0, 8), Vector2i(6, 8), Vector2i(2, 8)]

## Her, and the reach she walks with.
var _her: Stroller = null
var _reach := Vector2.ZERO
## The corners the thumbs' controls cover, from the middle of the picture.
var _corners: Array[Rect2] = []
## The nearest and furthest of the `PLACE` line, and the change each was met on.
var _nearest: Array[float] = []
var _said: Array[String] = []

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	# Asked once, before she walks: the controls it reads them from let go of every key as they go.
	_corners = _covered()
	var asked := OS.get_environment("CRISP_SPARROW_REACH")
	for i in STRENGTHS.size():
		if asked == "" or int(asked) == i:
			await _measure(t, STRENGTHS[i])
	t.check(true, "a probe asserts nothing")

func _measure(t: TestRunner, reach: Vector2) -> void:
	_reach = reach
	_nearest = [INF, INF, INF, 0.0]
	_said = ["", "", "", ""]
	_her = STROLLER_SCENE.instantiate()
	(_her.get_node("Baby") as Baby).use_bus(EventBus)
	_her.use_lead_growth(reach)
	t.add_child(_her)
	_her.camera().make_current()
	# The ways to the left are the ones to the right in a mirror.
	for from: int in [0, 1, 2, 6, 7]:
		for to in 9:
			if from != to:
				await _change(t, from, to)
	print(("PLACE %s | a thumb's corner %.0f px off (%s), an edge %.0f px off (%s), the bottom %.0f px off (%s), "
			+ "far corner %.0f px (%s)") % [_named(reach), _nearest[0], _said[0], _nearest[1], _said[1], _nearest[2],
			_said[2], _nearest[3], _said[3]])
	await _steps(t)
	_her.free()

func _press(way: Vector2) -> void:
	TouchControls.set_axis(&"move_left", &"move_right", way.x)
	TouchControls.set_axis(&"move_up", &"move_down", way.y)

## The view's centre from her, on this tick.
func _view(her: Stroller) -> Vector2:
	return her.view_place_of_the_tick() - her.global_position

func _walk(t: TestRunner, way: Vector2, ticks: int, each := Callable()) -> void:
	_press(way)
	await PhysicsTicks.pass_ticks_faster(t, ticks, FASTER, each)

func _change(t: TestRunner, from: int, to: int) -> void:
	var now := _eighth(from)
	var then := _eighth(to)
	_her.reset_at(HER_START, now)
	await _walk(t, now, SETTLE)
	if to == 8 and from in [0, 2, 6]:
		_tell_the_reach(now)
	var seen: Array[Vector2] = [_view(_her)]
	await _walk(t, then, AFTER, func(_ran: int) -> void:
		seen.append(_view(_her))
		_place_now("%s to %s" % [_word(now), _word(then)]))
	_press(Vector2.ZERO)
	if Vector2i(from, to) in MOVES:
		_tell_the_move(seen, now, then)

func _tell_the_reach(way: Vector2) -> void:
	var from_her := _view(_her)
	var side := Tuning.VIEW_HALF_EXTENT.x if way.x > 0.5 else Tuning.VIEW_HALF_EXTENT.y
	var behind := side - from_her.dot(way)
	var row := Shipped.rows().by_id("policeman_giving_chase")
	var box := EventFootprints.drawn_box_of(row, true)
	# Coming from below, his head is in the picture before his feet are; from above, his feet come first.
	var toward_her := box.end.x if way.x > 0.5 else (-box.position.y if way.y < 0.0 else box.end.y)
	var gap := behind + toward_her - 2.0 * Tuning.PLAYER_BODY_RADIUS
	print("REACH %s %s | ahead %.1f px, behind %.1f px | he is in the picture %.2f s, %.0f px/s to her %.0f" % [
			_named(_reach), _word(way), side + from_her.dot(way), behind,
			gap / (row.chase_speed() - Tuning.WALK_SPEED), row.chase_speed(), Tuning.WALK_SPEED])

func _tell_the_move(seen: Array[Vector2], from: Vector2, to: Vector2) -> void:
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	var top_speed := 0.0
	var top_change := 0.0
	var tenth := roundi(0.1 / tick)
	var steps: Array[Vector2] = []
	for k in range(1, seen.size()):
		steps.append((seen[k] - seen[k - 1]) / tick)
		top_speed = maxf(top_speed, steps[-1].length())
		if steps.size() > tenth:
			top_change = maxf(top_change, steps[-1].distance_to(steps[-1 - tenth]))
	print("MOVE %s %s to %s | %.0f px/s at most, by %.0f px/s at most in a tenth of a second" % [
			_named(_reach), _word(from), _word(to), top_speed, top_change])

func _place_now(word: String) -> void:
	var offset := _view(_her)
	var drawn := HER_BOX.merge(Rect2(PRAM_BOX.position + _her.pram_draw_offset(), PRAM_BOX.size))
	drawn.position -= offset
	var corner := INF
	for covered in _corners:
		corner = minf(corner, _between(drawn, covered))
	var half := Tuning.VIEW_HALF_EXTENT
	var edge := minf(minf(drawn.position.x + half.x, half.x - drawn.end.x),
			minf(drawn.position.y + half.y, half.y - drawn.end.y))
	var values: Array[float] = [corner, edge, half.y - drawn.end.y, (offset.abs() + half).length()]
	for k in 4:
		var value := values[k]
		if value < _nearest[k] if k < 3 else value > _nearest[k]:
			_nearest[k] = value
			_said[k] = word

## Walking across, then four short steps to the side and back, as round a person.
func _steps(t: TestRunner) -> void:
	_her.reset_at(HER_START, Vector2.RIGHT)
	await _walk(t, Vector2.RIGHT, SETTLE)
	var rest := _view(_her)
	var furthest: Array[Vector2] = [Vector2.ZERO]
	var watch := func(_ran: int) -> void:
		furthest[0] = furthest[0].max((_view(_her) - rest).abs())
	for way: Vector2 in [Vector2(1.0, -1.0).normalized(), Vector2.RIGHT, Vector2(1.0, 1.0).normalized(),
			Vector2.RIGHT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT]:
		await _walk(t, way, STEP_TICKS, watch)
	_press(Vector2.ZERO)
	print("STEPS %s | the view moves %.1f px across and %.1f up or down at most" % [_named(_reach),
			furthest[0].x, furthest[0].y])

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

static func _named(reach: Vector2) -> String:
	return "%.0f/%.0f" % [reach.x, reach.y]

static func _eighth(index: int) -> Vector2:
	return Vector2.ZERO if index == 8 else Vector2.RIGHT.rotated(TAU * index / 8.0).snapped(Vector2.ONE * 0.001).normalized()

static func _word(way: Vector2) -> String:
	if way == Vector2.ZERO:
		return "stop"
	var up_or_down := "" if absf(way.y) < 0.1 else ("up" if way.y < 0.0 else "down")
	var across := "" if absf(way.x) < 0.1 else ("left" if way.x < 0.0 else "right")
	return "-".join(PackedStringArray([up_or_down, across]).duplicate()).trim_prefix("-").trim_suffix("-")
