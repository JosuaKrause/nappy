extends RefCounted
## **How many large heaps stand as she sets out, by the sidewalk they stand on**, in the running game, in the cities `SEEDS`
## on `DAYS`, to lay beside another branch's: over its street (the upper sidewalk), under it (the lower one) and beside a
## street running up. `rolled` is how many piles of the day are large before anything is asked about the ground. **And what
## refuses the rest**, where the branch has something that does: how many more would stand with each reason alone left out.
##
##     SEEDS=401,402 DAYS=12,13,14 tools/test.sh probes/breezy_plover_heaps_by_wall.gd
const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SIDES: Array[String] = ["upper", "lower", "beside"]

## The ground with some of what keeps a body off left out.
class Without extends TakenGround:
	var _left_out: Array = []

	## What stands on the way past a heap asked about, by row, its part of the day and whether it has a body.
	var _by := {}

	func told() -> Dictionary:
		return _by

	func leave_out(reasons: Array) -> void:
		_left_out = reasons

	## Overrides TakenGround.lets_a_body_stand.
	func lets_a_body_stand(body: Array[Rect2], way_past: Rect2) -> bool:
		for rect in body:
			for index in _kept_open_near.near(rect.grow(CLEAR)):
				if _kept_open[index].intersects(rect.grow(CLEAR)) and not _left_out.has("sheets"):
					return false
		var pieces: Array[StandingPiece] = []
		for rect in body:
			pieces.append(_as_a_piece(rect)[0])
		if not _left_out.has("fixtures") and not _map.fixtures().may_stand(pieces, true):
			return false
		for index in _near.near(way_past):
			if not _left_out.has("who stands") and keeps_a_body_off(_plans[index], body, way_past):
				var who := "%s %s%s" % [_plans[index].row_id(), GameEnums.BlockerRole.keys()[_plans[index].role()], " solid" if _plans[index].solid_reach() > 0.0 else ""]
				_by[who] = int(_by.get(who, 0)) + 1
				return false
		return _left_out.has("who walks") or not _walkers.any(func(plan: EventPlan) -> bool: return keeps_a_body_off(plan, body, way_past))

func run(t: TestRunner) -> void:
	for named in OS.get_environment("SEEDS").split(","):
		for day in OS.get_environment("DAYS").split(","):
			await _one(t, int(named), int(day))
	t.check(true, "ran")

static func side_of(site: GarbageSacks.Site) -> String:
	return "upper" if site.wall() == Vector2i.UP else "lower" if site.wall() == Vector2i.DOWN else "beside"

func _one(t: TestRunner, seed_value: int, day: int) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(seed_value))
	var booted: Boot.Booted = await seat.boot(t, "user://breezy_plover_walls.json",
			["--seed", str(seed_value), "--day", str(day), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var rolled := {"upper": 0, "lower": 0, "beside": 0}
	var stand := rolled.duplicate()
	for site in GarbageSacks.sites_on(city.map(), day):
		rolled[side_of(site)] += int(String(site.pictures(day)[0]).begins_with("heap_large"))
	var out: Dictionary = city.get("_garbage")
	for placed: GarbageSacks.Placed in out:
		stand[side_of(placed.site())] += int(String(placed.picture()).begins_with("heap_large"))
	var told := "%d %d" % [seed_value, day]
	print("HEAPS %s: rolled %s, stand %s" % [told, _line(rolled), _line(stand)])
	var walls := booted.main.find_children("*", "PosterWalls", true, false)[0] as PosterWalls
	print("SHEETS %s: %d of %d places have one she can tear" % [told, walls.fronts().keys().filter(func(tile: Vector2i) -> bool:
			return (walls.get("posters") as PosterState).has_intact_sheet(tile)).size(), walls.fronts().size()])
	var events := booted.main.find_children("*", "EventManager", true, false)[0] as EventManager
	var asked := Without.new(city.map(), events.plans(), city.fronts().doorways(), city.fronts().sheet_ground())
	GarbageSacks.new(city.map(), day, asked).put_out(GarbageSacks.sites_on(city.map(), day))
	print("KEPT OFF BY %s: %s" % [told, asked.told()])
	for left_out: Array in [[], ["sheets"], ["fixtures"], ["who stands"], ["who walks"], ["sheets", "fixtures", "who stands", "who walks"]]:
		var without := Without.new(city.map(), events.plans(), city.fronts().doorways(), city.fronts().sheet_ground())
		without.leave_out(left_out)
		var would := {"upper": 0, "lower": 0, "beside": 0}
		for placed in GarbageSacks.new(city.map(), day, without).put_out(GarbageSacks.sites_on(city.map(), day)):
			would[side_of(placed.site())] += int(placed.stops_her())
		print("WITHOUT %s %s: %s" % [told, left_out, _line(would)])
	booted.free_all()
	seat.end()

static func _line(counted: Dictionary) -> String:
	return " ".join(SIDES.map(func(side: String) -> String: return "%s %d" % [side, counted[side]]))
