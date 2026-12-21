extends RefCounted
## Measurement probe for curly-marmot's step C, the crowd does not walk where she cannot: **where the crowd's walkers go
## beside a parked delivery van**, on today's streets (`Lattices.game()`) and on the ones the player chose
## (`Lattices.the_players_streets()`), on a street running up and one running across, the van on each sidewalk. The van
## is recorded as the day records a body (`EventSpawner.record_the_body()`, which stands it with `BodyStance.of()`) on a
## hand-drawn map of streets (`StreetMap.full()`), and a day's crowd walks round it for `SECONDS` from each of
## `MORNINGS`. One line a case:
##
##     BESIDE <streets> <up|across> <low|high> free <behind>/<in front> narrow <frames> <walkers> inside <frames>
##            passes <n> beside <walkers> near <frames> contacts <frames>
##
## - `free`: the px the van leaves on the side up the screen or to the left, and on the other, its body's half width
##   either side of where it stands;
## - `narrow`: walker-frames, and walkers, standing beside the van on its sidewalk in a strip it leaves free that is
##   narrower than she is (`SidewalkStance.HER_WIDTH`, 28px), the strip read across the sidewalk at the walker's own
##   place along it; `inside`: walker-frames inside the van's body;
## - `passes`: how many times a walker going along the van's sidewalk got from one side of it to the other, seen within
##   `PAST` of its ends on both;
## - `beside`: how many walkers came within the van's length of it on its sidewalk;
## - `near`: walker-frames on the van's sidewalk within `NEAR` px of it, and `contacts`: frames of two of them within
##   `Crowd.BUMP_RADIUS` of each other there, which is how a crowd piling up at the van would show.
##
## Not a suite: it prints rather than asserts, and runs by name on two checkouts to say what moved:
##
##     tools/test.sh probes/curly_marmot_crowd_beside_vans.gd

const Rig := preload("res://tests/crowd_street_rig.gd")
const SECONDS := 60.0
const TICK := 1.0 / 30.0
const MORNINGS: Array[int] = [1, 2, 3]
const DAY := 2
## The street running up the van stands on, and the one running across, each mid-block.
const UP_STREET := 2
const ACROSS_STREET := 3
## How far along its sidewalk from the van a walker counts as near it, in px.
const NEAR := 160.0
## How far past the van's ends a walker is still on its way past it, in px: a walker seen on one side and then on the
## other within this has walked past it, where one that left the sidewalk (at a junction, in a turn) and came back on
## the other side has not.
const PAST := 64.0

var _rig := Rig.new()

func run(t: TestRunner) -> void:
	for streets: String in ["today", "players"]:
		var lattice := Lattices.game() if streets == "today" else Lattices.the_players_streets()
		var rows := Shipped.rows() if streets == "today" \
				else EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var van := rows.by_id("delivery_van")
		for vertical: bool in [true, false]:
			for high: bool in [false, true]:
				var line := _Line.new()
				for morning in MORNINGS:
					_walk_beside(t, lattice, van, vertical, high, morning, line)
				print("BESIDE %s %s %s free %.1f/%.1f narrow %d %d inside %d passes %d beside %d near %d contacts %d"
						% [streets, "up" if vertical else "across", "high" if high else "low", line.free_low,
						line.free_high, line.narrow, line.narrow_walkers.size(), line.inside, line.passes,
						line.beside.size(), line.near, line.contacts])

## What has been counted of one case over its mornings.
class _Line extends RefCounted:
	var free_low := 0.0
	var free_high := 0.0
	var narrow := 0
	var narrow_walkers := {}
	var inside := 0
	var passes := 0
	var beside := {}
	var near := 0
	var contacts := 0

