extends RefCounted
## **The widest strip left open across every street a region's wall or a hard seal shuts**, over generated
## cities, every day of a run and the escape: what the bodies' solid pieces leave of the street's width, by the
## kind of body and by the way the street runs. She is 28px wide, so a strip of that or more is a way through.
##
## - `STRIP`, one line a kind of body and a direction: how many times it stands across a street, how many of
##   those leave a strip of 28px or more, and the widest strip. The crash (`car_accident`) is solid in its two
##   cars alone and priced by its field in between (`EventCatalogue.CAR_ACCIDENT_INTENSITY`), so it always
##   leaves one.
## - `DIGEST`, a hash of every body of the walls and doors, of the days' seals and of the escape's (its row, place,
##   pieces, reach and guards), so that two revisions whose hashes agree stand the same bodies.
##
## Not a suite, it prints rather than asserts: `STRIP_CITIES=6 tools/test.sh probes/curly_marmot_street_strips.gd`
## on the streets of the widths the player chose (`Lattices.the_players_streets()`), and with `STRIP_LATTICE=game`
## on the game's own.

const BASE := 71717
const STEP := 91
## She fits through a strip of this many px.
const HER_WIDTH := 28.0

## What has been read of one kind of body on one direction of street.
class _Line extends RefCounted:
	var streets := 0
	var open := 0
	var widest := 0.0

var _lines: Dictionary[String, _Line] = {}
var _digests: Dictionary[String, Vector2i] = {}

func run(_t: TestRunner) -> void:
	var lattice := Lattices.game() if OS.get_environment("STRIP_LATTICE") == "game" \
			else Lattices.the_players_streets()
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	for i in maxi(1, int(OS.get_environment("STRIP_CITIES"))):
		var map := CityGenerator.generate(BASE + i * STEP, lattice)
		var walks := TutorialWalks.on(map)
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			_read_a_day(rows, map, day, walks)
		_read_the_escape(rows, map)
	var keys := _lines.keys()
	keys.sort()
	for key: String in keys:
		var line := _lines[key]
		print("STRIP %-40s streets %5d open %5d widest %.1f" % [key, line.streets, line.open, line.widest])
	for key: String in _digests:
		print("DIGEST %s bodies %d hash %d" % [key, _digests[key].x, _digests[key].y])

## The walls, the doors and the seals of `day` on `map`, as the dawn plans them (`DayPlanner`).
func _read_a_day(rows: EventCatalogue, map: CityMap, day: int, walks: TutorialWalks) -> void:
	_repaint(map, day)
	var spec := DaySpec.for_day(day)
	var tutorial: TutorialRoute = null
	if spec.tutorial_walk() != DaySpec.TutorialWalk.NONE:
		tutorial = walks.route_for(spec.tutorial_walk())
	var tree := RouteTree.for_day(map, day, tutorial)
	var region := RegionPlanner.plan_day(rows, map, spec, tree)
	var skip := {}
	for segment in region.wall_segments() + region.door_segments():
		skip[segment.key()] = true
	for rect in region.walled_alleys() + region.door_alleys():
		skip[rect.position] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
	var held := HeldStreets.new()
	var seals := SealPlanner.plan_day(rows, map, spec, tree, rng, skip, held, tutorial, region.door_plans())
	_read(map, region.wall_segments(), region.wall_plans(), "wall")
	_read(map, _sealed(map, held), seals, "seal")
	_digest("walls and doors", region.wall_plans() + region.door_plans())
	_digest("seals", seals)

## The seals off the escape's walk on `map`.
func _read_the_escape(rows: EventCatalogue, map: CityMap) -> void:
	_repaint(map, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = map.city_seed()
	var held := HeldStreets.new()
	var seals := SealPlanner.plan_day(rows, map, DaySpec.for_section(DaySpec.Section.CITY,
			RunConfig.FINALE_LENGTH_SECONDS), FinalePlanner.route(map), rng, {}, held)
	_read(map, _sealed(map, held), seals, "escape")
	_digest("escape", seals)

func _repaint(map: CityMap, day: int) -> void:
	RegionDayPlans.repaint_for(map, day)
	map.clear_day_holds()

## The streets `held` holds for a hard seal.
func _sealed(map: CityMap, held: HeldStreets) -> Array[StreetNetwork.Segment]:
	var found: Array[StreetNetwork.Segment] = []
	for segment in map.street_network().segments():
		if held.is_for(segment.key(), HeldStreets.Why.SEAL):
			found.append(segment)
	return found

## Adds what the bodies of `plans` leave of each of `streets` to the lines of `why`. The bodies of one street are
## read by where they stand along it, since a street with a seal at each end has two.
func _read(map: CityMap, streets: Array[StreetNetwork.Segment], plans: Array[EventPlan], why: String) -> void:
	for segment in streets:
		var world := map.tile_rect_to_world(segment.tile_rect())
		var by_place: Dictionary[int, Array] = {}
		for plan in plans:
			if not world.has_point(plan.placed_at()):
				continue
			var along := roundi(plan.placed_at().x if segment.horizontal else plan.placed_at().y)
			if not by_place.has(along):
				by_place[along] = [] as Array[EventPlan]
			by_place[along].append(plan)
		for along in by_place:
			var bodies: Array[EventPlan] = []
			bodies.assign(by_place[along])
			var gap := SpanningStreets.widest_gap(segment, SpanningStreets.pieces_of(map, segment, bodies))
			var key := "%s %s %s" % [why, bodies[0].row_id(), "across" if segment.horizontal else "up"]
			if not _lines.has(key):
				_lines[key] = _Line.new()
			var line := _lines[key]
			line.streets += 1
			line.open += int(gap >= HER_WIDTH)
			line.widest = maxf(line.widest, gap)

func _digest(key: String, plans: Array[EventPlan]) -> void:
	var so_far: Vector2i = _digests.get(key, Vector2i.ZERO)
	for plan in plans:
		var pieces: Array[String] = []
		for piece in plan.row().body().pieces():
			var shape := piece.ground_shape()
			pieces.append("%.3f %.3f %.3f" % [shape.spine_half_length(), shape.rounding_radius(), piece.offset_for(true)])
		so_far = Vector2i(so_far.x + 1, hash("%d|%s|%s|%s|%s|%s|%.3f" % [so_far.y, plan.row_id(), plan.placed_at(),
				plan.faces(), pieces, plan.row().look().guard_sides(), plan.obstructs_within()]))
	_digests[key] = so_far
