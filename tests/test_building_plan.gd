extends RefCounted
## `BuildingPlan`, what the escape's building places and where: the mouse on the basement's walk,
## early on it, and the three steam vents each coming first before their own period is out.
##
## The map is a stand-in for `InteriorMapPlan` (`Map`) that answers the five questions the plan asks of
## it, with the basement's walk and vent sites as the case sets them: the placement is what is checked,
## not the building's geometry (`tests/test_interior.gd`). The catalogue is the game's own rows, which
## are data.

## The basement's walk, a straight line of nine tiles.
const WALK_LENGTH := 9

## A building map that holds only what the plan reads of it.
class Map:
	extends InteriorMapPlan
	var walk: Array[Vector2i] = []
	var sites: Array[Vector2] = []

	## Overrides InteriorMapPlan.basement_walk.
	func basement_walk() -> Array[Vector2i]:
		return walk

	## Overrides InteriorMapPlan.vent_sites.
	func vent_sites() -> Array[Vector2]:
		return sites

	## Overrides InteriorMapPlan.waypoint.
	func waypoint(_id: String) -> Vector2i:
		return Vector2i(5, 5)

	## Overrides InteriorMapPlan.is_walkable.
	func is_walkable(_tile: Vector2i) -> bool:
		return true

	## Overrides InteriorMapPlan.stairwell_walk.
	func stairwell_walk(_part_id: String) -> Array[Vector2i]:
		return [Vector2i(5, 5), Vector2i(5, 6)]

func run(t: TestRunner) -> void:
	_test_the_mouse_stands_on_the_basement_walk_short_of_its_middle(t)
	_test_the_vents_come_first_before_their_own_periods_are_out(t)

func _map() -> Map:
	var map := Map.new()
	for x in WALK_LENGTH:
		map.walk.append(Vector2i(10 + x, 20))
	for i in BuildingPlan.FINALE_STEAM_PERIODS.size():
		map.sites.append(Vector2(100.0 * (i + 1), 50.0))
	return map

func _plans(map: Map) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return BuildingPlan.plan(Shipped.rows(), map, rng)

## The mouse stands on the corridor she has to pass, so she meets it: on a tile of the basement's walk,
## past its entry and short of its middle, never at either end or in the half she reaches last.
func _test_the_mouse_stands_on_the_basement_walk_short_of_its_middle(t: TestRunner) -> void:
	var map := _map()
	var mice: Array[EventPlan] = []
	for plan in _plans(map):
		if plan.row_id() == "alley_mouse":
			mice.append(plan)
	t.check(mice.size() == 1, "the basement has one mouse")
	if mice.size() == 1:
		var along := -1
		for index in map.walk.size():
			if mice[0].placed_at() == map.tile_to_world(map.walk[index]):
				along = index
		t.check(along > 0 and along * 2 < map.walk.size() - 1,
				"it stands on the walk, past its entry and short of its middle (tile %d of %d)"
				% [along, map.walk.size()])

## The three vents are staggered so they do not open the whole corridor at once on the first pass: all
## but the last blow their first before their own period is out, the last on its period.
func _test_the_vents_come_first_before_their_own_periods_are_out(t: TestRunner) -> void:
	var map := _map()
	var vents: Array[EventPlan] = []
	for plan in _plans(map):
		if plan.row_id() == "basement_steam":
			vents.append(plan)
	t.check(vents.size() == BuildingPlan.FINALE_STEAM_PERIODS.size(), "each vent site has its vent")
	for i in vents.size():
		var first := vents[i].first_comes_in()
		var period := vents[i].comes_again_every()
		if i < vents.size() - 1:
			t.check(first > 0.0 and first < period,
					"vent %d blows its first before its period of %.1f s is out (%.2f s)" % [i, period, first])
		else:
			t.check(is_equal_approx(first, period), "the last blows its first on its period (%.2f s)" % first)
