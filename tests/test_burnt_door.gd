extends RefCounted
## Day 8's burnt-building task stands on the building's door, and the red arrow, the contact and the
## acceptance point agree on it (teal-moose, playtest azure-koala finding 1: "burnt building task is
## not at the door of the building"). The contact stands on the door unless no ground within its
## reach can be stood on; a street held for the day (a region door's, the one round her block) is
## ground she walks on like any other and so does not count against it. The facade behind the shell,
## which stands in when the door cannot be touched, is up to five columns from the drawn door.
##
## The rig is the real day order (`CityState.begin_day()`, `City.start_day()`,
## `EventManager.start_day()`, then the director), on a seed whose fronts include ones whose door
## frontage lies on a held segment. A body on a door's own frontage tile, as a café's tables lie on one, is put
## there by hand on one of those fronts (`_test_a_door_whose_own_frontage_is_taken()`).
##
## **A real city, for a stated reason**: whether the door can be stood on rests on where the generator
## put the fronts, which streets the day holds and which tiles the day's events put a body on, so
## the guarantee spans the city, the day's events and the director, and no stand-in holds the three.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const ResistanceReads := preload("res://tests/resistance_reads.gd")
const ContactTouches := preload("res://tests/contact_touches.gd")
const SEED := 6
const DAY := 8
## The owner of the body put on a door's frontage tile by hand.
const TAKEN_BY := 904

func run(t: TestRunner) -> void:
	var run := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(SEED, Lattices.game()))
	var fronts := EventScheduler.row_ground(city.map()).tiles_for(
			Shipped.rows().by_id("burning_building"))
	t.check(not fronts.is_empty(), "the city has fronts a fire can catch on")
	var held_doors := 0
	var at_the_door := 0
	# A shell whose door has a tile beside its own frontage tile that she can stand on.
	var beside := Vector2.INF
	var checked := 0
	var step := maxi(1, fronts.size() / 10)
	for i in range(0, fronts.size(), step):
		var shell_at := city.map().tile_to_world(fronts[i])
		GivenRun.scars(run, [{"id": "burnt_shell", "position": shell_at, "since_day": 3}])
		var director := _task_on_offer(t, city, run)
		var door := city.fronts().way_in_behind(shell_at)
		if door == Vector2.INF or director.current_step() == null:
			director.free()
			continue
		checked += 1
		var frontage := city.map().world_to_tile(door) + Vector2i.DOWN
		# The tiles she can stand on within the door's reach, by the rule the director applies
		# (held ground is ground), each a tile centre below the facade.
		var stand_tiles: Array[Vector2i] = []
		var reach := ResistanceReads.day_reachability(city)
		for across: int in [-1, 0, 1]:
			var tile: Vector2i = frontage + Vector2i(across, 0)
			if door.distance_to(city.map().tile_to_world(tile)) <= Building.door_reach(city.map().lattice()) \
					and city.map().is_walkable(tile) and not city.map().is_closed(tile) \
					and not city.map().is_on_home_block(tile) and not city.map().is_obstructed(tile) \
					and ResistanceReads.reaches_home(reach, tile):
				stand_tiles.append(tile)
		var tip := director.red_arrow_target()
		if not stand_tiles.is_empty():
			at_the_door += 1
			t.check(tip.is_equal_approx(door),
					"front %s: the arrow %s ends on the door %s" % [fronts[i], tip, door])
			t.check(director.contact_position().is_equal_approx(door),
					"front %s: and the contact stands on it" % fronts[i])
			t.check(is_equal_approx(director.contact().touch_reach(), Building.door_reach(city.map().lattice())),
					"front %s: touched under the door reach" % fronts[i])
			# Standing on each tile she can stand on within reach completes it, the side tiles
			# a door's own frontage tile under a café's tables leaves her too.
			var places: Array[Vector2] = []
			for tile in stand_tiles:
				places.append(city.map().tile_to_world(tile))
			var touched := ContactTouches.touches_from(director, places)
			for k in stand_tiles.size():
				t.check(touched[k],
						"front %s: a touch from the frontage tile %s counts" % [fronts[i], stand_tiles[k]])
			if beside == Vector2.INF and stand_tiles.size() > 1 and stand_tiles.has(frontage):
				beside = shell_at
			if city.map().is_held_at(frontage) and tip.is_equal_approx(door):
				held_doors += 1
		director.free()
	t.check(checked > 0 and at_the_door > 0, "the sweep reached doors (%d of %d)" % [at_the_door, checked])
	t.check(held_doors > 0, "and some of them, on a street held for the day, still have the arrow on the door (%d)"
			% held_doors)
	t.check(beside != Vector2.INF, "and some door has a side tile she can stand on")
	if beside != Vector2.INF:
		_test_a_door_whose_own_frontage_is_taken(t, city, run, beside)

	# A run with no recorded scar burns a front for the task, and stands on that building's door too.
	GivenRun.scars(run, [])
	var director := _task_on_offer(t, city, run)
	t.check(director.current_step() != null, "the fallback task is on offer")
	if director.current_step() != null and director.rider() != null:
		var door := city.fronts().way_in_behind(director.rider().global_position)
		t.check(door != Vector2.INF and director.red_arrow_target().is_equal_approx(door),
				"with no recorded scar the arrow %s ends on the burnt building's door %s"
				% [director.red_arrow_target(), door])
	director.free()
	city.free()

