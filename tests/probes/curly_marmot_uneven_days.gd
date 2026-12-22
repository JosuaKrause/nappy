extends RefCounted
## **Days run on tiles that are not square** (curly-marmot, step U): the same cities and days planned and walked on
## today's lattice and on the one of the widths the player chose (`Lattices.the_players_streets()`, tiles 36 to 48 px
## across a street), and five questions asked of the running game on each, so the two answers can be compared by kind
## and by rate. The two lattices do not plan the same city, so nothing is compared place by place.
##
## Each city is generated on the lattice and built as the game builds it (`RunCity.build()`, its rows made for its
## streets), each day planned as the game plans it (`City.start_day()`, then `EventManager.start_day()`, which plans the
## closures, the region's wall and doors, the seals and the dawn and records every body), and every unit of the day drawn
## (`EventManager.draw_the_ground_round()` over the whole map). Then:
##
## - `STANDS`: every placed thing stands on a tile of the kind its row asks for (`EventDef.stands_on()`), read where its
##   body stands (`BodyStance.of_plan()`) and where it was put, and none outside the map; the street trees on a sidewalk.
## - `DEEP`: what reaches into a building or out of the map, by row, how many bodies and how many px deep at most: every
##   solid piece's ground (`GroundShape.covers()`) sampled every `SAMPLE` px, a sample on a tile she cannot walk counted
##   by its distance to the nearest tile she can.
## - `ROUTE`: every route of the day's tree (`RouteTree.branches()`) still joins its home end to its calm end over tiles
##   she may stand on (`WorldMap.passable()`, `Mover.on_foot()`) with the day's bodies on record, and over ground her
##   body fits through: cells of `CELL` px on an open tile of the route whose middle (`_cell_middle()`) keeps
##   `Tuning.PLAYER_BODY_RADIUS` from every tile that is not open and from every solid piece standing still
##   (`BodyStance.of_plan()`), a door's bodies aside, since she is let through a door. On the first `WALKS_A_DAY`
##   routes that fit, she, the rig of `scenes/player/stroller.tscn`, walks that way whole, from the home's end to the
##   calm end and back, sliding along what she meets, the events streamed in round her as she goes (`_walk()`).
##   `WALK stopped` names each place she is held, its seed, day and tile and what held her: what holds her where her
##   body fits is what the plan does not know of. Apart from it, `WALK turned-at` counts the legs whose end her pram,
##   ahead of her, met first, and `WALK through-a-door` the doors whose bodies held her, which the game holds her at
##   and lets her through.
## - `SEAL`: every hard seal and every region wall leaves no strip of 28 px or more across its street
##   (`SpanningStreets.pieces_of()`), and every soft seal leaves none on the sidewalk it stands on and leaves its
##   roadway open.
## - `CROWD`: the crowd started at her doorstep and stepped `CROWD_SECONDS`: walkers on a tile she cannot walk, walkers
##   on a roadway outside a crosswalk, cars with part of their body off the road and cars with part of it in a building,
##   by frames sampled.
##
## Each failure of a kind prints one `AT` line, up to `EXAMPLES` a kind, with its seed, day and tile.
##
## Not a suite, it prints rather than asserts: `tools/test.sh probes/curly_marmot_uneven_days.gd`, with
## `UNEVEN_LATTICE=game` or `players` for one lattice alone, `UNEVEN_CITIES=n` for more cities than `CITIES` and
## `UNEVEN_SEED=s` for the one city of seed `s`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER := preload("res://scenes/player/stroller.tscn")
const BASE := 52001
const STEP := 97
const CITIES := 3
## Two days of each act.
const DAYS: Array[int] = [2, 3, 5, 6, 9, 10, 12, 13]
## She fits through a strip of this many px.
const HER_WIDTH := 28.0
## How far apart the samples of a body's ground are, in px.
const SAMPLE := 2.0
## Her step on a walk, in px, and how near a tile's middle she has to come.
const WALK_STEP := 4.0
const ARRIVED := 6.0
## What the engine's margin round a body adds to how far short the pram holds her, in px.
const PRAM_MARGIN := 1.0
## How fine her way is planned, in px, and every how many of its cells she is walked to.
const CELL := 6.0
const WAYPOINT_EVERY := 4
## How many of the day's routes she walks.
const WALKS_A_DAY := 3
const CROWD_SECONDS := 20.0
const TICK := 1.0 / 30.0
## How many `AT` lines a kind of failure prints.
const EXAMPLES := 6

