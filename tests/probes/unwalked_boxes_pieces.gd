extends RefCounted
## **What the line rule's pieces are, and where her line fails among them**, over the cities and days of
## `placement_rows.gd` (`PlacementProbeDay`, each day handed its tutorial route as the game hands it): for each
## day and city, the boxes the corridor's list names (`Corridor.route_junctions()`) and the home street's two,
## which is what `RouteLineGround` took a piece of before it kept only the boxes she walks to, against the
## pieces the ground holds (`RouteLineGround._route_pieces()`), and for each piece whether her line survives
## with everything the day placed standing (`_flood_among()` with no candidate) and, where it does not, what
## alone restores it. Prints `ZP` progress lines, `ZQ <day> <key> <count>` lines summed over the cities of a
## day, `ZX` for each piece whose line fails, and `ZE` for the named examples of the entry tawny-moose.
##
## Spoilers and scars, which no rule judges, are told apart from the rows the rules judged by a scratch hook in
## `DawnContext.keeps_the_routes()` that appends the plan it was asked to `Engine.get_meta("zz_unjudged")`
## (never committed); without it they are counted with the rows.
##
## Environment: ZQ_DAYS "1:14", ZQ_SEEDS 40.

## The examples the entry names: "day:seed" to the junctions looked at.
const EXAMPLES := {
	"2:2": [Vector2i(4, 9)],
	"5:7": [Vector2i(3, 8)],
	"5:10": [Vector2i(5, 2)],
	"2:4": [Vector2i(1, 9), Vector2i(2, 9)],
}

var _counts := {}

func run(t: TestRunner) -> void:
	var span := _env("ZQ_DAYS", "1:14").split(":")
	var seeds := int(_env("ZQ_SEEDS", "40"))
	var started := Time.get_ticks_msec()
	for day in range(int(span[0]), int(span[1]) + 1):
		_counts = {}
		for i in seeds:
			_one(t, day, i)
			print("ZP day %d seed %d at %d s" % [day, i, (Time.get_ticks_msec() - started) / 1000])
		var keys := _counts.keys()
		keys.sort()
		for key: String in keys:
			print("ZQ %d %s %s" % [day, key, _counts[key]])
	t.check(true, "a probe asserts nothing")

func _env(name: String, otherwise: String) -> String:
	var value := OS.get_environment(name)
	return value if value != "" else otherwise

func _add(key: String, by := 1) -> void:
	_counts[key] = int(_counts.get(key, 0)) + by

func _one(t: TestRunner, day: int, i: int) -> void:
	var unjudged: Array = []
	Engine.set_meta("zz_unjudged", unjudged)
	var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t, true)
	var all: Array[EventPlan] = the_day.placements()
	Engine.remove_meta("zz_unjudged")
	all.append_array(the_day._standing)
	var map := the_day.map
	var corridor := the_day.corridor
	var seals := {}
	for seal in the_day._seals:
		seals[seal] = true
	var spoilers := {}
	for plan: EventPlan in unjudged:
		spoilers[plan] = true

	# What the corridor's list and the home street name, as main took pieces of them.
	var home := corridor.street_it_starts_in()
	var listed: Array[Vector2i] = corridor.route_junctions().duplicate()
	if home:
		for junction: Vector2i in [home.a, home.b]:
			if not listed.has(junction):
				listed.append(junction)
	var old_phantoms := 0
	for junction in listed:
		if _kind_of(map, corridor, junction, home) == "phantom":
			old_phantoms += 1
	_add("listed boxes", listed.size())
	_add("listed boxes no route cell in them and not the home street's", old_phantoms)

	_density(the_day, all)
	var ground := RouteLineGround.new(map, corridor)
	var pieces: Array[RouteLineGround._Piece] = ground._route_pieces()
	var held := {}
	for index in pieces.size():
		var piece := pieces[index]
		var junction := _junction_of(piece, listed, map)
		held[junction] = true
		var kind := _kind_of(map, corridor, junction, home)
		if kind == "phantom":
			kind = "walked-to"
		_add("pieces %s" % kind)
		var near: RouteLineGround._Standing = ground._read_standing(all, index, piece, null)
		var survives: bool = ground._flood_among(piece, null, near).survives
		if not survives:
			var cause := "nothing-stands" if near.plans.is_empty() else "several"
			for plan in near.plans:
				var without: Array[EventPlan] = all.duplicate()
				without.erase(plan)
				var rest: RouteLineGround._Standing = ground._read_standing(without, index, piece, null)
				if ground._flood_among(piece, null, rest).survives:
					cause = "seal" if seals.has(plan) else ("spoiler" if spoilers.has(plan) \
							else ("wall-plan" if plan in the_day._standing else "judged"))
					break
			_add("line-cut %s %s" % [kind, cause])
			print("ZX day %d seed %d junction %s %s | standing near %d | cause %s" % [day, i, junction, kind,
					near.plans.size(), cause])
	var example_key := "%d:%d" % [day, i]
	if EXAMPLES.has(example_key):
		for junction: Vector2i in EXAMPLES[example_key]:
			var found := held.has(junction)
			var verdict := "no piece"
			if found:
				verdict = "a piece"
				for index in pieces.size():
					if _junction_of(pieces[index], listed, map) == junction:
						var near: RouteLineGround._Standing = ground._read_standing(all, index, pieces[index], null)
						verdict += ", her line %s with the plans standing, %d arms" % [
								"survives" if ground._flood_among(pieces[index], null, near).survives else "FAILS",
								pieces[index].arms.size()]
			print("ZE day %d seed %d junction %s: %s" % [day, i, junction, verdict])
	the_day.city.free()

