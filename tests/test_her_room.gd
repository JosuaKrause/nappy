extends RefCounted
## `HerRoom`: whether she and the pram get along a straight line past what is solid in the world. Alone, in a physics
## world of its own with one body at a time in it, since that world is what it asks.

const HER := Tuning.PLAYER_BODY_RADIUS
const PRAM := Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS
const AT := Vector2(400.0, 300.0)
const BIG := 20.0
const SMALL := 4.0

## An event in the tree with nothing of its own but the body the case hands it.
class _Event extends FakeEvent:
	## Overrides EventInstance._ready.
	func _ready() -> void:
		pass

	## Overrides EventInstance._draw.
	func _draw() -> void:
		pass

var _t: TestRunner
var _world: SubViewport
var _body: StaticBody2D
var _circle := CircleShape2D.new()
var _room: HerRoom

func run(t: TestRunner) -> void:
	_t = t
	_world = SubViewport.new()
	_world.world_2d = World2D.new()
	t.add_child(_world)
	_room = HerRoom.new(func() -> PhysicsDirectSpaceState2D: return _world.world_2d.direct_space_state)
	_body = _a_body()
	_world.add_child(_body)
	await _test_she_gets_along_until_the_pram_is_at_the_body()
	await _test_a_body_beside_her_line_stops_her_by_her_own_width()
	await _test_what_touches_her_does_not_keep_her_from_leaving()
	await _test_a_step_to_the_side_clears_her_of_what_no_event_stands_there()
	await _test_a_hut_and_she_herself_are_nothing_in_her_way()
	_world.free()
	# The room's reader holds this suite, which holds the room.
	_room = null

func _a_body() -> StaticBody2D:
	var collision := CollisionShape2D.new()
	collision.shape = _circle
	var body := StaticBody2D.new()
	body.add_child(collision)
	return body

## Whether she gets along from `AT` for `px` on `step` with a body of `radius` standing `off` from her.
func _is_clear(off: Vector2, radius: float, step: Vector2i, px: float, aside := Vector2.ZERO) -> bool:
	_circle.radius = radius
	_body.global_position = AT + off
	await PhysicsTicks.pass_ticks(_t, 1)
	return _room.is_clear(AT, step, px, AT + aside)

func _test_she_gets_along_until_the_pram_is_at_the_body() -> void:
	var until := 100.0 - BIG - PRAM
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var ahead := Vector2(step) * 100.0
		_t.check(await _is_clear(ahead, BIG, step, until - 1.0) and not await _is_clear(ahead, BIG, step, until + 2.0),
				"going %s the pram stops her %.0f px on" % [step, until])
		_t.check(await _is_clear(-ahead, BIG, step, 200.0), "and a body behind her does not")

func _test_a_body_beside_her_line_stops_her_by_her_own_width() -> void:
	for along: float in [10.0, 47.0, 95.0]:
		_t.check(await _is_clear(Vector2(along, SMALL + HER + 1.0), SMALL, Vector2i.RIGHT, 100.0),
				"past a body a pixel clear of her side, %.0f px on" % along)
		_t.check(not await _is_clear(Vector2(along, SMALL + HER - 3.0), SMALL, Vector2i.RIGHT, 100.0), "but not one three px into it, %.0f px on" % along)

func _test_what_touches_her_does_not_keep_her_from_leaving() -> void:
	var touching := Vector2(BIG + PRAM - 0.5, 0.0)
	_t.check(await _is_clear(touching, BIG, Vector2i.LEFT, 60.0), "away from a body the pram is against")
	_t.check(not await _is_clear(touching, BIG, Vector2i.RIGHT, 60.0), "and not on into it")

## A bench or a wall she runs into by a few pixels is no matter where a step to the side takes her past it; an event's
## body is.
func _test_a_step_to_the_side_clears_her_of_what_no_event_stands_there() -> void:
	var ahead := Vector2(50.0, SMALL + HER - 6.0)
	_t.check(not await _is_clear(ahead, SMALL, Vector2i.RIGHT, 100.0, Vector2(0.0, -3.0)), "not where the step is too small")
	_t.check(await _is_clear(ahead, SMALL, Vector2i.RIGHT, 100.0, Vector2(0.0, -8.0)), "past it by a step to the side")
	_t.check(not await _is_clear(Vector2(50.0, 0.0), SMALL, Vector2i.RIGHT, 100.0, Vector2(0.0, -8.0)), "and not where it is in the way there too")
	var event := _Event.new()
	_world.remove_child(_body)
	event.add_child(_body)
	_world.add_child(event)
	_t.check(not await _is_clear(ahead, SMALL, Vector2i.RIGHT, 100.0, Vector2(0.0, -8.0)), "an event's body stops her where she stands")
	event.remove_child(_body)
	_world.add_child(_body)
	event.free()

func _test_a_hut_and_she_herself_are_nothing_in_her_way() -> void:
	var ahead := Vector2(50.0, 0.0)
	var hut := _Event.new()
	_world.remove_child(_body)
	hut.add_child(_body)
	_world.add_child(hut)
	_t.check(not await _is_clear(ahead, BIG, Vector2i.RIGHT, 100.0), "an event's body stops her")
	hut.inspecting = true
	_t.check(await _is_clear(ahead, BIG, Vector2i.RIGHT, 100.0), "a hut lets her through")
	hut.free()
