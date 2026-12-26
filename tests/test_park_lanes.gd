extends RefCounted
## **She comes through the narrowest lanes of a park**: between two solid things there is her way (`ParkLayout.HER_WAY`), and her
## own body walks it, since a lane of exactly her width holds her.
##
## **A combined suite, on purpose**: the guarantee lies between where `ParkFurniture` stands things (on a real `ParkLayout`, as its
## own suite stands them), the body `ParkThing` gives each and the two circles of her own (the stroller's scene), and only the
## physics engine says whether these pass each other. A stand-in for any of them would answer nothing.
##
## In each park the narrowest lane beside its statue, its fountain, a bed and a tree's trunk is walked both ways along it, straight and leaning on
## either side once she is in it, from the middle of the lane and from aside of it: eight directions over the lanes that run up and
## across. Many walks hold the same keys at once, each on its own copy of the things, far from the others.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")
const STROLLER := preload("res://scenes/player/stroller.tscn")

const FIRST := Vector2i(40, 60)
const SIZE := Vector2i(10, 12)
## The parks walked, each a number to draw one from; its middle is the next of `MIDDLES`.
const NUMBERS := 16
const MIDDLES: Array[StringName] = [&"fountain", &"statue", &"round_bed", &""]
## What is looked for a lane beside, and what counts as it.
const BESIDE: Dictionary[StringName, Array] = {
	&"a statue": [&"statue"], &"a fountain": [&"fountain"], &"a bed": [&"round_bed", &"long_bed"], &"a tree": ParkThings.TREES,
}
## How far before the lane she sets off and how far aside of its middle. She leans only once she is in the lane, since a lean
## held before it leads her past the outside of a thing and never into the lane.
const RUN_IN := 30.0
const ASIDE: Array[float] = [-10.0, 0.0, 10.0]
## The longest a walk may take, in seconds, and how far apart the copies of the things stand.
const LONGEST := 3.0
const APART := 1000.0
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

## The ground between two solid things, `across` it from `near` to `far`, and along it from `from` to `to`.
class Lane extends RefCounted:
	var park: ParkFurniture
	var runs_up: bool
	var near: float
	var far: float
	var from: float
	var to: float

	## A place in it, `across` and `along` it.
	func at(across: float, along: float) -> Vector2:
		return Vector2(across, along) if runs_up else Vector2(along, across)

	func width() -> float:
		return far - near

## One walk: her, the lane, how far from it her copy of it stands, and how far she has come.
class Walk extends RefCounted:
	var lane: Lane
	var holder: Node2D
	var her: Stroller
	var shift: Vector2
	var onward: float
	var was_between := false
	var is_through := false

	## Whether she has come as far as the lane.
	func is_in() -> bool:
		return (_along() - (lane.from if onward > 0.0 else lane.to)) * onward >= 0.0

	func _along() -> float:
		var at := her.position - shift
		return at.y if lane.runs_up else at.x

	## Takes where she is now into account: through is past the far end of the lane, having passed its middle between the two.
	func look() -> void:
		var at := her.position - shift
		var along := _along()
		var across := at.x if lane.runs_up else at.y
		if not was_between and (along - (lane.from + lane.to) * 0.5) * onward >= 0.0:
			was_between = across > lane.near and across < lane.far
		is_through = is_through or was_between and (along - (lane.to if onward > 0.0 else lane.from)) * onward >= 0.0

var _library: AtlasLibrary
var _drawer: SceneryDrawer
var _map: WorldMap

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	_library = ShadowChildren.library()
	_library.acquire(ParkThing.PARK_ATLAS)
	_drawer = RecordingSceneryDrawer.new()
	_map = WorldMap.open_ground()
	var lanes := _lanes(t)
	for runs_up: bool in [true, false]:
		var these: Array[Lane] = []
		these.assign(lanes.filter(func(lane: Lane) -> bool: return lane.runs_up == runs_up))
		t.check(not these.is_empty(), "there is a lane that runs %s" % ("up" if runs_up else "across"))
		for onward: float in [1.0, -1.0]:
			for lean: float in [0.0, 1.0, -1.0]:
				await _walk_them(t, these, onward, lean)
	_library.release(ParkThing.PARK_ATLAS)

## The narrowest lane beside each kind of `BESIDE` in each of the parks that has one.
func _lanes(t: TestRunner) -> Array[Lane]:
	var found: Array[Lane] = []
	var narrowest := INF
	var parks_with: Dictionary[StringName, int] = {}
	for number in NUMBERS:
		var park := _park(number)
		for kind: StringName in BESIDE:
			var best: Lane = null
			for thing in park.solids():
				if not thing.thing() in BESIDE[kind]:
					continue
				for other in park.solids():
					var lane := _between(park, thing, other)
					if lane != null and (best == null or lane.width() < best.width()):
						best = lane
			if best != null:
				found.append(best)
				narrowest = minf(narrowest, best.width())
				parks_with[kind] = parks_with.get(kind, 0) + 1
	t.check(BESIDE.keys().all(func(kind: StringName) -> bool: return parks_with.get(kind, 0) >= 3),
			"lanes beside a statue, a fountain, a bed and a tree, in several parks each (%s)" % parks_with)
	t.check(narrowest < ParkLayout.HER_WAY + 0.5, "the narrowest of them as narrow as a lane may be (%.2f px)" % narrowest)
	return found

