extends RefCounted
## `WayHome`: the step of her way home on foot where following it is right, over the ground the walk's reach leaves her
## room on today. Alone, with no watcher.
##
## **The walk is swept over the map's own tile grid**, so the ground is a real
## `CityMap` of streets (`StreetMap.full()`) with her door laid on it (`CityMap.lay_home()`), above the middle of the
## street from junction (2, 2) to (3, 2). The day's reach is a fake that answers the tight tiles the case sets, and what
## stops her and the pram (`HerRoom`) one that answers yes unless the case says otherwise.

## A reach that answers the tiles set on it, and counts how often it is asked for some of them.
class _Reach extends DayReach:
	var _taken: Dictionary[Vector2i, bool] = {}
	var asked := 0

	## Leaves no room on the tiles of `rect` as well, as a unit's draw does.
	func shut_rect(rect: Rect2i, map: CityMap) -> void:
		for tile in map.rect_tiles(rect):
			_taken[tile] = true

	## Overrides DayReach.leaves_room.
	func leaves_room(tile: Vector2i) -> bool:
		return not _taken.has(tile)

	## Overrides DayReach.tight_count.
	func tight_count() -> int:
		return _taken.size()

	## Overrides DayReach.tight_after.
	func tight_after(count: int, most: int) -> Array[Vector2i]:
		asked += 1
		var after: Array[Vector2i] = []
		after.assign(_taken.keys().slice(count, count + most))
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

	## Stands a barrier along the curb of `street`, over all of its lane there.
	func bar_below(street: Rect2i) -> void:
		_barred.append(Rect2i(street.position + Vector2i(0, 1), Vector2i(street.size.x, 1)))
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

## Room for her everywhere, or nowhere, and the last line it was asked about.
class _Room extends HerRoom:
	var is_free := true
	## The way she is held, zero for none.
	var held := Vector2i.ZERO
	## What stops every line that meets it, empty for nothing.
	var body := Rect2()
	var from := Vector2.ZERO
	var beside := Vector2.ZERO
	var along := Vector2i.ZERO
	var px := 0.0

	func _init() -> void:
		super(Callable())

	## Overrides HerRoom.is_clear.
	func is_clear(at: Vector2, step: Vector2i, how_far: float, by_the_side: Vector2) -> bool:
		from = at
		along = step
		px = how_far
		beside = by_the_side
		var line := Rect2(at, Vector2.ONE).merge(Rect2(at + Vector2(step) * how_far, Vector2.ONE))
		return is_free and step != held and not (body.has_area() and line.intersects(body))

func run(t: TestRunner) -> void:
	_test_it_leads_along_the_street_and_up_to_the_door(t)
	_test_it_never_leads_onto_a_road_but_by_a_crosswalk(t)
	_test_no_step_past_which_the_road_is_a_tile_away(t)
	_test_it_turns_onto_a_crosswalk_at_its_near_edge(t)
	_test_it_goes_on_past_a_crosswalk_where_the_next_will_do(t)
	_test_it_turns_off_a_box_where_being_late_does_no_harm(t)
	_test_none_leads_up_to_a_turn_right_before_a_barrier(t)
	_test_no_step_goes_up_where_the_way_past_the_turn_is_shut(t)
	_test_none_goes_up_that_she_could_not_follow_as_she_walks(t)
	_test_what_is_asked_of_her_lane_is_the_same_before_and_after_an_arrow_goes_up(t)
	_test_a_shut_street_is_walked_round(t)
	_test_a_body_in_her_lane_takes_the_step_away_before_she_is_at_it(t)
	_test_a_body_that_stops_her_where_she_stands_in_her_lane_takes_it_away(t)
	_test_with_no_way_home_or_no_reach_there_is_no_step(t)
	_test_a_standing_step_is_kept_while_it_is_true(t)
	_test_the_ground_is_read_again_only_when_the_way_is_shut(t)
	_test_a_street_shut_after_dawn_is_walked_round_and_open_again_walked_through(t)
	_test_behind_the_barriers_there_is_no_step(t)
	_test_on_a_bodys_ground_there_is_a_step_only_off_its_edge(t)

