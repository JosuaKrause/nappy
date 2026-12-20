extends RefCounted
## Measurement probe for the design brisk-marmot's "where the van stops": the share of the places she
## can stand in a block at which the van sent down her lane stops for her ahead of her, after it has
## passed her, or not at all. Not a suite: it prints numbers rather than asserting, so it lives under
## `tests/probes/` and runs only by name:
##
##     tools/test.sh probes/brisk_marmot_van_stops.gd      (prints VAN_STOPS lines)
##
## **The van is the one that comes for her** (`EventCatalogue.escape_van()`), driven down the leg the director
## gave its marble: it stops wherever its man has a place to get out and no passer-by is asked for, so the shares are
## the van's own stop rule's. The van that takes a passer-by stops only with somebody in reach, which needs the crowd
## and is measured with the real crowd by `brisk_marmot_passers_by.gd`.
##
## **What it does.** On a hand-drawn street (`TestEventDirector._street()`: the real block and
## junction-box sizes, both orientations), for every 8 px of her place along one lattice period on each of
## her street's two sidewalk tiles, the real `EventDirector` is owed the unmarked van and sites it as it does
## in a walk; the van is then made as the manager makes it, handed the man it lets out, and driven down
## the leg the director gave it with her standing or walking toward it at `Tuning.WALK_SPEED`, in a camera
## view of `Tuning.VIEW_HALF_EXTENT` round her, until it stops for her (it owes its men) or the leg ends.
## The badge's second is not played: the van starts at the leg's first point with her at her place.
##
## Per orientation, sidewalk tile and pace it prints the places where the director sent no van and, of
## those it did send, the shares that stopped ahead of her, stopped after passing her, and never stopped,
## and the nearest place its man was to her at a stop.

