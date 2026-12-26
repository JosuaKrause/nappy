extends RefCounted
## `WayOnFoot`: which way some ground lies from a tile on foot, which the wrong-way arrow and the walk home's arrow
## are read from. How the one step is chosen and that it is always one nearer is held over the route's ground in
## `test_way_to_route.gd`; here is the whole walk (`walk_from()`), and that ground forgotten has no way.
##
## **The field is swept over the map's own tile grid** (`CityMap.walk_field_from()`), so the ground is a real
## `CityMap` of streets (`StreetMap.full()`), as it is there.

func run(t: TestRunner) -> void:
	_test_a_walk_starts_out_the_way_it_is_told_and_goes_straight_on(t)
	_test_ground_forgotten_has_no_way(t)
	_test_led_anew_in_shares_the_old_ground_answers_until_the_new_is_whole(t)
	_test_the_shares_add_up_to_the_sweep_at_once(t)

func _box(junction: Vector2i) -> Rect2i:
	return Lattices.game().box_rect(junction)

## The ground of `map` laid out for a sweep, its posts and the tiles of `shut` shut.
func _laid_out(map: CityMap, shut: Dictionary) -> PackedInt32Array:
	var ground := map.ground_for(Mover.of(Mover.POSTS))
	for tile: Vector2i in shut:
		if map.in_bounds(tile):
			ground[tile.y * map.size_in_tiles().x + tile.x] = WalkField.BLOCKED
	return ground

## A walk to the tiles of the box at junction (2, 2), on `map`.
func _to_the_box(map: CityMap) -> WayOnFoot:
	var way := WayOnFoot.new(map)
	way.lead_to(map.rect_tiles(_box(Vector2i(2, 2))), {})
	return way

## A lawn on the block south-east of the box leads to it as well up as left: the walk starts out the way it is told
## where that is one of the two, goes straight on, and is as long as the field says either way.
func _test_a_walk_starts_out_the_way_it_is_told_and_goes_straight_on(t: TestRunner) -> void:
	var map := StreetMap.full()
	var box := _box(Vector2i(2, 2))
	var lawn := Rect2i(box.end, Vector2i(5, 5))
	map.fill_rect(lawn, GameEnums.TileType.PARK)
	var way := _to_the_box(map)
	var from := lawn.position + Vector2i(2, 3)
	var up := way.walk_from(from, Vector2i.UP)
	var left := way.walk_from(from, Vector2i.LEFT)
	t.check(up.slice(0, 4) == ([from + Vector2i(0, -1), from + Vector2i(0, -2), from + Vector2i(0, -3), from + Vector2i(0, -4)] as Array[Vector2i]),
			"told up, it goes up as far as it can (%s)" % [up])
	t.check(left.slice(0, 3) == ([from + Vector2i(-1, 0), from + Vector2i(-2, 0), from + Vector2i(-3, 0)] as Array[Vector2i]),
			"told left, left (%s)" % [left])
	for walk: Array[Vector2i] in [up, left, way.walk_from(from, Vector2i.DOWN), way.walk_from(from, Vector2i.ZERO)]:
		t.check(walk.size() == way.steps_from(from) and box.has_point(walk.back()) and _is_unbroken(from, walk),
				"every walk is a shortest one, tile by tile to the box, one told a way that leads off included (%s)" % [walk])
	t.check(way.walk_from(box.position, Vector2i.LEFT).is_empty(), "on the ground itself there is no walk")

func _is_unbroken(from: Vector2i, walk: Array[Vector2i]) -> bool:
	var at := from
	for next in walk:
		if (next - at).length_squared() != 1:
			return false
		at = next
	return true

func _test_ground_forgotten_has_no_way(t: TestRunner) -> void:
	var map := StreetMap.full()
	var way := _to_the_box(map)
	var beside := _box(Vector2i(2, 2)).end + Vector2i(3, -1)
	t.check(way.steps_from(beside) == 4 and way.toward(beside, Vector2.ZERO) == Vector2i.LEFT, "a way while it is led there")
	way.forget()
	t.check(way.steps_from(beside) < 0 and way.toward(beside, Vector2.ZERO) == Vector2i.ZERO
			and way.walk_from(beside, Vector2i.LEFT).is_empty(), "and none once it is forgotten")

## Led anew in shares, it answers from the field it has until the last share, and then from the new one; a sweep at
## once, or forgetting, drops the one under way.
func _test_led_anew_in_shares_the_old_ground_answers_until_the_new_is_whole(t: TestRunner) -> void:
	var map := StreetMap.full()
	var way := _to_the_box(map)
	var box := _box(Vector2i(2, 2))
	var beside := box.end + Vector2i(3, -1)
	var other := map.rect_tiles(_box(Vector2i(3, 2)))
	t.check(not way.is_being_led_anew() and not way.carry_on(1000), "nothing under way, nothing to carry on")
	way.begin_leading_to(other, _laid_out(map, {}))
	t.check(way.is_being_led_anew() and not way.carry_on(1) and way.steps_from(beside) == 4,
			"a share in, the box it was led to still answers")
	var shares := 0
	while not way.carry_on(500) and shares < 1000:
		shares += 1
	t.check(not way.is_being_led_anew() and way.toward(beside, Vector2.ZERO) == Vector2i.RIGHT and shares > 0,
			"whole, the way is to the other box (%d shares)" % shares)
	way.begin_leading_to(map.rect_tiles(box), _laid_out(map, {}))
	way.lead_to(other, {})
	t.check(not way.is_being_led_anew(), "a sweep at once drops the one under way")
	way.begin_leading_to(map.rect_tiles(box), _laid_out(map, {}))
	way.forget()
	t.check(not way.is_being_led_anew() and way.steps_from(beside) < 0, "and so does forgetting")

## The sweep taken in shares is the sweep taken at once: from every tile the same distance, round shut ground and a
## precinct's posts.
func _test_the_shares_add_up_to_the_sweep_at_once(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.add_precinct(Vector4i(1, 1, 1, 2))
	map.index_posts()
	var box := map.rect_tiles(_box(Vector2i(2, 2)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261226
	var shut := {}
	for i in 60:
		var at := Vector2i(rng.randi_range(0, map.size_in_tiles().x - 1), rng.randi_range(0, map.size_in_tiles().y - 1))
		for tile in map.rect_tiles(Rect2i(at, Vector2i(3, 2))):
			shut[tile] = true
	var at_once := WayOnFoot.new(map)
	at_once.lead_to(box, shut)
	var shared := WayOnFoot.new(map)
	shared.begin_leading_to(box, _laid_out(map, shut))
	var shares := 1
	while not shared.carry_on(500) and shares < 1000:
		shares += 1
	var differ := 0
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if at_once.steps_from(Vector2i(x, y)) != shared.steps_from(Vector2i(x, y)):
				differ += 1
	t.check(not map.tiles_shut_to(Mover.POSTS).is_empty() and shares > 10 and differ == 0,
			"posts %d, shares %d, tiles that differ %d" % [map.tiles_shut_to(Mover.POSTS).size(), shares, differ])