## **A door whose own frontage tile a body takes is touched from the tile beside it**: the contact still stands on
## the door, and standing on a side tile within its reach completes it.
func _test_a_door_whose_own_frontage_is_taken(t: TestRunner, city: City, run: RunState, shell_at: Vector2) -> void:
	GivenRun.scars(run, [{"id": "burnt_shell", "position": shell_at, "since_day": 3}])
	var door := city.fronts().way_in_behind(shell_at)
	var frontage := city.map().world_to_tile(door) + Vector2i.DOWN
	var director := _task_on_offer(t, city, run, frontage)
	t.check(director.current_step() != null and director.contact_position().is_equal_approx(door),
			"with its own frontage tile taken the contact still stands on the door")
	var places: Array[Vector2] = []
	for across: int in [-1, 1]:
		var tile := frontage + Vector2i(across, 0)
		if door.distance_to(city.map().tile_to_world(tile)) <= Building.door_reach(city.map().lattice()) \
				and city.map().is_walkable(tile) and not city.map().is_obstructed(tile):
			places.append(city.map().tile_to_world(tile))
	t.check(not places.is_empty() and not ContactTouches.touches_from(director, places).has(false),
			"and it is touched from the tile beside (%d)" % places.size())
	director.free()
	city.map().release_obstruction(TAKEN_BY)

## Day 8 started through the real order and its mark read, so the task is placed. Reading the mark
## completes a step of `run`, the one the city stands in, so the run's resistance starts over
## for each front.
## `taken` is a tile a body stands on that day, (-1, -1) for none.
func _task_on_offer(t: TestRunner, city: City, run: RunState, taken := Vector2i(-1, -1)) -> ResistanceDirector:
	GivenRun.completed_steps(run, [])
	GivenRun.failed_steps(run, [])
	run.resistance().set_progress(0)
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(city.map().plans_by_block(), DAY)
	city.start_day(state, DAY, _rng("closures"))
	var none: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(DAY), _rng("events"), none, city.map().doorstep_world_position())
	if taken != Vector2i(-1, -1):
		var body: Array[Vector2i] = [taken]
		city.map().obstruct_tiles(TAKEN_BY, body)
	var director := ResistanceDirector.new()
	t.add_child(director)
	director.set_process(false)
	director.setup(Shipped.rows(), city.map(), run, RunCity.events(city),
			city.streets(), city.fronts(), city, null, RunCity.spawn_siting(city))
	director.start_day(DAY, _rng("resistance"), 300.0)
	director.contact().complete_now()
	return director

func _rng(stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [SEED, DAY, stream])
	return rng
