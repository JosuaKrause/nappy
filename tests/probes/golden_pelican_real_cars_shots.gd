extends RefCounted
## Evidence probe for golden-pelican, the crowd's cars at real size: the real game booted on a day, her stood on the
## sidewalk of an ordinary street and cars put on the road beside her, the same ones at the same moments on every
## revision this file runs on, so that a picture of one can be laid beside a picture of another.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to and `SCENE` what is put on the
## street:
##
## - `across` and `up`: two cars that pass each other over the yellow line beside her, on a street running across the
##   screen and on one running up it, and one more behind each;
## - `far` and `near`: a car that turns at a junction, across the road it meets and into the arm at its own curb;
## - `curb`: her at the very edge of the curb at a crosswalk, along a street running up the screen, and two cars that come
##   down it, a picture every third frame, `SECONDS` (7) of them;
## - `round`: a car that turns round in the middle of a block running up the screen, before a road shut just below it, and
##   her beside it on the sidewalk;
## - `traffic`: the day's own traffic at a corner of the main road, a picture every third frame, ten seconds of them.
##
##     SCENE=up SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/golden_pelican_real_cars_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 2
const PACE := 150.0
## How long the cars drive before they are beside her, in seconds.
const COMES := 1.2

var _city: City
var _crowd: Crowd
var _her: Stroller
var _put := 0

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://golden_pelican_real_cars_shots.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_crowd = RunCity.crowd(_city)
	print("SHOT junction ", _junction(), " of a city whose main road is ", _city.map().main_road_corridor())
	_her = Boot.player(booted.main)
	var scene := OS.get_environment("SCENE")
	match scene:
		"across", "up":
			await _two_pass(t, scene == "up")
		"far", "near":
			await _one_turns(t, scene == "far")
		"curb":
			await _at_the_curb(t)
		"round":
			await _one_turns_round(t)
		"traffic":
			await _traffic(t)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

## Along the middle of the block after the junction, and her on the sidewalk on the side whose lane goes down the screen
## or right.
func _two_pass(t: TestRunner, vertical: bool) -> void:
	var junction := _junction()
	var streets := _city.map().lattice().streets(vertical)
	var crossing := _city.map().lattice().cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var curb := streets.start_px(corridor) + streets.px_of(streets.road_start() if vertical else streets.road_end())
	var beside := curb + (-24.0 if vertical else 24.0)
	await _stand_her(t, _at(vertical, middle, beside), Vector2.DOWN if vertical else Vector2.RIGHT)
	_crowd.clear()
	for direction: float in [1.0, -1.0]:
		for behind: float in [0.0, 150.0]:
			_car(vertical, corridor, direction, middle - direction * (PACE * COMES + behind))
	await _shoot(t, "%s" % OS.get_environment("SCENE"), roundi(COMES * 60.0) - 12, 24, 3)

## A car that comes up the screen to the junction, every way out of it shut but the one it is to take, and her at the
## corner it drives past.
func _one_turns(t: TestRunner, far: bool) -> void:
	var junction := _junction()
	var up := _city.map().lattice().up()
	var across := _city.map().lattice().across()
	var corner := Vector2(up.start_px(junction.x) + up.px_of(up.road_end()) + 40.0,
			across.start_px(junction.y) + across.px_of(across.road_end()) + 36.0)
	await _stand_her(t, corner, Vector2.LEFT)
	_crowd.clear()
	_city.map().hold_segment(_street(junction, true, -1.0), HeldStreets.Why.SEAL)
	_city.map().hold_segment(_street(junction, false, 1.0 if far else -1.0), HeldStreets.Why.SEAL)
	_car(true, junction.x, -1.0, across.start_px(junction.y) + across.width_px() + 150.0)
	_car(false, junction.y, 1.0 if not far else -1.0, up.start_px(junction.x) + (-260.0 if not far else up.width_px() + 260.0))
	await _shoot(t, OS.get_environment("SCENE"), 0, 300, 6)

## Her half way along the crosswalk before the junction, a px behind the curb of the lane that goes down the screen, her
## stroller along the street, and the two cars of that lane.
func _at_the_curb(t: TestRunner) -> void:
	var junction := _junction()
	var up := _city.map().lattice().up()
	var across := _city.map().lattice().across()
	var before := across.start_px(junction.y)
	var at := Vector2(up.start_px(junction.x) + up.sidewalk_px() - 1.0, before + across.sidewalk_px() * 0.5)
	# No walker is left to push her off the edge while she settles.
	_crowd.clear()
	await _stand_her(t, at, Vector2.DOWN)
	print("SHOT she stands ", _her.global_position - at, " from where she was put")
	for behind: float in [0.0, 130.0]:
		_car(true, junction.x, 1.0, before - 210.0 - behind)
	var seconds := int(OS.get_environment("SECONDS")) if OS.has_environment("SECONDS") else 7
	await _shoot(t, "curb", 0, seconds * 60, 3)

