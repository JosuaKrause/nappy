extends RefCounted
## What the rules that need no city come to, over drawn numbers: a car's berth (`LaneBerth`), what of her is near a way
## (`HerOnTheStreet`), the two bumps (`Bump`) and a source's share of the decay (`ExcitementSource.net_landed()`).

const Bits := preload("res://game/recordings/ports/bits.gd")

var _lines := PackedStringArray()
var _random := RandomNumberGenerator.new()


func record() -> PackedStringArray:
	_random.seed = 4242
	for i in 150:
		_berth(i)
	for i in 200:
		_her()
	for i in 300:
		_bump()
	return _lines


func _place(within: float) -> Vector2:
	return Vector2(_random.randf_range(-within, within), _random.randf_range(-within, within))


## Over a few px, and now and then so near that it is there.
func _px() -> float:
	var picks: Array[float] = [0.0, 0.05, 2.0, 7.8, _random.randf_range(0.0, 12.0)]
	return picks[_random.randi() % picks.size()]


func _pick(picks: Array[float]) -> float:
	return picks[_random.randi() % picks.size()]


func _berth(i: int) -> void:
	var berth := LaneBerth.new()
	var begins := _px()
	var keeps := _px()
	berth.begin_at(begins)
	berth.keep(keeps)
	_lines.append("begin %s %s" % [Bits.of(begins), Bits.of(keeps)])
	for step in _random.randi_range(0, 6):
		var travel := _pick([0.0, 0.5, 2.1, 6.0, _random.randf_range(0.0, 20.0)])
		berth.drives(travel)
		_lines.append("drives %s %s" % [Bits.of(travel), Bits.of(berth.over())])
	var further := _pick([-4.0, 0.0, 9.0, 40.0, _random.randf_range(0.0, 300.0)])
	_lines.append("after %s %s" % [Bits.of(further), Bits.of(berth.over_after(further))])
	var way := DrivenWay.new(VehicleFootprint.of(VehicleFootprint.CROWD_CAR))
	var already := _pick([0.0, 0.0, 7.0, 16.0, _random.randf_range(0.0, 60.0)])
	if already > 0.0:
		way.goes_straight(Vector2.ZERO, Vector2.RIGHT, already)
	var skipped := way.pieces().size()
	var from := _place(3000.0)
	var headings: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, _place(1.0).normalized()]
	var heading := headings[i % headings.size()]
	var length := _pick([0.0, 8.0, 16.0, 40.0, _random.randf_range(0.0, 400.0)])
	var side := 1.0 if _random.randi() % 3 != 0 else -1.0
	berth.lay(way, from, heading, length, side)
	var words: Array[String] = ["lay", Bits.of(already), Bits.place(from), Bits.place(heading), Bits.of(length),
			Bits.of(side)]
	for piece: DrivenWay.Piece in way.pieces().slice(skipped):
		words.append(Bits.place(piece.place(0.0)))
		words.append(Bits.of(piece.length()))
	_lines.append(Bits.line(words))
	var lane := StreetLane.new(0, _random.randf_range(0.0, 40.0), _random.randf_range(40.0, 130.0), true, -1.0)
	var half := _random.randf_range(0.0, 40.0)
	_lines.append("spare %s %s %s %s" % [Bits.place(lane.band()), Bits.of(half),
			Bits.of(LaneBerth.spare_in(lane, half)), Bits.place(LaneBerth.toward_the_middle(heading))])


func _her() -> void:
	var at := _place(2000.0)
	var facing := _place(1.0).normalized()
	var has_pram := _random.randi() % 4 != 0
	var pram := at + facing * Tuning.PLAYER_BODY_RADIUS if has_pram else Vector2.INF
	var ground := HerGround.new(at, pram, 8.0) if has_pram else HerGround.new(at)
	var going := Vector2.ZERO if _random.randi() % 3 == 0 else _place(230.0)
	var crossings: Array[HerCrossing] = []
	for i in _random.randi_range(0, 3):
		var size := Vector2(_random.randf_range(20.0, 130.0), _random.randf_range(20.0, 130.0))
		crossings.append(HerCrossing.new(Rect2(at + _place(250.0), size), true, 0.0, false, false))
	var her := HerOnTheStreet.new(ground, going, crossings, 1.0)
	var words: Array[String] = ["her", Bits.place(at), Bits.place(pram), Bits.place(going), Bits.of(her.comes_to()),
			str(crossings.size())]
	for crossing in crossings:
		words.append(Bits.rect(crossing.ground()))
		words.append(Bits.rect(her.leans_over(crossing)))
	_lines.append(Bits.line(words))
	for i in 6:
		var size := Vector2(_random.randf_range(0.0, 120.0), _random.randf_range(0.0, 120.0))
		var way := Rect2(at + _place(350.0), size)
		_lines.append("near %s %d" % [Bits.rect(way), int(her.is_near(way))])


func _bump() -> void:
	var distance := _pick([0.0, 10.0, 19.0, _random.randf_range(0.0, 40.0)])
	var reach := _pick([10.0, 12.0, 19.0, _random.randf_range(0.0, 30.0)])
	var touched := _random.randi() % 2 == 0
	_lines.append("overlap %s %d %s %s" % [Bits.of(distance), int(touched), Bits.of(reach),
			Bits.of(Bump.overlap(distance, touched, reach))])
	var aways: Array[Vector2] = [_place(30.0), _place(0.012), Vector2.RIGHT * 5.0, Vector2.ZERO]
	var away := aways[_random.randi() % aways.size()]
	var headings: Array[Vector2] = [_place(1.0).normalized(), Vector2.RIGHT, Vector2.DOWN, Vector2.ZERO,
			away.normalized().rotated(PI / 3.0)]
	var heading := headings[_random.randi() % headings.size()]
	_lines.append("direction %s %s %s" % [Bits.place(away), Bits.place(heading),
			Bits.place(Bump.direction(away, heading))])
	var landed := _random.randf_range(0.0, 40.0)
	var total := _pick([0.0, landed, landed * 3.0])
	var decay := _random.randf_range(0.0, 60.0)
	_lines.append("net %s %s %s %s" % [Bits.of(landed), Bits.of(total), Bits.of(decay),
			Bits.of(ExcitementSource.net_landed(landed, total, decay))])
