extends Node2D
## What the pieces of a script cost on the page, in ns each, less the empty loop.
const N := 200000
var _m := 1.0
var _part := Part.new()
var _deep := Deeper.new()
var _kid := Node2D.new()
var _said: Dictionary[String, float] = {}
var _empty := 0.0

func _mine() -> float:
	return _m

func _say(what: String, since: int) -> void:
	var ns := (Time.get_ticks_usec() - since) * 1000.0 / N
	_said[what] = minf(_said.get(what, INF) as float, ns if what == "empty loop" else ns - _empty)

func _round() -> void:
	var t := Time.get_ticks_usec()
	for _i in N:
		pass
	_say("empty loop", t)
	_empty = _said["empty loop"]
	var x := 1.0
	var v := Vector2(1, 2)
	t = Time.get_ticks_usec()
	for _i in N:
		x = x + 1.5
	_say("float add", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = v.x
	_say("vector part read", t)
	t = Time.get_ticks_usec()
	for _i in N:
		v = v + v
	_say("vector add", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = _m
	_say("own field read", t)
	t = Time.get_ticks_usec()
	for _i in N:
		_m = x
	_say("own field write", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = _part._a
	_say("another object's field read", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = _mine()
	_say("call of an own method", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = _part.a()
	_say("call of another object's method", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = _deep.a()
	_say("the same, written two classes up", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = _part.many(x, x, x)
	_say("call, 3 arguments 4 locals 4 sums", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = Part.plus(x)
	_say("static call", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = maxf(x, 2.0)
	_say("maxf", t)
	t = Time.get_ticks_usec()
	for _i in N:
		x = v.length()
	_say("vector length()", t)
	t = Time.get_ticks_usec()
	for _i in N:
		v = _kid.position
	_say("engine object's property read", t)
	t = Time.get_ticks_usec()
	for _i in N:
		v = _kid.get_position()
	_say("engine object's method", t)
	t = Time.get_ticks_usec()
	for _i in N:
		v = position
	_say("own engine property read", t)
	var f := PackedFloat64Array()
	f.resize(256)
	t = Time.get_ticks_usec()
	for i in N:
		x = f[i & 255]
	_say("packed array read, with i & 255", t)
	t = Time.get_ticks_usec()
	for i in N:
		f[i & 255] = x
	_say("packed array write, with i & 255", t)
	var a: Array[Part] = [_part, _part, _part, _part]
	t = Time.get_ticks_usec()
	for i in N:
		_part = a[i & 3]
	_say("typed array read, with i & 3", t)
	var d := {1: 1.5, 2: 2.5, 3: 3.5, 0: 4.5}
	t = Time.get_ticks_usec()
	for i in N:
		x = d[i & 3]
	_say("dictionary read, with i & 3", t)
	t = Time.get_ticks_usec()
	for _i in N:
		_part = Part.new()
	_say("small object made", t)

func _ready() -> void:
	for _warm in 40:
		_round()
		await get_tree().process_frame
	_said.clear()
	for _i in 15:
		_round()
		await get_tree().process_frame
	var text := JSON.stringify({"spent": [], "bench": _said})
	if OS.get_name() == "Web":
		JavaScriptBridge.eval("window.__lag.blobs.push(%s)" % JSON.stringify(text))
	else:
		print(text)
	print("[pt] done")
	if OS.get_name() != "Web":
		get_tree().quit()