func _street(junction: Vector2i, across := true) -> Rect2i:
	return Lattices.game().street_rect(junction, across)

func _city() -> CityMap:
	var map := StreetMap.full()
	var street := _street(Vector2i(2, 2))
	var door := Rect2i(street.position + Vector2i(street.size.x / 2 - 1, -2), Vector2i(2, 2))
	map.fill_rect(door, GameEnums.TileType.HOME)
	map.lay_home(door)
	return map

func _home(map: CityMap, reach: DayReach, streets := _Streets.new(), room := _Room.new()) -> WayHome:
	return WayHome.new(map, func() -> DayReach: return reach, streets, room)

## The step from the middle of `tile`.
func _step(home: WayHome, map: CityMap, tile: Vector2i, heading := Vector2.LEFT, standing := Vector2i.ZERO) -> Vector2i:
	return home.toward(map.tile_to_world(tile), heading, standing)

func _test_it_leads_along_the_street_and_up_to_the_door(t: TestRunner) -> void:
	var map := _city()
	var home := _home(map, _Reach.new())
	var street := _street(Vector2i(2, 2))
	t.check(_step(home, map, street.position) == Vector2i.RIGHT
			and _step(home, map, Vector2i(street.end.x - 1, street.position.y)) == Vector2i.LEFT,
			"from either end of the sidewalk before it it runs along it toward her door")
	var door := map.home_tile_rect()
	t.check(_step(home, map, Vector2i(door.position.x, door.end.y), Vector2.DOWN) == Vector2i.UP
			and _step(home, map, Vector2i(door.end.x - 1, door.end.y), Vector2.DOWN) == Vector2i.UP,
			"on the doorstep it is the step up to the door")
	t.check(_step(home, map, door.position, Vector2.DOWN) == Vector2i.ZERO, "and at the door there is none")
	# The street below is parallel: the door is straight up over the houses between.
	var below := _street(Vector2i(2, 3))
	var step := _step(home, map, below.position + Vector2i(1, 1), Vector2.DOWN)
	t.check(step == Vector2i.LEFT, "from the street behind the houses it goes round them, never through (%s)" % step)

## Followed tile by tile from the sidewalk across from her door and from the far corner of the next block, it comes to the
## door over crosswalks alone; on a road itself there is none.
func _test_it_never_leads_onto_a_road_but_by_a_crosswalk(t: TestRunner) -> void:
	var map := _city()
	var home := _home(map, _Reach.new())
	var street := _street(Vector2i(2, 2))
	for from: Vector2i in [street.end - Vector2i(street.size.x / 2, 1), _street(Vector2i(3, 3)).end - Vector2i.ONE]:
		var at := from
		var step := Vector2i.ZERO
		var crosswalks := 0
		var roads := 0
		for i in 200:
			step = _step(home, map, at, Vector2.DOWN, step)
			at += step
			crosswalks += 1 if map.is_crossing(at) else 0
			roads += 1 if map.tile_at(at) == GameEnums.TileType.ROAD else 0
			if step == Vector2i.ZERO:
				break
		t.check(map.home_tile_rect().has_point(at) and crosswalks > 0 and roads == 0,
				"from %s to %s over %d tiles of crosswalk and %d of road" % [from, at, crosswalks, roads])
	var road := street.position + Vector2i(3, street.size.y / 2)
	t.check(map.tile_at(road) == GameEnums.TileType.ROAD and _step(home, map, road) == Vector2i.ZERO,
			"on the road there is none")

