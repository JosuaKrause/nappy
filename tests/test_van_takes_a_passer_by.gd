extends "res://tests/crowd_street_rig.gd"
## **A van takes a passer-by, from the crowd's walker to the man's hands**: a real van drives down a lane of a
## generated city's street beside three real crowd walkers, stops, lets its man out, and he runs at the walker he
## chose as he got out, takes them and goes in at the van's door.
##
## **Why this suite combines modules** (**writing-tests**): the guarantee spans the events and the crowd
## through the one seam the composition root wires between them (`SimulationBuilder`'s
## `events.passers_by().use(crowd.walker_near, crowd.walker_still_near, crowd.give_up_the_walker_at)`); a suite of either side fakes the
## other, so only both together show that the walker the crowd gives up is the one the event draws held, in its
## coat, on the frame it leaves the crowd, and that the crowd's count is the day's afterwards. The crowd walks
## the street network only a generated city has, so the map is one the generator made
## (`tests/city_map_cache.gd`); the street, her view and the three walkers are placed by hand on a straight run
## of its ordinary street.

const MapCache := preload("res://tests/city_map_cache.gd")
const SEED := 4242
const STEP := 1.0 / 60.0
## How far along the street the van starts from the place it stops near, and where she stands: down the
## street from the van's stop, in px.
const VAN_STARTS_BEHIND := 260.0
const SHE_STANDS_AHEAD := 172.0

