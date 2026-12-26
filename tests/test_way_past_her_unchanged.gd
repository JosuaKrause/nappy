extends RefCounted
## `WayPastHer` answers to the bit what its question means with nothing worked out beforehand
## (`tests/fixtures/way_past_her_reference.gd`), over cases drawn from a seed: how fast a vehicle may go past her, how far, whether
## it holds before the junction and whether it may set off.
##
## **The classes it asks stand here as they are** (`HerGround`, `VehicleThere`, `DrivenWay`), since what is compared is that
## each works a number out once for every place that needs it, and a wrong one kept is wrong only between them. What the
## answers should be is `test_way_past_her.gd`'s and `test_vehicle_touch.gd`'s.
##
## **Each kind of answer has a share of the cases** (`SHARES`), or the comparison would say nothing of it.

const CASES := 6000
const SEED := 20261225
## Where the cases are, far from nought as in a city: a sum of places rounds there as it does in play.
const MIDDLE := Vector2(3488.0, 3762.0)
## The crowd's car and three of the events', one of them a ground with round ends.
const VEHICLES: Array[StringName] = [VehicleFootprint.CROWD_CAR, &"fire_truck", &"police_car", VehicleFootprint.EVENTS_VEHICLE_TURNING]
## In how many of the cases each of these has to be, of a hundred.
const SHARES: Dictionary[String, float] = {
	"a pace": 20.0, "a hold": 15.0, "room": 5.0, "no pace at all": 8.0, "it may not set off": 12.0, "she is behind it": 12.0,
	"the tightest place": 4.0, "a place of an arc passed over": 6.0, "she is clear of the band": 25.0,
}

func run(t: TestRunner) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var had: Dictionary[String, int] = {}
	var differ: Array[String] = []
	for i in CASES:
		var case := Case.new(rng)
		var said := case.differs(had)
		if said != "":
			differ.append("%d: %s" % [i, said])
	t.check(differ.is_empty(), "%d of %d cases are answered otherwise: %s" % [differ.size(), CASES, "; ".join(differ.slice(0, 5))])
	for what in SHARES:
		var share: float = had.get(what, 0) * 100.0 / CASES
		t.check(share >= SHARES[what], "%s is in %.1f of a hundred cases, %.1f at the least" % [what, share, SHARES[what]])