## A car that drives down the block after the junction to where the road is shut a little past its middle, and her on the
## sidewalk of its lane there, far enough behind the curb for it to turn.
func _one_turns_round(t: TestRunner) -> void:
	var junction := _junction()
	var up := _city.map().lattice().up()
	var across := _city.map().lattice().across()
	var middle := (across.start_px(junction.y) + across.width_px() + across.start_px(junction.y + 1)) * 0.5
	var curb := up.start_px(junction.x) + up.px_of(up.road_start())
	await _stand_her(t, Vector2(curb - 34.0, middle), Vector2.DOWN)
	_crowd.clear()
	var shut: Array[Vector2i] = []
	for lane in up.road_lanes():
		shut.append(_city.map().world_to_tile(Vector2(CrowdLanes.lane_centre(up, junction.x, lane), middle + 90.0)))
	_city.map().obstruct_tiles(987654, shut)
	_car(true, junction.x, 1.0, middle - 260.0)
	await _shoot(t, "round", 0, 360, 6)

## Her at the corner of the main road and a street across it, with whatever the day drives there.
func _traffic(t: TestRunner) -> void:
	var up := _city.map().lattice().up()
	var across := _city.map().lattice().across()
	var column := _city.map().main_road_corridor()
	var row := _junction().y
	var corner := Vector2(up.start_px(column) + up.px_of(up.road_start()) - 40.0,
			across.start_px(row) + across.px_of(across.road_end()) + 36.0)
	await _stand_her(t, corner, Vector2.RIGHT)
	await _pass(t, 60 * 12)
	await _shoot(t, "traffic", 0, 600, 3)

func _stand_her(t: TestRunner, at: Vector2, facing: Vector2) -> void:
	_her.reset_at(at, facing)
	# Nothing moves her, whatever the display's keys or pointer say.
	_her.set_physics_process(false)
	await _pass(t, 90)

func _car(vertical: bool, corridor: int, direction: float, along: float) -> void:
	var streets := _city.map().lattice().streets(vertical)
	var line := CrowdLanes.lane_centre(streets, corridor, CrowdLanes.road_lane(streets, direction))
	_put += 1
	var placed := _crowd.add_recipe_actor("shot-%d" % _put, CrowdAgent.Kind.CAR, _at(vertical, along, line),
			_at(vertical, direction, 0.0), PACE, _put)
	if placed["error"] != "":
		print("SHOT no car: ", placed["error"])

static func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame

## Every `every`-th frame of `count`, after `first`, into `SHOTS`.
func _shoot(t: TestRunner, named: String, first: int, count: int, every: int) -> void:
	await _pass(t, first)
	for tick in count:
		await t.get_tree().physics_frame
		if tick % every != 0:
			continue
		await RenderingServer.frame_post_draw
		var picture := t.get_viewport().get_texture().get_image()
		for agent in _crowd.agents():
			if tick == 0 and agent.lane().kind() == CrowdAgent.Kind.CAR and agent.position.distance_to(_her.position) < 600.0:
				print("SHOT car at ", (agent.position - _her.position).round(), " going ", agent.speed())
		picture.save_png("%s/%s-%03d.png" % [OS.get_environment("SHOTS"), named, tick])

## The first ordinary junction off the main road, away from the edge, whose four streets all are; the `AT`-th of them.
func _junction() -> Vector2i:
	var count := StreetNetwork.junction_count()
	var skipped := int(OS.get_environment("AT"))
	for x in range(2, count.x - 2):
		for y in range(2, count.y - 2):
			var junction := Vector2i(x, y)
			if x == _city.map().main_road_corridor() or not _is_plain(junction):
				continue
			if skipped == 0:
				return junction
			skipped -= 1
	return Vector2i(-1, -1)

func _is_plain(junction: Vector2i) -> bool:
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			var key := _street(junction, vertical, direction)
			if not _city.map().has_street(key) or _city.map().held_streets().has(key):
				return false
			var tiles := _city.map().street_network().by_key(key).tile_rect()
			for tile: Vector2i in [tiles.position, tiles.end - Vector2i.ONE]:
				if _city.map().street_kind_at(vertical, tile) != GameEnums.StreetKind.ORDINARY:
					return false
	return true

func _street(junction: Vector2i, vertical: bool, direction: float) -> Vector3i:
	var from := junction if direction > 0.0 else junction - (Vector2i.DOWN if vertical else Vector2i.RIGHT)
	return StreetNetwork.Segment.new(_city.map().lattice(), from, not vertical).key()
