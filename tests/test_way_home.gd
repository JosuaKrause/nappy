extends RefCounted
## `WayHome`: the step of her way home on foot, over the ground the walk's reach says is shut today. Alone, with no
## watcher.
##
## **The field is swept over the map's own tile grid** (`CityMap.walk_field_from()`), so the ground is a real
## `CityMap` of streets (`StreetMap.full()`) with her door laid on it (`CityMap.lay_home()`), above the middle of the
## street from junction (2, 2) to (3, 2). The day's reach is a fake that answers the shut tiles the case sets.

## A reach that answers the tiles set on it, and counts how often it is asked for them.
class _Reach extends DayReach:
	var _closed := {}
	var _draws := 0
	var asked := 0

	## Shuts the tiles of `rect` as well, as a unit's draw does.
	func shut_rect(rect: Rect2i, map: CityMap) -> void:
		for tile in map.rect_tiles(rect):
			_closed[tile] = true
		_draws += 1

	## Overrides DayReach.shut.
	func shut() -> Dictionary:
		asked += 1
		return _closed.duplicate()

	## Overrides DayReach.is_shut.
	func is_shut(tile: Vector2i) -> bool:
		return _closed.has(tile)

	## Overrides DayReach.times_shut_more.
	func times_shut_more() -> int:
		return _draws

## Streets shut to her where the case says so, whatever stands on them.
class _Streets extends ShutStreets:
	var shut := Rect2i()

	func _init() -> void:
		super(null)

	## Overrides ShutStreets.is_shut.
	func is_shut(tile: Vector2i) -> bool:
		return shut.has_point(tile)

func run(t: TestRunner) -> void:
	_test_it_leads_along_the_street_and_up_to_the_door(t)
	_test_a_shut_street_is_walked_round(t)
	_test_a_body_on_her_sidewalk_turns_no_arrow(t)
	_test_a_street_with_both_sidewalks_blocked_is_shut_though_its_road_is_open(t)
	_test_with_no_way_home_or_no_reach_there_is_no_step(t)
	_test_a_standing_step_is_kept_while_it_is_true(t)
	_test_the_ground_is_read_again_only_when_the_way_is_shut(t)
	_test_a_sweep_made_anew_keeps_what_was_shut_to_her(t)

func _street(junction: Vector2i, across := true) -> Rect2i:
	return Lattices.game().street_rect(junction, across)

func _city() -> CityMap:
	var map := StreetMap.full()
	var street := _street(Vector2i(2, 2))
	var door := Rect2i(street.position + Vector2i(street.size.x / 2 - 1, -2), Vector2i(2, 2))
	map.fill_rect(door, GameEnums.TileType.HOME)
	map.lay_home(door)
	return map

func _home(map: CityMap, reach: DayReach, streets := _Streets.new()) -> WayHome:
	return WayHome.new(map, func() -> DayReach: return reach, streets)

func _test_it_leads_along_the_street_and_up_to_the_door(t: TestRunner) -> void:
	var map := _city()
	var home := _home(map, _Reach.new())
	var street := _street(Vector2i(2, 2))
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.RIGHT
			and home.toward(street.end - Vector2i.ONE, Vector2.LEFT) == Vector2i.LEFT,
			"from either end of her street it runs along it toward her door")
	var door := map.home_tile_rect()
	t.check(home.toward(Vector2i(door.position.x, door.end.y), Vector2.DOWN) == Vector2i.UP
			and home.toward(Vector2i(door.end.x - 1, door.end.y), Vector2.DOWN) == Vector2i.UP,
			"on the doorstep it is the step up to the door")
	t.check(home.toward(door.position, Vector2.DOWN) == Vector2i.ZERO, "and at the door there is none")
	# The street below is parallel: the door is straight up over the houses between.
	var below := _street(Vector2i(2, 3))
	var step := home.toward(below.position + Vector2i(1, 1), Vector2.DOWN)
	t.check(step == Vector2i.LEFT, "from the street behind the houses it goes round them, never through (%s)" % step)

func _test_a_shut_street_is_walked_round(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var west := _street(Vector2i(2, 2))
	# The stretch of her street between its left end and her door.
	reach.shut_rect(Rect2i(west.position + Vector2i(2, 0), Vector2i(2, west.size.y)), map)
	var home := _home(map, reach)
	t.check(home.toward(west.position, Vector2.RIGHT) == Vector2i.LEFT,
			"with her street shut ahead of her the way home is back and round")

## A body on her sidewalk, with the road beside it open: from every tile of the sidewalk before it and past it the
## arrow runs along the street, though the walk itself steps round it.
func _test_a_body_on_her_sidewalk_turns_no_arrow(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 2))
	var body := Rect2i(street.position + Vector2i(1, 0), Vector2i(2, 2))
	reach.shut_rect(body, map)
	var home := _home(map, reach)
	var pointed := {}
	for x: int in [0, 3]:
		for y in 2:
			pointed[home.toward(street.position + Vector2i(x, y), Vector2.RIGHT)] = true
	t.check(body.end.y < street.end.y and pointed.keys() == [Vector2i.RIGHT], "along the street past the body (%s)" % [pointed.keys()])

