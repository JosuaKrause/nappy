extends RefCounted
## `StreetsComingIn`: the walkers a crowd's box that outruns them owes the streets it comes to. On a
## hand-laid lattice of streets (`StreetLayout.lay()`) with a `CrowdField` of its own carried over it by the
## suite: the map and the box are plain state, which a fake would only restate. Nobody walks here; where a
## walker is put on a stretch is `LaneMover.seat_on()`'s, in `test_lane_mover.gd`.

const WALKERS := 200
## The px the box is carried in a tick, half as much again as the opening shot's camera goes at 30 ticks a second.
const STEP := 16.0

func run(t: TestRunner) -> void:
	_test_a_box_is_owed_its_crowd_once(t)
	_test_every_stretch_is_ground_the_box_has_just_come_to(t)
	_test_a_box_carried_its_own_length_is_owed_a_crowd(t)

func _map() -> CityMap:
	var map := CityMap.new(Lattices.game(), Lattices.map_of(Vector2i.ONE * 8))
	map.index_posts()
	StreetLayout.lay(map)
	return map

func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng

## The streets a box stands on are owed at the first ask, about what a morning leaves in it: the crowd, less
## the part of it a morning puts on the street before the block its edge lies in.
func _test_a_box_is_owed_its_crowd_once(t: TestRunner) -> void:
	var map := _map()
	var streets := StreetsComingIn.new(map, CrowdField.new(map, map.world_size() * 0.5), WALKERS, _rng())
	var owed := streets.owed().size()
	t.check(owed > WALKERS / 2 and owed <= WALKERS, "a box is owed most of its crowd at first (%d of %d)" % [owed, WALKERS])
	t.check(streets.owed().is_empty(), "and nobody more while it stands")

func _test_every_stretch_is_ground_the_box_has_just_come_to(t: TestRunner) -> void:
	var map := _map()
	var middle := map.world_size() * 0.5
	var field := CrowdField.new(map, middle - Vector2(700.0, 0.0))
	var streets := StreetsComingIn.new(map, field, WALKERS, _rng())
	streets.owed()
	var owed := 0
	var covered_before := 0
	var out_of_the_box := 0
	for tick in 60:
		var had := {}
		for vertical: bool in [false, true]:
			had[vertical] = [field.corridors_in_the_box(vertical), field.along_bounds(vertical)]
		field.centre_on(field.centre_point() + Vector2(STEP, 0.0))
		for stretch in streets.owed():
			owed += 1
			var corridors: Vector2i = had[stretch.is_vertical()][0]
			var bounds: Vector2 = had[stretch.is_vertical()][1]
			var was_a_street_of_it := stretch.corridor() >= corridors.x and stretch.corridor() <= corridors.y
			covered_before += int(was_a_street_of_it and stretch.along().x < bounds.y
					and stretch.along().y > bounds.x)
			var street := map.lattice().streets(stretch.is_vertical())
			var across := field.centre_point().x if stretch.is_vertical() else field.centre_point().y
			out_of_the_box += int(street.end_px(stretch.corridor()) < across - field.half_extent()
					or street.start_px(stretch.corridor()) > across + field.half_extent())
	t.check(owed > 0 and covered_before == 0,
			"each walker is owed to ground the box did not cover a tick before (%d of %d were not)"
			% [covered_before, owed])
	t.check(out_of_the_box == 0, "and on a street that lies in the box (%d do not)" % out_of_the_box)

## Over its own length, across and then down, the box meets as much street as it holds, so it is owed as
## many walkers as it was owed where it stood, give or take the street that lies on its edge at one end or the
## other: the streets are as full when it has moved on as when it stood.
func _test_a_box_carried_its_own_length_is_owed_a_crowd(t: TestRunner) -> void:
	var map := _map()
	var length := Tuning.CROWD_FIELD_RADIUS * 2.0
	for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var from := map.world_size() * 0.5 - way * length * 0.5
		var field := CrowdField.new(map, from)
		var streets := StreetsComingIn.new(map, field, WALKERS, _rng())
		var held := streets.owed().size()
		var owed := 0
		for tick in ceili(length / STEP):
			field.centre_on(from + way * STEP * float(tick + 1))
			owed += streets.owed().size()
		t.check(absf(float(owed) / float(held) - 1.0) < 1.0 / 3.0,
				"carried its own length toward %s the box is owed about the crowd it holds (%d of %d)"
				% [way, owed, held])