func run(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var street := _a_street_with_room(map)
	t.check(street.x >= 0, "this city has a straight run of ordinary street, inside a block, to stand a van on")
	if street.x >= 0:
		_test_the_walker_the_crowd_gives_up_is_the_one_the_man_holds(t, map, street)

## The corridor and the first along tile of a block of a straight run of ordinary street with a junction box
## behind it, which the van drives out of: the van stops, her view holding it whole and her his least gap (`PursuitSpec.least_gap_beside_her()`, 138px) or more from
## where its man gets out, in the block's first tiles. `Vector2i(-1, -1)` for none.
func _a_street_with_room(map: CityMap) -> Vector2i:
	var length := 24
	var run := a_straight_run(map, length)
	if run.x < 0:
		return Vector2i(-1, -1)
	for along in range(run.y + 1, run.y + length - Lattices.across().block()):
		if Lattices.across().offset_at(along - 1) < 0:
			continue
		var clear := true
		for tile in range(along, along + Lattices.across().block()):
			clear = clear and Lattices.across().offset_at(tile) < 0
		if clear:
			return Vector2i(run.x, along)
	return Vector2i(-1, -1)

func _test_the_walker_the_crowd_gives_up_is_the_one_the_man_holds(t: TestRunner, map: CityMap,
		street: Vector2i) -> void:
	var crowd := a_crowd(t, map)
	# Where the van's door is, about, when it stops: a little way into the block it drives into.
	var up := float(street.y) * Tuning.TILE_SIZE + 28.0
	var lane := CrowdLanes.road_lane(Lattices.up(), 1.0)
	var road_x := CrowdLanes.lane_centre(Lattices.up(), street.x, lane)
	var sidewalk_x := CrowdLanes.walker_lane_centre(Lattices.up(), street.x, 0, Lattices.up().sidewalk_lanes())
	# Walking up the street toward the van's stop, so that one is beside its door when it stops.
	for behind_her_spot: float in [25.0, 50.0, 85.0]:
		place_on(crowd, map, CrowdAgent.Kind.WALKER, street.x, 0, up + SHE_STANDS_AHEAD + behind_her_spot, -1.0)
	t.check(crowd.agent_count() == 3, "the street has its three walkers")

	var where := WhereSheIs.nowhere()
	var lines: Array[String] = []
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where) \
			.in_the_city(map).tracing_to(RecordingTrace.new(lines))
	# The wiring the composition root does (`SimulationBuilder`).
	surroundings.passers_by().use(crowd.walker_near, crowd.walker_still_near, crowd.give_up_the_walker_at)
	var van_row := Shipped.rows().by_id("abduction")
	var man_row := Shipped.rows().man_out_of(van_row, DaySpec.for_day(10))
	var her := Vector2(sidewalk_x, up + SHE_STANDS_AHEAD)
	var view := VisibleView.new()
	view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
	var path := PackedVector2Array([Vector2(road_x, up - VAN_STARTS_BEHIND), Vector2(road_x, up + 400.0)])
	var van := EventInstance.new()
	van.setup(van_row, path[0], path, Vector2.DOWN, surroundings)
	t.add_child(van)
	van.set_process(false)

	crowd.use_focus(FakeCrowdFocus.new(her))
	var man: EventInstance = null
	var held_at_the_grab := false
	var looked_at := Vector2.INF
	for i in int(round(40.0 / STEP)):
		where.tell(her, Vector2.INF, view)
		van.step(STEP)
		# What `EventsAhead.let_the_officers_out()` does for the van: hands it its man's row, and puts him down at
		# its door when it owes one.
		van.lets_out_as(man_row)
		if man == null and van.officers_owed() > 0:
			man = EventInstance.new()
			man.setup(man_row, van.where_its_officer_may_get_out(man_row, 0, 1)[0], PackedVector2Array(),
					(her - van.global_position).normalized(), surroundings)
			van.let_out(man)
			looked_at = crowd.walker_near(man.global_position, man_row.pursuit().take().grabs_within(),
					view.camera_view())
			t.check(looked_at != Vector2.INF and man.facing_now().dot(man.global_position.direction_to(looked_at)) > 0.999
					and man.facing_now().dot(man.global_position.direction_to(her)) < 0.999,
					"he looks at the crowd's nearest walker, not at her, on the frame he is out")
		if man != null:
			var before: Array[Array] = _walkers(crowd)
			man.step(STEP)
			if not held_at_the_grab and man.is_holding_someone():
				held_at_the_grab = true
				_check_the_grab(t, crowd, man, before)
		crowd.step(STEP)
		if man != null and man.is_gone():
			break
	t.check(man != null, "the van stopped for her and let its man out")
	t.check(held_at_the_grab, "he took a passer-by")
	t.check(man != null and man.is_gone(), "and both went in at the van's door")
	t.check(crowd.agent_count() == 3, "the crowd has the day's three walkers afterwards (%d)" % crowd.agent_count())
	var takes: Array[String] = []
	for line in lines:
		if line.begins_with("taken "):
			takes.append(line)
	t.check(takes.size() == 1 and takes[0].contains("takes a passer-by"), "one take is written (%s)" % str(takes))
	van.free()
	if man != null:
		man.free()
	free_crowd(crowd)

## Each walker's place and coat: `[place, coat]`.
func _walkers(crowd: Crowd) -> Array[Array]:
	var found: Array[Array] = []
	for agent in crowd.agents():
		found.append([agent.position, agent.clothing_colour()])
	return found

## On the frame the crowd gave the walker up: the man holds them where the walker stood, in the coat the walker
## wore, the crowd still has three walkers and none of them stands where the held one was first drawn.
func _check_the_grab(t: TestRunner, crowd: Crowd, man: EventInstance, before: Array[Array]) -> void:
	var held_place := man.global_position + man.where_the_held_stood()
	var wore := Color.WHITE
	var matched := false
	for walker in before:
		var place: Vector2 = walker[0]
		if place.distance_to(held_place) < 0.5:
			matched = true
			wore = walker[1]
	t.check(matched, "the held passer-by is first drawn where one of the walkers stood a frame earlier")
	t.check(man.held_coat() == wore, "in the coat that walker wore")
	t.check(crowd.agent_count() == 3, "the crowd's count is the day's on the same frame")
	for agent in crowd.agents():
		t.check(agent.position.distance_to(held_place) > 1.0,
				"no walker of the crowd stands where the held one is drawn")
