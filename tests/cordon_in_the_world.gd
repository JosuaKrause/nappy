extends RefCounted
## **What day 12's police cordon shows in the world**, read the way the rest of the game meets it,
## for a suite that plays the day through the director (`ResistanceDirector.tick()`) and so holds
## no `ParkCordon` of its own: not a suite, a helper.
##
## The cordon is the happenings' own, and nothing in the game asks the director for it, so a suite
## that plays the day through the director reads it off what it puts in the world: its officers,
## each a figure on the city's entity layer (`CordonOfficer`), and the ground, where every taped
## stretch is recorded as obstructed (`WorldMap.obstructed_tiles`), which is what shuts the park to
## anyone walking (`is_shut()`).

## The park's calm ground in world space: what the cordon is closing, read off the map as the
## ground it is.
static func park_ground(map: CityMap, park: Vector2i) -> Rect2:
	return map.tile_rect_to_world(ClosurePlanner.calm_area_rect(map, park))

## The rectangle the tape stands on: the park's ground, half a barrier's depth in, where the tape's
## bodies lie (`test_park_cordon.gd` holds it to the tape's bodies). She is shut in when she is
## inside it as the last gap is taped.
static func tape_line(map: CityMap, park: Vector2i) -> Rect2:
	return park_ground(map, park).grow(-Tuning.CLOSURE_BARRIER_DEPTH * 0.5)

## The cordon's officers standing in `world` now, on its entity layer (a city's, or a bare
## `WorldContext`'s).
static func officers(world: WorldContext) -> Array[CordonOfficer]:
	var found: Array[CordonOfficer] = []
	for node in world.layers().node(DrawLayer.Layer.ENTITIES).get_children():
		var figure := node as CordonOfficer
		if figure != null and not figure.is_queued_for_deletion():
			found.append(figure)
	return found

## What shuts ground to someone on foot today: the closures and every solid body, the tape included.
static func shut_tiles(map: CityMap) -> Dictionary:
	var shut := map.closed_tile_set().duplicate()
	shut.merge(map.obstructed_tiles())
	return shut

## Whether nobody on foot can get from `inside`, a point in the park, to the home: the park is
## taped shut. Open ground reaches the home by way of the park's edge until the last gap is taped.
static func is_shut(map: CityMap, inside: Vector2) -> bool:
	var field := map.walk_field(map.world_to_tile(inside), shut_tiles(map))
	return not map.reaches(field, map.home_tile_rect().position)

## The tape standing in `world` now: one `CordonTape` per taped stretch of the edge, each a static
## body the physics world blocks her with. The posts the officers plant at the stretches' ends are
## not tape: a post has no body. A piece the cordon has let go (queued to be freed) is not standing.
static func tapes(world: WorldContext) -> Array[CordonTape]:
	var found: Array[CordonTape] = []
	for piece in _pieces(world):
		if body_rect(piece).has_area():
			found.append(piece)
	return found

## The poles in `world` now: the ones the officers let go at the stretches' ends, standing or falling, each
## with no body, since the tape strung between them is what stops her.
static func posts(world: WorldContext) -> Array[CordonPole]:
	var found: Array[CordonPole] = []
	for node in world.layers().node(DrawLayer.Layer.ENTITIES).get_children():
		var pole := node as CordonPole
		if pole != null and not pole.is_queued_for_deletion():
			found.append(pole)
	return found

## Every stretch of tape standing on `world`'s entity layer.
static func _pieces(world: WorldContext) -> Array[CordonTape]:
	var found: Array[CordonTape] = []
	for node in world.layers().node(DrawLayer.Layer.ENTITIES).get_children():
		var piece := node as CordonTape
		if piece != null and not piece.is_queued_for_deletion():
			found.append(piece)
	return found