## Counts by key, and the `AT` lines of each kind.
var _counts: Dictionary[String, float] = {}
var _examples: Dictionary[String, int] = {}
var _lattice_name := ""

func run(t: TestRunner) -> void:
	var seeds: Array[int] = []
	for i in maxi(CITIES, int(OS.get_environment("UNEVEN_CITIES"))):
		seeds.append(BASE + i * STEP)
	if OS.get_environment("UNEVEN_SEED") != "":
		seeds = [int(OS.get_environment("UNEVEN_SEED"))]
	var which := OS.get_environment("UNEVEN_LATTICE")
	var lattices: Dictionary[String, StreetLattice] = {}
	if which != "players":
		lattices["today"] = Lattices.game()
	if which != "game":
		lattices["players"] = Lattices.the_players_streets()
	for name: String in lattices:
		_counts.clear()
		_examples.clear()
		_lattice_name = name
		var started := Time.get_ticks_msec()
		for city_seed in seeds:
			await _a_city(t, lattices[name], city_seed)
		var keys := _counts.keys()
		keys.sort()
		for key: String in keys:
			print("%s %s %s" % [key.get_slice(" ", 0), name, key.substr(key.find(" ") + 1) + " " + _number(_counts[key])])
		print("DONE %s %d cities %d days %d ms" % [name, seeds.size(), DAYS.size(), Time.get_ticks_msec() - started])

static func _number(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value

func _count(key: String, by := 1.0) -> void:
	_counts[key] = _counts.get(key, 0.0) + by

func _most(key: String, value: float) -> void:
	_counts[key] = maxf(_counts.get(key, 0.0), value)

## One `AT` line of the kind `kind`, while it has printed fewer than `EXAMPLES`.
func _at(kind: String, city_seed: int, day: int, tile: Vector2i, what: String) -> void:
	_examples[kind] = _examples.get(kind, 0) + 1
	if _examples[kind] <= EXAMPLES:
		print("AT %s %s seed %d day %d tile %s %s" % [_lattice_name, kind, city_seed, day, tile, what])

func _a_city(t: TestRunner, lattice: StreetLattice, city_seed: int) -> void:
	var map := CityGenerator.generate(city_seed, lattice)
	var city := RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(city_seed), map)
	var events := RunCity.events(city)
	_ask_the_trees(map, city_seed)
	for day in DAYS:
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), day)
		var closures := RandomNumberGenerator.new()
		closures.seed = hash("uneven-closures:%d:%d" % [city_seed, day])
		city.start_day(state, day, closures)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("uneven-events:%d:%d" % [city_seed, day])
		var consumed: Array[String] = []
		events.start_day(DaySpec.for_day(day), rng, consumed, map.doorstep_world_position())
		await _let_the_day_before_go(t, city)
		events.draw_the_ground_round(map.world_size() * 0.5, map.world_size().length())
		var plans: Array[EventPlan] = []
		for plan in events.plans():
			if plan.is_placed():
				plans.append(plan)
		_count("DAYS days")
		_count("PLACED plans", plans.size())
		_ask_where_things_stand(map, plans, city_seed, day)
		_ask_what_reaches_in(map, plans, city_seed, day)
		_ask_the_seals(map, plans, city_seed, day)
		_ask_the_routes(city, map, plans, city_seed, day)
		_ask_the_crowd(city, map, day, city_seed)
	city.free()

## **Lets a frame pass with the city held still**, so that what the start of a day took out of the day before
## (`EventManager._clear()`, each event by `EventInstance.take_out()`, a `queue_free()`) is gone, its body with it, as
## the frames between two days make it gone in the game. Without it every day's bodies stood on into the next days'
## walks, since the probe ran in one frame. Nothing in the city ticks in the frame.
func _let_the_day_before_go(t: TestRunner, city: City) -> void:
	city.process_mode = Node.PROCESS_MODE_DISABLED
	await t.get_tree().process_frame
	city.process_mode = Node.PROCESS_MODE_INHERIT

# ------------------------------------------------------------------------------ where it stands ---

## The street trees, which stand for the run.
func _ask_the_trees(map: CityMap, city_seed: int) -> void:
	for tree in map.fixtures().of_kind(Fixture.Kind.STREET_TREE):
		var tile := map.world_to_tile(tree.place())
		_count("STANDS trees")
		if tile != tree.tile() or not map.in_bounds(tile) or map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
			_count("STANDS tree-astray")
			_at("tree-astray", city_seed, 0, tile, "on %s" % _ground(map, tile))

