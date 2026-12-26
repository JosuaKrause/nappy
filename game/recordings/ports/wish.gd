extends RefCounted
## Which crosswalks the old game says are hers (`CrosswalkWish`) while somebody walks about the crosswalks of three
## cities, step by step: each walk begins anew, its lights running on from where the walk before left them.

const Bits := preload("res://game/recordings/ports/bits.gd")

const SEEDS: Array[int] = [4242, 7, 19]
const WALKS := 20
const STEPS := 40

var _lines := PackedStringArray()
var _random := RandomNumberGenerator.new()


func record() -> PackedStringArray:
	for city_seed in SEEDS:
		_random.seed = city_seed
		var map := CityGenerator.generate(city_seed, StreetLattice.new(CitySizes.of_the_game()))
		var paint: Array[Vector2i] = []
		for y in map.size_in_tiles().y:
			for x in map.size_in_tiles().x:
				if map.is_crossing(Vector2i(x, y)):
					paint.append(Vector2i(x, y))
		var words: Array[String] = ["city", str(city_seed), str(map.main_road_corridor())]
		for tile in paint:
			words.append("%d,%d" % [tile.x, tile.y])
		_lines.append(Bits.line(words))
		var signals := TrafficSignals.new(map)
		for walk in WALKS:
			_walk(map, signals, paint, walk)
	return _lines


## Every third walk is at the main road's paint, since few crosswalks lie on it.
func _walk(map: CityMap, signals: TrafficSignals, paint: Array[Vector2i], walk: int) -> void:
	var from := paint
	if walk % 3 == 0:
		var up := map.lattice().streets(true)
		from = paint.filter(func(tile: Vector2i) -> bool:
			return up.street_at(tile.x) == map.main_road_corridor())
	var tile: Vector2i = from[_random.randi() % from.size()]
	var at := map.tile_to_world(tile) + Vector2(_random.randf_range(-90.0, 90.0), _random.randf_range(-90.0, 90.0))
	var velocity := Vector2.ZERO
	var wish := CrosswalkWish.new(map, signals)
	signals.use_power(walk % 8 != 7)
	_lines.append("walk %d" % int(walk % 8 != 7))
	for step in STEPS:
		if _random.randi() % 5 == 0:
			var paces: Array[float] = [0.0, 8.0, 92.0, 92.0, 226.8]
			var way := Vector2.RIGHT.rotated(float(_random.randi() % 8) * PI / 4.0)
			velocity = way * paces[_random.randi() % paces.size()]
		var deltas: Array[float] = [1.0 / 30.0, 0.25, 1.0, 1.7]
		var delta := deltas[_random.randi() % deltas.size()]
		signals.advance(delta)
		at += velocity * minf(delta, 0.3)
		wish.follow(delta, at, velocity)
		var horn := Tuning.car_horn_time(map.road_px_at(map.world_to_tile(at)))
		var words: Array[String] = ["step", Bits.of(delta), Bits.place(at), Bits.place(velocity), Bits.of(horn)]
		for crossing: HerCrossing in wish.crossings():
			words.append("%s %d%d%d %s" % [Bits.rect(crossing.ground()), int(crossing.runs_up()),
					int(crossing.wants_to_cross()), int(crossing.steps_out()),
					Bits.of(crossing.seconds_until_hers(false))])
		_lines.append(Bits.line(words))
