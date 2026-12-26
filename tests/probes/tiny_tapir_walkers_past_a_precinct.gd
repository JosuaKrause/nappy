extends "res://tests/crowd_street_rig.gd"
## Measures where the crowd's walkers go at the end of a precinct (the entry tiny-tapir): on hand-drawn streets of both
## widths (`Lattices.square_tiles()`, `Lattices.the_players_streets()`) with a precinct up the screen and one across it,
## `SEEDS` crowds of a minute each round an end of each precinct. A line `PAST` a width and a direction gives:
##
## - `road`: walker-frames on a road tile, which no crosswalk is, split into walkers whose own lane is down the road and
##   the rest;
## - `middle`: the walkers on the precinct's middle lanes, a frame;
## - `sidewalk`: walkers a frame on a tile of the two sidewalks of the precinct's street, by how far past the
##   precinct's end the tile is: up to five tiles past the junction, and the rest of the block; and on the same
##   stretches of the street two over, which has no precinct;
## - `near`: pairs of walkers closer than a contact (`Crowd.BUMP_RADIUS`) a walker, in the precinct's last five tiles
##   and in the five before them, and in the first five past the junction; `curb`: the share of those on the two lanes
##   along the curbs;
## - `side`: the furthest a walker goes sideways in a tick, in px; `still`: walker-frames standing.
##
##     tools/test.sh probes/tiny_tapir_walkers_past_a_precinct.gd

const SEEDS := 6
const TICK := 1.0 / 30.0
const SECONDS := 60.0
const PRECINCTS: Array[Vector4i] = [Vector4i(1, 3, 3, 5), Vector4i(0, 5, 5, 7)]
const TILES := 5

func run(t: TestRunner) -> void:
	for row: Array in [["today's", Lattices.square_tiles()], ["the player's", Lattices.the_players_streets()]]:
		for span in PRECINCTS:
			var found := {}
			for seed_value in SEEDS:
				_go_about(t, row[1], span, seed_value + 1, found)
			_say(row[0], span, found)
	t.check(true, "measured")

func _go_about(t: TestRunner, lattice: StreetLattice, span: Vector4i, seed_value: int, found: Dictionary) -> void:
	var map := StreetMap.full(5, [span] as Array[Vector4i], lattice)
	var vertical := span.x == 1
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	# The junction past the precinct's last block, and its px along the street.
	var ends := crossing.start_px(span.w + 1)
	var road_from := crossing.px_of(crossing.start_of(span.w + 1) + crossing.road_start())
	var across := street.start_px(span.y) + street.width_px() * 0.5
	var crowd := a_crowd(t, map)
	var focus := Vector2(across, ends) if vertical else Vector2(ends, across)
	crowd.start_day(2, _rng(seed_value), focus)
	crowd.use_focus(FakeCrowdFocus.new(focus))
	var was: Dictionary[CrowdAgent, Vector2] = {}
	var tile := float(Tuning.TILE_SIZE)
	var past := crossing.end_px(span.w + 1)
	for frame in roundi(SECONDS / TICK):
		crowd.step(TICK)
		_add(found, "frames", 1)
		var zones: Dictionary[String, PackedVector2Array] = {"before": [], "last": [], "past": []}
		for agent in crowd.agents():
			if agent.is_car():
				continue
			var at := agent.position
			var up := agent.travelling_vertically()
			var stood: Vector2 = was.get(agent, Vector2.INF)
			was[agent] = at
			if at.distance_to(stood) < 12.0:
				var step := at - stood
				found["side"] = maxf(found.get("side", 0.0), absf(step.x if up else step.y))
				_add(found, "still", int(step.length() < 0.01))
			if map.tile_type_at_world(at) == GameEnums.TileType.ROAD:
				_add(found, "road of a lane" if lattice.streets(up).is_road(agent.lane().lane_index()) else "road else", 1)
			if up != vertical:
				continue
			var along := at.y if vertical else at.x
			var corridor := agent.lane().corridor_index()
			if corridor == span.y:
				if along < road_from:
					_add(found, "middle", int(street.is_road(agent.lane().lane_index())))
					_add(found, "precinct", 1)
				if along >= past and along < past + TILES * tile and map.tile_type_at_world(at) == GameEnums.TileType.SIDEWALK:
					_add(found, "curb", int(street.lane(agent.lane().lane_index()).is_inner()))
				for zone: Array in [["before", road_from - 10.0 * tile], ["last", road_from - 5.0 * tile], ["past", past]]:
					if along >= float(zone[1]) and along < float(zone[1]) + TILES * tile:
						zones[zone[0]].append(at)
			for named: Array in [["ours", span.y], ["other", span.y - 2]]:
				if corridor != named[1] or along < past or map.tile_type_at_world(at) != GameEnums.TileType.SIDEWALK:
					continue
				_add(found, "%s %s" % [named[0], "near" if along < past + TILES * tile else "far"], int(along < past + (TILES + 5) * tile))
		for zone: String in zones:
			var there := zones[zone]
			_add(found, zone, there.size())
			for i in there.size():
				for j in range(i + 1, there.size()):
					_add(found, zone + " pairs", int(there[i].distance_to(there[j]) < Crowd.BUMP_RADIUS))
	free_crowd(crowd)

func _say(widths: String, span: Vector4i, found: Dictionary) -> void:
	var frames := float(found["frames"])
	var of := func(what: String) -> float: return float(found.get(what, 0))
	print("PAST %s streets, precinct %s: road %d of a lane down it and %d else; middle %.2f of %.2f walkers in the precinct;"
			% [widths, "up" if span.x == 1 else "across", of.call("road of a lane"), of.call("road else"),
			of.call("middle") / frames, of.call("precinct") / frames]
			+ " sidewalk past it %.2f near, %.2f far, two streets over %.2f, %.2f;"
			% [of.call("ours near") / frames, of.call("ours far") / frames, of.call("other near") / frames, of.call("other far") / frames])
	print("PAST      near: before %.3f of %.2f, last %.3f of %.2f, past %.3f of %.2f; curb %.2f; side %.2f px; still %d"
			% [of.call("before pairs") / maxf(of.call("before"), 1.0), of.call("before") / frames, of.call("last pairs") / maxf(of.call("last"), 1.0),
			of.call("last") / frames, of.call("past pairs") / maxf(of.call("past"), 1.0), of.call("past") / frames,
			of.call("curb") / maxf(of.call("ours near"), 1.0), of.call("side"), of.call("still")])

static func _add(found: Dictionary, what: String, by: int) -> void:
	found[what] = int(found.get(what, 0)) + by

static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng
