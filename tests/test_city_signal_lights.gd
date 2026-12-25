extends RefCounted
## **What `City` does with the traffic lights and the doors on a day of the region wall**: it shows no head where the
## day's wall takes a light down (`RegionPlan.lights_taken_down()`), shows every head again on a day that takes none
## down, the escape's city too, and hands the day's planner the doors of the houses that stand, so no wall stands before
## one where its street has another place.
##
## A real `City`, because the heads and the houses are the city's own nodes, on a drawn map, with the day's real
## `RegionPlanner`, which the city calls itself: the wall's place is the planner's and its doors are the city's, and only
## the two together show a house's door kept open. Where the wall stands on a drawn street is `test_seals.gd`'s.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
## The first day the region wall stands and a day before it.
const WALL_DAY := 13
const NO_WALL_DAY := Tuning.REGION_WALL_FIRST_DAY - 1
## The corridor of the street whose alley holds its wall at the mouth, over the main road's light.
const HELD_STREET := 3

func run(t: TestRunner) -> void:
	var map := _drawn_city()
	var run_state := RunCity.started_run(4242)
	var city := RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, map)
	var heads: Array[TrafficLight] = []
	_gather_heads(city, heads)

	_start(city, map, WALL_DAY)
	var down := city.streets().region_plan().lights_taken_down()
	var held := map.tile_rect_to_world(_side_street(map, HELD_STREET).tile_rect())
	t.check(down.any(func(place: Vector2) -> bool: return held.has_point(place)),
			"the day's plan names the light of the wall its alley holds at the mouth (%s)" % [down])
	for place in down:
		t.check(heads.any(func(head: TrafficLight) -> bool: return head.position == place),
				"a head stands where a light is taken down (%s)" % place)
	_check_heads(t, heads, down, "on day %d" % WALL_DAY)
	_check_the_doors(t, city, map)

	_start(city, map, NO_WALL_DAY)
	_check_heads(t, heads, [] as Array[Vector2], "on day %d, with no wall" % NO_WALL_DAY)
	_start(city, map, WALL_DAY)
	_check_heads(t, heads, down, "on day %d begun again" % WALL_DAY)
	var escape := DaySpec.for_section(DaySpec.Section.CITY, 180.0)
	city.start_day(_state(map, Tuning.RUN_LENGTH_DAYS), Tuning.RUN_LENGTH_DAYS, _rng(), escape)
	_check_heads(t, heads, [] as Array[Vector2], "in the escape's city")

	city.free()

## The drawn streets with the lights the game lays, the junctions east of the main road a region of their own, so every
## street running across out of the main road to the east is a boundary; an alley two tiles from the junction, which holds
## the wall of each street it opens onto at its mouth; and a house's lot north of each of the other streets, each of
## another width, so their doors fall at different places. `StreetMap`, not `DrawnStreetMap`, whose maps are laid with no
## lights.
func _drawn_city() -> CityMap:
	var sizes := Lattices.game()
	var map := StreetMap.full()
	var lots: Array[Rect2i] = []
	for row in StreetNetwork.junction_count().y - 1:
		# The alley below opens onto the held street and onto the one before it, and holds both walls on their mouths.
		if row + 1 == HELD_STREET or row + 2 == HELD_STREET:
			continue
		var block := sizes.block_rect(Vector2i(StreetMap.MAIN_ROAD, row))
		lots.append(Rect2i(block.position.x, block.end.y - 4, 2 + row % 6, 4))
	map.set_building_lots(lots)
	_lay_an_alley_by_the_junction(map, Vector2i(StreetMap.MAIN_ROAD, HELD_STREET - 1))
	var regions := PackedInt32Array()
	regions.resize(StreetNetwork.junction_count().x * StreetNetwork.junction_count().y)
	for x in StreetNetwork.junction_count().x:
		for y in StreetNetwork.junction_count().y:
			regions[StreetNetwork.node_of(Vector2i(x, y))] = int(x > StreetMap.MAIN_ROAD)
	map.record_junction_regions(regions)
	map.lay_fixtures()
	return map

## An alley through `block` from north to south, two tiles from its west edge, recorded and carved as the generator
## records one, so the day's repaint leaves it open.
func _lay_an_alley_by_the_junction(map: CityMap, block: Vector2i) -> void:
	var rect := map.lattice().block_rect(block)
	map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.RESIDENTIAL))
	var layout := BlockLayout.new()
	layout.carve_alley(Rect2i(rect.position + Vector2i(2, 0), Vector2i(2, rect.size.y)))
	map.add_alley(layout.alley_rect())
	map.carve_block(block, layout)

## The street running across along horizontal corridor `row`, out of the main road to the east.
func _side_street(map: CityMap, row: int) -> StreetNetwork.Segment:
	return map.street_network().by_key(Vector3i(StreetMap.MAIN_ROAD, row, 0))

func _state(map: CityMap, day: int) -> CityState:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	return state

func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng

func _start(city: City, map: CityMap, day: int) -> void:
	city.start_day(_state(map, day), day, _rng(), DaySpec.for_day(day))

func _gather_heads(under: Node, into: Array[TrafficLight]) -> void:
	for child in under.get_children():
		if child is TrafficLight:
			into.append(child as TrafficLight)
		_gather_heads(child, into)

func _check_heads(t: TestRunner, heads: Array[TrafficLight], down: Array[Vector2], when: String) -> void:
	var wrong: Array[Vector2] = []
	for head in heads:
		if head.visible == down.has(head.position):
			wrong.append(head.position)
	t.check(not heads.is_empty() and wrong.is_empty(),
			"%s every head shows but the %d taken down (%d heads, wrong at %s)" % [when, down.size(), heads.size(), wrong])

## No body of a street's wall stands before a house's door, and the case is real: at its mouth, some wall would.
func _check_the_doors(t: TestRunner, city: City, map: CityMap) -> void:
	var doors := city.fronts().house_doors()
	var plan := city.streets().region_plan()
	var before_a_door := 0
	var would_at_the_mouth := 0
	for segment: StreetNetwork.Segment in plan.wall_segments():
		if not segment.horizontal:
			continue
		var street := map.tile_rect_to_world(segment.tile_rect())
		for body in plan.wall_plans():
			if street.has_point(body.placed_at()):
				before_a_door += int(_is_before_a_door(doors, street, body))
		var at_a := map.wall_stands_at_a(segment.key(), true)
		var mouth := map.tile_rect_to_world(segment.mouth_rect(at_a))
		for body in SealPlanner.place_hard_on(Shipped.rows(), map, segment, "roadblock", at_a):
			var at_the_mouth := EventPlan.new(body.row(), Vector2(mouth.get_center().x, body.placed_at().y))
			would_at_the_mouth += int(_is_before_a_door(doors, street, at_the_mouth))
	t.check(would_at_the_mouth > 0, "a wall at some street's mouth would stand before a house's door (%d)" % would_at_the_mouth)
	t.check(before_a_door == 0, "and no body of the day's walls stands before one (%d)" % before_a_door)

## Whether `body`, on the street running across over `street`, leaves her no place to stand before one of `doors`.
static func _is_before_a_door(doors: FrontPlaces, street: Rect2, body: EventPlan) -> bool:
	var ground := body.body_ground()
	var box := ground.box(Tuning.PLAYER_BODY_RADIUS)
	for x in doors.near(Vector2(box.get_center().x, street.position.y), box.size.x * 0.5):
		if ground.is_within(Vector2(x, street.position.y + Tuning.PLAYER_BODY_RADIUS), Tuning.PLAYER_BODY_RADIUS):
			return true
	return false
