class_name ZzProbe
extends RefCounted
## Measurement probe, never committed: counts and times calls from outside, by label and key.

static func _st() -> Dictionary:
	if not Engine.has_meta("zzp"):
		Engine.set_meta("zzp", {"depth": 0, "labels": {}, "union": 0})
	return Engine.get_meta("zzp")

## A fingerprint of the map state the planners read: the calm areas shut, the fenced park and the absent streets.
static func fp(map: CityMap) -> String:
	return ":" + str(hash(str(map.shut_calm()) + str(map.fenced_park_block()) + str(map.blocked_segments().keys())))

static func begin() -> Array:
	var s := _st()
	var d: int = s["depth"]
	s["depth"] = d + 1
	return [Time.get_ticks_usec(), d]

static func _fresh() -> Dictionary:
	return {"n": 0, "us": 0, "keys": {}, "rep_n": 0, "rep_us": 0, "top_us": 0}

static func end(label: String, key: String, tok: Array) -> void:
	var s := _st()
	var us := Time.get_ticks_usec() - int(tok[0])
	s["depth"] = int(tok[1])
	var labels: Dictionary = s["labels"]
	if not labels.has(label):
		labels[label] = _fresh()
	var l: Dictionary = labels[label]
	l["n"] += 1
	l["us"] += us
	if int(tok[1]) == 0:
		l["top_us"] += us
		s["union"] += us
	var keys: Dictionary = l["keys"]
	if keys.has(key):
		l["rep_n"] += 1
		l["rep_us"] += us
		keys[key] += 1
	else:
		keys[key] = 1

static func add(label: String, amount: int) -> void:
	var s := _st()
	var labels: Dictionary = s["labels"]
	if not labels.has(label):
		labels[label] = _fresh()
	labels[label]["n"] += amount

static func reset() -> void:
	Engine.set_meta("zzp", {"depth": 0, "labels": {}, "union": 0})

static func dump(suite: String, extra: Dictionary) -> void:
	var s := _st()
	var out := {}
	var labels: Dictionary = s["labels"]
	for label: String in labels:
		var l: Dictionary = labels[label]
		out[label] = {"n": l["n"], "distinct": (l["keys"] as Dictionary).size(), "rep_n": l["rep_n"],
			"ms": snappedf(l["us"] / 1000.0, 0.1), "rep_ms": snappedf(l["rep_us"] / 1000.0, 0.1),
			"top_ms": snappedf(l["top_us"] / 1000.0, 0.1)}
	out["union_ms"] = snappedf(int(s["union"]) / 1000.0, 0.1)
	for k: String in extra:
		out[k] = extra[k]
	print("ZZP ", suite, " ", JSON.stringify(out))

## A span that takes no part in the nesting depth (a coroutine's wait).
static func span(label: String, key: String, start_us: int) -> void:
	var s := _st()
	var saved: int = s["depth"]
	end(label, key, [start_us, saved])
	s["depth"] = saved

## Accounts a call by the function that made it (the stack's second frame), for the labels that matter.
static func by_caller(label: String, stack: Array, us: int, key: String) -> void:
	var who := "?"
	if stack.size() > 2:
		who = str((stack[2] as Dictionary).get("function", "?"))
	elif stack.size() > 1:
		who = str((stack[1] as Dictionary).get("function", "?"))
	var s := _st()
	var labels: Dictionary = s["labels"]
	var name := label + "@" + who
	if not labels.has(name):
		labels[name] = _fresh()
	var l: Dictionary = labels[name]
	l["n"] += 1
	l["us"] += us
	var keys: Dictionary = l["keys"]
	if keys.has(key):
		l["rep_n"] += 1
		l["rep_us"] += us
		keys[key] += 1
	else:
		keys[key] = 1
