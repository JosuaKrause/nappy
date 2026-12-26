extends RefCounted
## **The patrol car goes on past somebody who stands still at the curb, and touches her nowhere**, however near the curb's
## edge she stands: beside the open street, at a crosswalk before the junction and past it, and round a corner, up the screen
## and across it, either way. It keeps over inside its own lane, goes past her slowly where she could step into its side, and
## is back on its lane's line at its own speed after her; with her stroller out over the road in its way it waits.
##
## The car is stepped by hand and told where she is and what she wants (`CrosswalkWish`) as `EventManager` tells it; the wish
## and the car run together because whether the car stands is both their answers. `tests/test_car_past_the_curb.gd` asks the
## same of the crowd's cars.

const STEP := 1.0 / 60.0
## How far behind the curb her middle is, in px: with it over the edge she is on the road, and it waits.
const BACKS: Array[float] = [0.1, 1.0, 5.0, 10.0, 14.0]
const BOX := Vector2i(2, 2)
enum Goes { ALONG, BEFORE, PAST, TURNS_LOW, TURNS_HIGH }
## The seconds she is waited for at the curb and the traffic's turn after them, twice, and the way there.
const WITHIN := 2.0 * (CrosswalkWish.HOLDS_SECONDS + CrosswalkWish.GOES_SECONDS) + 8.0

## How a car went past her.
class Went extends RefCounted:
	var passed := false
	var nearest := INF
	var over := 0.0
	var slowest := INF
	var ends_at := 0.0
	## The most its place moved sideways for each px it drove, where its way has no corner.
	var slants := 0.0
	var ends_off_its_line := 0.0

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var row := Shipped.rows().by_id("police_patrol")
	_test_a_pacing_car_goes_by_both_ways(t, map)
	for id: String in ["fire_truck", "military_convoy"]:
		_test_a_truck_goes_by(t, map, id)
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			for goes: Goes in [Goes.ALONG, Goes.BEFORE, Goes.PAST, Goes.TURNS_LOW, Goes.TURNS_HIGH]:
				var way := "a street %s, %.0f, %s" % ["up" if vertical else "across", direction, Goes.keys()[goes]]
				for back in BACKS:
					var went := _it_goes_by(t, map, row, vertical, direction, goes, back, false)
					var here := "%s, her %.1f px behind the curb" % [way, back]
					t.check(went.passed, "%s: it goes past her" % here)
					t.check(went.nearest > 0.0, "%s: and touches her nowhere (%.1f px)" % [here, went.nearest])
					t.check(went.slants <= LaneBerth.SLANTS + 0.001, "%s: it keeps over no steeper than a car steers (%.2f)" % [here, went.slants])
					if goes == Goes.BEFORE and back != 1.0:
						t.check((went.slowest < CarStrategy.CRAWLS_AT + 1.0) == (back < 1.0) and went.ends_at > row.speed() - 0.5,
								"%s: it crawls past her at the very edge of a crosswalk alone, and comes to its speed again (%.0f, then %.0f px/s)"
								% [here, went.slowest, went.ends_at])
					t.check(went.ends_off_its_line < 0.1, "%s: and is on its lane's line again after her (%.1f px off)"
							% [here, went.ends_off_its_line])
				var waits := _it_goes_by(t, map, row, vertical, direction, goes, 0.0, true)
				t.check(not waits.passed and waits.nearest > 0.0, "%s: with her stroller over the road it waits, short of it (%.1f px)"
						% [way, waits.nearest])

## **The fire truck and the army truck are wider than a car and nearly fill their lane**, so each goes over the middle too, by what a car in the
## other lane leaves of it (`LaneBerth.beside()`): past her at the very edge as well, from however far off it sets out.
func _test_a_truck_goes_by(t: TestRunner, map: CityMap, id: String) -> void:
	var row := Shipped.rows().by_id(id)
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			for goes: Goes in [Goes.ALONG, Goes.BEFORE, Goes.PAST]:
				var way := "%s on a street %s, %.0f, %s" % [id, "up" if vertical else "across", direction, Goes.keys()[goes]]
				for back: float in [0.1, 5.0]:
					var went := _it_goes_by(t, map, row, vertical, direction, goes, back, false)
					t.check(went.passed and went.nearest > 1.0, "%s, her %.1f px behind the curb: it goes past her and touches her nowhere (%.1f px)"
							% [way, back, went.nearest])
					t.check(went.slants <= LaneBerth.SLANTS + 0.001 and went.ends_off_its_line < 0.1,
							"%s: it steers over and back onto its line (%.2f, %.1f px off)" % [way, went.slants, went.ends_off_its_line])
				var waits := _it_goes_by(t, map, row, vertical, direction, goes, 0.0, true)
				t.check(not waits.passed and waits.nearest > 0.0, "%s: with her stroller over the road it waits, short of it (%.1f px)"
						% [way, waits.nearest])