func _ground(map: CityMap, tile: Vector2i) -> String:
	if not map.in_bounds(tile):
		return "outside"
	return GameEnums.TileType.keys()[map.tile_at(tile)]

func _ask_where_things_stand(map: CityMap, plans: Array[EventPlan], city_seed: int, day: int) -> void:
	for plan in plans:
		var kind := _kind_of(plan)
		_count("STANDS %s" % kind)
		var put := map.world_to_tile(plan.placed_at())
		if not _stands_on_its_ground(map, plan, kind, put):
			_count("STANDS put-astray %s %s on %s" % [kind, plan.row_id(), _ground(map, put)])
			_at("put-astray", city_seed, day, put, "%s %s on %s" % [kind, plan.row_id(), _ground(map, put)])
		if not plan.row().has_a_body():
			continue
		var stands := map.world_to_tile(BodyStance.of_plan(map, plan).center())
		_count("STANDS bodies")
		if not _stands_on_its_ground(map, plan, kind, stands):
			_count("STANDS body-astray %s %s on %s" % [kind, plan.row_id(), _ground(map, stands)])
			_at("body-astray", city_seed, day, stands, "%s %s on %s" % [kind, plan.row_id(), _ground(map, stands)])

## What placed `plan`: a region door or its wall, a seal, a mast, an ambient row, or a row the day drew.
static func _kind_of(plan: EventPlan) -> String:
	if plan.is_door():
		return "door"
	if plan.is_in_the_wall():
		return "wall"
	if plan.mast_id() != "":
		return "mast"
	if plan.is_ambient():
		return "ambient"
	return "seal" if plan.is_a_fixed_part() else "row"

## Whether `tile` is ground `plan` may stand on: a street's for a door, the wall and a seal, which stand across their
## street, and the kind its row asks for (`EventDef.stands_on()`) for anything else.
static func _stands_on_its_ground(map: CityMap, plan: EventPlan, kind: String, tile: Vector2i) -> bool:
	if not map.in_bounds(tile):
		return false
	var ground := map.tile_at(tile)
	if kind in ["door", "wall", "seal"]:
		return ground in [GameEnums.TileType.SIDEWALK, GameEnums.TileType.ROAD, GameEnums.TileType.CROSSING,
				GameEnums.TileType.ALLEY]
	return plan.row().stands_on(ground)

# ------------------------------------------------------------------------------- what reaches in ---

func _ask_what_reaches_in(map: CityMap, plans: Array[EventPlan], city_seed: int, day: int) -> void:
	for plan in plans:
		if not plan.row().has_a_body() or not plan.stands_as_a_fixed_body():
			continue
		var deepest := 0.0
		var deepest_at := Vector2i.ZERO
		var outside := false
		for piece in BodyStance.of_plan(map, plan).pieces():
			var shape := piece.ground_shape()
			var reach := shape.reach()
			var x := -reach
			while x <= reach:
				var y := -reach
				while y <= reach:
					var point := piece.center() + Vector2(x, y)
					if shape.covers(point, piece.center(), piece.axis()):
						outside = outside or not map.in_bounds(map.world_to_tile(point))
						var depth := _depth_in(map, point)
						if depth > deepest:
							deepest = depth
							deepest_at = map.world_to_tile(point)
					y += SAMPLE
				x += SAMPLE
		if deepest > 0.0:
			var key := "DEEP %s" % plan.row_id()
			_count(key + " bodies")
			_most(key + " px", deepest)
			_at("deep", city_seed, day, deepest_at, "%s %.1f px" % [plan.row_id(), deepest])
		if outside:
			_count("DEEP %s outside-the-map" % plan.row_id())
			_at("outside-the-map", city_seed, day, map.world_to_tile(plan.placed_at()), plan.row_id())

## How far `point` lies inside ground she cannot walk: 0 on a tile she can, otherwise its distance to the nearest tile
## she can within two tiles, or 64 where none is.
func _depth_in(map: CityMap, point: Vector2) -> float:
	var tile := map.world_to_tile(point)
	if map.in_bounds(tile) and map.is_walkable(tile):
		return 0.0
	var grid := map.grid()
	var nearest := INF
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var other := tile + Vector2i(dx, dy)
			if map.in_bounds(other) and map.is_walkable(other):
				var rect := grid.rect_of(Rect2i(other, Vector2i.ONE))
				nearest = minf(nearest, point.distance_to(point.clamp(rect.position, rect.end)))
	return minf(nearest, 64.0)

