extends RefCounted
## What `RecipeCityBuilder` and `SceneRecipe` accept and refuse, read off the map they answer with. The
## real `City` drawing a built map is `tests/test_recipe_city_drawing.gd`.

## The diagnostics a builder's or loader's answer carries.
func _errors(result: Dictionary) -> Array[String]:
	return result.errors

func _recipe() -> Dictionary:
	return {"version": 1, "name": "construction check", "seed": 7,
			"extent": {"scope": "full"}, "city": {"context_seed": 1917503},
			"anchors": {"start": "doorstep"}, "setup": {}, "playback": {}}

func run(t: TestRunner) -> void:
	_test_fixture(t)
	_test_malformed_file(t)
	var input := _recipe()
	var original := RecipeCityBuilder.build(Shipped.rows(), input)
	t.check(_errors(original).is_empty(), "ordinary context constructs: %s" % [original.errors])
	if not _errors(original).is_empty():
		return
	var map: CityMap = original.map
	_test_station_pins(t)
	_test_closures(t, map)
	_test_a_crane_is_pinned_only_where_it_can_stand(t, map)
	_test_a_closure_must_fit_a_bounded_window(t, map)
	var pinned := _recipe()
	pinned.city.dead_ends = [{"segment": [9, 1, 0], "end": "a"}]
	pinned.city.power_station = {"blocks": [8, 1, 2, 1], "door_block": [8, 1]}
	var yard := RecipeCityBuilder.build(Shipped.rows(), pinned)
	t.check(_errors(yard).is_empty(), "directly pinned yard join passes production checks: %s" % [yard.errors])
	# A layout pin remains meaningful in both contexts. Structural pins can become
	# ineligible when unrelated calm/route geometry changes, and must then be refused.
	var layout_pin := _recipe()
	layout_pin.city.lots = [{"blocks": [5, 5, 1, 1], "purpose": "residential"}]
	layout_pin.city.layouts = [{"block": [5, 5], "seed": 123}]
	var first_context := RecipeCityBuilder.build(Shipped.rows(), layout_pin)
	layout_pin.city.context_seed = 61400
	var other_context := RecipeCityBuilder.build(Shipped.rows(), layout_pin)
	t.check(_errors(first_context).is_empty() and _errors(other_context).is_empty(),
			"different construction contexts accept the same explicit lot/layout: %s / %s" % [first_context.errors, other_context.errors])
	if _errors(first_context).is_empty() and _errors(other_context).is_empty():
		var first: Array[Rect2i] = []
		var other: Array[Rect2i] = []
		var first_map: CityMap = first_context.map
		var other_map: CityMap = other_context.map
		var lot := first_map.lot_rect(Vector2i(5, 5))
		for footprint: Rect2i in first_map.building_lots():
			if lot.encloses(footprint):
				first.append(footprint)
		for footprint: Rect2i in other_map.building_lots():
			if lot.encloses(footprint):
				other.append(footprint)
		t.check(not first.is_empty() and first == other,
				"explicit building layout survives changed random construction context")
		t.check(first_map.tiles_snapshot() != other_map.tiles_snapshot(),
				"unpinned construction changes with its context seed")
	pinned.city.context_seed = 61400
	t.check(not _errors(RecipeCityBuilder.build(Shipped.rows(), pinned)).is_empty(),
			"changed context refuses ineligible station/dead-end pins instead of moving them")
	input["typo"] = true
	t.check(not SceneRecipe.validate(input, Lattices.game()).is_empty(), "unknown top-level data is rejected")
	input.erase("typo")
	var city: Dictionary = input.city
	city["tiles"] = []
	t.check(not SceneRecipe.validate(input, Lattices.game()).is_empty(), "post-generation tile patches are unsupported")
	city.erase("tiles")
	input.version = 99
	t.check(not SceneRecipe.validate(input, Lattices.game()).is_empty(), "unsupported versions fail before construction")
	input.version = 1
	input.classification = "fixture"
	input.expected_violations = ["city.guarantee:imaginary failure"]
	t.check(not _errors(RecipeCityBuilder.build(Shipped.rows(), input)).is_empty(),
			"fixtures require every expected diagnostic")
	input.erase("classification")
	input.erase("expected_violations")
	input.seed = 9999
	var repeated := RecipeCityBuilder.build(Shipped.rows(), input)
	var repeated_map: CityMap = repeated.map
	t.check(repeated_map.tiles_snapshot() == map.tiles_snapshot(),
			"unrelated runtime seed cannot move construction pins")
	city.dead_ends = [{"segment": [5, 6, 0], "end": "a"}]
	t.check(not _errors(RecipeCityBuilder.build(Shipped.rows(), input)).is_empty(),
			"home street cannot become an authored dead end")
	city.erase("dead_ends")
	input.city.power_station = {"blocks": [8, 1, 2, 1], "door_block": [8, 1]}
	input.extent = {"scope": "bounded", "bounds": [136, 0, 41, 72]}
	input.anchors = {"door": "power_station_door"}
	var bounded := RecipeCityBuilder.build(Shipped.rows(), input)
	t.check(_errors(bounded).is_empty(), "bounded context retains whole footprints: %s" % [bounded.errors])
	if _errors(bounded).is_empty():
		var local: CityMap = bounded.map
		t.check(local.is_walkable(Vector2i(-100, -100)), "bounded exterior permits walking beyond the original world")
		t.check(not local.is_street(Vector2i(-100, -100)), "fallback ground never claims to be a generated street")
	_test_examples(t)
	_test_the_stretch_schema(t)