## Out of an alley the walk turns along the sidewalk. Where it turns in the lane beside the houses the step is out of the
## alley; where that lane is shut and it turns only at the curb, she would be on the road before she had turned.
func _test_no_step_past_which_the_road_is_a_tile_away(t: TestRunner) -> void:
	var map := _city()
	var street := _street(Vector2i(2, 2))
	var mouth := street.position + Vector2i(1, -1)
	map.fill_rect(Rect2i(mouth - Vector2i(0, 1), Vector2i(1, 2)), GameEnums.TileType.ALLEY)
	t.check(_step(_home(map, _Reach.new()), map, mouth, Vector2.DOWN) == Vector2i.DOWN, "out of the alley")
	var reach := _Reach.new()
	for x: int in [0, 2]:
		reach.shut_rect(Rect2i(street.position + Vector2i(x, 0), Vector2i.ONE), map)
	t.check(_step(_home(map, reach), map, mouth, Vector2.DOWN) == Vector2i.ZERO, "but not where that is out to the curb")

## Along the sidewalk across from her door to the crosswalk at its end: the step onto it comes on the first tile that lies
## beside it, whatever step stands, so that she who is late to turn is on it still.
func _test_it_turns_onto_a_crosswalk_at_its_near_edge(t: TestRunner) -> void:
	var map := _city()
	var home := _home(map, _Reach.new())
	var street := _street(Vector2i(2, 2))
	var at := Vector2i(street.position.x + 1, street.position.y + street.size.y - 2)
	var steps: Array[Vector2i] = []
	for x: int in [0, -1]:
		at.x = street.position.x + x
		steps.append(_step(home, map, at, Vector2.LEFT, Vector2i.LEFT))
	t.check(steps == ([Vector2i.LEFT, Vector2i.UP] as Array[Vector2i]) and map.is_crossing(at + Vector2i.UP)
			and map.is_crossing(at + Vector2i(-1, -1)), "on along the street, and up as soon as the crosswalk is beside her (%s)" % [steps])

## Two crosswalks between her and her door across the street: the first turns no arrow that points along the street,
## and the second, right before the door, does.
func _test_it_goes_on_past_a_crosswalk_where_the_next_will_do(t: TestRunner) -> void:
	var map := _city()
	var street := _street(Vector2i(2, 2))
	var door := map.home_tile_rect()
	var crosswalks: Array[int] = [door.position.x + 5, door.position.x]
	for x in crosswalks:
		map.fill_rect(Rect2i(x, street.position.y + 2, 2, street.size.y - 4), GameEnums.TileType.CROSSING)
	var home := _home(map, _Reach.new())
	var steps := crosswalks.map(func(x: int) -> Vector2i:
			return _step(home, map, Vector2i(x + 1, street.end.y - 2), Vector2.LEFT, Vector2i.LEFT))
	t.check(steps == [Vector2i.LEFT, Vector2i.UP], "past the first and over the second (%s)" % [steps])

## On the corner of a box across from her door, a tile before the walk's last turn: both ways are equally short, and
## the step is the turn even where one straight on stands, since a tile past the next one she would be out of the box.
func _test_it_turns_off_a_box_where_being_late_does_no_harm(t: TestRunner) -> void:
	var map := _city()
	var home := _home(map, _Reach.new())
	var box := Lattices.game().box_rect(Vector2i(2, 2))
	var at := box.position + Vector2i(1, 0)
	t.check(_step(home, map, at, Vector2.UP, Vector2i.UP) == Vector2i.RIGHT, "in the last row it is right")
	at.y += 1
	t.check(_step(home, map, at, Vector2.UP, Vector2i.UP) == Vector2i.RIGHT, "and so in the row before it, with an arrow up standing")

