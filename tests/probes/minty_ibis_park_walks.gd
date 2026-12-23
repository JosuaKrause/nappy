extends RefCounted
## Measurement probe for minty-ibis: **what the solid benches of a park do to whoever walks there**, on `CITIES` cities of
## `PlacementProbeDay` and the days of `DAYS`, the benches' own bodies and the day's standing as they stand in play.
##
## Prints, per day and city:
##
## - `PG`: how many pairs of solid things in a park, a bench among them, leave less than her way (28 px) between them;
## - `PW`: her walks. She is the game's own `Stroller`, walked by her own tick over the physics bodies from the middle of each
##   side of every park to the middle of each other side, steered straight at the next point of the walk that a field over
##   the ground gives: how many of them arrive, and the longest she gained no ground, in seconds;
## - `PC`: a chase over the same walks, 70 px behind her at 130 px/s straight at her as every pursuer chases
##   (`Navigator.step()`): how often he reached her, how often he stood at something solid for a second or longer, and how many
##   of his steps lay on a bench;
## - `PS`: she stands still with a bench between her and him, straight across it from either side: how often he reaches her
##   within eight seconds.
##
## `PROBE_RECORD=1` puts the benches' tiles on the map's record of bodies as well, which the game does not: a chaser is then
## stopped by a bench as she is.
##
## Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/minty_ibis_park_walks.gd

const CITIES := 3
const DAYS: Array[int] = [3, 11]
const CELL := 8
const HER_WAY := Tuning.PLAYER_BODY_RADIUS * 2.0
const TICK := 1.0 / 60.0
const BEHIND := 70.0
const CHASER_SPEED := 130.0
const CHASER_REACH := 26.0
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

func run(t: TestRunner) -> void:
	for day in DAYS:
		for i in CITIES:
			await _a_city(t, day, i)
	t.check(true, "ran")

func _a_city(t: TestRunner, day: int, i: int) -> void:
	var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t, day < 3)
	var map := the_day.map
	var plans := the_day.placements()
	for standing in the_day.standing():
		if not plans.has(standing):
			plans.append(standing)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var closures := RandomNumberGenerator.new()
	closures.seed = 1
	the_day.city.start_day(state, day, closures)
	var pieces: Array[StandingPiece] = []
	for plan in plans:
		if plan.is_placed() and plan.row().has_a_body() and not plan.row().moves():
			for piece in BodyStance.of_plan(map, plan).pieces():
				pieces.append(piece)
				map.obstruct_tiles(piece.get_instance_id(), piece.ground_shape().tiles_under(map.grid(), piece.center(), piece.axis()))
				_stand(the_day.city, piece)
	var her: Stroller = STROLLER_SCENE.instantiate()
	her.set_map(map)
	the_day.city.add_child(her)
	her.set_physics_process(false)
	her.set_process(false)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	var tight := 0
	var benches := 0
	var walks := 0
	var arrived := 0
	var stood := 0.0
	var caught := 0
	var held_up := 0
	var on_a_bench := 0
	for block: Vector2i in map.blocks_with_layouts():
		if map.anchor_of(block) != block or state.purpose_of(map.plans_by_block(), block) != GameEnums.BlockPurpose.PARK \
				or map.fenced_park_block() == block or map.park_furniture(block) == null:
			continue
		var feet: Array[Rect2] = []
		for bench in map.park_furniture(block).benches():
			feet.append(bench.foot())
			if OS.get_environment("PROBE_RECORD") != "":
				map.obstruct_tiles(bench.get_instance_id(), _tiles(map, bench))
		benches += feet.size()
		tight += _tight(feet, pieces)
		var ground := map.tile_rect_to_world(map.layout_of(block).open_ground())
		var field := ParkField.new(map, ground.grow(64.0), feet, pieces)
		var ends: Array[Vector2] = [Vector2(ground.get_center().x, ground.position.y + 4.0), Vector2(ground.end.x - 4.0, ground.get_center().y),
				Vector2(ground.get_center().x, ground.end.y - 4.0), Vector2(ground.position.x + 4.0, ground.get_center().y)]
		for from in 4:
			for to in 4:
				if from == to:
					continue
				var way := field.way(ends[from], ends[to])
				if way.is_empty():
					continue
				walks += 1
				var told := _walk(her, map, way, feet)
				arrived += 1 if told.arrived else 0
				if not told.arrived:
					print("PN day %d city %d block %s from %s to %s stood at %s" % [day, i, block, ends[from], ends[to], her.position])
				stood = maxf(stood, told.stood)
				caught += 1 if told.caught else 0
				held_up += 1 if told.held_up else 0
				on_a_bench += told.on_a_bench
	var stands := 0
	var stood_reached := 0
	for block: Vector2i in map.blocks_with_layouts():
		if map.anchor_of(block) != block or state.purpose_of(map.plans_by_block(), block) != GameEnums.BlockPurpose.PARK \
				or map.fenced_park_block() == block or map.park_furniture(block) == null:
			continue
		for bench in map.park_furniture(block).benches():
			if OS.get_environment("PROBE_RECORD") != "":
				map.obstruct_tiles(bench.get_instance_id(), _tiles(map, bench))
		for bench in map.park_furniture(block).benches():
			var across := Vector2.DOWN if bench.foot().size.x > bench.foot().size.y else Vector2.RIGHT
			for side: float in [-1.0, 1.0]:
				for off: float in [0.0, 6.0]:
					stands += 1
					var aside := across.orthogonal() * off
					stood_reached += 1 if _reaches(map, bench.at() - across * side * 100.0, bench.at() + across * side * 34.0 + aside) else 0
	print("PS day %d city %d reached her behind a bench %d of %d" % [day, i, stood_reached, stands])
	print("PG day %d city %d benches %d pairs under her way %d" % [day, i, benches, tight])
	print("PW day %d city %d walks %d arrived %d longest without gaining %.2f s" % [day, i, walks, arrived, stood])
	print("PC day %d city %d reached her %d of %d, held up %d, steps on a bench %d" % [day, i, caught, walks, held_up, on_a_bench])
	the_day.city.free()