# ---------------------------------------------------------------------------------------- seals ---

func _ask_the_seals(map: CityMap, plans: Array[EventPlan], city_seed: int, day: int) -> void:
	var held := map.held_streets()
	var soft := map.soft_sealed_tiles()
	for segment in map.street_network().segments():
		var hard := held.is_for(segment.key(), HeldStreets.Why.SEAL) or held.is_for(segment.key(), HeldStreets.Why.WALL)
		var soft_bands: Array[Rect2i] = []
		for band in map.lattice().sidewalk_bands(segment.tile_rect(), segment.horizontal):
			for tile in _tiles(band):
				if soft.has(tile):
					soft_bands.append(band)
					break
		if not hard and soft_bands.is_empty():
			continue
		var world := map.tile_rect_to_world(segment.tile_rect())
		var direction := "across" if segment.horizontal else "up"
		if hard:
			var by_place: Dictionary[int, Array] = {}
			for plan in plans:
				if not plan.row().has_a_body() or not plan.stands_as_a_fixed_body() \
						or not world.has_point(plan.placed_at()):
					continue
				var along := roundi(plan.placed_at().x if segment.horizontal else plan.placed_at().y)
				if not by_place.has(along):
					by_place[along] = [] as Array[EventPlan]
				by_place[along].append(plan)
			var why := "wall" if held.is_for(segment.key(), HeldStreets.Why.WALL) else "hard"
			for along in by_place:
				var bodies: Array[EventPlan] = []
				bodies.assign(by_place[along])
				var gap := SpanningStreets.widest_gap(segment, SpanningStreets.pieces_of(map, segment, bodies))
				var key := "SEAL %s %s %s" % [why, bodies[0].row_id(), direction]
				_count(key + " streets")
				_most(key + " widest", gap)
				if gap >= HER_WIDTH:
					_count(key + " open")
					_at("seal-open", city_seed, day, map.world_to_tile(bodies[0].placed_at()),
							"%s %s %.1f px" % [why, bodies[0].row_id(), gap])
			continue
		for band in soft_bands:
			var rect := map.tile_rect_to_world(band)
			var bodies: Array[EventPlan] = []
			for plan in plans:
				if plan.row().has_a_body() and plan.stands_as_a_fixed_body() and rect.has_point(plan.placed_at()):
					bodies.append(plan)
			if bodies.is_empty():
				continue
			var from := SpanningStreets.across(map, segment, rect.position)
			var to := from + (rect.size.y if segment.horizontal else rect.size.x)
			var key := "SEAL soft %s %s" % [bodies[0].row_id(), direction]
			_count(key + " sidewalks")
			var reaches := SpanningStreets.pieces_of(map, segment, bodies)
			var strip := _widest_between(reaches, from, to)
			_most(key + " widest", strip)
			if strip >= HER_WIDTH:
				_count(key + " open")
				_at("soft-open", city_seed, day, band.position, "%s %.1f px" % [bodies[0].row_id(), strip])
			var street := segment.section()
			var road_from := street.sidewalk_px()
			var road_strip := _widest_between(reaches, road_from, road_from + street.road_px())
			if road_strip < HER_WIDTH:
				_count(key + " road-shut")
				_at("soft-road-shut", city_seed, day, band.position, "%s %.1f px" % [bodies[0].row_id(), road_strip])

## The widest strip between `from` and `to` that none of `reaches` covers.
static func _widest_between(reaches: Array[Vector2], from: float, to: float) -> float:
	var spans: Array[Vector2] = []
	for reach in reaches:
		spans.append(Vector2(reach.x - reach.y, reach.x + reach.y))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var covered_to := from
	var widest := 0.0
	for span in spans:
		widest = maxf(widest, minf(span.x, to) - covered_to)
		covered_to = maxf(covered_to, span.y)
	return maxf(widest, to - covered_to)

