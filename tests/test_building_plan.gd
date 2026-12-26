extends RefCounted
## `BuildingPlan`, what the escape's building places and where: the rat on the basement's walk,
## early on it, the three steam vents each coming first before their own period is out, the masked man, how
## far from her door his start is, and the explosions outside, which stay off his stairs.
##
## The map is a stand-in for `InteriorMapPlan` (`Map`) that answers the questions the plan asks of
## it, with the basement's walk and vent sites as the case sets them: the placement is what is checked,
## not the building's geometry (`tests/test_interior.gd`). **The masked man's case and the
## explosions' read the real building** (`InteriorMap.build()`, a plan with no scene), since what they hold
## is that a distance the catalogue states is the one the layout has, and which ground is his stairs. The catalogue is the game's own rows, which are data.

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

	## Overrides InteriorMapPlan.run_down_the_stairs.
	func run_down_the_stairs(_part_id: String, _past_door: String) -> PackedVector2Array:
		return PackedVector2Array([Vector2(160.0, 160.0), Vector2(160.0, 192.0)])

	## Overrides InteriorMapPlan.door.
	func door(id: String) -> InteriorMapPlan.Door:
		var found := InteriorMapPlan.Door.new()
		found.id = id
		found.tile = Vector2i(5, 5)
		return found

func run(t: TestRunner) -> void:
	_test_the_rat_stands_on_the_basement_walk_short_of_its_middle(t)
	_test_the_vents_come_first_before_their_own_periods_are_out(t)
	_test_the_masked_mans_warning_is_counted_from_where_he_starts(t)
	_test_no_explosion_comes_on_the_masked_mans_stairs(t)

func _map() -> Map:
	var map := Map.new()
	for x in WALK_LENGTH:
		map.walk.append(Vector2i(10 + x, 20))
	for i in BuildingPlan.FINALE_STEAM_PERIODS.size():
		map.sites.append(Vector2(100.0 * (i + 1), 50.0))
	return map

func _plans(map: InteriorMapPlan) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return BuildingPlan.plan(Shipped.rows(), map, rng)

## The rat, the row `alley_mouse`, stands on the corridor she has to pass, so she meets it: on a tile of the basement's walk,
## past its entry and short of its middle, never at either end or in the half she reaches last.
func _test_the_rat_stands_on_the_basement_walk_short_of_its_middle(t: TestRunner) -> void:
	var map := _map()
	var rats: Array[EventPlan] = []
	for plan in _plans(map):
		if plan.row_id() == "alley_mouse":
			rats.append(plan)
	t.check(rats.size() == 1, "the basement has one rat")
	if rats.size() == 1:
		var along := -1
		for index in map.walk.size():
			if rats[0].placed_at() == map.tile_to_world(map.walk[index]):
				along = index
		t.check(along > 0 and along * 2 < map.walk.size() - 1,
				"it stands on the walk, past its entry and short of its middle (tile %d of %d)"
				% [along, map.walk.size()])

## The three vents are staggered so they do not open the whole corridor at once: each blows its first
## within its own period, and no two of them together.
func _test_the_vents_come_first_before_their_own_periods_are_out(t: TestRunner) -> void:
	var map := _map()
	var vents: Array[EventPlan] = []
	for plan in _plans(map):
		if plan.row_id() == "basement_steam":
			vents.append(plan)
	t.check(vents.size() == BuildingPlan.FINALE_STEAM_PERIODS.size(), "each vent site has its vent")
	var firsts := {}
	for i in vents.size():
		var first := vents[i].first_comes_in()
		var period := vents[i].comes_again_every()
		t.check(first >= 0.0 and first < period,
				"vent %d blows its first before its period of %.1f s is out (%.2f s)" % [i, period, first])
		firsts[snappedf(first, 0.1)] = true
	t.check(firsts.size() == vents.size(), "and no two blow their first together (%s)" % [firsts.keys()])

## The warning the masked man owes is counted from how far from her he starts as she comes out on his
## stairs (`EventCatalogue.MASKED_PURSUER_STARTS_WITHIN`, `EventDef.warning_time()`), so that distance is
## the building's own: from where his plan starts to where the door his ground leads to puts her down. And it leaves
## a little more than the least he owes, so that no px of it hangs on a rounding.
func _test_the_masked_mans_warning_is_counted_from_where_he_starts(t: TestRunner) -> void:
	var map := InteriorMap.build()
	var men: Array[EventPlan] = []
	for plan in _plans(map):
		if plan.row_id() == "masked_pursuer":
			men.append(plan)
	t.check(men.size() == 1, "the building plans one masked man")
	if men.size() != 1:
		return
	var way_in := map.door("hallway_first:%s" % BuildingPlan.PURSUED_SIDE)
	var step := map.tile_to_world(way_in.tile)
	t.check(men[0].comes_whenever_she_steps_on_it()
			and men[0].is_stepped_onto(step + Vector2(-32.0, 0.0), step),
			"her step onto the first floor's door to his stairs sends him")
	var comes_out := map.comes_out_at(map.door(way_in.target_door))
	var far := men[0].placed_at().distance_to(comes_out)
	t.check(absf(far - men[0].row().sets_off_within()) < 1.0,
			"he starts %.0fpx from where she comes out, as his row says (%.0fpx)"
			% [far, men[0].row().sets_off_within()])
	var row := men[0].row()
	t.check(row.warning_time() > row.minimum_telegraph(),
			"and from there his warning is longer than the least he owes (%.3fs of %.3fs)"
			% [row.warning_time(), row.minimum_telegraph()])

## No explosion comes while she is on the stairs the masked man chases her down (`EventPlan.stays_off()`):
## anywhere she may stand on them, and nowhere else in the building.
func _test_no_explosion_comes_on_the_masked_mans_stairs(t: TestRunner) -> void:
	var map := InteriorMap.build()
	var bang: EventPlan = null
	for plan in _plans(map):
		if plan.comes_where_she_stands():
			bang = plan
	t.check(bang != null, "the building plans the explosions outside")
	if bang == null:
		return
	var his := "stairwell_%s" % BuildingPlan.PURSUED_SIDE
	var wrong := 0
	var asked := 0
	for tile: Vector2i in map.floor_tiles():
		if not map.is_walkable(tile):
			continue
		asked += 1
		if bang.stays_off(map.tile_to_world(tile)) != (InteriorMap.part_at(tile) == his):
			wrong += 1
	t.check(asked > 0 and wrong == 0, "it stays off his stairs and nothing else (%d of %d tiles wrong)" % [wrong, asked])
