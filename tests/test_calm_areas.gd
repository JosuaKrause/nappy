extends RefCounted
## `CalmAreas`, the day's calm areas as dawn sees them: the one place what a calm area's ground
## is, which of them she has used this act, and which one the swing day sets
## aside, is worked out, checked here once on a map laid out by hand with known answers.
## Everything else that needs these facts is handed the object, or a stand-in with the answers
## set (`tests/fake_calm_areas.gd`).
##
## The map is two blocks: a park filling its block's lot, and a courtyard whose calm is the court
## alone (`BlockLayout.open_ground()`), the case a whole-lot reading gets wrong.

## The park's block, whose calm ground is its whole lot (`_park()`).
const PARK := Vector2i(0, 0)
## The courtyard's block, whose calm ground is its court (`_court()`).
const COURT := Vector2i(1, 0)
## A block she settled in that is not calm today, as a requisitioned park is.
const TAKEN := Vector2i(2, 0)

func run(t: TestRunner) -> void:
	_test_each_area_answers_its_own_calm_ground(t)
	_test_used_and_unused_are_read_off_the_act(t)
	_test_the_swing_park_is_set_aside_on_the_swing_day_only(t)

## The park's lot, its whole block.
func _park() -> Rect2i:
	return Lattices.game().block_rect(PARK)

## The courtyard's court, four tiles square two tiles in from its block's corner.
func _court() -> Rect2i:
	return Rect2i(Lattices.game().block_rect(COURT).position + Vector2i(2, 2), Vector2i(4, 4))

## The same in world px.
func _in_px(rect: Rect2i) -> Rect2:
	var start := Lattices.px_at(Vector2(rect.position))
	return Rect2(start, Lattices.px_at(Vector2(rect.end)) - start)

## Two calm blocks, the second a courtyard with a four-tile court.
func _map() -> CityMap:
	var map := CityMap.new(Lattices.game(), Lattices.map_of(Vector2i(3, 1)))
	map.fill_rect(_park(), GameEnums.TileType.PARK)
	map.set_tile(_park().position, GameEnums.TileType.SIDEWALK)
	var court := _court()
	map.fill_rect(court, GameEnums.TileType.COURTYARD)
	map.set_tile(court.end - Vector2i.ONE, GameEnums.TileType.BUILDING)
	var layout := BlockLayout.new()
	layout.carve_open_ground(court)
	map.carve_block(COURT, layout)
	map.recompute_calm(FakeCityState.new().with_calm([PARK, COURT] as Array[Vector2i]))
	return map

func _test_each_area_answers_its_own_calm_ground(t: TestRunner) -> void:
	var calm := CalmAreas.of(_map())
	t.check(calm.blocks() == ([PARK, COURT] as Array[Vector2i]),
			"the calm areas are the map's calm blocks, in its order")
	t.check(calm.rect_of(PARK) == _park(),
			"a park's calm ground is its whole lot")
	t.check(calm.rect_of(COURT) == _court(),
			"a courtyard's calm ground is its court alone, not its lot")
	t.check(calm.ground_of(COURT) == _in_px(_court()),
			"and the same ground in world space, where the lattice's tiles lie")
	t.check(calm.rect_of(TAKEN) == Rect2i() and calm.ground_of(TAKEN) == Rect2(),
			"a block that is not calm has no calm ground")

func _test_used_and_unused_are_read_off_the_act(t: TestRunner) -> void:
	var used: Array[Vector2i] = [TAKEN, COURT]
	var calm := CalmAreas.of(_map(), used)
	var unused: Array[Vector2i] = []
	for block in calm.blocks():
		if not calm.used().has(block):
			unused.append(block)
	t.check(unused == ([PARK] as Array[Vector2i]),
			"the calm areas she has not used are the rest of the calm blocks")
	t.check(calm.unused_ground() == ([_in_px(_park())] as Array[Rect2]),
			"the ground nothing may be placed near is theirs")
	var fresh := CalmAreas.of(_map())
	t.check(fresh.unused_ground().size() == 2,
			"with nothing used this act, every calm area is unused")

## The first day whose narrow resistance target (`ResistanceSteps.narrow_target_on()`) is another
## place than the swing, a door, or 0 on a calendar with none.
func _a_day_whose_narrow_target_is_not_the_swing() -> int:
	for step in ResistanceSteps.all():
		var narrow := ResistanceSteps.narrow_target_on(step.day)
		if narrow and narrow.target_kind != ResistanceSteps.TargetKind.PARK_SWING:
			return step.day
	return 0

## The park is the city's swing park (`BlockPlan.force_open_on()`, which
## `CityGenerator.swing_park()` reads), and the swing's tile stands in it.
func _test_the_swing_park_is_set_aside_on_the_swing_day_only(t: TestRunner) -> void:
	var map := _map()
	var plan := BlockPlan.of(GameEnums.BlockPurpose.PARK)
	plan.force_open_on(ResistanceSteps.swing_day())
	map.plan_block(PARK, plan)
	var swing: Array[Vector2i] = [_park().get_center()]
	var none: Array[Vector2i] = []
	var day := ResistanceSteps.swing_day()
	t.check(CalmAreas.of(map, none, day, swing).besides() == PARK,
			"on the swing day, with the swing a target, the swing's park does not count")
	t.check(CalmAreas.of(map, none, day - 1, swing).besides() == CalmAreas.NONE,
			"on another day every calm area counts")
	var other := _a_day_whose_narrow_target_is_not_the_swing()
	t.check(other > 0, "the calendar has a narrow target that is not the swing (day %d)" % other)
	t.check(CalmAreas.of(map, none, other, swing).besides() == CalmAreas.NONE,
			"and on a day whose narrow target is another place, with a target to reach, too")
	t.check(CalmAreas.of(map, none, day, none).besides() == CalmAreas.NONE,
			"and on the swing day with no swing to reach, every calm area counts")
	map.recompute_calm(FakeCityState.new().with_calm([COURT] as Array[Vector2i]))
	t.check(CalmAreas.of(map, none, day, swing).besides() == CalmAreas.NONE,
			"as it does once the swing's park is no longer calm")