## A body on each sidewalk of her street leaves the road between them open, and the street is shut to her all the same,
## as the thought that turns her back there says: on this side of them the way home is back, past them it is on.
func _test_a_street_with_both_sidewalks_blocked_is_shut_though_its_road_is_open(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 2))
	reach.shut_rect(Rect2i(street.position + Vector2i(1, 0), Vector2i(1, 2)), map)
	reach.shut_rect(Rect2i(street.position + Vector2i(1, street.size.y - 2), Vector2i(1, 2)), map)
	var before := street.position + Vector2i(0, 1)
	t.check(_home(map, reach).toward(before, Vector2.RIGHT) == Vector2i.RIGHT, "a street open to her is walked on through")
	var streets := _Streets.new()
	streets.shut = street
	var home := _home(map, reach, streets)
	t.check(home.toward(before, Vector2.RIGHT) == Vector2i.LEFT, "one shut to her is not")
	t.check(home.toward(street.position + Vector2i(3, 1), Vector2.LEFT) == Vector2i.RIGHT, "and past what shuts it the way is on")

func _test_with_no_way_home_or_no_reach_there_is_no_step(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	reach.shut_rect(map.home_tile_rect(), map)
	var at := _street(Vector2i(2, 2)).position
	t.check(_home(map, reach).toward(at, Vector2.RIGHT) == Vector2i.ZERO, "a shut home has no way to it")
	t.check(_home(map, null).toward(at, Vector2.RIGHT) == Vector2i.ZERO, "nor has a walk with no reach")

## On the box at the end of her street, both along and across it lead home from its far corner: the step an arrow
## already points stays, and one that leads away does not.
func _test_a_standing_step_is_kept_while_it_is_true(t: TestRunner) -> void:
	var map := _city()
	var home := _home(map, _Reach.new())
	var corner := Lattices.game().box_rect(Vector2i(2, 2)).position + Vector2i(0, Lattices.across().width() - 1)
	t.check(home.toward(corner, Vector2.ZERO, Vector2i.UP) == Vector2i.UP
			and home.toward(corner, Vector2.ZERO, Vector2i.RIGHT) == Vector2i.RIGHT, "either true step stays")
	t.check(home.toward(corner, Vector2.ZERO, Vector2i.DOWN) == home.toward(corner, Vector2.ZERO),
			"one that leads away gives way to the true one")

## The shares of the sweep under way, taken until there is a step from `tile`; how many it took.
func _carried_on(home: WayHome, tile: Vector2i) -> int:
	var shares := 0
	while home.toward(tile, Vector2.LEFT) == Vector2i.ZERO and shares < 1000:
		home.carry_on()
		shares += 1
	return shares

## The whole city is swept once, as the day is ready, and again only where a unit shuts the way it answers with: a draw
## elsewhere leaves the answer what it is. The sweep made anew is taken a share at a time, with no step until it is done.
func _test_the_ground_is_read_again_only_when_the_way_is_shut(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var home := _home(map, reach)
	var street := _street(Vector2i(2, 2))
	home.begin_walk()
	home.get_ready()
	t.check(reach.asked == 1, "swept as the day is ready")
	for i in 5:
		home.toward(street.position + Vector2i(i, 0), Vector2.LEFT)
	t.check(reach.asked == 1, "and no more as she walks (%d)" % reach.asked)
	reach.shut_rect(_street(Vector2i(5, 5)), map)
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.RIGHT and reach.asked == 1,
			"nor where a unit shuts a street that is not on her way")
	reach.shut_rect(Rect2i(street.position + Vector2i(2, 0), Vector2i(2, street.size.y)), map)
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.ZERO and reach.asked == 2,
			"but where one shuts her way there is no step while it is swept again")
	var shares := _carried_on(home, street.position)
	t.check(shares > 1 and home.toward(street.position, Vector2.LEFT) == Vector2i.LEFT and reach.asked == 2,
			"over several ticks, the ground read the once, and the way is another (%d shares)" % shares)
	home.carry_on()
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.LEFT, "which then stands")
	home.begin_walk()
	home.toward(street.position, Vector2.LEFT)
	t.check(reach.asked == 3, "as it is on a new walk that was not made ready")

## Only the newly shut ground is worked out for a sweep made anew, and what was shut to her before stays shut: a
## street with both sidewalks blocked and its road open is not walked through again because a later draw shut another
## stretch.
func _test_a_sweep_made_anew_keeps_what_was_shut_to_her(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 2))
	reach.shut_rect(Rect2i(street.position + Vector2i(1, 0), Vector2i(1, 2)), map)
	reach.shut_rect(Rect2i(street.position + Vector2i(1, street.size.y - 2), Vector2i(1, 2)), map)
	var streets := _Streets.new()
	streets.shut = street
	var home := _home(map, reach, streets)
	var before := street.position + Vector2i(0, 1)
	t.check(home.toward(before, Vector2.LEFT) == Vector2i.LEFT, "back and round from the shut street")
	# The box behind her is shut on the walk's first row, so that walk is gone round.
	var junction := Lattices.game().box_rect(Vector2i(2, 2))
	reach.shut_rect(Rect2i(junction.position.x, before.y, junction.size.x, 1), map)
	home.toward(before, Vector2.LEFT)
	var shares := _carried_on(home, before)
	t.check(shares > 0 and home.toward(before, Vector2.LEFT) != Vector2i.RIGHT,
			"and still not through it once swept again (%d shares)" % shares)
