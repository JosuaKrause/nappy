extends RefCounted
## What the engine itself answers: the place's arithmetic, float helpers, angles, draws, hashes, the sort, texts, JSON.

const Asking := preload("asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers


func ask_all(a: Asking) -> void:
	_floats(a)
	_angles(a)
	_places(a)
	_rects(a)
	_draws(a)
	_words(a)


func _floats(a: Asking) -> void:
	a.ask("two numbers", func(i: Inputs, o: Answers) -> void:
		var x := i.number()
		var y := i.number()
		o.number(maxf(x, y)); o.number(minf(x, y)); o.number(fmod(x, y)); o.number(fposmod(x, y))
		o.number(snappedf(x, y)); o.number(angle_difference(x, y)); o.yes(is_equal_approx(x, y)))
	a.ask("near numbers", func(i: Inputs, o: Answers) -> void:
		var x := i.number()
		o.yes(is_equal_approx(x, x + i.between(-0.00003, 0.00003)))
		o.yes(is_equal_approx(x, x * (1.0 + i.between(-0.00003, 0.00003)))))
	a.ask("three numbers", func(i: Inputs, o: Answers) -> void:
		var x := i.number()
		var y := i.number()
		var z := i.number()
		o.number(clampf(x, y, z)); o.number(lerpf(x, y, z)); o.number(inverse_lerp(x, y, z))
		o.number(move_toward(x, y, z)); o.number(smoothstep(x, y, z)); o.number(wrapf(x, y, z)))
	a.ask("near ends", func(i: Inputs, o: Answers) -> void:
		var x := i.finite()
		var y := x + i.between(-0.00003, 0.00003)
		var z := x + i.between(-0.00006, 0.00006)
		o.number(smoothstep(x, y, z)); o.number(wrapf(z, x, y)))
	a.ask("one number", func(i: Inputs, o: Answers) -> void:
		var x := i.number()
		o.number(signf(x)); o.number(deg_to_rad(x)); o.number(rad_to_deg(x)); o.yes(is_zero_approx(x))
		var y := i.finite()
		o.whole(roundi(y)); o.whole(floori(y)); o.whole(ceili(y)))
	a.ask("whole numbers", func(i: Inputs, o: Answers) -> void:
		var x := i.whole(-5000, 5000)
		var y := i.whole(-40, 40)
		var z := i.whole(-40, 40)
		o.whole(posmod(x, y if y != 0 else 7)); o.whole(wrapi(x, y, z))
		o.whole((x * 6364136223846793005) * (z * 1442695040888963407) + (x << 60)))


func _angles(a: Asking) -> void:
	a.ask("angles", func(i: Inputs, o: Answers) -> void:
		var x := i.finite()
		var y := i.finite()
		o.number(sin(x)); o.number(cos(x)); o.number(tan(x)); o.number(atan(x)); o.number(atan2(x, y))
		var z := i.between(0.0, 40.0)
		o.number(exp(-z)); o.number(log(z)); o.number(pow(z, i.between(-3.0, 3.0))))
	a.ask("angles of places", func(i: Inputs, o: Answers) -> void:
		var p := i.place()
		var q := i.place()
		var x := i.finite()
		o.number(p.angle()); o.number(p.angle_to(q)); o.place(p.rotated(x)); o.place(Vector2.from_angle(x)))
	a.ask("a body's turn", func(i: Inputs, o: Answers) -> void:
		var x := i.between(-200.0, 200.0)
		# In two lines, since a script works out what a call is handed before what it is called on.
		var place := Vector2(x, i.between(-200.0, 200.0))
		o.place(place.rotated(i.between(-7.0, 7.0))))


func _places(a: Asking) -> void:
	for kind: String in ["any places", "places on the ground"]:
		a.ask(kind, func(i: Inputs, o: Answers) -> void:
			var ground := kind != "any places"
			var p := i.ground() if ground else i.place()
			var q := i.ground() if ground else i.place()
			var x := i.between(-1.0, 2.0) if ground else i.number()
			o.number(p.length()); o.number(p.length_squared()); o.place(p.normalized())
			o.number(p.dot(q)); o.number(p.cross(q)); o.number(p.distance_to(q)); o.number(p.distance_squared_to(q))
			o.place(p.direction_to(q)); o.place(p.limit_length(x * 100.0)); o.place(p.lerp(q, x))
			o.place(p.move_toward(q, x * 100.0)); o.place(p.project(q)); o.place(p.orthogonal()); o.place(p.abs())
			o.place(p + q); o.place(p - q); o.place(p * q); o.place(p / q); o.place(p * x); o.place(p / x); o.place(-p)
			o.place(p.min(q)); o.place(p.max(q)); o.place(p.snapped(q)); o.yes(p == q); o.yes(p.is_finite()))
	a.ask("parts of places", func(i: Inputs, o: Answers) -> void:
		var p := i.place()
		var least := i.place()
		o.place(p.sign()); o.place(p.floor()); o.place(p.ceil()); o.place(p.round())
		o.place(p.clamp(least, i.place())); o.place(p.snapped(Vector2(0.1, 8.0)))
		var x := i.between(-0.00003, 0.00003)
		var near := Vector2(x, i.between(-0.00003, 0.00003))
		o.yes(near.is_zero_approx()); o.yes(p.is_equal_approx(p + near)); o.yes(p.is_equal_approx(p * (1.0 + near.x)))
		o.place(p.move_toward(p + near, 0.0000001))
		o.cell(Vector2i(i.ground() - Vector2(4000.0, 4000.0))))
	a.ask("cells", func(i: Inputs, o: Answers) -> void:
		var p := i.cell(-300, 300)
		var q := i.cell(-300, 300)
		var r := i.cell(-300, 300)
		var by := i.whole(1, 9) * (1 if i.yes() else -1)
		o.cell(p.clamp(q, r)); o.cell(p.min(q)); o.cell(p.max(q)); o.cell(p.sign()); o.cell(p.abs())
		o.whole(p.length_squared()); o.number(p.length()); o.cell(p * by); o.cell(p / by); o.cell(p * q)
		o.yes(p < q); o.place(Vector2(p)))


func _rects(a: Asking) -> void:
	a.ask("rects", func(i: Inputs, o: Answers) -> void:
		var r := i.rect()
		var s := i.rect()
		if i.yes():
			var x := i.between(-300.0, 300.0)
			s.position = r.position + Vector2(x, 32.0 * i.whole(-9, 9))
		if i.whole(0, 5) == 0:
			s.position.x = r.end.x
		var p := i.ground() if i.yes() else r.position + r.size * i.share()
		o.place(r.end); o.place(r.get_center()); o.number(r.get_area()); o.yes(r.has_area()); o.yes(r.has_point(p))
		o.yes(r.has_point(r.position)); o.yes(r.has_point(r.end)); o.yes(r.intersects(s)); o.yes(r.intersects(s, true))
		o.yes(r.encloses(s)); o.rect(r.intersection(s)); o.rect(r.merge(s)); o.rect(r.expand(p))
		var by := i.between(-20.0, 60.0)
		o.rect(r.grow(by)); o.rect(r.grow_individual(by, i.between(-9.0, 9.0), 0.1, by * 0.3))
		o.rect(r.grow_side(i.whole(0, 3) as Side, by)); o.rect(Rect2(p, -r.size).abs()); o.yes(r.is_equal_approx(s))
		s.end = p
		o.rect(s); o.rect(Rect2(Rect2i(r))))
	a.ask("rects of cells", func(i: Inputs, o: Answers) -> void:
		var corner := i.cell(-20, 20)
		var r := Rect2i(corner, i.cell(0, 9))
		corner = i.cell(-20, 20)
		var s := Rect2i(corner, i.cell(0, 9))
		if i.yes():
			s.position = r.position + i.cell(-6, 6)
		var p := r.position + i.cell(-3, 10)
		o.cell(r.end); o.cell(r.get_center()); o.whole(r.get_area()); o.yes(r.has_area()); o.yes(r.has_point(p))
		o.yes(r.intersects(s)); o.yes(r.encloses(s)); o.rect(r.intersection(s)); o.rect(r.merge(s)); o.rect(r.expand(p))
		var by := i.whole(-2, 5)
		o.rect(r.grow(by)); o.rect(r.grow_individual(by, 1, 2, -1)); s.end = p; o.rect(s); o.rect(Rect2(r)))


func _draws(a: Asking) -> void:
	a.ask("draws", func(i: Inputs, o: Answers) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = i.bits() * i.whole(-4, 4) * (1 if i.yes() else 8191)
		o.whole(rng.seed); o.whole(rng.state)
		for _draw in 6:
			o.whole(rng.randi())
			var x := i.whole(-9, 9)
			o.whole(rng.randi_range(x, i.whole(-9, 9)))
			x = i.whole(0, 1)
			o.whole(rng.randi_range(-i.bits() * x, i.bits())); o.number(rng.randf())
			var y := i.finite()
			o.number(rng.randf_range(y, i.finite())); o.number(rng.randf_range(0.1, 0.7))
		o.whole(rng.randi_range(-2147483648, 2147483647)); o.whole(rng.randi_range(0, 3000000000))
		o.whole(rng.state))
	a.ask("hashes", func(i: Inputs, o: Answers) -> void:
		var text := _text(i)
		var factor := i.whole(-5000000, 5000000)
		var whole := i.bits() * factor
		var number := i.number()
		var cell := i.cell(-300, 300)
		var place := i.place()
		o.whole(hash(text)); o.whole(hash(whole)); o.whole(hash(number)); o.whole(hash(cell)); o.whole(hash(place))
		o.whole(hash([])); o.whole(hash([whole, text])); o.whole(hash([number, cell, place, whole])))
	a.ask("a sort with ties", func(i: Inputs, o: Answers) -> void:
		var kinds: int = [1, 2, 5, 40, 100000][i.whole(0, 4)]
		# Falling, rising and folded lists are what drives the sort deep.
		var form := i.whole(0, 3)
		var size := i.whole(0, [20, 70, 900][i.whole(0, 2)] as int)
		var items: Array[Vector2i] = []
		for at in size:
			var key := i.bits() % kinds
			if form == 1:
				key = -at / 3
			elif form == 2:
				key = (at * at) % kinds
			elif form == 3:
				key = absi(at - size / 2)
			items.append(Vector2i(key, at))
		items.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.x < q.x)
		for item in items:
			o.bytes.put_16(item.y), 40)
	a.ask("a sort against its grain", _against_the_grain, 100000)


