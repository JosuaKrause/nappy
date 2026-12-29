extends SceneTree
## **Where and off which side the engine says a slide met a thing**: a few single steps of `crates/slide/src/tests/old_steps.rs`
## asked again, each written as where she ends and then every collision of the step, its place and its normal, all by their
## bits. `crates/slide/src/tests/old_touches.rs` holds them.
##
##   godot --headless --path . --script res://game/recordings/slide/touches.gd

## A tick whose length has few digits, so that a way over it is a pace and back again to the bit.
const TICKS := 64
const BODY := 14.0
const STROLLER := 8.0


func _initialize() -> void:
	Engine.physics_ticks_per_second = TICKS
	var roof := ConvexPolygonShape2D.new()
	roof.points = PackedVector2Array([Vector2(-10, 30), Vector2(0, -30), Vector2(10, 30)])
	await physics_frame
	await _step("round_a_roof", _bits(0x447ca99a, 0x43eb0ccd), Vector2(-1, 0), Vector2(16, -4), 5.0, Vector2(1000, 500), roof)
	await _step("off_a_corner", Vector2(976.75, 477.75), Vector2(1, -0.25), Vector2(0, 60), 0.0, Vector2(1000, 500),
			_box(10, 6))
	await _step("along_a_side", Vector2(1033, 535), Vector2.ZERO, Vector2(1, -1), 0.0, Vector2(1000, 500), _box(60, 20))
	await _step("still_in_a_post", Vector2(-19, 14), Vector2(1, -0.25), Vector2.ZERO, 15.0, Vector2.ZERO, _disc(4))
	await _step("a_hair_off", Vector2(0, 14.078), Vector2.ZERO, Vector2.ZERO, 15.0, Vector2(0, -50), _box(400, 50))
	await _step("at_a_corner", Vector2(-6070, -5064.25), Vector2.ZERO, Vector2.ZERO, 15.0, Vector2(-6000, -5000), _box(60, 60))
	quit()


func _bits(x: int, y: int) -> Vector2:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_u32(0, x)
	bytes.encode_u32(4, y)
	return Vector2(bytes.decode_float(0), bytes.decode_float(4))


func _place(at: Vector2) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_float(0, at.x)
	bytes.encode_float(4, at.y)
	return "%08x %08x" % [bytes.decode_u32(0), bytes.decode_u32(4)]


func _box(x: float, y: float) -> Shape2D:
	var box := RectangleShape2D.new()
	box.size = Vector2(x, y) * 2.0
	return box


func _disc(radius: float) -> Shape2D:
	var disc := CircleShape2D.new()
	disc.radius = radius
	return disc


func _shape_of(body: Node2D, shape: Shape2D, at := Vector2.ZERO) -> void:
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = at
	body.add_child(collision)


func _step(named: String, from: Vector2, stroller: Vector2, by: Vector2, degrees: float, at: Vector2, shape: Shape2D) -> void:
	var thing := StaticBody2D.new()
	_shape_of(thing, shape)
	thing.position = at
	root.add_child(thing)
	var her := CharacterBody2D.new()
	her.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	her.wall_min_slide_angle = deg_to_rad(degrees)
	_shape_of(her, _disc(BODY))
	if stroller != Vector2.ZERO:
		_shape_of(her, _disc(STROLLER), stroller.normalized() * BODY)
	her.position = from
	root.add_child(her)
	await physics_frame
	await physics_frame
	her.velocity = by * TICKS
	her.move_and_slide()
	var said: PackedStringArray = [named, _place(her.position)]
	for i in her.get_slide_collision_count():
		var hit := her.get_slide_collision(i)
		said.append("%s %s" % [_place(hit.get_position()), _place(hit.get_normal())])
	print("\t".join(said))
	her.free()
	thing.free()
