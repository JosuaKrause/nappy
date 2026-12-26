extends RefCounted
## `WayHome`: the step of her way home on foot, over the ground the walk's reach says is shut today. Alone, with no
## watcher.
##
## **The field is swept over the map's own tile grid** (`CityMap.walk_field_from()`), so the ground is a real
## `CityMap` of streets (`StreetMap.full()`) with her door laid on it (`CityMap.lay_home()`), above the middle of the
## street from junction (2, 2) to (3, 2). The day's reach is a fake that answers the shut tiles the case sets.

## A reach that answers the tiles set on it, and counts how often it is asked for some of them.
class _Reach extends DayReach:
	var _closed: Dictionary[Vector2i, bool] = {}
	var asked := 0

	## Shuts the tiles of `rect` as well, as a unit's draw does.
	func shut_rect(rect: Rect2i, map: CityMap) -> void:
		for tile in map.rect_tiles(rect):
			_closed[tile] = true

	## Overrides DayReach.is_shut.
	func is_shut(tile: Vector2i) -> bool:
		return _closed.has(tile)

	## Overrides DayReach.shut_count.
	func shut_count() -> int:
		return _closed.size()

	## Overrides DayReach.shut_after.
	func shut_after(count: int, most: int) -> Array[Vector2i]:
		asked += 1
		var after: Array[Vector2i] = []
		after.assign(_closed.keys().slice(count, count + most))
		return after

## Streets with the barriers the case stands on them, and shut while there is one, whatever else stands there.
class _Streets extends ShutStreets:
	var _barred: Array[Rect2i] = []
	var _times := 0

	func _init() -> void:
		super(null)

	## Stands a barrier across `street`, a street that runs across the screen, `along` tiles into it.
	func bar(street: Rect2i, along: int) -> void:
		_barred.append(Rect2i(street.position + Vector2i(along, 0), Vector2i(1, street.size.y)))
		_times += 1

	func take_the_last_away() -> void:
		_barred.pop_back()
		_times += 1

	## Overrides ShutStreets.version.
	func version() -> Vector2i:
		return Vector2i(_times, 0)

	## Overrides ShutStreets.barred_rows.
	func barred_rows(tile: Vector2i) -> Array[Rect2i]:
		var rows: Array[Rect2i] = []
		for row in _barred:
			if Rect2i(row.position - Vector2i(50, 0), Vector2i(100, row.size.y)).has_point(tile) \
					and Lattices.game().junction_at(tile) == Vector2i(-1, -1):
				rows.append(row)
		return rows

func run(t: TestRunner) -> void:
	_test_it_leads_along_the_street_and_up_to_the_door(t)
	_test_a_shut_street_is_walked_round(t)
	_test_a_body_on_her_sidewalk_turns_no_arrow(t)
	_test_a_street_with_both_sidewalks_blocked_is_shut_though_its_road_is_open(t)
	_test_with_no_way_home_or_no_reach_there_is_no_step(t)
	_test_a_standing_step_is_kept_while_it_is_true(t)
	_test_the_ground_is_read_again_only_when_the_way_is_shut(t)
	_test_a_sweep_made_anew_keeps_what_was_shut_to_her(t)
	_test_a_street_shut_after_dawn_is_walked_round_and_open_again_walked_through(t)
	_test_behind_the_barriers_the_way_out_is_by_the_road(t)
	_test_on_a_bodys_ground_the_way_is_off_it(t)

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
	streets.bar(street, 1)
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
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.RIGHT, "swept as the day is ready")
	for i in 5:
		home.toward(street.position + Vector2i(i, 0), Vector2.LEFT)
	t.check(reach.asked == 0, "and the ground is read no more as she walks (%d)" % reach.asked)
	reach.shut_rect(_street(Vector2i(5, 5)), map)
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.RIGHT,
			"nor is her way another where a unit shuts a street that is not on her way")
	reach.shut_rect(Rect2i(street.position + Vector2i(2, 0), Vector2i(2, street.size.y)), map)
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.ZERO,
			"but where one shuts her way there is no step while it is swept again")
	var shares := _carried_on(home, street.position)
	t.check(shares > 1 and home.toward(street.position, Vector2.LEFT) == Vector2i.LEFT,
			"over several ticks, and the way is another (%d shares)" % shares)
	var asked := reach.asked
	home.carry_on()
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.LEFT and reach.asked == asked, "which then stands")
	home.begin_walk()
	t.check(home.toward(street.position, Vector2.LEFT) == Vector2i.LEFT and reach.asked > asked,
			"and a new walk that was not made ready is swept by its first question")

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
	streets.bar(street, 1)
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