const Director := preload("res://tests/test_event_director.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
const STEP := 1.0 / 60.0
const PLACE_STEP := 8.0
## Her tiles across the street: its inner and outer sidewalk tile on the far side from the origin.
static func _sidewalk_columns(vertical: bool) -> Array[int]:
	var street := Lattices.game().streets(vertical)
	return [street.road_end(), street.width() - 1]

## Seconds the van is driven: a leg is a few hundred pixels at its pace.
const DRIVEN := 14.0

## The run seeds of the real cities swept, and how many sidewalk tiles apart the places are.
const CITY_SEEDS: Array[int] = [4242, 1, 77]
const CITY_STRIDE := 23

func run(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		for column: int in _sidewalk_columns(vertical):
			for walking: bool in [false, true]:
				_print_sweep(t, vertical, column, walking)
	for seed_value: int in CITY_SEEDS:
		_print_city(t, seed_value)
	t.check(true, "the probe ran")

## The same on the sidewalks of the real city of `seed_value`, every `CITY_STRIDE`th sidewalk tile, she
## walking along her street each way, told apart by where she stands: in a junction box, within a tile
## of one, or mid-block. The van is sent by the director as in a walk, driven while she walks at it.
func _print_city(t: TestRunner, seed_value: int) -> void:
	var map := MapCache.of(seed_value)
	var van := Shipped.rows().escape_van()
	var man := Shipped.rows().man_out_of(van, DaySpec.for_day(10))
	var tally := {}
	var index := 0
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
				continue
			index += 1
			if index % CITY_STRIDE != 0:
				continue
			var offsets := map.corridor_offsets(tile)
			var in_box := offsets.x >= 0 and offsets.y >= 0
			var runs := map.street_runs_along(tile)
			var tag := "in a junction box" if in_box else "in a block"
			var edge_margin := 12
			if tile.x < edge_margin or tile.y < edge_margin or tile.x > map.size_in_tiles().x - edge_margin \
					or tile.y > map.size_in_tiles().y - edge_margin:
				continue
			var headings: Array[Vector2] = []
			if runs == Vector2i.ZERO:
				if not in_box:
					continue
				headings = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
			else:
				headings = [Vector2(runs), -Vector2(runs)]
			if not in_box:
				for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var nearby := map.corridor_offsets(tile + step * 2)
					if nearby.x >= 0 and nearby.y >= 0:
						tag = "within two tiles of a box"
			var her := map.tile_to_world(tile)
			for heading: Vector2 in headings:
				var kind := tag
				if tag == "in a block" and runs != Vector2i.ZERO:
					# How far the box ahead of her lies along her street, in buckets of two tiles.
					var along_tiles := tile.y if runs == Vector2i.DOWN else tile.x
					var crossing := Lattices.game().cross_streets(runs == Vector2i.DOWN)
					var inside := along_tiles % crossing.period() - crossing.width()
					var toward := heading.y if runs == Vector2i.DOWN else heading.x
					var ahead_tiles := (Lattices.game().block() - inside - 1) if toward > 0.0 else inside
					kind = "in a block, box ahead %02d-%02d tiles" % [ahead_tiles / 2 * 2, ahead_tiles / 2 * 2 + 1]
				var director := EventDirector.new(Shipped.rows(), map)
				director.use_way_on(Director.FakeWayOn.new())
				director.force("abduction", 1.0)
				var rng := RandomNumberGenerator.new()
				rng.seed = 1
				director.start_day(Director.DAY, FakeWalkEvents.new().set_plans(Director._no_plans()), rng,
						DaySpec.DirectorSends.THE_DAYS_ROWS)
				var due := director.due(10.0, her, heading * Tuning.WALK_SPEED)
				var counts: Dictionary = tally.get(kind, {"places": 0, "unsent": 0, "ahead": 0, "past": 0, "never": 0})
				counts["places"] += 1
				if due.size() < 2:
					counts["unsent"] += 1
				else:
					var result := _drive(t, map, van, man, due[1] as PackedVector2Array, her, true)
					counts[result[0]] += 1
				tally[kind] = counts
	for tag: String in tally:
		var c: Dictionary = tally[tag]
		var sent: int = c["places"] - c["unsent"]
		print("VAN_STOPS city seed %d, she walking at it, %s: %d places, %d with no van sent; of %d sent: %d stop ahead of her (%.0f%%), %d after passing her (%.0f%%), %d never (%.0f%%)"
				% [seed_value, tag, c["places"], c["unsent"], sent, c["ahead"], 100.0 * c["ahead"] / maxf(sent, 1),
				c["past"], 100.0 * c["past"] / maxf(sent, 1), c["never"], 100.0 * c["never"] / maxf(sent, 1)])

func _print_sweep(t: TestRunner, vertical: bool, column: int, walking: bool) -> void:
	var map := Director._street(vertical)
	var van := Shipped.rows().escape_van()
	var man := Shipped.rows().man_out_of(van, DaySpec.for_day(10))
	var crossing := Lattices.game().cross_streets(vertical)
	var unsent := 0
	var ahead := 0
	var past := 0
	var never := 0
	var nearest := INF
	var places := 0
	var along := crossing.start_px(2)
	while along < crossing.start_px(3):
		var across := Lattices.game().grid().axis(not vertical).middle_of(column)
		var her := Vector2(across, along) if vertical else Vector2(along, across)
		along += PLACE_STEP
		places += 1
		var director := Director._director(map, "abduction", Director._no_plans())
		var due := Director._due_at(director, her, vertical)
		if due.size() < 2:
			unsent += 1
			continue
		var path := due[1] as PackedVector2Array
		var result := _drive(t, map, van, man, path, her, walking)
		match result[0]:
			"ahead":
				ahead += 1
			"past":
				past += 1
			_:
				never += 1
		nearest = minf(nearest, float(result[1]))
	var sent := places - unsent
	print("VAN_STOPS %s street, sidewalk tile %d, she %s: %d places, %d with no van sent; of %d sent: %d stop ahead of her (%.0f%%), %d after passing her (%.0f%%), %d never (%.0f%%); nearest man to her at a stop %.0fpx"
			% ["north-south" if vertical else "east-west", column, "walking at it" if walking else "standing",
			places, unsent, sent, ahead, 100.0 * ahead / maxf(sent, 1), past, 100.0 * past / maxf(sent, 1),
			never, 100.0 * never / maxf(sent, 1), nearest])

## `[where, nearest]`: "ahead", "past" or "never", and the nearest of the man's places to her at the stop.
func _drive(t: TestRunner, map: CityMap, def: EventDef, man: EventDef, path: PackedVector2Array,
		her_start: Vector2, walking: bool) -> Array:
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	var going := (path[path.size() - 1] - path[0]).normalized()
	instance.setup(def, path[0], path, going,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(map))
	t.add_child(instance)
	instance.set_process(false)
	instance.lets_out_as(man)
	var view := VisibleView.new()
	var her := her_start
	var toward := -going
	var result := ["never", INF]
	for i in int(DRIVEN / STEP):
		if walking:
			her += toward * Tuning.WALK_SPEED * STEP
		view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		where.tell(her, Vector2.INF, view)
		instance.step(STEP)
		if not instance.is_waiting():
			var nearest := INF
			for feet: Vector2 in instance.where_its_officer_may_get_out(man, 0, def.lets_out()):
				nearest = minf(nearest, feet.distance_to(her))
			var passed := (instance.global_position - her).dot(going) > 0.0
			result = ["past" if passed else "ahead", nearest]
			break
		if instance.is_gone():
			break
	instance.free()
	return result