func _park(number: int) -> ParkFurniture:
	var none: Array[ParkLayout.Entrance] = []
	var layout := ParkLayout.new(TileGrid.even(), Rect2i(FIRST, SIZE), number, none, ParkLayout.Style.SWINGING,
			Rect2i(), MIDDLES[number % MIDDLES.size()])
	return ParkFurniture.new(layout, number, 1.0, layout.laid_out())

## The lane between the feet of `one` and `other`, null where they do not face each other, are one thing to walk round, or
## stand so far apart that it is no narrow way.
func _between(park: ParkFurniture, one: ParkFurniture.Standing, other: ParkFurniture.Standing) -> Lane:
	if one == other or one.walked_round().encloses(other.foot()) or other.walked_round().encloses(one.foot()):
		return null
	var a := one.foot()
	var b := other.foot()
	for runs_up: bool in [true, false]:
		var over := 0 if runs_up else 1
		var along := 1 - over
		var lane := Lane.new()
		lane.park = park
		lane.runs_up = runs_up
		lane.near = minf(a.end[over], b.end[over])
		lane.far = maxf(a.position[over], b.position[over])
		lane.from = maxf(a.position[along], b.position[along])
		lane.to = minf(a.end[along], b.end[along])
		if lane.from < lane.to and lane.width() > 0.0 and lane.width() < ParkLayout.HER_WAY * 2.0:
			return lane
	return null

## Walks every lane of `lanes` at once, `onward` along it and leaning to the side `lean`, from each of `ASIDE`.
func _walk_them(t: TestRunner, lanes: Array[Lane], onward: float, lean: float) -> void:
	var walks: Array[Walk] = []
	for lane in lanes:
		for aside in ASIDE:
			var walk := _set_off(t, lane, onward, aside, walks.size())
			if walk != null:
				walks.append(walk)
	await PhysicsTicks.pass_ticks(t, 1)
	var along := lanes[0].at(0.0, onward)
	var across := lanes[0].at(lean, 0.0)
	var each := func(_ran: int) -> bool:
		for walk in walks:
			walk.look()
		return walks.all(func(walk: Walk) -> bool: return walk.is_through)
	var up_to_it := func(ran: int) -> bool:
		each.call(ran)
		return walks.all(func(walk: Walk) -> bool: return walk.is_in())
	_hold(along)
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(LONGEST), PhysicsTicks.FASTER, up_to_it)
	_hold(along + across)
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(LONGEST), PhysicsTicks.FASTER, each)
	_hold(Vector2.ZERO)
	var held: Array[String] = []
	for walk in walks:
		if not walk.is_through:
			held.append("%.2f px at %s, now %s" % [walk.lane.width(), walk.lane.at(walk.lane.near, walk.lane.from),
					walk.her.position - walk.shift])
		walk.holder.free()
	t.check(held.is_empty() and walks.size() >= lanes.size(), "she comes through every lane holding %s, then %s (%d of %d, not %s)"
			% [along, along + across, walks.size() - held.size(), walks.size(), held.slice(0, 3)])

## Her, before `lane` and `aside` of its middle, with the things near it stood round her; null where one of them stands there.
func _set_off(t: TestRunner, lane: Lane, onward: float, aside: float, number: int) -> Walk:
	var start := lane.at((lane.near + lane.far) * 0.5 + aside, (lane.from if onward > 0.0 else lane.to) - onward * RUN_IN)
	var near := Rect2(lane.at(lane.near, lane.from), Vector2.ZERO).expand(lane.at(lane.far, lane.to)).grow(RUN_IN + 60.0)
	var things: Array[ParkFurniture.Standing] = []
	for thing in lane.park.solids():
		if thing.foot().intersects(near):
			if thing.foot().grow(Tuning.PLAYER_BODY_RADIUS + 1.0).has_point(start):
				return null
			things.append(thing)
	var walk := Walk.new()
	walk.lane = lane
	walk.onward = onward
	walk.shift = Vector2(APART * number, 0.0)
	walk.holder = Node2D.new()
	t.add_child(walk.holder)
	for standing in things:
		var bench := standing as ParkFurniture.Bench
		var thing := ParkThing.bench(_library, _drawer, bench.way()) if bench != null else ParkThing.of(_library, _drawer, standing)
		thing.position = standing.at() + walk.shift
		walk.holder.add_child(thing)
	walk.her = STROLLER.instantiate()
	walk.her.set_map(_map)
	walk.her.position = start + walk.shift
	walk.holder.add_child(walk.her)
	return walk

## Holds the keys that head her `toward`, and no other.
func _hold(toward: Vector2) -> void:
	var wanted: Array[bool] = [toward.x < 0.0, toward.x > 0.0, toward.y < 0.0, toward.y > 0.0]
	for key in KEYS.size():
		if wanted[key]:
			Input.action_press(KEYS[key])
		else:
			Input.action_release(KEYS[key])