## The raid's car paces before a door in one lane, back and forth, and goes past her on both ways: where she stands at the
## curb, along its beat and at its end.
func _test_a_pacing_car_goes_by_both_ways(t: TestRunner, map: CityMap) -> void:
	var draft := Shipped.rows().by_id("police_patrol").redraft()
	draft.route(Shipped.rows().by_id("police_patrol").route().pacing())
	var row := draft.build()
	var street := Lattices.game().across()
	var line := CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, -1.0))
	var from := Lattices.game().up().end_px(2) + 60.0
	var path := PackedVector2Array([Vector2(from, line), Vector2(from + 400.0, line)])
	for on: float in [130.0, 200.0, 400.0]:
		for back: float in [0.1, 10.0]:
			var at := Vector2(from + on, street.start_px(2) + street.sidewalk_px() - back)
			var where := WhereSheIs.nowhere()
			var car := EventInstance.new()
			car.setup(row, path[0], path, Vector2.RIGHT,
					EventSurroundings.new().reading(Shipped.rows()).on(map).hearing(where).stopping_at(null))
			t.add_child(car)
			car.set_process(false)
			var her := HerGround.new(at, at + Vector2.RIGHT * Tuning.PLAYER_BODY_RADIUS, Stroller.PRAM_BODY_RADIUS)
			var touch := VehicleTouch.new(row.vehicle_ground())
			var nearest := INF
			var turns := 0
			var sideways := 0.0
			for _tick in ceili(30.0 / STEP):
				where.tell(at, at + Vector2.RIGHT * Tuning.PLAYER_BODY_RADIUS, null, false, true, false, null, Vector2.ZERO)
				var was := car.global_position
				var faced := car.facing_now()
				car.step(STEP)
				nearest = minf(nearest, touch.there(car.global_position, car.facing_now()).gap(her))
				turns += int(car.facing_now().dot(faced) < -0.99)
				sideways = maxf(sideways, absf(car.global_position.y - was.y))
			var here := "a pacing car, her %.0f px along its beat and %.1f px behind the curb" % [on, back]
			t.check(turns >= 4, "%s: it goes on pacing (%d turns)" % [here, turns])
			t.check(nearest > 0.0, "%s: and touches her nowhere (%.1f px)" % [here, nearest])
			t.check(sideways < 1.0, "%s: nor jumps sideways as it turns (%.1f px)" % [here, sideways])
			car.free()

## Its way, from well before the junction to well past it, and the direction it leaves in.
func _route(row: EventDef, vertical: bool, direction: float, turning: float) -> PackedVector2Array:
	var lattice := Lattices.game()
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var line := CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, direction))
	var near := crossing.start_px(2) if direction > 0.0 else crossing.end_px(2)
	var far := crossing.end_px(2) if direction > 0.0 else crossing.start_px(2)
	var path := PackedVector2Array([CarTurn.world(vertical, near - direction * 420.0, line)])
	if turning == 0.0:
		path.append(CarTurn.world(vertical, far + direction * 420.0, line))
		return path
	var turn := CarTurn.into_an_arm(lattice, vertical, direction, 2, line, 2, CrowdLanes.road_lane(crossing, turning), turning,
			BOX, row.turns_on())
	path.append(CarTurn.world(vertical, turn.entry_point_along(), line))
	for i in range(1, WayOn.TURN_PIECES + 1):
		path.append(turn.point_at(turn.length() * i / float(WayOn.TURN_PIECES)))
	path.append(turn.lands_at() + turn.landing_heading().round() * 420.0)
	return path

func _it_goes_by(t: TestRunner, map: CityMap, row: EventDef, vertical: bool, direction: float, goes: Goes, back: float,
		faces_the_road: bool) -> Went:
	var lattice := Lattices.game()
	var turning := -1.0 if goes == Goes.TURNS_LOW else 1.0 if goes == Goes.TURNS_HIGH else 0.0
	var up := vertical if turning == 0.0 else not vertical
	var way := direction if turning == 0.0 else turning
	var street := lattice.streets(up)
	var crossing := lattice.cross_streets(up)
	var before := crossing.start_px(2) if way > 0.0 else crossing.end_px(2)
	var paint := before + way * crossing.sidewalk_px() * 0.5
	if goes == Goes.ALONG:
		paint = before - way * 150.0
	elif goes != Goes.BEFORE:
		paint += way * (crossing.width_px() - crossing.sidewalk_px())
	var curb := street.lane(CrowdLanes.road_lane(street, way)).curb_side()
	var across := street.start_px(2) + (street.sidewalk_px() - back if curb < 0.0 else street.sidewalk_px() + street.road_px() + back)
	var at := CarTurn.world(up, paint, across)
	var forward := CarTurn.world(up, way, 0.0)
	var faces := CarTurn.world(up, 0.0, -curb) if faces_the_road else forward
	var path := _route(row, vertical, direction, turning)
	var where := WhereSheIs.nowhere()
	var car := EventInstance.new()
	car.setup(row, path[0], path, (path[1] - path[0]).normalized(),
			EventSurroundings.new().reading(Shipped.rows()).on(map).hearing(where).stopping_at(null))
	t.add_child(car)
	car.set_process(false)
	var wish := CrosswalkWish.new(map)
	var touch := VehicleTouch.new(row.vehicle_ground())
	var her := HerGround.new(at, at + faces * Tuning.PLAYER_BODY_RADIUS, Stroller.PRAM_BODY_RADIUS)
	var went := Went.new()
	for _tick in ceili(WITHIN / STEP):
		wish.follow(STEP, at, Vector2.ZERO)
		where.tell(at, at + faces * Tuning.PLAYER_BODY_RADIUS, null, false, true, false, wish, Vector2.ZERO)
		var was := car.global_position
		car.step(STEP)
		if car.is_gone() or car.is_on_its_way_out():
			break
		var here := car.global_position
		went.nearest = minf(went.nearest, touch.there(here, car.facing_now()).gap(her))
		var along := (here - was).dot(forward)
		if along > 0.01:
			went.slowest = minf(went.slowest, along / STEP)
			went.ends_at = along / STEP
		if turning == 0.0 and along > 0.1:
			went.slants = maxf(went.slants, absf((here - was).dot(forward.orthogonal())) / along)
		if car.facing_now().dot(forward) > 0.99 and touch.there(here, car.facing_now()).is_past(her):
			went.passed = true
			var line := CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, way))
			went.ends_off_its_line = absf((here.x if up else here.y) - line)
	car.free()
	return went
