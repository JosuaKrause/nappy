extends "res://tests/step_out_rig.gd"
## **A car before a road that is shut close past a junction always comes away again** (`CarStrategy`): it turns off, turns round in
## the junction or turns round in the street before what shuts it, and stands nowhere for good, on a street running up the
## screen and on one across it, whether it comes straight over the junction or out of a turn, wherever in the block the road is
## shut. No car turns its heading round where it stands, which is no manoeuvre, and no part of one is over a curb while it
## turns.
##
## It runs the crowd's whole tick on drawn streets, since what a car finds in front of it, the box it waits for and the lane
## it lands in are the crowd's to say.

const LONGEST_STAND := 8.0
const WATCHED := 30.0

func run(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		var street := "a street running %s" % ("up" if vertical else "across")
		for turns: bool in [false, true]:
			for rows in range(1, 9):
				_check_they_come_away(t, _two_come_to_it(t, vertical, turns, rows), "%s shut %d tiles past the junction, cars that %s"
						% [street, rows, "turn in" if turns else "come straight"])
		for spare: float in [2.0, 20.0, 45.0, 70.0]:
			_check_they_come_away(t, _one_stands_before_it(t, vertical, spare), "%s, a car that stands %.0f px further from what shuts it than its half turn needs"
					% [street, spare])
		for row: Array in [[-10.0, false], [120.0, true]]:
			var spare: float = row[0]
			var car := _one_before_it(t, vertical, spare)
			t.check(car.lane().strategy().can_go_on_from_here() == row[1], "%s, %.0f px further from what shuts it than a half turn needs: a car may%s be put down there"
					% [street, spare, "" if row[1] else " not"])
	give_up_the_crowd()

class Went extends RefCounted:
	var longest_stand := 0.0
	var reversed := 0
	## How far a corner of one that turned came past a curb, in px.
	var over_a_curb := -INF
	var turned := 0

func _check_they_come_away(t: TestRunner, went: Went, what: String) -> void:
	t.check(went.longest_stand < LONGEST_STAND and went.reversed == 0 and went.turned > 0,
			"%s: none stands for longer than %.1f s, %d turned, %d reversed where they stood" % [what, went.longest_stand, went.turned, went.reversed])
	t.check(went.over_a_curb <= 0.0, "%s: no corner comes over a curb in the street (%.1f px)" % [what, went.over_a_curb])

## Two cars come to a road shut `rows` tiles past the junction, straight over it or by the street that crosses it, whose other
## arms are held.
func _two_come_to_it(t: TestRunner, vertical: bool, turns: bool, rows: int) -> Went:
	var lattice := Lattices.the_players_streets()
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var map := StreetMap.full(5, [] as Array[Vector4i], lattice)
	_shut_the_road(map, vertical, crossing.end_px(4) + (rows + 0.5) * Tuning.TILE_SIZE)
	if turns:
		map.hold_segment(Vector3i(2, 4, 0) if vertical else Vector3i(4, 2, 1), HeldStreets.Why.SEAL)
		map.hold_segment(Vector3i(2, 3, 1) if vertical else Vector3i(3, 2, 0), HeldStreets.Why.SEAL)
	give_up_the_crowd()
	var crowd := _the_crowd(t, map)
	var cars: Array[CrowdAgent] = []
	for i in 2:
		var back := -200.0 - 180.0 * i
		if turns:
			cars.append(a_car_at(crowd, CarTurn.world(not vertical, street.start_px(2) + back,
					CrowdLanes.lane_centre(crossing, 4, CrowdLanes.road_lane(crossing, 1.0))), CarTurn.world(not vertical, 1.0, 0.0)))
		else:
			cars.append(a_car_at(crowd, CarTurn.world(vertical, crossing.start_px(4) + back,
					CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, 1.0))), CarTurn.world(vertical, 1.0, 0.0)))
	return _watched(crowd, cars, street, crossing.end_px(4))

func _one_stands_before_it(t: TestRunner, vertical: bool, spare: float) -> Went:
	var car := _one_before_it(t, vertical, spare)
	var lattice := Lattices.the_players_streets()
	return _watched(_crowd, [car] as Array[CrowdAgent], lattice.streets(vertical), lattice.cross_streets(vertical).end_px(4))

## A car stands in mid-block with `spare` px more road before it than its half turn there takes.
func _one_before_it(t: TestRunner, vertical: bool, spare: float) -> CrowdAgent:
	var lattice := Lattices.the_players_streets()
	var street := lattice.streets(vertical)
	var map := StreetMap.full(5, [] as Array[Vector4i], lattice)
	var past := lattice.cross_streets(vertical).end_px(4)
	var shut := map.grid().start_of(map.world_to_tile(CarTurn.world(vertical, past + 8.5 * Tuning.TILE_SIZE, street.middle_px(2))))
	_shut_the_road(map, vertical, past + 8.5 * Tuning.TILE_SIZE)
	give_up_the_crowd()
	var crowd := _the_crowd(t, map)
	var needs := CarTurn.about_face_reach(street, map.ground_rule().drawn(), TheCar.footprint(), true)
	var car := a_car_at(crowd, CarTurn.world(vertical, (shut.y if vertical else shut.x) - needs - spare,
			CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, 1.0))), CarTurn.world(vertical, 1.0, 0.0))
	car.crashed_into()
	return car

func _shut_the_road(map: CityMap, vertical: bool, at: float) -> void:
	var street := map.lattice().streets(vertical)
	var tiles: Array[Vector2i] = []
	for lane in street.road_lanes():
		tiles.append(map.world_to_tile(CarTurn.world(vertical, at, CrowdLanes.lane_centre(street, 2, lane))))
	map.obstruct_tiles(1, tiles)

func _watched(crowd: Crowd, cars: Array[CrowdAgent], street: StreetSection, past: float) -> Went:
	var went := Went.new()
	var vertical := street.runs_up()
	var middle := street.middle_px(2)
	crowd.use_focus(FakeCrowdFocus.new(CarTurn.world(vertical, past + 60.0, middle)))
	var stands := PackedFloat32Array()
	stands.resize(cars.size())
	for tick in ceili(WATCHED / TICK):
		var pointed: Array[Vector2] = []
		for car in cars:
			pointed.append(car.heading())
		crowd._physics_process(TICK)
		for i in cars.size():
			var car := cars[i]
			stands[i] = 0.0 if car.speed() >= 1.0 else stands[i] + TICK
			went.longest_stand = maxf(went.longest_stand, stands[i])
			# The second may find the first in the lane it would land in, waiting at the junction, and nothing else frees it.
			if i == 0 and car.heading().dot(pointed[i]) < -0.5:
				went.reversed += 1
			var turn := car.lane().turn()
			var is_in_the_street := turn != null and turn.is_in_the_street() and turn.exits_vertically() == vertical and turn.exit_corridor_index() == 2
			if car.lane().is_in_the_arc() and turn.distance_travelled() <= Tuning.CAR_SPEED.y * TICK:
				went.turned += 1
			if is_in_the_street and car.lane().is_in_the_arc():
				for corner: Vector2 in [Vector2.ONE, Vector2(1, -1), Vector2(-1, 1), -Vector2.ONE]:
					var place := car.position + TheCar.footprint().place_in_it(car.heading(), corner)
					went.over_a_curb = maxf(went.over_a_curb, absf((place.x if vertical else place.y) - middle) - street.road_px() * 0.5)
	crowd.use_focus(null)
	return went
