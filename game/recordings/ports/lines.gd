extends RefCounted
## What the rules along a street and along a road come to over drawn numbers: the junction boxes (`JunctionBoxes`), a
## crosswalk with her on it (`HerCrossing`), the way down a road to a stop (`RoadToAStop`) and the place back along a
## trail (`EventTrail.place_back()`).

const Bits := preload("res://game/recordings/ports/bits.gd")
const CityFile := preload("res://game/recordings/facts/city_file.gd")

var _lines := PackedStringArray()
var _random := RandomNumberGenerator.new()


func record() -> PackedStringArray:
	_random.seed = 4242
	_boxes()
	for i in 140:
		_crossing()
	for i in 130:
		_road()
	_trails()
	return _lines


func _place(within: float) -> Vector2:
	return Vector2(_random.randf_range(-within, within), _random.randf_range(-within, within))


## Over whole tiles often, so that an edge of a box is stood on.
func _along() -> float:
	if _random.randi() % 2 == 0:
		return _random.randi_range(-4, 90) * 32.0
	return _random.randf_range(-200.0, 3000.0)


func _boxes() -> void:
	for uneven: bool in [false, true]:
		var lattice := StreetLattice.new(CitySizes.read(CityFile.UNEVEN if uneven else {}))
		for i in 150:
			var vertical := _random.randi() % 2 == 0
			var crossing := lattice.cross_streets(vertical)
			var index := _random.randi_range(-1, 9)
			var along := _along()
			# Now and then on an edge of a box, or a px beside one.
			if i % 3 == 0:
				var edge := crossing.start_px(index) if i % 2 == 0 else crossing.end_px(index)
				along = edge + [-1.0, 0.0, 1.0][_random.randi() % 3]
			var forward := _random.randi() % 2 == 0
			_lines.append("box %d %d %d %s %d %s %d %d %d %d %s %s %s" % [int(uneven), int(vertical), index,
					Bits.of(along), int(forward), Bits.of(JunctionBoxes.centre(crossing, index)),
					JunctionBoxes.holding(crossing, along), JunctionBoxes.ahead(crossing, along, forward),
					JunctionBoxes.past(crossing, along, forward), JunctionBoxes.behind(crossing, along, forward),
					Bits.of(JunctionBoxes.entry(crossing, index, forward)),
					Bits.of(JunctionBoxes.exit(crossing, index, forward)),
					Bits.of(JunctionBoxes.short_of(crossing, index, forward))])


func _crossing() -> void:
	var at := _place(2000.0)
	var facing := _place(1.0).normalized()
	var pram := at + facing * Tuning.PLAYER_BODY_RADIUS if _random.randi() % 4 != 0 else Vector2.INF
	var ground := HerGround.new(at, pram, 8.0) if pram != Vector2.INF else HerGround.new(at)
	var size := Vector2(_random.randf_range(8.0, 130.0), _random.randf_range(8.0, 130.0))
	var crossing := HerCrossing.new(Rect2(at + _place(60.0) - size * 0.5, size), _random.randi() % 2 == 0, 0.0,
			false, _random.randi() % 4 != 0)
	var from := at + _place(150.0)
	_lines.append("crossing %s %s %s %d %d %s %s %s %s" % [Bits.place(at), Bits.place(pram),
			Bits.rect(crossing.ground()), int(crossing.runs_up()), int(crossing.steps_out()), Bits.place(from),
			Bits.rect(crossing.ground_with(ground)), Bits.place(crossing.nearest_to(from)), ""])


## A road of one to four legs, most of them along an axis as a street's are.
func _points() -> PackedVector2Array:
	var points := PackedVector2Array([_place(1500.0)])
	for i in _random.randi_range(1, 4):
		var leg := _place(400.0)
		if _random.randi() % 4 != 0:
			leg = Vector2(leg.x, 0.0) if i % 2 == 0 else Vector2(0.0, leg.y)
		points.append(points[i] + leg)
	return points


func _words(points: PackedVector2Array) -> String:
	var words: Array[String] = []
	for point in points:
		words.append(Bits.place(point))
	return ",".join(words)


func _road() -> void:
	var points := _points()
	var road := RoadToAStop.new(points)
	var her := points[_random.randi() % points.size()] + _place(300.0)
	var up := _random.randf_range(0.0, road.length() * 1.2)
	if _random.randi() % 4 == 0:
		up = points[0].distance_to(points[1])
	_lines.append("road %s %s %s %s %s" % [_words(points), Bits.place(her), Bits.of(road.level_with(her)),
			Bits.of(up), _words(road.way_down(up))])


func _trails() -> void:
	var event := EventInstance.new()
	var trail := EventTrail.new(EventInstance.Figure.new(event), 40.0)
	for i in 100:
		var points := _points()
		trail.restore({"places": points, "covered": 0.0})
		var whole := 0.0
		for j in range(1, points.size()):
			whole += points[j - 1].distance_to(points[j])
		var back := _random.randf_range(-20.0, whole * 1.5)
		if i % 5 == 0:
			back = points[points.size() - 1].distance_to(points[points.size() - 2])
		_lines.append("back %s %s %s" % [_words(points), Bits.of(back), Bits.place(trail.place_back(back))])
	event.free()