## Up her street's sidewalk and round into the next, with a barrier right past the turn: she who is late to turn runs
## into it, and her next thought is to turn back.
func _test_none_leads_up_to_a_turn_right_before_a_barrier(t: TestRunner) -> void:
	var map := _city()
	var street := _street(Vector2i(2, 2))
	var mouth := street.position + Vector2i(2, -1)
	map.fill_rect(Rect2i(mouth - Vector2i(0, 1), Vector2i(1, 2)), GameEnums.TileType.ALLEY)
	var streets := _Streets.new()
	t.check(_step(_home(map, _Reach.new(), streets), map, mouth, Vector2.DOWN) == Vector2i.DOWN, "out of the alley and along")
	streets.bar_below(street)
	t.check(_step(_home(map, _Reach.new(), streets), map, mouth, Vector2.DOWN) == Vector2i.ZERO, "but not with a barrier past the turn")

## Down an alley and along the sidewalk, which a body in the lane beside the houses shuts a few tiles past the turn:
## the arrow that stands goes on standing, and none goes up that would be gone again at the turn.
func _test_no_step_goes_up_where_the_way_past_the_turn_is_shut(t: TestRunner) -> void:
	var map := _city()
	var street := _street(Vector2i(2, 2))
	var mouth := street.position + Vector2i(0, -1)
	map.fill_rect(Rect2i(mouth - Vector2i(0, 1), Vector2i(1, 2)), GameEnums.TileType.ALLEY)
	var reach := _Reach.new()
	reach.shut_rect(Rect2i(street.position + Vector2i(3, 0), Vector2i.ONE), map)
	var home := _home(map, reach)
	t.check(_step(home, map, mouth, Vector2.DOWN, Vector2i.DOWN) == Vector2i.DOWN, "one that stands does")
	t.check(_step(home, map, mouth, Vector2.DOWN) == Vector2i.ZERO, "and none goes up")
	t.check(_step(_home(map, _Reach.new()), map, mouth, Vector2.DOWN) == Vector2i.DOWN, "as one does with the sidewalk free")

## As she walks on down past the mouth of the way home, or against something that holds her, no arrow goes up that
## would be gone in the next tile or that her next thought would undo; one does as she stands there, and one that
## stands goes on standing.
func _test_none_goes_up_that_she_could_not_follow_as_she_walks(t: TestRunner) -> void:
	var map := _city()
	var street := _street(Vector2i(2, 2))
	var at := map.tile_to_world(street.position + Vector2i(0, 1))
	var room := _Room.new()
	var home := _home(map, _Reach.new(), _Streets.new(), room)
	t.check(home.toward(at, Vector2.RIGHT, Vector2i.ZERO, true) == Vector2i.RIGHT, "on the way she goes")
	t.check(home.toward(at, Vector2.DOWN, Vector2i.ZERO, true) == Vector2i.ZERO, "none as she steps off onto the road")
	t.check(home.toward(at, Vector2.DOWN) == Vector2i.RIGHT and home.toward(at, Vector2.DOWN, Vector2i.RIGHT, true) == Vector2i.RIGHT,
			"but as she stands there, and where one stands")
	t.check(home.toward(at, Vector2.LEFT, Vector2i.ZERO, true) == Vector2i.RIGHT, "one goes up as she walks away from it along the street")
	room.held = Vector2i.LEFT
	t.check(home.toward(at, Vector2.LEFT, Vector2i.ZERO, true) == Vector2i.ZERO and home.toward(at, Vector2.LEFT) == Vector2i.RIGHT,
			"and none as she walks against something")