## One vehicle, its way, her and her crosswalks, drawn.
class Case extends RefCounted:
	var _vehicle: VehicleFootprint
	var _way: DrivenWay
	var _same_way := WayPastHerReference.Way.new()
	var _her: HerGround
	var _same_her: WayPastHerReference.Her
	var _going: Vector2
	var _crossings: Array[HerCrossing] = []
	var _brakes: WayPastHer.Brakes
	var _sets_off_within: float

	func _init(rng: RandomNumberGenerator) -> void:
		_vehicle = VehicleFootprint.of(VEHICLES[rng.randi() % VEHICLES.size()])
		_way = DrivenWay.new(_vehicle)
		_draw_the_way(rng)
		_draw_her(rng)
		for _one in rng.randi_range(1, 3):
			_crossings.append(_draw_a_crosswalk(rng))
		_brakes = WayPastHer.Brakes.new(Tuning.CAR_BRAKE, CarStrategy.CAR_ZEBRA_APPROACH_BRAKE, CarStrategy.CRAWLS_AT)
		if rng.randf() < 0.4:
			var notices_in := rng.randf_range(74.0, 300.0) * WayPastHer.NOTICES_WITHIN
			_brakes = WayPastHer.StandsAtOnce.new(notices_in) if rng.randf() < 0.5 else WayPastHer.StandsAtOnce.new(notices_in,
					CarStrategy.CAR_ZEBRA_APPROACH_BRAKE, CarStrategy.CRAWLS_AT)
		_sets_off_within = rng.randf_range(20.0, 250.0)

	## Straight on, over to the side in steps and on, or a stretch, a quarter or half arc and the lane it lands in.
	func _draw_the_way(rng: RandomNumberGenerator) -> void:
		var up := rng.randf() < 0.5
		var heading := (Vector2.UP if up else Vector2.RIGHT) * (1.0 if rng.randf() < 0.5 else -1.0)
		var at := MIDDLE + Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-40.0, 40.0))
		var side := heading.orthogonal()
		var kind := rng.randi() % 4
		if rng.randf() < 0.2:
			_turns_onto(up)
		if kind == 1:
			for step in 6:
				_goes_straight(at + heading * 16.0 * step + side * step, heading, 16.0)
			at += heading * 96.0 + side * 6.0
		if kind < 2:
			_goes_straight(at, heading, rng.randf_range(100.0, 420.0))
			return
		var run_up := rng.randf_range(0.0, 120.0)
		_goes_straight(at, heading, run_up)
		at += heading * run_up
		var radius := rng.randf_range(24.0, 90.0)
		var turns := 1.0 if rng.randf() < 0.5 else -1.0
		var whole := PI if kind == 3 else PI * 0.5
		var middle := at + side * turns * radius
		if kind == 2:
			_turns_onto(not up)
		for step in ceili(whole * radius / DrivenWay.PLACES_EVERY):
			var angle := turns * step * DrivenWay.PLACES_EVERY / radius
			_way.passes(middle + (at - middle).rotated(angle), heading.rotated(angle))
			_same_way.passes(middle + (at - middle).rotated(angle), heading.rotated(angle))
		_goes_straight(middle + (at - middle).rotated(turns * whole), heading.rotated(turns * whole), 200.0)

	func _goes_straight(from: Vector2, heading: Vector2, length: float) -> void:
		_way.goes_straight(from, heading, length)
		_same_way.goes_straight(from, heading, length)

	func _turns_onto(up: bool) -> void:
		_way.turns_onto(up)
		_same_way.turns_onto(up)

	## Standing, walking or running the way she faces, or going another way than that.
	func _draw_her(rng: RandomNumberGenerator) -> void:
		var at := MIDDLE + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 320.0)
		var faces := Vector2.from_angle(rng.randf() * TAU)
		_going = [Vector2.ZERO, faces * Tuning.WALK_SPEED, faces * Tuning.RUN_SPEED, Vector2.from_angle(rng.randf() * TAU) * 90.0][rng.randi() % 4]
		var stroller := at + faces * Tuning.PLAYER_BODY_RADIUS if rng.randf() < 0.8 else Vector2.INF
		_her = HerGround.new(at, stroller, Stroller.PRAM_BODY_RADIUS)
		_same_her = WayPastHerReference.Her.new(at, stroller, Stroller.PRAM_BODY_RADIUS)

	func _draw_a_crosswalk(rng: RandomNumberGenerator) -> HerCrossing:
		var up := rng.randf() < 0.5
		var size := Vector2(rng.randf_range(90.0, 130.0), rng.randf_range(32.0, 360.0))
		var from := _her.middle() + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 140.0) - size * 0.5
		var steps_out := rng.randf() < 0.3
		var hers_in: float = [0.0, 0.0, rng.randf() * 0.8, INF][rng.randi() % 4]
		return HerCrossing.new(Rect2(from, size if up else Vector2(size.y, size.x)), up, hers_in, steps_out or rng.randf() < 0.2, steps_out)

	## What of the answer differs, nothing where it is the same; counts in `had` what the case holds.
	func differs(had: Dictionary[String, int]) -> String:
		var touch := WayPastHerReference.Touch.new(_vehicle)
		var means := WayPastHerReference.of(_same_way, touch, _brakes, _same_her, _going, _crossings)
		means.ask_to_set_off(_same_way, touch, _same_her, _going, _sets_off_within)
		var answer := WayPastHer.of(_way, _brakes, _her, _going, _crossings)
		answer.ask_to_set_off(_way, _her, _going, _sets_off_within)
		var holds: Dictionary[String, bool] = {"a pace": means.pace() < INF, "a hold": means.holds_before_the_junction(),
				"room": means.room() < INF, "no pace at all": means.met(&"no pace"), "it may not set off": not means.may_set_off(),
				"she is clear of the band": _way.stays_clear_of(_her, _going, _sets_off_within),
				"she is behind it": means.met(&"behind"), "the tightest place": means.met(&"tightest"),
				"a place of an arc passed over": means.met(&"passed over")}
		for what in holds:
			had[what] = had.get(what, 0) + int(holds[what])
		var said := PackedStringArray()
		if answer.pace() != means.pace():
			said.append("pace %f for %f" % [answer.pace(), means.pace()])
		if answer.room() != means.room():
			said.append("room %f for %f" % [answer.room(), means.room()])
		if answer.holds_before_the_junction() != means.holds_before_the_junction():
			said.append("hold %s" % answer.holds_before_the_junction())
		if answer.may_set_off() != means.may_set_off():
			said.append("sets off %s" % answer.may_set_off())
		return ", ".join(said)