## The world rect a tape's static body covers, read off its collision shape in the tree (what the
## physics world blocks her with), or an empty rect when it has none.
static func body_rect(tape: CordonTape) -> Rect2:
	for child in tape.get_children():
		if child is StaticBody2D:
			for node in child.get_children():
				var part := node as CollisionShape2D
				if part != null and part.shape is RectangleShape2D:
					var shape: RectangleShape2D = part.shape
					return Rect2(part.global_position - shape.size * 0.5, shape.size)
	return Rect2()

## The two ends of the line a tape's body runs along, read off the body: its long side, centred. A
## stretch is about a tile long and its body `CordonTape.DEPTH` deep, so the long side is the line.
static func ends(tape: CordonTape) -> PackedVector2Array:
	var body := body_rect(tape)
	var centre := body.get_center()
	var half := Vector2(body.size.x * 0.5, 0.0) if body.size.x >= body.size.y \
			else Vector2(0.0, body.size.y * 0.5)
	return PackedVector2Array([centre - half, centre + half])

## Whether a body centred at `at` stands within `reach` of tape that is up.
static func is_beside_tape(city: City, at: Vector2, reach: float) -> bool:
	for tape in tapes(city):
		var line := ends(tape)
		if Geometry2D.get_closest_point_to_segment(at, line[0], line[1]).distance_to(at) < reach:
			return true
	return false

## Whether a step from `from` to `to` crosses tape that is up.
static func is_across_tape(city: City, from: Vector2, to: Vector2) -> bool:
	for tape in tapes(city):
		var line := ends(tape)
		if Geometry2D.segment_intersects_segment(from, to, line[0], line[1]) != null:
			return true
	return false

## The tiles of the park's edge row that open onto walkable ground, so need tape to shut the park, each
## with the side of the park it is on, going round clockwise from the north-west corner (a corner
## tile once for each side it is on). What `ParkClosure.fence()` plans the park's fence over.
static func edge_tiles_to_tape(map: CityMap, park: Vector2i) -> Array:
	var rect := ClosurePlanner.calm_area_rect(map, park)
	var runs: Array[ParkClosure] = ParkClosure.fence(map, park)
	var ring: Array = []
	for x in range(rect.position.x, rect.end.x):
		ring.append([Vector2i(x, rect.position.y), Vector2i.UP])
	for y in range(rect.position.y, rect.end.y):
		ring.append([Vector2i(rect.end.x - 1, y), Vector2i.RIGHT])
	for x in range(rect.end.x - 1, rect.position.x - 1, -1):
		ring.append([Vector2i(x, rect.end.y - 1), Vector2i.DOWN])
	for y in range(rect.end.y - 1, rect.position.y - 1, -1):
		ring.append([Vector2i(rect.position.x, y), Vector2i.LEFT])
	var needed: Array = []
	for entry: Array in ring:
		for run in runs:
			if run.outward() == entry[1] and run.covers_tile(entry[0]):
				needed.append(entry)
				break
	return needed

## How many separate runs of the park's edge that need tape are still open (not yet obstructed), going
## round it: one until the last gap is taped, then none.
static func open_gaps(map: CityMap, park: Vector2i) -> int:
	var ring := edge_tiles_to_tape(map, park)
	var open: Array[bool] = []
	for entry: Array in ring:
		open.append(not map.is_obstructed(entry[0]))
	var runs := 0
	for i in open.size():
		if open[i] and not open[(i - 1 + open.size()) % open.size()]:
			runs += 1
	if runs == 0 and not open.is_empty() and open[0]:
		runs = 1
	return runs

## Whether every edge tile that needs tape is obstructed except those of `gap`'s tiles: the tapers
## have taped all of the edge but the last gap.
static func is_only_the_gap_open(map: CityMap, park: Vector2i, gap_tiles: Array[Vector2i]) -> bool:
	for entry: Array in edge_tiles_to_tape(map, park):
		if not map.is_obstructed(entry[0]) and not gap_tiles.has(entry[0]):
			return false
	return true