## A list made while it is sorted, so that the middle of three is always nearly the least: what meets the heap sort. The
## count of comparisons is part of the answer.
func _against_the_grain(i: Inputs, o: Answers) -> void:
	var size := i.whole(100, 600)
	var values: Array[int] = []
	var items: Array[int] = []
	for at in size:
		values.append(size)
		items.append(at)
	# How many have a value of their own, which one was asked about last, and how many comparisons there were.
	var told: Array[int] = [0, 0, 0]
	items.sort_custom(func(p: int, q: int) -> bool:
		told[2] += 1
		if values[p] == size and values[q] == size:
			values[p if p == told[1] else q] = told[0]
			told[0] += 1
		if values[p] == size:
			told[1] = p
		elif values[q] == size:
			told[1] = q
		return values[p] < values[q])
	o.whole(told[2])
	for item in items:
		o.bytes.put_16(item)


func _text(i: Inputs) -> String:
	var letters := "abcxyz :,_019ABé☂🍼"
	var text := ""
	for _letter in i.whole(0, 24):
		text += letters[i.bits() % letters.length()]
	return text


func _words(a: Asking) -> void:
	a.ask("numbers written", func(i: Inputs, o: Answers) -> void:
		var x := i.number()
		o.text(str(x)); o.text("%.0f" % x); o.text("%.1f" % x); o.text("%.2f" % x); o.text("%.3f" % x)
		o.text(str(i.place()))
		# Beside a power of ten, where the count of digits changes, and exactly between two digits.
		var ten := float("1e%d" % i.whole(-6, 16))
		var least := 1.0 / float(1 << 53)
		var y: float = ten * [1.0, 1.0 - least, 1.0 + 2.0 * least, 9.99999999, 10.0 - 16.0 * least][i.whole(0, 4)]
		o.text(str(y)); o.text(str(Vector2(y, -y)))
		var odd := i.whole(-4000, 4000) * 2 + 1
		var half := odd / float(1 << i.whole(1, 6))
		o.text("%.0f" % half); o.text("%.1f" % half); o.text("%.2f" % half); o.text(str(half)))
	a.ask("cells written", func(i: Inputs, o: Answers) -> void:
		var cell := i.cell(-300, 300)
		o.text(str(cell)); o.text(str(Rect2i(cell, i.cell(0, 40))))
		o.text(str(Vector3i(cell.x, cell.y, 1))); o.text(str(Vector4i(cell.x, cell.y, 0, 3))))
	a.ask("json written", func(i: Inputs, o: Answers) -> void:
		var value: Variant = _value(i, 0)
		o.text(JSON.stringify(value)); o.text(JSON.stringify(value, "\t")); o.text(JSON.stringify(value, "  ", false)), 10)
	a.ask("json numbers written", func(i: Inputs, o: Answers) -> void:
		var x := i.number()
		o.text(JSON.stringify(x * float("1e%d" % i.whole(-30, 30)))))
	a.ask("json read", func(i: Inputs, o: Answers) -> void:
		var text := JSON.stringify(_value(i, 0), "\n" if i.yes() else "")
		_read(_broken(text, i), o), 10)
	a.ask("json numbers read", func(i: Inputs, o: Answers) -> void:
		var text := "-" if i.yes() else ""
		for _digit in i.whole(0, 22):
			text += "0123456789."[i.bits() % 11]
		if i.yes():
			text += ["e", "E", "e-", "e+"][i.bits() % 4] as String
			for _digit in i.whole(0, 3):
				text += "0123456789"[i.bits() % 10]
		_read(text, o))
	a.ask("json oddities", func(i: Inputs, o: Answers) -> void:
		var text := ""
		for _piece in i.whole(0, 9):
			text += PIECES[i.bits() % PIECES.size()]
		_read(text, o))


