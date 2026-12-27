extends "res://game/recordings/her/asking.gd"
## Walks past things put up for them, far from any city: what the walks through the city do not touch, and what is done to
## her. **In each she touches one thing at a time, or two between which the engine's order changes nothing**: which of
## several it goes through first is its own search's, and nobody can hand that in.

## Round a thing north of her: against it, along it, and against it again from its other side and at a run.
const ROUND := [[0.9, 0, -1, 0], [0.5, 1, -1, 0], [0.6, -1, -0.2, 0], [0.8, 0, 1, 0], [0.5, -1, 1, 0], [0.8, 1, 0.1, 0],
		[0.6, -0.2, -1, 1]]

## Where they walk: a place whose parts have few digits to spare, as in a city.
const HERE := Vector2(-6000.0, -5000.0)
## Against a thing north of her: straight, to both sides, nearly straight, and at a run.
const AGAINST := [[1.2, 0, -1, 0], [0.8, 1, -1, 0], [0.8, -1, -1, 0], [0.7, 0.2, -1, 0], [0.7, -0.3, -1, 1]]

var _map: CityMap
var _bodies: Array[Node2D] = []


func record(folder: String) -> void:
	_map = (load("res://tests/city_map_cache.gd") as GDScript).call("of", 4242)
	await get_tree().physics_frame
	for i in 6:
		_put(_pole(14.0, 6.0), Vector2(-120.0 + i * 40.0, -60.0), -PI / 2.0)
	await _walk("a_fence_of_poles", AGAINST)
	_put(_disc(7.0), Vector2(0.5, -60.0))
	await _walk("a_trunk", ROUND)
	_put(_pole(26.0, 14.0), Vector2(0.0, -80.0), 0.4 - PI / 2.0)
	_put(_box(Vector2(80.0, 34.0)), Vector2(120.0, -40.0), 0.4)
	await _walk("cars_at_an_angle", [[1.6, 1, -0.3, 0], [0.8, 0, -1, 0], [1.2, -1, 0.1, 0], [1.0, -1, 1, 0],
			[0.8, 0.2, -1, 1], [1.0, 1, 0.2, 1]])
	_put(_eight_corners(Vector2(70.0, 50.0)), Vector2(4.0, -80.0))
	await _walk("a_fountain", ROUND)
	_put(_box(Vector2(400.0, 60.0)), Vector2(0.0, -80.0))
	_put(_box(Vector2(60.0, 400.0)), Vector2(-80.0, 0.0))
	await _walk("an_inner_corner", [[1.5, -1, -1, 0], [0.6, -1, -0.2, 0], [0.6, -0.2, -1, 0], [0.8, 1, -1, 0],
			[1.0, -1, -0.99, 1]])
	for side: float in [-1.0, 1.0]:
		_put(_box(Vector2(200.0, 60.0)), Vector2(side * (100.0 + 28.3 / 2.0), -60.0))
	await _walk("a_gap", [[0.6, 0, -1, 0], [0.6, 0.5, -1, 0], [0.9, -0.5, 1, 0], [0.9, 0.5, -1, 1]], Vector2(8.0, 0.0))
	_put(_box(Vector2(400.0, 40.0)), Vector2(0.0, -40.0))
	await _walk("shoved_and_held", [[0.6, 0, -1, 0], [0.3, 0, -1, 0, ["shove", Vector2(0.0, -260.0)]],
			[0.4, 1, -1, 0, ["shove", Vector2(200.0, -200.0)]], [0.4, 0, 0, 0, ["shove", Vector2(3.0, -400.0)]],
			[0.8, 1, -1, 1, ["detain", 0.4]]])
	# Out of her door in the day's first scene: from behind the wall she is led through it, let go and stood on the step.
	_put(_box(Vector2(400.0, 40.0)), Vector2(0.0, -40.0))
	await _walk("out_of_her_door", [[0.7, 0, 0, 0, ["behind", Rect2(HERE + Vector2(-15.0, -60.0), Vector2(30.0, 40.0)),
			HERE + Vector2(0.0, -40.0)], ["lead", Vector2.DOWN, 92.0]], [0.2, 0, 0, 0, ["release"]],
			[0.8, 0.3, -1, 0, ["reset", HERE + Vector2(0.0, 10.0), Vector2.DOWN]]])
	# Into a hut, held there out of the picture, and put down on its other side with the key still held.
	_put(_box(Vector2(60.0, 60.0)), Vector2(0.0, -60.0))
	await _walk("through_a_hut", [[0.5, 0, -1, 0], [0.6, 0, -1, 0, ["detain", 0.6], ["hide"]],
			[0.8, 0, -1, 0, ["teleport", HERE + Vector2(0.0, -120.0)], ["show"]], [0.8, 0.4, 1, 0]])
	write(folder, "made")


func _walk(name_of: String, held_list: Array, off := Vector2.ZERO) -> void:
	_out.append("walk %s %s" % [name_of, _place(HERE + off)])
	for node in _bodies:
		_solid(node)
	var her := _made(_map)
	add_child(her)
	her.reset_at(HERE + off)
	for held: Array in held_list:
		for order: Array in held.slice(4):
			_order(her, order)
		await _keep_holding(her, held, _note)
	_let_go()
	her.free()
	for node in _bodies:
		node.get_parent().free()
	_bodies.clear()


func _note(her: Stroller, keys: Vector2, runs: bool) -> void:
	_out.append(_step_of(her, keys, runs))


func _order(her: Stroller, order: Array) -> void:
	var told: PackedStringArray = ["order", order[0]]
	for word: Variant in order.slice(1):
		if word is Rect2:
			var area: Rect2 = word
			told.append(_place(area.position))
			told.append(_place(area.size))
		elif word is Vector2:
			told.append(_place(word as Vector2))
		else:
			told.append(_number(float(word)))
	_out.append(" ".join(told))
	match order[0]:
		"shove":
			her.shove(order[1] as Vector2)
		"detain":
			her.detain(float(order[1]))
		"behind":
			her.come_from_behind(order[1] as Rect2, order[2] as Vector2)
		"lead":
			her.lead(order[1] as Vector2, float(order[2]))
		"release":
			her.release()
		"reset":
			her.reset_at(order[1] as Vector2, order[2] as Vector2)
		"hide":
			her.hide_for_inspection()
		"teleport":
			her.teleport_to(order[1] as Vector2)
		"show":
			her.show_after_inspection()
		_:
			printerr("made.gd: no such order: %s" % order[0])


# ------------------------------------------------------------------- the things ---

func _put(shape: Shape2D, at: Vector2, turned := 0.0) -> void:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	body.position = HERE + at
	body.rotation = turned
	add_child(body)
	_bodies.append(collision)


func _box(size: Vector2) -> Shape2D:
	var box := RectangleShape2D.new()
	box.size = size
	return box


func _disc(radius: float) -> Shape2D:
	var disc := CircleShape2D.new()
	disc.radius = radius
	return disc


func _pole(half: float, radius: float) -> Shape2D:
	var pole := CapsuleShape2D.new()
	pole.radius = radius
	pole.height = 2.0 * (half + radius)
	return pole


func _eight_corners(size: Vector2) -> Shape2D:
	var corners := PackedVector2Array()
	for i in 8:
		corners.append(Vector2.from_angle(TAU * i / 8.0) * size * 0.5)
	var outline := ConvexPolygonShape2D.new()
	outline.points = corners
	return outline