func _walk_beside(t: TestRunner, lattice: StreetLattice, van: EventDef, vertical: bool, high: bool, morning: int,
		line: _Line) -> void:
	var map := StreetMap.full(5, [], lattice)
	var street := lattice.streets(vertical)
	var cross := lattice.cross_streets(vertical)
	var index := UP_STREET if vertical else ACROSS_STREET
	var curb := street.curb_lanes()[1 if high else 0]
	var across := CrowdLanes.lane_centre(street, index, curb)
	# On the middle of a tile along the street, as the day places a body.
	var middle_tile := cross.block_middle(3)
	var along := (cross.px_of(middle_tile) + cross.px_of(middle_tile + 1)) * 0.5
	var at := Vector2(across, along) if vertical else Vector2(along, across)
	var way := Vector2.DOWN if vertical else Vector2.RIGHT
	var stance := BodyStance.of(map, van, at, way)
	_spawner_on(map).record_the_body(1, van, at, way)
	var low_edge := street.sidewalk_middle_px(curb) - street.sidewalk_px() * 0.5
	var stands := street.into_px(stance.center().x if vertical else stance.center().y) - low_edge
	line.free_low = stands - van.body().half_across_its_street()
	line.free_high = street.sidewalk_px() - stands - van.body().half_across_its_street()
	var reach := 0.0
	for piece in stance.pieces():
		reach = maxf(reach, absf((piece.center() - stance.center()).dot(way)) + piece.ground_shape().reach())
	var center_along := stance.center().dot(way)
	var crowd := _rig.a_crowd(t, map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("beside-vans:%d" % morning)
	crowd.start_day(DAY, rng, stance.center())
	crowd.use_focus(FakeCrowdFocus.new(stance.center()))
	var side := {}
	for frame in roundi(SECONDS / TICK):
		crowd.step(TICK)
		var on_it: Array[Vector2] = []
		for agent in crowd.agents():
			if agent.is_car():
				continue
			var place := agent.position
			var coordinate := place.x if vertical else place.y
			var into := street.into_px(coordinate)
			if street.index_at_px(coordinate) != index or into < low_edge or into > low_edge + street.sidewalk_px():
				side.erase(agent)
				continue
			var off := place.dot(way) - center_along
			if absf(off) > NEAR:
				side.erase(agent)
				continue
			line.near += 1
			on_it.append(place)
			if absf(off) > reach + PAST:
				side.erase(agent)
				continue
			if absf(off) > reach:
				var now := signf(off)
				if side.has(agent) and side[agent] != now and agent.travelling_vertically() == vertical:
					line.passes += 1
				side[agent] = now
				continue
			var strip := _strip_at(stance, place, vertical, street.start_px(index) + low_edge, street.sidewalk_px())
			if strip == INF:
				continue
			line.beside[agent] = true
			if strip < 0.0:
				line.inside += 1
			elif strip < SidewalkStance.HER_WIDTH:
				line.narrow += 1
				line.narrow_walkers[agent] = true
		for i in on_it.size():
			for j in range(i + 1, on_it.size()):
				if on_it[i].distance_to(on_it[j]) < Crowd.BUMP_RADIUS:
					line.contacts += 1
	_rig.free_crowd(crowd)

## The width of the strip of its sidewalk a walker at `place` stands in, read across the sidewalk at its own place along
## it from the body's pieces (`GroundShape.covers()`, a px at a time from `from`, `width` px): the free px between the
## body and an edge of the sidewalk or another piece, `-1` where the body covers `place` itself, and `INF` where the
## body leaves the whole sidewalk free there.
static func _strip_at(stance: BodyStance, place: Vector2, vertical: bool, from: float, width: float) -> float:
	var walker := place.x if vertical else place.y
	if _covered(stance, place, walker, vertical):
		return -1.0
	var low := walker
	while low > from and not _covered(stance, place, low - 1.0, vertical):
		low -= 1.0
	var high := walker
	while high < from + width and not _covered(stance, place, high + 1.0, vertical):
		high += 1.0
	if low <= from and high >= from + width:
		return INF
	return high - low

static func _covered(stance: BodyStance, place: Vector2, across: float, vertical: bool) -> bool:
	var point := Vector2(across, place.y) if vertical else Vector2(place.x, across)
	for piece in stance.pieces():
		if piece.ground_shape().covers(point, piece.center(), piece.axis()):
			return true
	return false

## A spawner over `map`, which records a body the way a live one is recorded.
static func _spawner_on(map: CityMap) -> EventSpawner:
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows()).on(map))
	return EventSpawner.new(world, WarningBoard.new(world))
