extends SceneTree
# Where Godot's sort_custom leaves things that compare as equal, and the order a Dictionary keeps after an erase.
func _init() -> void:
	for n: int in [5, 16, 17, 40, 200, 1500]:
		var a: Array[Vector2i] = []
		for i in n: a.append(Vector2i((i * 7919) % 11, i))
		a.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.x < q.x)
		var out := PackedStringArray(); for v in a: out.append(str(v.y))
		print("t ", n, " ", ",".join(out))
	var d := {3: 0, 1: 0, 2: 0, 9: 0}; d.erase(1); d[1] = 0; print("d ", d.keys())
	quit()