## **The four counts of balance's density**, summed over the cities: what the day placed, what of it lies on a
## tile a route's cell stands on, and, over each cell of the route tree, how many placed plans lie within
## the stream radius and on screen at once (the sum over cells, and the most in one).
func _density(the_day: PlacementProbeDay, all: Array[EventPlan]) -> void:
	var map := the_day.map
	var tree := the_day.tree()
	var placed: Array[EventPlan] = []
	for plan in all:
		if plan.is_placed() and not plan in the_day._standing:
			placed.append(plan)
	_add("density days")
	_add("density placed", placed.size())
	for plan in placed:
		if the_day.corridor.depth(map.world_to_tile(plan.placed_at())) == 0:
			_add("density met-on-a-route-tile", 1)
	var radius := Tuning.EVENT_STREAM_RADIUS
	var half := Tuning.VIEW_HALF_EXTENT
	var most_stream := 0
	var most_screen := 0
	for cell in tree.cells():
		var her := tree.cell_centre(cell)
		var in_stream := 0
		var on_screen := 0
		for plan in placed:
			var d := plan.placed_at() - her
			if absf(d.x) > radius or absf(d.y) > radius:
				continue
			if d.length() <= radius:
				in_stream += 1
			if absf(d.x) <= half.x and absf(d.y) <= half.y:
				on_screen += 1
		most_stream = maxi(most_stream, in_stream)
		most_screen = maxi(most_screen, on_screen)
		_add("density cells")
		_add("density live-in-stream-sum", in_stream)
		_add("density on-screen-sum", on_screen)
	_add("density live-in-stream-most-in-a-city-summed", most_stream)
	_add("density on-screen-most-in-a-city-summed", most_screen)

## Which route-junction box a piece is the piece of: the one its first open box tile is in (a box with no open
## tile answers (-1, -1)).
func _junction_of(piece: RouteLineGround._Piece, _listed: Array[Vector2i], _map: CityMap) -> Vector2i:
	if piece.box.is_empty():
		return Vector2i(-1, -1)
	return CityMap.junction_at(piece.box[0])

## "home" for an end of the home street, "crossed" where a route cell stands in the box, else "phantom".
func _kind_of(_map: CityMap, corridor: Corridor, junction: Vector2i, home: StreetNetwork.Segment) -> String:
	if home and (home.a == junction or home.b == junction):
		return "home"
	var box := CityMap.junction_box_rect(junction)
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if corridor.carries_a_route(Vector2i(x, y)):
				return "crossed"
	return "phantom"