static func _tiles(rect: Rect2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			tiles.append(Vector2i(x, y))
	return tiles

# --------------------------------------------------------------------------------------- routes ---

func _ask_the_routes(city: City, map: CityMap, plans: Array[EventPlan], city_seed: int, day: int) -> void:
	var tree := city.streets().route_tree()
	var walks := 0
	var blockers := _blockers(map, plans)
	for branch in tree.branches():
		for route: Array in branch.routes:
			_count("ROUTE routes")
			var first: Vector2i = route[0]
			var calm_end := map.route_cells().rect_of(first).position
			if _tile_path(map, route, Mover.on_foot()).is_empty():
				var why := "by its ground: %s" % [_cut_of(map, route)] if _tile_path(map, route, Mover.of(Mover.GROUND
						| Mover.POSTS | Mover.CLOSED | Mover.SOFT_SEALS)).is_empty() \
						else "by the bodies on record: %s" % [_recorded_on(map, route, plans)]
				_count("ROUTE unreached-on-the-tiles")
				_at("unreached-on-the-tiles", city_seed, day, calm_end, "branch to %s %s" % [branch.area, why])
			var path := _her_path(map, route, blockers)
			if path.is_empty():
				_count("ROUTE shut-to-her-body")
				_at("shut-to-her-body", city_seed, day, calm_end, "branch to %s, %s" % [branch.area, _last_reached])
				continue
			if walks < WALKS_A_DAY:
				walks += 1
				_walk(city, map, path, city_seed, day)

## The tiles from a tile of the last cell of `route` (the home's end) to one of its first (the calm end), each a step
## from the one before over tiles of the route's cells `mover` may stand on, or none where there is no such way.
func _tile_path(map: CityMap, route: Array, mover: Mover) -> Array[Vector2i]:
	var cells := map.route_cells()
	var allowed := {}
	for cell: Vector2i in route:
		for tile in _tiles(cells.rect_of(cell)):
			if map.passable(tile, mover):
				allowed[tile] = true
	var ends := {}
	for tile in _tiles(cells.rect_of(route[0])):
		if allowed.has(tile):
			ends[tile] = true
	var came_from: Dictionary[Vector2i, Vector2i] = {}
	var queue: Array[Vector2i] = []
	for tile in _tiles(cells.rect_of(route[route.size() - 1])):
		if allowed.has(tile):
			came_from[tile] = tile
			queue.append(tile)
	var head := 0
	while head < queue.size():
		var tile := queue[head]
		head += 1
		if ends.has(tile):
			var path: Array[Vector2i] = [tile]
			while came_from[path[0]] != path[0]:
				path.push_front(came_from[path[0]])
			return path
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next := tile + step
			if allowed.has(next) and not came_from.has(next):
				came_from[next] = tile
				queue.append(next)
	return []

## **What cuts `route` short on its ground alone**: the tiles of its cells next to the ground walked from its home end
## that she may not stand on, counted by why: the tile's kind where it is not walkable, else a closure, a soft seal or a
## post.
func _cut_of(map: CityMap, route: Array) -> Dictionary:
	var cells := map.route_cells()
	var on_route := {}
	for cell: Vector2i in route:
		for tile in _tiles(cells.rect_of(cell)):
			on_route[tile] = true
	var ground := Mover.of(Mover.GROUND | Mover.POSTS | Mover.CLOSED | Mover.SOFT_SEALS)
	var seen := {}
	var queue: Array[Vector2i] = []
	for tile in _tiles(cells.rect_of(route[route.size() - 1])):
		if map.passable(tile, ground):
			seen[tile] = true
			queue.append(tile)
	var cut := {}
	var head := 0
	while head < queue.size():
		var tile := queue[head]
		head += 1
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next := tile + step
			if not on_route.has(next) or seen.has(next):
				continue
			seen[next] = true
			if map.passable(next, ground):
				queue.append(next)
				continue
			var why := "post" if not map.passable(next, Mover.of(Mover.POSTS)) \
					else "closed" if map.closed_tile_set().has(next) \
					else "soft-sealed" if map.soft_sealed_tiles().has(next) else _ground(map, next)
			if not cut.has(why):
				cut[why] = []
			(cut[why] as Array).append(next)
	return cut

## The rows of the bodies on record on the tiles of `route` that stop her (`Mover.BODIES`), each once.
func _recorded_on(map: CityMap, route: Array, plans: Array[EventPlan]) -> Array[String]:
	var found: Array[String] = []
	var cells := map.route_cells()
	for cell: Vector2i in route:
		for tile in _tiles(cells.rect_of(cell)):
			if not map.is_obstructed(tile):
				continue
			for plan in plans:
				if plan.row().has_a_body() and plan.stands_as_a_fixed_body():
					for piece in BodyStance.of_plan(map, plan).pieces():
						if piece.tiles().has(tile) and not found.has(plan.row_id()):
							found.append(plan.row_id())
	return found

## The solid pieces of every body that stands still but a door's, by each tile their ground and her body's half width
## round it reaches over.
func _blockers(map: CityMap, plans: Array[EventPlan]) -> Dictionary:
	var by_tile := {}
	for plan in plans:
		if not plan.row().has_a_body() or not plan.stands_as_a_fixed_body() or plan.is_door():
			continue
		for piece in BodyStance.of_plan(map, plan).pieces():
			var reach := piece.ground_shape().reach() + Tuning.PLAYER_BODY_RADIUS
			var from := map.world_to_tile(piece.center() - Vector2.ONE * reach)
			var to := map.world_to_tile(piece.center() + Vector2.ONE * reach)
			for y in range(from.y, to.y + 1):
				for x in range(from.x, to.x + 1):
					if not by_tile.has(Vector2i(x, y)):
						by_tile[Vector2i(x, y)] = [] as Array[StandingPiece]
					(by_tile[Vector2i(x, y)] as Array[StandingPiece]).append(piece)
	return by_tile

## Where the last search for her way came nearest the calm end.
var _last_reached := ""

## **Her way along `route` in px**, cell by cell of `CELL` px from the home's end to the calm end, over cells whose
## middle lies on an open tile of the route and keeps her body's half width from every tile that is not open and from
## every solid piece of `blockers`; none where there is no such way.
func _her_path(map: CityMap, route: Array, blockers: Dictionary) -> PackedVector2Array:
	var cells := map.route_cells()
	var on_route := {}
	for cell: Vector2i in route:
		for tile in _tiles(cells.rect_of(cell)):
			on_route[tile] = true
	var ends := {}
	for tile in _tiles(cells.rect_of(route[0])):
		ends[tile] = true
	var grid := map.grid()
	var free := {}
	var is_free := func(c: Vector2i) -> bool:
		if not free.has(c):
			free[c] = _she_fits(map, _cell_middle(grid, c), on_route, blockers)
		return free[c]
	var came_from: Dictionary[Vector2i, Vector2i] = {}
	var queue: Array[Vector2i] = []
	for tile in _tiles(cells.rect_of(route[route.size() - 1])):
		var rect := grid.rect_of(Rect2i(tile, Vector2i.ONE))
		var c := Vector2i((rect.get_center() / CELL).floor())
		if not came_from.has(c) and is_free.call(c):
			came_from[c] = c
			queue.append(c)
	var head := 0
	var nearest := INF
	var goal := grid.rect_of(cells.rect_of(route[0])).get_center()
	while head < queue.size():
		var c := queue[head]
		head += 1
		var at := _cell_middle(grid, c)
		if at.distance_to(goal) < nearest:
			nearest = at.distance_to(goal)
			_last_reached = "nearest at tile %s, %.0f px short" % [map.world_to_tile(at), nearest]
		if ends.has(map.world_to_tile(at)):
			var path := PackedVector2Array([at])
			var back := c
			while came_from[back] != back:
				back = came_from[back]
				path.append(_cell_middle(grid, back))
			path.reverse()
			return path
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next := c + step
			if not came_from.has(next) and is_free.call(next):
				came_from[next] = c
				queue.append(next)
	return PackedVector2Array()

## **Where the cell `c` asks whether she fits**: its middle, moved onto the middle line of its tile, across or along,
## where that line runs through the cell. So every tile is asked along its middle lines, and an opening one tile wide
## between two that are not open, which leaves her middle a band of a few px about its middle line (4 px on a tile of
## 32), is found whatever the cells' size.
static func _cell_middle(grid: TileGrid, c: Vector2i) -> Vector2:
	var at := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
	var tile_middle := grid.middle_of(grid.tile_at(at))
	if absf(tile_middle.x - at.x) <= CELL * 0.5:
		at.x = tile_middle.x
	if absf(tile_middle.y - at.y) <= CELL * 0.5:
		at.y = tile_middle.y
	return at

## Whether her middle fits at `at`: on an open tile of the route, her half width from every tile that is not open and
## from every piece of `blockers`.
func _she_fits(map: CityMap, at: Vector2, on_route: Dictionary, blockers: Dictionary) -> bool:
	var tile := map.world_to_tile(at)
	if not on_route.has(tile) or not map.in_bounds(tile) or not map.is_open(tile):
		return false
	var grid := map.grid()
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var other := tile + Vector2i(dx, dy)
			if map.in_bounds(other) and map.is_open(other):
				continue
			var rect := grid.rect_of(Rect2i(other, Vector2i.ONE))
			if at.distance_to(at.clamp(rect.position, rect.end)) < Tuning.PLAYER_BODY_RADIUS:
				return false
	for piece: StandingPiece in blockers.get(tile, [] as Array[StandingPiece]):
		var shape := piece.ground_shape()
		if shape.distance_to_spine((at - piece.center()).rotated(-piece.axis().angle())) - shape.rounding_radius() \
				< Tuning.PLAYER_BODY_RADIUS:
			return false
	return true

## **Walks her along `path` and back**, as the header says, leg by leg: to every corner of the path and to every
## `WAYPOINT_EVERY`th cell between, so that each leg runs along one row or column of the cells the path was planned
## over, which keep her body clear. Her pram is set ahead of her the way she goes, as the game sets it
## (`Stroller._physics_process()`: on her own circle's edge, along her facing), so it reaches
## `Stroller.PRAM_BODY_RADIUS` past her body into ground the path keeps clear of her body only. A leg that ends with
## the pram against what is ahead, no further short than that, has met what she turns at, as a player turns at the
## end of a street, and is counted as `WALK turned-at`. One held by a door's body is `WALK through-a-door`: the planned
## way goes through a door, as she is let through one, and the game holds her there, at its hut or post until it sets
## her down past it, at its lowered boom until a car raises it (`_is_a_door_part()`), so the rig sets her down at the
## first end of a leg past the door's bodies, where her body stands in none (`_stands_in_a_door()`), and walks on. One that ends any other way short of its end is
## `WALK stopped`, counted too by whether her body or the pram was held. The rig turns her pram at once where the game
## swings it over a few ticks.
func _walk(city: City, map: CityMap, path: PackedVector2Array, city_seed: int, day: int) -> void:
	var events := RunCity.events(city)
	var her: Stroller = STROLLER.instantiate()
	city.add_child(her)
	her.set_physics_process(false)
	var pram := her.get_node("PramCollisionShape2D") as CollisionShape2D
	var there_and_back := PackedVector2Array([path[0]])
	for i in range(1, path.size() - 1):
		if i % WAYPOINT_EVERY == 0 or (path[i] - path[i - 1]).normalized() != (path[i + 1] - path[i]).normalized():
			there_and_back.append(path[i])
	there_and_back.append(path[path.size() - 1])
	var back := there_and_back.duplicate()
	back.reverse()
	there_and_back.append_array(back)
	her.global_position = there_and_back[0]
	events.stream_around(her.global_position)
	var streamed_at := her.global_position
	_count("WALK walks")
	var let_through := false
	for goal in there_and_back:
		if let_through:
			her.global_position = goal
			let_through = _stands_in_a_door(her)
			continue
		var steps := int(her.global_position.distance_to(goal) / WALK_STEP) + 12
		var caught: Object = null
		var by_the_pram := false
		for _i in steps:
			var to_go := goal - her.global_position
			if to_go.length() <= ARRIVED * 0.5:
				break
			pram.position = to_go.normalized() * Tuning.PLAYER_BODY_RADIUS
			var hit := her.move_and_collide(to_go.limit_length(WALK_STEP))
			if hit != null:
				caught = hit.get_collider()
				by_the_pram = hit.get_local_shape() == pram
				her.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
		_count("WALK legs")
		var short := her.global_position.distance_to(goal)
		if short > ARRIVED:
			var what := _what_it_is(caught)
			if _is_a_door_part(caught):
				_count("WALK through-a-door %s" % what)
				let_through = true
			elif by_the_pram and short <= Stroller.PRAM_BODY_RADIUS + PRAM_MARGIN:
				_count("WALK turned-at %s" % what)
			else:
				_count("WALK stopped %s" % what)
				_count("WALK stopped-by-the-%s %s" % ["pram" if by_the_pram else "body", what])
				_at("stopped", city_seed, day, map.world_to_tile(goal), "by %s, %s, %.0f px short" % [what,
						"the pram" if by_the_pram else "her body", short])
			her.global_position = goal
		if her.global_position.distance_to(streamed_at) > 128.0:
			streamed_at = her.global_position
			events.stream_around(streamed_at)
	her.free()

## What `collider` is: a building, the row of the event whose body it is, or its node's name.
static func _what_it_is(collider: Object) -> String:
	if collider == null:
		return "nothing"
	if collider is Building:
		return "a-building"
	var node := collider as Node
	while node != null:
		if node is EventInstance:
			return (node as EventInstance).row().id()
		node = node.get_parent()
	return "a-%s" % (collider as Node).get_class() if collider is Node else collider.get_class()

## Whether her body, where she stands, is in a door's body: what the game's door sets her down clear of.
static func _stands_in_a_door(her: Stroller) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = (her.get_node("CollisionShape2D") as CollisionShape2D).shape
	query.transform = Transform2D(0.0, her.global_position)
	query.collision_mask = her.collision_mask
	query.exclude = [her.get_rid()]
	for found in her.get_world_2d().direct_space_state.intersect_shape(query):
		var collider: Object = found["collider"]
		if _is_a_door_part(collider):
			return true
	return false

## Whether `collider` is a body of a door's: a hut or a post, which in the game holds her and sets her down past the
## door (`CheckpointController`), or the boom between the huts, a wall across the carriageway while it is lowered, where
## no hut takes her in, which a car raises (`Crowd._stop_for_gates()`).
static func _is_a_door_part(collider: Object) -> bool:
	var node := collider as Node
	while node != null:
		if node is EventInstance:
			var row := (node as EventInstance).row()
			return row.detains_her() or row.is_a_boom()
		node = node.get_parent()
	return false

# ---------------------------------------------------------------------------------------- crowd ---

func _ask_the_crowd(city: City, map: CityMap, day: int, city_seed: int) -> void:
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("uneven-crowd:%d:%d" % [city_seed, day])
	var center := map.doorstep_world_position()
	crowd.use_focus(FakeCrowdFocus.new(center))
	crowd.start_day(day, rng, center)
	crowd.set_gates(city.streets().region_plan().gate_states())
	for frame in roundi(CROWD_SECONDS / TICK):
		crowd.step(TICK)
		if frame % 5 != 0:
			continue
		for agent in crowd.agents():
			var at := agent.position
			var tile := map.world_to_tile(at)
			if agent.is_car():
				_count("CROWD car-frames")
				var off := _car_off(map, agent)
				if off == 2:
					_count("CROWD car-in-a-building")
					_at("car-in-a-building", city_seed, day, tile, "heading %s" % agent.heading())
				elif off == 1:
					_count("CROWD car-off-the-road")
					_at("car-off-the-road", city_seed, day, tile, "heading %s" % agent.heading())
				continue
			_count("CROWD walker-frames")
			if not map.in_bounds(tile) or not map.is_walkable(tile):
				var on := "a post" if not map.passable(tile, Mover.of(Mover.POSTS)) else _ground(map, tile)
				_count("CROWD walker-in-a-wall")
				_count("CROWD walker-in-a-wall on %s" % on)
				_at("walker-in-a-wall", city_seed, day, tile, "on %s" % on)
			elif map.tile_at(tile) == GameEnums.TileType.ROAD:
				# One on the road of the box past a precinct is counted apart from one elsewhere, so a rise of either
				# kind shows: walkers leave a precinct by its sidewalks and neither is there.
				var leaving := map.street_kind_at(true, tile) == GameEnums.StreetKind.PEDESTRIAN \
						or map.street_kind_at(false, tile) == GameEnums.StreetKind.PEDESTRIAN
				_count("CROWD walker-on-the-road")
				_count("CROWD walker-on-the-road %s" % ("leaving-a-precinct" if leaving else "elsewhere"))
				_at("walker-on-the-road", city_seed, day, tile, "lane %d%s" % [agent.lane().lane_index(),
						", leaving a precinct" if leaving else ""])
	crowd.use_focus(null)

## 0 where all of `car`'s body is on the road, 2 where some of it is on ground nobody walks, 1 where some of it is off
## the road on ground that is walked.
static func _car_off(map: CityMap, car: CrowdAgent) -> int:
	var nose := car.heading()
	var side := Vector2(-nose.y, nose.x)
	var off := 0
	for along: float in [-26.0, -13.0, 0.0, 13.0, 26.0]:
		for across: float in [-14.0, 0.0, 14.0]:
			var tile := map.world_to_tile(car.position + nose * along + side * across)
			if not map.in_bounds(tile) or not map.is_walkable(tile):
				return 2
			if not Tile.is_road(map.tile_at(tile)):
				off = 1
	return off