func _tiles(map: CityMap, bench: ParkFurniture.Bench) -> Array[Vector2i]:
	var size := bench.foot().size
	var lies_across := size.x > size.y
	var thin := minf(size.x, size.y) * 0.5
	return GroundShape.segment(maxf(size.x, size.y) * 0.5 - thin, thin).tiles_under(map.grid(), bench.foot().get_center(),
			Vector2.RIGHT if lies_across else Vector2.DOWN)

func _reaches(map: CityMap, from: Vector2, her: Vector2) -> bool:
	var navigator := Navigator.new(map)
	var mover := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var at := from
	for tick in 60 * 8:
		if at.distance_to(her) < CHASER_REACH:
			return true
		at += navigator.step(at, (her - at).normalized() * CHASER_SPEED * TICK, mover)
	return false

func _stand(city: City, piece: StandingPiece) -> void:
	var shape := CapsuleShape2D.new()
	shape.radius = piece.ground_shape().rounding_radius()
	shape.height = maxf(piece.ground_shape().reach() * 2.0, shape.radius * 2.0)
	var held := CollisionShape2D.new()
	held.shape = shape
	held.rotation = piece.axis().angle() + PI * 0.5
	var body := StaticBody2D.new()
	body.position = piece.center()
	body.add_child(held)
	city.add_child(body)

func _tight(feet: Array[Rect2], pieces: Array[StandingPiece]) -> int:
	var found := 0
	for one in feet.size():
		for other in range(one + 1, feet.size()):
			if feet[one].grow(HER_WAY).intersects(feet[other]):
				found += 1
		for piece in pieces:
			var at := piece.center().clamp(feet[one].position, feet[one].end)
			if at.distance_to(piece.center()) < 200.0 and piece.ground_shape().reaches_over(
					feet[one].grow(HER_WAY - 0.5), piece.center(), piece.axis()):
				print("PT bench %s and a body at %s" % [feet[one], piece.center()])
				found += 1
	return found

class Told extends RefCounted:
	var arrived := false
	var stood := 0.0
	var caught := false
	var held_up := false
	var on_a_bench := 0

