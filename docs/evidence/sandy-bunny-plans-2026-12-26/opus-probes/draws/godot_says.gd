extends SceneTree
# Prints what Godot's hash() and RandomNumberGenerator answer, for port.rs to match.
func bits(f: float) -> String:
	var b := PackedByteArray(); b.resize(8); b.encode_double(0, f); return "%08x%08x" % [b.decode_u32(4), b.decode_u32(0)]
func _init() -> void:
	for s: String in ["", "routes:4243:7", "street_tree_runs:1", "naïve ☂"]: print("s ", hash(s))
	for i: int in [0, 1, -5, 4243, 1 << 40]: print("i ", hash(i))
	print("a ", hash([7, "stone"])); print("v ", hash(Vector2i(3, -9))); print("p ", hash(Vector2(1.5, -2.25))); print("f ", hash(0.1))
	print("av ", hash([7, Vector2(64, 128)]))
	for seed_value: int in [0, 1, 4243, hash("routes:4243:7"), -77]:
		var r := RandomNumberGenerator.new(); r.seed = seed_value
		for i in 1000: 
			var x := r.randi(); var a := r.randi_range(3, 17); var b := r.randf(); var c := r.randf_range(-2.0, 9.5)
			if i % 333 == 0: print("r ", x, " ", a, " ", bits(b), " ", bits(c))
	quit()