## Down an alley of three tiles and along the sidewalk. A body right past the turn, which she comes to only where she
## does not turn, takes no arrow away, at the length one that stands is asked for as at any other; and one beside the
## lane past the turn, which stops her as she comes onto that lane though not in its middle, lets none go up.
func _test_what_is_asked_of_her_lane_is_the_same_before_and_after_an_arrow_goes_up(t: TestRunner) -> void:
	var map := _city()
	var turn := _street(Vector2i(2, 2)).position
	var top := turn - Vector2i(0, WayHome.STAYS_RIGHT_FOR)
	map.fill_rect(Rect2i(top, Vector2i(1, WayHome.STAYS_RIGHT_FOR)), GameEnums.TileType.ALLEY)
	var room := _Room.new()
	var home := _home(map, _Reach.new(), _Streets.new(), room)
	var middle := map.tile_to_world(turn)
	room.body = Rect2(middle - Vector2(6.0, 5.0), Vector2(12.0, 3.0))
	t.check(_step(home, map, top, Vector2.DOWN) == Vector2i.DOWN, "with a body right past the turn one goes up")
	t.check(_step(home, map, top, Vector2.DOWN, Vector2i.DOWN) == Vector2i.DOWN, "and stands")
	var further_on := map.tile_to_world(turn + Vector2i(2, 0))
	room.body = Rect2(further_on - Vector2(5.0, 16.0), Vector2(10.0, 6.0))
	t.check(_step(home, map, top, Vector2.DOWN) == Vector2i.ZERO, "with one at the edge of the lane past it none goes up")

## Her street shut ahead of her: across its whole width, on each of its sidewalks with the road open between, and by a
## barrier's row with nothing on the sidewalks at all (a seal that shuts it by its noise).
func _test_a_shut_street_is_walked_round(t: TestRunner) -> void:
	var map := _city()
	var street := _street(Vector2i(2, 2))
	var before := street.position + Vector2i(0, 1)
	var whole := _Reach.new()
	whole.shut_rect(Rect2i(street.position + Vector2i(2, 0), Vector2i(2, street.size.y)), map)
	t.check(_step(_home(map, whole), map, before, Vector2.RIGHT) == Vector2i.LEFT, "shut from house to house the way is back and round")
	var sidewalks := _Reach.new()
	sidewalks.shut_rect(Rect2i(street.position + Vector2i(2, 0), Vector2i(1, 2)), map)
	sidewalks.shut_rect(Rect2i(street.position + Vector2i(2, street.size.y - 2), Vector2i(1, 2)), map)
	t.check(_step(_home(map, sidewalks), map, before, Vector2.RIGHT) == Vector2i.LEFT, "and so with a body on each sidewalk")
	var streets := _Streets.new()
	streets.bar(street, 1)
	var home := _home(map, _Reach.new(), streets)
	t.check(_step(home, map, before, Vector2.RIGHT) == Vector2i.LEFT, "and before a barred row")
	t.check(_step(home, map, street.position + Vector2i(3, 1), Vector2.LEFT) == Vector2i.RIGHT, "past which the way is on")

