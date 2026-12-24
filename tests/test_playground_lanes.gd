extends RefCounted
## She walks between all the pieces of a playground with the stroller, and none of them holds her fast.
##
## **Why her real body is here**: `tests/test_playground.gd` holds how far the pieces stand apart, and that she walks through what
## they leave is a promise between their bodies and hers with the pram before it, which only the physics engine answers. The
## bodies are plain ones as wide as each piece's foot; that a piece has such a body is `tests/test_park_thing.gd`'s. No city is
## built.

const STROLLER := preload("res://scenes/player/stroller.tscn")
## How far apart the places are that she sets out from, on the floor and round it.
const APART := 32.0
## Half of the narrowest ground that is meant as a way for her: she stands in its middle.
const HALF_A_WAY := ParkLayout.HER_WAY * 0.5
## How many ticks she walks, and how far she has come by then at the least where nothing is before her.
const TICKS := 28
const GONE := 18.0
## How far the pram reaches past her own circle, so that she stops that much before a piece she walks at.
const PRAM := 8.0
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

func run(t: TestRunner) -> void:
	for size: Vector2 in [Vector2(256.0, 192.0), Vector2(96.0, 96.0)]:
		await _test_she_walks_every_way_from_everywhere(t, size)

func _clear_of(feet: Array[Rect2], at: Vector2) -> bool:
	return feet.all(func(foot: Rect2) -> bool: return at.distance_to(at.clamp(foot.position, foot.end)) >= HALF_A_WAY)

func _stand(holder: Node2D, foot: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = foot.size
	var held := CollisionShape2D.new()
	held.shape = shape
	var body := StaticBody2D.new()
	body.position = foot.get_center()
	body.add_child(held)
	holder.add_child(body)

func _steer(heading: Vector2) -> void:
	var strengths: Array[float] = [maxf(0.0, -heading.x), maxf(0.0, heading.x), maxf(0.0, -heading.y), maxf(0.0, heading.y)]
	for key in KEYS.size():
		if strengths[key] > 0.01:
			Input.action_press(KEYS[key], strengths[key])
		else:
			Input.action_release(KEYS[key])

## From every place that has half a way of ground round it she walks in each of the eight directions, the pram turning with her,
## as far as the ground stays that wide, one of her in each place and none in another's way.
func _test_she_walks_every_way_from_everywhere(t: TestRunner, size: Vector2) -> void:
	var holder := Node2D.new()
	t.add_child(holder)
	var ground := Rect2(Vector2(1000.0, 2000.0), size)
	var feet: Array[Rect2] = []
	for piece in Playground.new(ground).pieces():
		feet.append(piece.foot())
		_stand(holder, piece.foot())
	var starts := PackedVector2Array()
	var hers: Array[Stroller] = []
	var round_it := ground.grow(APART)
	for row in floori(round_it.size.y / APART) + 1:
		for column in floori(round_it.size.x / APART) + 1:
			var at := round_it.position + Vector2(column, row) * APART
			if _clear_of(feet, at):
				var her: Stroller = STROLLER.instantiate()
				her.collision_layer = 0
				holder.add_child(her)
				starts.append(at)
				hers.append(her)
	var held_up: Array[String] = []
	var walks := 0
	for turn in 8:
		var heading := Vector2.RIGHT.rotated(TAU * turn / 8.0)
		for number in hers.size():
			hers[number].reset_at(starts[number])
		_steer(heading)
		for _tick in TICKS:
			await t.get_tree().physics_frame
		for number in hers.size():
			var open := 0.0
			while open < GONE + PRAM and _clear_of(feet, starts[number] + heading * (open + 1.0)):
				open += 1.0
			var gone := (hers[number].global_position - starts[number]).dot(heading)
			walks += int(open == GONE + PRAM)
			if gone < open - PRAM - 1.0:
				held_up.append("from %s toward %s %.0f of %.0f px" % [starts[number] - ground.position, heading, gone, open - PRAM])
		_steer(Vector2.ZERO)
	holder.free()
	t.check(walks > hers.size(), "there are ways to walk on %s (%d of %d places)" % [size, walks, hers.size()])
	t.check(held_up.is_empty(), "nothing on a playground of %s holds her up (not %s)" % [size, held_up.slice(0, 5)])