const PIECES: Array[String] = ["{", "}", "[", "]", ":", ",", "\"a\"", "1", "-", "true", "nul", "\"\\u00e9\"",
	"\"\\ud83c\\udf7c\"", "\"\\ud83c\"", "\"\\udf7c\"", "\"\\u12", "\"\\x\"", "\n", " ", "é", "\"b\n\"",
	"\"\\/\\b\\f\\r\\t\\n\"", "1.5e", "\"", "\"\\u0000x\""]


func _read(text: String, o: Answers) -> void:
	var json := JSON.new()
	var fault := json.parse(text)
	o.yes(fault == OK)
	if fault != OK:
		o.whole(json.get_error_line())
		o.text(json.get_error_message())
		return
	o.text(JSON.stringify(json.data, "", false))
	if json.data is float:
		o.number(json.data as float)


## A text with one letter taken out or put twice, cut off, or left as it is.
func _broken(text: String, i: Inputs) -> String:
	var at := i.bits() % text.length()
	match i.whole(0, 3):
		0: return text.left(at) + text.substr(at + 1)
		1: return text.left(at)
		2: return text.left(at) + text[at] + text.substr(at)
	return text


func _value(i: Inputs, depth: int) -> Variant:
	var kind := i.whole(0, 9 if depth < 3 else 5)
	match kind:
		0: return null
		1: return i.yes()
		2: return i.whole(-5000, 5000)
		3: return i.number()
		4: return _text(i) + "\\\"\n\t\r"
		5: return _text(i)
	if kind < 8:
		var list := []
		for _entry in i.whole(0, 5):
			list.append(_value(i, depth + 1))
		return list
	var record := {}
	for _entry in i.whole(0, 5):
		var key := _text(i)
		record[key] = _value(i, depth + 1)
	return record
