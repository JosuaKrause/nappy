extends RefCounted
## A number by its bits, as `ask.sh` says they are written.


static func of(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return bytes.hex_encode()


static func place(at: Vector2) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_float(0, at.x)
	bytes.encode_float(4, at.y)
	return bytes.hex_encode()


static func rect(ground: Rect2) -> String:
	return "%s %s" % [place(ground.position), place(ground.size)]


static func line(words: Array[String]) -> String:
	return " ".join(words)
