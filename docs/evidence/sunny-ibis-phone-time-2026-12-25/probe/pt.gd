class_name PT
extends RefCounted
## Scratch timers: the time and the calls of a named part, by the phase of the walk (0 before any car is in,
## 1 while they come in, 2 with all in) and by whether the fine timers run.
static var on := false
static var fine := false
static var kinds := false
static var timed := false
static var her := Vector2.INF
static var far2 := INF
static var slot := 0
static var spent: Array = [{}, {}, {}, {}, {}, {}, {}, {}]
static var calls: Array = [{}, {}, {}, {}, {}, {}, {}, {}]
static var ticks := PackedInt64Array([0, 0, 0, 0, 0, 0, 0, 0])
static var pictures := PackedInt64Array([0, 0, 0, 0, 0, 0, 0, 0])
static var variant := 0

static func now() -> int:
	return Time.get_ticks_usec()

static func a(key: StringName, since: int) -> void:
	var took := Time.get_ticks_usec() - since
	if not on:
		return
	var s: Dictionary = spent[slot]
	var c: Dictionary = calls[slot]
	s[key] = int(s.get(key, 0)) + took
	c[key] = int(c.get(key, 0)) + 1

static func count(key: StringName) -> void:
	if on:
		var c: Dictionary = calls[slot]
		c[key] = int(c.get(key, 0)) + 1

static func pair_cost() -> float:
	var was := on
	on = true
	var keep := slot
	slot = 5
	var began := Time.get_ticks_usec()
	for _i in 20000:
		var t := Time.get_ticks_usec()
		a(&"_calibrate", t)
	var took := Time.get_ticks_usec() - began
	var inside: int = (spent[5] as Dictionary)[&"_calibrate"]
	var s: Dictionary = spent[5]
	var c: Dictionary = calls[5]
	s.erase(&"_calibrate")
	c.erase(&"_calibrate")
	slot = keep
	on = was
	print("PTCAL whole %.3f inside %.3f" % [took / 20000.0, inside / 20000.0])
	return inside / 20000.0