## **Her street is open as the day is made ready and shut by what comes to stand on its other sidewalk as she walks**:
## no answer after that leads into it, and once swept again the way is round it; what came goes, and the way is through
## it again, the way round standing until then. On the road beside the barrier nothing new is shut, which is what a
## walk that looked at its own tiles alone would go by.
func _test_a_street_shut_after_dawn_is_walked_round_and_open_again_walked_through(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 2))
	reach.shut_rect(Rect2i(street.position + Vector2i(2, 0), Vector2i(1, 2)), map)
	var streets := _Streets.new()
	var home := _home(map, reach, streets)
	home.begin_walk()
	home.get_ready()
	var before := street.position + Vector2i(0, 1)
	t.check(home.toward(before, Vector2.RIGHT) == Vector2i.RIGHT, "with one sidewalk blocked she walks on through")
	streets.bar(street, 2)
	t.check(home.toward(before, Vector2.RIGHT) == Vector2i.ZERO, "shut, the very next answer does not lead into it")
	var shares := _carried_on(home, before)
	t.check(shares > 1 and home.toward(before, Vector2.RIGHT) == Vector2i.LEFT, "and then the way is round it (%d shares)" % shares)
	streets.take_the_last_away()
	var answers := {}
	for i in 200:
		answers[home.toward(before, Vector2.RIGHT)] = true
		home.carry_on()
	t.check(home.toward(before, Vector2.RIGHT) == Vector2i.RIGHT, "open again, she walks on through")
	t.check(not answers.has(Vector2i.ZERO), "with an arrow all the while (%s)" % [answers.keys()])

## **Between two barriers across one street every way out is past one of them, by the road**: from there too there is a
## step. In a sidewalk lane the barrier stands in it is across, to the road, and on the road along it, so that she who
## follows it is not led against the barrier; past it the way is the one round every barrier.
func _test_behind_the_barriers_the_way_out_is_by_the_road(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 3))
	var streets := _Streets.new()
	for along: int in [1, street.size.x - 2]:
		streets.bar(street, along)
		reach.shut_rect(Rect2i(street.position + Vector2i(along, 0), Vector2i(1, 2)), map)
		reach.shut_rect(Rect2i(street.position + Vector2i(along, street.size.y - 2), Vector2i(1, 2)), map)
	var home := _home(map, reach, streets)
	var at := street.position + Vector2i(3, 0)
	var went: Array[Vector2i] = []
	for i in 6:
		var step := home.toward(at, Vector2.LEFT)
		went.append(step)
		at += step
		t.check(not reach.is_shut(at), "step %d is not against a barrier (%s)" % [i, went])
	t.check(went.slice(0, 5) == ([Vector2i.DOWN, Vector2i.DOWN, Vector2i.LEFT, Vector2i.LEFT, Vector2i.LEFT] as Array[Vector2i]),
			"across to the road, and along it past the barrier (%s)" % [went])
	t.check(home.toward(street.position + Vector2i(street.size.x - 4, street.size.y - 1), Vector2.LEFT) == Vector2i.UP,
			"from the other sidewalk across it the other way")

## **On ground a body shuts further than it stands**, more than a tile from its edge, the way is the nearest off it.
func _test_on_a_bodys_ground_the_way_is_off_it(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 3))
	reach.shut_rect(Rect2i(street.position + Vector2i(1, 0), Vector2i(5, street.size.y)), map)
	var home := _home(map, reach)
	t.check(home.toward(street.position + Vector2i(4, 0), Vector2.RIGHT) == Vector2i.RIGHT, "off it at the near side")
	t.check(home.toward(street.position + Vector2i(2, 0), Vector2.RIGHT) == Vector2i.LEFT, "and at the other from there")