func _walk(her: Stroller, map: CityMap, way: PackedVector2Array, feet: Array[Rect2]) -> Told:
	var told := Told.new()
	her.reset_at(way[0])
	her.velocity = Vector2.ZERO
	var navigator := Navigator.new(map)
	var mover := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var chaser := way[0] - (way[mini(way.size() - 1, 12)] - way[0]).normalized() * BEHIND
	if not navigator.passable_at(chaser, mover):
		chaser = way[0]
	var ticks_stood := 0
	var still := 0
	var left := 1
	var best := INF
	for tick in 60 * 60:
		while left < way.size() - 1 and her.position.distance_to(way[left]) < 10.0:
			left += 1
			best = INF
		if her.position.distance_to(way[-1]) < 8.0:
			told.arrived = true
			break
		_steer(way[left] - her.position)
		var gap := her.position.distance_to(way[left])
		still = 0 if gap < best - 0.05 else still + 1
		best = minf(best, gap)
		told.stood = maxf(told.stood, still * TICK)
		if still > 60 * 5:
			break
		her._physics_process(TICK)
		var toward := her.position - chaser
		if toward.length() < CHASER_REACH:
			told.caught = true
			continue
		if told.caught or tick < 20:
			continue
		var wanted := toward.normalized() * CHASER_SPEED * TICK
		var moved := navigator.step(chaser, wanted, mover)
		ticks_stood = ticks_stood + 1 if moved.length() < wanted.length() * 0.25 else 0
		if ticks_stood >= 60:
			told.held_up = true
		chaser += moved
		if feet.any(func(foot: Rect2) -> bool: return foot.has_point(chaser)):
			told.on_a_bench += 1
	_steer(Vector2.ZERO)
	return told

func _steer(toward: Vector2) -> void:
	var by := toward.normalized() if toward.length() > 0.5 else Vector2.ZERO
	var strengths: Array[float] = [maxf(0.0, -by.x), maxf(0.0, by.x), maxf(0.0, -by.y), maxf(0.0, by.y)]
	for key in KEYS.size():
		if strengths[key] > 0.0:
			Input.action_press(KEYS[key], strengths[key])
		else:
			Input.action_release(KEYS[key])

## The ground of one park her middle may be on, in cells of `CELL` px, and ways over it.
class ParkField extends RefCounted:
	var _ground: Rect2
	var _size: Vector2i
	var _free: PackedByteArray

	func _init(map: CityMap, ground: Rect2, feet: Array[Rect2], pieces: Array[StandingPiece]) -> void:
		_ground = ground
		_size = Vector2i((ground.size / CELL).floor())
		_free.resize(_size.x * _size.y)
		var near: Array[StandingPiece] = []
		near.assign(pieces.filter(func(piece: StandingPiece) -> bool: return ground.grow(100.0).has_point(piece.center())))
		var clear := HER_WAY * 0.5 + 2.0
		for y in _size.y:
			for x in _size.x:
				var at := middle(Vector2i(x, y))
				var is_free := map.is_open(map.world_to_tile(at)) and map.is_walkable(map.world_to_tile(at))
				is_free = is_free and feet.all(func(foot: Rect2) -> bool: return at.distance_to(at.clamp(foot.position, foot.end)) >= clear)
				is_free = is_free and near.all(func(piece: StandingPiece) -> bool:
					return not piece.ground_shape().reaches_over(Rect2(at - Vector2.ONE * clear, Vector2.ONE * clear * 2.0), piece.center(), piece.axis()))
				_free[y * _size.x + x] = 1 if is_free else 0

	func middle(cell: Vector2i) -> Vector2:
		return _ground.position + (Vector2(cell) + Vector2.ONE * 0.5) * CELL

	## The cells' middles from `from` to `to`, or nothing where she cannot get there.
	func way(from: Vector2, to: Vector2) -> PackedVector2Array:
		var start := _nearest(from)
		var goal := _nearest(to)
		var came := {start: start}
		var queue: Array[Vector2i] = [start]
		var head := 0
		while head < queue.size() and not came.has(goal):
			var cell := queue[head]
			head += 1
			for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var next := cell + step
				if next.x < 0 or next.y < 0 or next.x >= _size.x or next.y >= _size.y or came.has(next) or _free[next.y * _size.x + next.x] == 0:
					continue
				came[next] = cell
				queue.append(next)
		var found := PackedVector2Array()
		if not came.has(goal):
			print("PU no way from %s to %s" % [from, to])
			return found
		var at := goal
		while at != start:
			found.append(middle(at))
			at = came[at]
		found.append(middle(start))
		found.reverse()
		return found

	func _nearest(at: Vector2) -> Vector2i:
		var best := Vector2i.ZERO
		var gap := INF
		for y in _size.y:
			for x in _size.x:
				var there := middle(Vector2i(x, y)).distance_to(at)
				if _free[y * _size.x + x] == 1 and there < gap:
					gap = there
					best = Vector2i(x, y)
		return best