## A stretch recipe's schema (`SceneRecipe.validate()`), asked of day 7's task scene: a stretch
## scope needs its stretch, a stretch lists ground and never a building tile, and a street tree
## is listed under `trees`, the shared placement source, never under `props`.
func _test_the_stretch_schema(t: TestRunner) -> void:
	var data: Dictionary = SceneRecipe.load_file(
			"res://scene-recipes/task-07-package.json", Lattices.game()).data
	var bare := data.duplicate(true)
	bare.erase("stretch")
	t.check("\n".join(SceneRecipe.validate(bare, Lattices.game())).contains("come together"),
			"a stretch scope needs its stretch")
	var walled := data.duplicate(true)
	walled.stretch.tiles["building"] = [[0, 0, 0]]
	t.check("\n".join(SceneRecipe.validate(walled, Lattices.game())).contains("not a walkable tile type"),
			"a stretch lists ground, never a building tile")
	var prop := data.duplicate(true)
	(prop.stretch.props as Array).append({"kind": "street_tree", "at": [0, 0]})
	t.check("\n".join(SceneRecipe.validate(prop, Lattices.game())).contains("stretch.props"),
			"a street tree is listed under trees, the shared placement source")

func _test_station_pins(t: TestRunner) -> void:
	var input := _recipe()
	input.city.power_station = {"blocks": [8, 1, 2, 1], "door_block": [9, 1]}
	var accepted := RecipeCityBuilder.build(Shipped.rows(), input)
	t.check(_errors(accepted).is_empty(), "another eligible station door is honored: %s" % [accepted.errors])
	if _errors(accepted).is_empty():
		var map: CityMap = accepted.map
		t.check(map.power_station_door_street().key() == Vector3i(9, 2, 0),
				"requested east door owns the station street before region dependents")
	input.city.power_station.door_block = [7, 1]
	t.check(not _errors(RecipeCityBuilder.build(Shipped.rows(), input)).is_empty(),
			"a door outside the station pair is refused without choosing another door")
	# A pair of another city, whose blocks there may hold it.
	input.city.context_seed = 1917501
	input.city.power_station = {"blocks": [1, 2, 2, 1], "door_block": [1, 2]}
	accepted = RecipeCityBuilder.build(Shipped.rows(), input)
	t.check(_errors(accepted).is_empty(), "eligible authored pair overrides industrial preference: %s" % [accepted.errors])
	if _errors(accepted).is_empty():
		var map: CityMap = accepted.map
		t.check(map.power_station_blocks() == Rect2i(1, 2, 2, 1),
				"explicit station footprint survives candidate ranking")

func _test_fixture(t: TestRunner) -> void:
	var input := _recipe()
	# A city whose lots of two blocks may hold both parks.
	input.city.context_seed = 1917501
	input.city.lots = [
		{"blocks": [1, 1, 2, 1], "purpose": "park"},
		{"blocks": [8, 8, 2, 1], "purpose": "park"}]
	var refused := RecipeCityBuilder.build(Shipped.rows(), input)
	t.check(not _errors(refused).is_empty(), "normal scenes refuse a context without the mandatory square zone")
	input.classification = "fixture"
	input.expected_violations = ["city.guarantee:no open calm zone is 2 blocks square"]
	var allowed := RecipeCityBuilder.build(Shipped.rows(), input)
	t.check(_errors(allowed).is_empty(), "explicit fixture matches the exact violated production guarantee: %s" % [allowed.errors])
	if _errors(allowed).is_empty():
		var manifest: Dictionary = allowed.manifest
		var checks: Array = manifest.checks
		t.check(manifest.classification == "fixture" and not checks.has("full_context_guarantees"),
				"expected failures never receive a normal full-guarantee certificate")
		var expected: Array = input.expected_violations
		expected.append("city.guarantee:extra")
		t.check(not _errors(RecipeCityBuilder.build(Shipped.rows(),
				input)).is_empty(), "extra expected failures cannot silently disappear")

func _test_malformed_file(t: TestRunner) -> void:
	var path := "user://scene-recipe-malformed-test.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{\"version\":")
	file.close()
	t.check(not _errors(SceneRecipe.load_file(path, Lattices.game())).is_empty(), "malformed JSON returns a diagnostic without engine errors")
	DirAccess.remove_absolute(path)
	t.check(not _errors(SceneRecipe.load_file(path, Lattices.game())).is_empty(), "missing file returns a diagnostic without engine errors")

