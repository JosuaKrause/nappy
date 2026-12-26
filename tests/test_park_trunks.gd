extends RefCounted
## **She walks round a tree of a park and is never held by it**: she comes by wherever she meets the trunk aside of its middle, and
## where she walks dead on at it she stands, as at anything solid, until she leans aside.
##
## **A combined suite, on purpose**: the guarantee lies between the body `ParkThing` gives a tree and the two circles of her own (the
## stroller's scene), and only the physics engine says whether they pass each other. A stand-in for either would answer nothing.
##
## Every kind of tree is walked at from eight sides and from places across its whole width and hers, each on its own copy, far from
## the others.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")
const STROLLER := preload("res://scenes/player/stroller.tscn")

const APART := 1000.0
## How far before the trunk she sets off and how far past it she has come by.
const RUN_IN := 45.0
## How far aside of the trunk's middle she walks at it, and how near its middle is dead on.
const ASIDE: Array[float] = [-24.0, -16.0, -12.0, -8.0, -4.0, 0.0, 4.0, 8.0, 12.0, 16.0, 24.0]
const DEAD_ON := 12.0
const LONGEST := 3.0
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const WAYS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]

## One walk: her, the trunk's middle, and where across her way she set off.
class Walk extends RefCounted:
	var kind: StringName
	var holder: Node2D
	var her: Stroller
	var trunk: Vector2
	var aside: float

	func is_past(way: Vector2) -> bool:
		return (her.position - trunk).dot(way.normalized()) > RUN_IN * 0.8

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var library := ShadowChildren.library()
	library.acquire(ParkThing.PARK_ATLAS)
	var map := WorldMap.open_ground()
	for way in WAYS:
		await _walk_at_every_trunk(t, way, library, map)
	library.release(ParkThing.PARK_ATLAS)

func _walk_at_every_trunk(t: TestRunner, way: Vector2, library: AtlasLibrary, map: WorldMap) -> void:
	var walks: Array[Walk] = []
	for kind in ParkThings.TREES:
		for aside in ASIDE:
			walks.append(_set_off(t, kind, way, aside, walks.size(), library, map))
	await PhysicsTicks.pass_ticks(t, 1)
	_hold(way)
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(LONGEST), PhysicsTicks.FASTER,
			func(_ran: int) -> bool: return walks.all(func(walk: Walk) -> bool: return walk.is_past(way)))
	var held: Array[Walk] = walks.filter(func(walk: Walk) -> bool: return not walk.is_past(way))
	var far_aside := held.filter(func(walk: Walk) -> bool: return absf(walk.aside) > DEAD_ON)
	t.check(far_aside.is_empty(), "walking %s she slides by every trunk whose middle is more than 12 px aside of her way (not %s)" % [way, _told(far_aside)])
	# A lean is one more key where she walks along one axis, and one key fewer where she walks between two.
	_hold(way + Vector2(way.y, way.x) if way.x == 0.0 or way.y == 0.0 else Vector2(way.x, 0.0))
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(LONGEST), PhysicsTicks.FASTER,
			func(_ran: int) -> bool: return held.all(func(walk: Walk) -> bool: return walk.is_past(way)))
	var stuck: Array[Walk] = held.filter(func(walk: Walk) -> bool: return not walk.is_past(way))
	t.check(stuck.is_empty(), "and leaning aside she comes by those (%d) too (not %s)" % [held.size(), _told(stuck)])
	_hold(Vector2.ZERO)
	for walk in walks:
		walk.holder.free()

func _told(walks: Array) -> String:
	return ", ".join(walks.map(func(walk: Walk) -> String: return "%s %.0f" % [walk.kind, walk.aside]))

## Her before a tree of `kind`, `aside` of its trunk's middle across the way she is to walk.
func _set_off(t: TestRunner, kind: StringName, way: Vector2, aside: float, number: int, library: AtlasLibrary, map: WorldMap) -> Walk:
	var walk := Walk.new()
	walk.kind = kind
	walk.aside = aside
	walk.holder = Node2D.new()
	t.add_child(walk.holder)
	var tree := ParkFurniture.Planted.new(Vector2(APART * number, 0.0), kind)
	walk.trunk = tree.foot().get_center()
	var thing := ParkThing.of(library, RecordingSceneryDrawer.new(), tree)
	thing.position = tree.at()
	walk.holder.add_child(thing)
	walk.her = STROLLER.instantiate()
	walk.her.set_map(map)
	walk.her.position = walk.trunk - way.normalized() * RUN_IN + way.normalized().orthogonal() * aside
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
