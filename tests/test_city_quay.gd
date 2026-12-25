extends RefCounted
## The guard rail and the lanterns the city stands on its southern bulkhead (`QuayRail`,
## `QuayLantern`, put there by `City._fit_out_the_bulkhead()`), and what they leave alone: each
## stands on the coping of the sea wall the ground paints in the bulkhead row, outside the map, sorted
## with the walkers on the promenade it rises over in the picture, with no body, and
## the map the city was built on is still the generated one tile for tile, so the route decision is
## the one it was. The rail runs the whole shore as far as anything can be seen from her and stops
## only where the bridge leaves.
##
## **This is a direct test of the city's south edge**, so the real city is built, from a cached map
## (`tests/city_map_cache.gd`), as `tests/test_city_ground_water.gd` builds it for the water.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const QUAY_SEED := 4242

func run(t: TestRunner) -> void:
	var run := RunCity.started_run(QUAY_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(QUAY_SEED))
	var rails: Array[QuayRail] = []
	var lanterns: Array[QuayLantern] = []
	var pending: Array[Node] = [city]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is QuayRail:
			rails.append(node as QuayRail)
		elif node is QuayLantern:
			lanterns.append(node as QuayLantern)
		pending.append_array(node.get_children())
	_test_lanterns_stand_on_the_sea_wall(t, city, lanterns)
	_test_the_rail_runs_the_shore(t, city, rails)
	var fittings: Array[Node2D] = []
	fittings.append_array(rails)
	fittings.append_array(lanterns)
	for fitting in fittings:
		t.check(not fitting is CollisionObject2D and fitting.find_children("*", "CollisionObject2D", true, false).is_empty(),
				"a fitting on the bulkhead has no body, so nothing about the edge stops her differently")
	_test_no_tile_changed(t, city)
	_test_the_marks_are_raised_over_the_edge(t, city, lanterns)
	city.free()

func _test_lanterns_stand_on_the_sea_wall(t: TestRunner, city: City,
		lanterns: Array[QuayLantern]) -> void:
	t.check(lanterns.size() > 1, "the bulkhead carries lanterns (%d)" % lanterns.size())
	var size := city.map().size_in_tiles()
	for lantern in lanterns:
		var foot := city.map().world_to_tile(lantern.position)
		t.check(lantern.position.y > city.map().world_size().y and foot.y == size.y,
				"a lantern's foot is in the bulkhead row, outside the walkable map (%s)" % foot)
		t.check(city.scenery_ground_source(foot) == GroundTiles.BULKHEAD,
				"a lantern stands on the sea wall the ground paints, never in the water or on the "
				+ "bridge (%s)" % foot)

func _test_the_rail_runs_the_shore(t: TestRunner, city: City, rails: Array[QuayRail]) -> void:
	t.check(not rails.is_empty(), "the bulkhead carries a rail")
	if rails.is_empty():
		return
	var edge := city.map().world_size()
	var size := city.map().size_in_tiles()
	var entities := city.layers().node(DrawLayer.Layer.ENTITIES)
	var spans: Array[Rect2] = []
	for rail in rails:
		t.check(rail.position.y > edge.y and city.map().world_to_tile(rail.position).y == size.y,
				"a rail run's foot is in the bulkhead row, outside the walkable map (%s)" % rail.position)
		t.check(rail.get_parent() == entities,
				"a rail run is y-sorted with the walkers whose picture it rises over")
		spans.append(rail.residence().bounds())
	spans.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	t.check(spans[0].position.x <= -Tuning.OUT_OF_SIGHT
			and spans[spans.size() - 1].end.x >= edge.x + Tuning.OUT_OF_SIGHT,
			"the rail runs past both ends of the map as far as anything can be seen from her")
	var bridge_x := city.bridge_world_position().x
	var corridor := Lattices.up().width_px()
	for i in range(1, spans.size()):
		var gap_from := spans[i - 1].end.x
		var gap_to := spans[i].position.x
		t.check(gap_from <= bridge_x and bridge_x <= gap_to and gap_to - gap_from <= corridor,
				"the rail stops only where the bridge leaves, for no more than its corridor")

## The city tells its world what of its edge hangs over the street (`Overhangs`), so a caret there is drawn over it:
## the tunnel's front either side of its mouth, the bridge's towers over its deck, and each lantern on the sea wall.
func _test_the_marks_are_raised_over_the_edge(t: TestRunner, city: City, lanterns: Array[QuayLantern]) -> void:
	var overhangs := city.overhangs()
	var tunnel := city.tunnel_world_position()
	var above := Vector2(0.0, -EventPictures.MARK_HEIGHT)
	for aside: float in [-104.0, 104.0]:
		t.check(overhangs.covers(Rect2(tunnel + Vector2(aside, 15.0) + above, Vector2.ONE)),
				"a mark over somebody at the wall beside the tunnel's mouth is under its front (%.0f)" % aside)
	t.check(overhangs.covers(Rect2(city.bridge_world_position() + Vector2(-50.0, 200.0), Vector2.ONE)),
			"a mark over a car on the bridge is under its towers and cables")
	t.check(overhangs.hides(null, tunnel - Vector2(0.0, CityEdge.DARK_FROM_PX + 1.0), Vector2.DOWN)
			and not overhangs.hides(null, tunnel - Vector2(0.0, CityEdge.DARK_FROM_PX - 1.0), Vector2.DOWN)
			and not overhangs.hides(null, city.bridge_world_position() + Vector2(0.0, 200.0), Vector2.DOWN),
			"what stands in the tunnel's full dark is hidden, and nothing on the bridge is")
	t.check(lanterns.all(func(lantern: QuayLantern) -> bool:
			return overhangs.covers(Rect2(lantern.position - Vector2(0.0, 60.0), Vector2.ONE))),
			"a mark behind a quay lantern is under it")
	t.check(not overhangs.near(city.map().doorstep_world_position()),
			"and nothing hangs over the street at her door")

## The map the city was built on, compared with the generated one tile for tile: what the fittings
## stand on is outside it, and nothing was written into it for them.
func _test_no_tile_changed(t: TestRunner, city: City) -> void:
	var generated := MapCache.of(QUAY_SEED)
	var size := generated.size_in_tiles()
	var changed := 0
	for y in size.y:
		for x in size.x:
			if city.map().tile_at(Vector2i(x, y)) != generated.tile_at(Vector2i(x, y)):
				changed += 1
	t.check(city.map().size_in_tiles() == size and changed == 0,
			"the fittings change no tile of the map (%d changed)" % changed)
