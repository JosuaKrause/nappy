extends Node
## golden-pelican: what every army truck of a running game does on the road, tick by tick: how far a corner of it comes over
## a sidewalk, how deep it lies in a crater or in another truck, how sharply it turns in one tick, and for how long it
## stands, by whether she is on the road.
##
## **It is a measurement, not a test**, and it watches the real game from beside it: an autoload of the run's own, named in
## the git-ignored `override.cfg` of the checkout, `[autoload]` and `TruckWatch="*res://tests/probes/golden_pelican_trucks_in_the_escape.gd"`,
## taken out again afterwards. Run: godot --headless --fixed-fps 60 --path . -- --start-escape city --seed 555 --route
## tunnel --invincible --no-save --no-title  (a TRUCK line for each truck as it goes, and WALK as the game ends).

const ROW := "military_convoy"
const HOLES: Array[String] = ["lane_crater", "impact_crater"]
## A place she can see, from her, in px, and how much of a turn in one tick is one on the spot, in radians.
const SEES := Vector2(700.0, 420.0)
const ON_THE_SPOT := 0.3
const ENDS_AFTER := 150.0

var _events: EventManager
var _city: City
var _seen: Dictionary[EventInstance, Dictionary] = {}
var _elapsed := 0.0
var _trucks := 0
var _in_another := 0.0
var _together := 0
var _holes := 0

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_events) or not is_instance_valid(_city):
		_events = _find(get_tree().root, func(node: Node) -> bool: return node is EventManager) as EventManager
		_city = _find(get_tree().root, func(node: Node) -> bool: return node is City) as City
		return
	var her := get_tree().get_first_node_in_group("player") as Node2D
	if her == null or _city.map() == null:
		return
	_elapsed += delta
	var here: Array[EventInstance] = []
	var holes: Array[EventInstance] = []
	for instance in _events.instances():
		if instance.row_id() == ROW and not instance.is_gone():
			here.append(instance)
		elif HOLES.has(instance.row_id()):
			holes.append(instance)
	for truck: Variant in _seen.keys():
		if not is_instance_valid(truck) or not here.has(truck):
			_say(_seen[truck])
			_seen.erase(truck)
	_together = maxi(_together, here.size())
	_holes = maxi(_holes, holes.filter(func(hole: EventInstance) -> bool: return hole.row_id() == HOLES[0]).size())
	for truck in here:
		_watch(truck, here, holes, her.global_position, delta)
	if _elapsed > ENDS_AFTER:
		get_tree().quit()

func _watch(truck: EventInstance, trucks: Array[EventInstance], holes: Array[EventInstance], her: Vector2, delta: float) -> void:
	var at := truck.global_position
	var faces := truck.facing_now()
	var ground := truck.vehicle_ground()
	if not _seen.has(truck):
		_trucks += 1
		_seen[truck] = {"number": _trucks, "since": _elapsed, "over": 0.0, "hole": 0.0, "other": 0.0, "spun": 0.0, "stood": 0.0,
				"stands": 0.0, "stood_for_nobody": 0.0, "nearest": INF, "leaves": 0.0, "at": at, "faces": faces, "drove": 0.0,
				"where": Vector2.ZERO}
	var one := _seen[truck]
	var sees := absf(at.x - her.x) < SEES.x and absf(at.y - her.y) < SEES.y
	var over := 0.0
	for end: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			over = maxf(over, _over_the_sidewalk(at + ground.place_in_it(faces, Vector2(end, side)), at))
	if over > float(one["over"]):
		one["where"] = at
	one["over"] = maxf(float(one["over"]), over)
	for hole in holes:
		one["hole"] = maxf(float(one["hole"]), hole.ground_shape().reach() - ground.distance_to(at, faces, hole.global_position))
	for other in trucks:
		if other != truck:
			var deep := RoadShare.Car.new(at, faces, ground.half_extents(faces)).overlap(other.global_position, other.facing_now(),
					ground.half_extents(other.facing_now()))
			one["other"] = maxf(float(one["other"]), deep)
	one["spun"] = maxf(float(one["spun"]), absf((one["faces"] as Vector2).angle_to(faces)))
	var drove := at.distance_to(one["at"])
	one["drove"] = float(one["drove"]) + drove
	one["stands"] = float(one["stands"]) + delta if drove < 0.01 and _elapsed > float(one["since"]) else 0.0
	one["stood"] = maxf(float(one["stood"]), float(one["stands"]))
	if drove < 0.01 and not _city.map().is_carriageway(_city.map().world_to_tile(her)):
		one["stood_for_nobody"] = float(one["stood_for_nobody"]) + delta
	if truck.is_on_its_way_out() and sees:
		one["leaves"] = float(one["leaves"]) + delta
	one["nearest"] = minf(float(one["nearest"]), at.distance_to(her))
	one["at"] = at
	one["faces"] = faces

## How far `corner` lies off the road, seen from the middle of its vehicle at `at`, in px.
func _over_the_sidewalk(corner: Vector2, at: Vector2) -> float:
	var map := _city.map()
	var by := 0.0
	while by < 80.0 and not map.is_carriageway(map.world_to_tile(corner.move_toward(at, by))):
		by += 1.0
	return by

func _say(one: Dictionary) -> void:
	print("TRUCK %d from %.1f s to %.1f s | drove %.0f, nearest %.0f | over the sidewalk %.0f at %s | in a hole %.0f | in another %.0f | turned %.2f in a tick | stood %.1f s at once, %.1f s with her off the road | leaving in view %.1f s" % [
			one["number"], one["since"], _elapsed, one["drove"], one["nearest"], one["over"], (one["where"] as Vector2).round(),
			one["hole"], one["other"], one["spun"], one["stood"], one["stood_for_nobody"], one["leaves"]])

func _exit_tree() -> void:
	for one: Dictionary in _seen.values():
		_say(one)
	print("WALK %.1f s | %d trucks, %d at once | %d craters of explosions" % [_elapsed, _trucks, _together, _holes])

func _find(from: Node, is_it: Callable) -> Node:
	if is_it.call(from):
		return from
	for child in from.get_children():
		var found := _find(child, is_it)
		if found:
			return found
	return null