func _test_closures(t: TestRunner, map: CityMap) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var planned := ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(1),
			rng, RouteTree.for_day(map, 1, null))
	t.check(not planned.is_empty(), "closure comparison has a production-selected candidate")
	if planned.is_empty():
		return
	var key := planned[0].street_key()
	var input := _recipe()
	input.setup.day = 1
	input.city.closures = [{"segment": [key.x, key.y, key.z], "kind": "roadworks"}]
	var accepted := RecipeCityBuilder.build(Shipped.rows(), input)
	t.check(_errors(accepted).is_empty(), "authored closure uses the production candidate and invariant: %s" % [accepted.errors])
	input.city.closures[0].kind = "rubble"
	t.check(not _errors(RecipeCityBuilder.build(Shipped.rows(), input)).is_empty(),
			"late-game closure cannot be pinned on day one")
	input.city.closures[0] = {"segment": [5, 6, 0], "kind": "roadworks"}
	t.check(not _errors(RecipeCityBuilder.build(Shipped.rows(), input)).is_empty(),
			"the home closure exclusion still rejects an exact recipe pin")

## **A recipe pins a crane where one can stand, and is refused one where it cannot.** Of the streets
## the planner closes on day 1 over a run of streams, one that `RoadClosure.takes_a_crane()` accepts
## builds with a crane closing it, and a north-south one is refused as `closure.crane`, past every
## check before it (the recipe's own list of kinds, the candidates, the day's kinds).
func _test_a_crane_is_pinned_only_where_it_can_stand(t: TestRunner, map: CityMap) -> void:
	var tree := RouteTree.for_day(map, 1, null)
	var fits := Vector3i(-1, -1, -1)
	var upright := Vector3i(-1, -1, -1)
	for stream in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = stream
		for closure in ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(1), rng, tree):
			if closure is ParkClosure:
				continue
			var street := map.street_network().by_key(closure.street_key())
			if RoadClosure.takes_a_crane(map, street):
				fits = closure.street_key()
			elif not street.horizontal:
				upright = closure.street_key()
		if fits.x >= 0 and upright.x >= 0:
			break
	t.check(fits.x >= 0 and upright.x >= 0,
			"the planner closes a street that takes a crane (%s) and a north-south one (%s)"
			% [fits, upright])
	if fits.x < 0 or upright.x < 0:
		return
	var input := _recipe()
	input.setup.day = 1
	input.city.closures = [{"segment": [fits.x, fits.y, fits.z], "kind": "crane"}]
	var accepted := RecipeCityBuilder.build(Shipped.rows(), input)
	t.check(_errors(accepted).is_empty(), "a crane pinned on %s builds: %s" % [fits, accepted.errors])
	if _errors(accepted).is_empty():
		var built: CityMap = accepted.map
		var kinds: Array[int] = []
		for closure in built.recipe_road_closures():
			kinds.append(closure.kind())
		t.check(kinds == [RoadClosure.Kind.CRANE], "the pinned street is closed by a crane (%s)" % [kinds])
	input.city.closures = [{"segment": [upright.x, upright.y, upright.z], "kind": "crane"}]
	var refused := _errors(RecipeCityBuilder.build(Shipped.rows(), input))
	t.check(refused.size() == 1 and refused[0].begins_with("closure.crane:"),
			"a crane pinned on the north-south %s is refused as closure.crane: %s" % [upright, refused])

## A bounded scene shows a window of the map, and a closure it pins must lie wholly inside it: the
## same pin passes in a window that holds its street and is refused as `extent.closure` in one that
## stops short of it.
func _test_a_closure_must_fit_a_bounded_window(t: TestRunner, map: CityMap) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var planned := ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(1),
			rng, RouteTree.for_day(map, 1, null))
	if planned.is_empty():
		return
	var mouths := planned[0].mouth_rects()
	var street := mouths[0].merge(mouths[1])
	var key := planned[0].street_key()
	var whole := Rect2i(Vector2i.ZERO, map.size_in_tiles())
	var short := Rect2i(street.position, street.size - Vector2i.ONE)
	for window: Rect2i in [whole, short]:
		var input := _recipe()
		input.extent = {"scope": "bounded",
				"bounds": [window.position.x, window.position.y, window.size.x, window.size.y]}
		input.setup.day = 1
		input.city.closures = [{"segment": [key.x, key.y, key.z], "kind": "roadworks"}]
		var refused := "\n".join(_errors(RecipeCityBuilder.build(Shipped.rows(),
				input))).contains("extent.closure")
		t.check(refused == (window == short),
				"a closure's street %s a window %s (%s)" % ["outside" if window == short else "inside",
				"it is refused by" if window == short else "it passes", window])

func _test_examples(t: TestRunner) -> void:
	for side: String in ["hall", "yard"]:
		var loaded := SceneRecipe.load_file("res://scene-recipes/power-station-%s.json" % side, Lattices.game())
		t.check(_errors(loaded).is_empty(), "%s example parses" % side)
		var built := RecipeCityBuilder.build(Shipped.rows(), loaded.data)
		t.check(_errors(built).is_empty(), "%s example is a possible normal scene: %s" % [side, built.errors])
		if not _errors(built).is_empty():
			continue
		var map: CityMap = built.map
		t.check(map.is_walkable(map.world_to_tile(built.anchors.start)), "%s start is exactly walkable" % side)