## A body that leaves her the other lane of her sidewalk: in that lane the step is on past it all the way; in the body's
## own it goes `STAYS_RIGHT_FOR` tiles before it, and none goes up `GOES_UP_RIGHT_FOR` before it.
func _test_a_body_in_her_lane_takes_the_step_away_before_she_is_at_it(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	# On the way from the crosswalk to her door's sidewalk, a street with room to see it from.
	var street := _street(Vector2i(2, 3))
	var body := street.position + Vector2i(street.size.x - 1, 0)
	reach.shut_rect(Rect2i(body, Vector2i.ONE), map)
	reach.shut_rect(Rect2i(street.position + Vector2i(-1, 0), Vector2i(1, street.size.y)), map)
	var home := _home(map, reach)
	var up_before := 0
	var stands_before := 0
	for x in range(1, street.size.x - 1):
		var tile := Vector2i(body.x - x, body.y)
		t.check(_step(home, map, tile + Vector2i.DOWN, Vector2.RIGHT, Vector2i.RIGHT) == Vector2i.RIGHT, "in the free lane on past it, %d before it" % x)
		if up_before == 0 and _step(home, map, tile, Vector2.RIGHT) != Vector2i.ZERO:
			up_before = x
		if stands_before == 0 and _step(home, map, tile, Vector2.RIGHT, Vector2i.RIGHT) != Vector2i.ZERO:
			stands_before = x
	t.check(stands_before == WayHome.STAYS_RIGHT_FOR + 1 and up_before == WayHome.GOES_UP_RIGHT_FOR + 1,
			"in the body's lane it stands until %d tiles before it and goes up until %d" % [stands_before, up_before])

## What stops her or the pram is asked from where she stands, to where she is on the tile the walk turns on.
func _test_a_body_that_stops_her_where_she_stands_in_her_lane_takes_it_away(t: TestRunner) -> void:
	var map := _city()
	var room := _Room.new()
	var home := _home(map, _Reach.new(), _Streets.new(), room)
	var door := map.home_tile_rect()
	var at := map.tile_to_world(Vector2i(door.position.x, door.end.y)) + Vector2(-5.0, 3.0)
	t.check(home.toward(at, Vector2.UP) == Vector2i.UP and room.from == at, "with room for her the step is up")
	var arrives := map.tile_rect_to_world(Rect2i(door.position.x, door.end.y - 1, 1, 1))
	t.check(at.y - room.px < arrives.end.y and at.y - room.px >= arrives.get_center().y, "asked as far as the door's first tile (%.0f px)" % room.px)
	t.check(room.beside == Vector2(arrives.get_center().x, at.y), "or from the middle of her lane (%s)" % room.beside)
	room.is_free = false
	t.check(home.toward(at, Vector2.UP) == Vector2i.ZERO, "and with none there is no step")

func _test_with_no_way_home_or_no_reach_there_is_no_step(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	reach.shut_rect(map.home_tile_rect(), map)
	var at := _street(Vector2i(2, 2)).position
	t.check(_step(_home(map, reach), map, at, Vector2.RIGHT) == Vector2i.ZERO, "a shut home has no way to it")
	t.check(_step(_home(map, null), map, at, Vector2.RIGHT) == Vector2i.ZERO, "nor has a walk with no reach")

## On the box at the end of her street, both along and across it lead home from its far corner: the step an arrow
## already points stays, and one that leads away does not.
func _test_a_standing_step_is_kept_while_it_is_true(t: TestRunner) -> void:
	var map := _city()
	var home := _home(map, _Reach.new())
	var corner := Lattices.game().box_rect(Vector2i(2, 2)).position + Vector2i(0, Lattices.across().width() - 1)
	t.check(_step(home, map, corner, Vector2.ZERO, Vector2i.UP) == Vector2i.UP
			and _step(home, map, corner, Vector2.ZERO, Vector2i.RIGHT) == Vector2i.RIGHT, "either true step stays")
	t.check(_step(home, map, corner, Vector2.ZERO, Vector2i.DOWN) == _step(home, map, corner, Vector2.ZERO)
			and _step(home, map, corner, Vector2.ZERO) != Vector2i.ZERO, "one that leads away gives way to the true one")

## The shares of the sweep under way, taken until there is a step from `tile`; how many it took.
func _carried_on(home: WayHome, map: CityMap, tile: Vector2i) -> int:
	var shares := 0
	while _step(home, map, tile) == Vector2i.ZERO and shares < 1000:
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
	t.check(_step(home, map, street.position) == Vector2i.RIGHT, "swept as the day is ready")
	for i in 5:
		_step(home, map, street.position + Vector2i(i, 0))
	t.check(reach.asked == 0, "and the ground is read no more as she walks (%d)" % reach.asked)
	reach.shut_rect(_street(Vector2i(5, 5)), map)
	t.check(_step(home, map, street.position) == Vector2i.RIGHT,
			"nor is her way another where a unit shuts a street that is not on her way")
	reach.shut_rect(Rect2i(street.position + Vector2i(2, 0), Vector2i(2, street.size.y)), map)
	t.check(_step(home, map, street.position) == Vector2i.ZERO,
			"but where one shuts her way there is no step while it is swept again")
	var shares := _carried_on(home, map, street.position)
	t.check(shares > 1 and _step(home, map, street.position) == Vector2i.LEFT,
			"over several ticks, and the way is another (%d shares)" % shares)
	var asked := reach.asked
	home.carry_on()
	t.check(_step(home, map, street.position) == Vector2i.LEFT and reach.asked == asked, "which then stands")
	home.begin_walk()
	t.check(_step(home, map, street.position) == Vector2i.LEFT and reach.asked > asked,
			"and a new walk that was not made ready is swept by its first question")

## **Her street is open as the day is made ready and shut by what comes to stand on it as she walks**, which the reach
## does not know of: no answer after that leads into it, and once swept again the way is round it, a further draw
## elsewhere or not; what came goes, and the way is through it again, the way round standing until then.
func _test_a_street_shut_after_dawn_is_walked_round_and_open_again_walked_through(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 2))
	var streets := _Streets.new()
	var home := _home(map, reach, streets)
	home.begin_walk()
	home.get_ready()
	var before := street.position + Vector2i(0, 1)
	t.check(_step(home, map, before, Vector2.RIGHT) == Vector2i.RIGHT, "open, she walks on through")
	streets.bar(street, 2)
	t.check(_step(home, map, before, Vector2.RIGHT) == Vector2i.ZERO, "shut, the very next answer does not lead into it")
	var shares := _carried_on(home, map, before)
	t.check(shares > 1 and _step(home, map, before, Vector2.RIGHT) == Vector2i.LEFT, "and then the way is round it (%d shares)" % shares)
	reach.shut_rect(_street(Vector2i(2, 1), false), map)
	for i in 200:
		_step(home, map, before, Vector2.RIGHT)
		home.carry_on()
	t.check(_step(home, map, before, Vector2.RIGHT) == Vector2i.LEFT, "as it stays with more shut behind her")
	streets.take_the_last_away()
	var answers := {}
	for i in 200:
		answers[_step(home, map, before, Vector2.RIGHT)] = true
		home.carry_on()
	t.check(_step(home, map, before, Vector2.RIGHT) == Vector2i.RIGHT, "open again, she walks on through")
	t.check(not answers.has(Vector2i.ZERO), "with an arrow all the while (%s)" % [answers.keys()])

## **Between two barriers across one street every way out is by the road**, so there is no step from any tile of it; from
## the first past them there is.
func _test_behind_the_barriers_there_is_no_step(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 3))
	for along: int in [1, street.size.x - 2]:
		reach.shut_rect(Rect2i(street.position + Vector2i(along, 0), Vector2i(1, 2)), map)
		reach.shut_rect(Rect2i(street.position + Vector2i(along, street.size.y - 2), Vector2i(1, 2)), map)
	var home := _home(map, reach)
	var with_one := 0
	for tile in map.rect_tiles(Rect2i(street.position + Vector2i(2, 0), street.size - Vector2i(4, 0))):
		with_one += 1 if _step(home, map, tile) != Vector2i.ZERO else 0
	t.check(with_one == 0, "between them there is none (%d)" % with_one)
	t.check(_step(home, map, street.position) == Vector2i.LEFT, "and outside there is")

## On ground that leaves her no room, more than a tile from its edge, there is no step, and at its edge the one off it.
func _test_on_a_bodys_ground_there_is_a_step_only_off_its_edge(t: TestRunner) -> void:
	var map := _city()
	var reach := _Reach.new()
	var street := _street(Vector2i(2, 3))
	reach.shut_rect(Rect2i(street.position + Vector2i(1, 0), Vector2i(5, street.size.y)), map)
	var home := _home(map, reach)
	t.check(_step(home, map, street.position + Vector2i(5, 0), Vector2.RIGHT) == Vector2i.RIGHT
			and _step(home, map, street.position + Vector2i(1, 0), Vector2.RIGHT) == Vector2i.LEFT, "off it at either edge")
	t.check(_step(home, map, street.position + Vector2i(3, 0), Vector2.RIGHT) == Vector2i.ZERO, "and none in its middle")
