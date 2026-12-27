extends RefCounted
## The forms the answers are written in: one answer a line, its words parted by tabs. A number that is not whole is
## written as the sixteen hex digits of its 64 bits, so that the new game is held to it to the bit.


static func bits(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	bytes.reverse()
	return bytes.hex_encode()


static func place(value: Vector2) -> String:
	return "%s\t%s" % [bits(value.x), bits(value.y)]


static func rect(value: Rect2) -> String:
	return "%s\t%s" % [place(value.position), place(value.size)]
