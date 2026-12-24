class_name TakenGround
extends RefCounted
## **Whether a piece of the city's ground is free of everything that stands on it today**: the one question a thing the
## city puts down for looks alone asks before it stands anywhere (`GarbageSacks`). **It keeps no list of what stands**
## and asks whoever owns each kind: a plan of the day for the ground its body covers (`EventPlan.body_ground()`: a seal,
## a parked vehicle, a stall, a checkpoint's hut), the map's fixtures for their feet and the street trees' pits
## (`CityFixtures`), the fronts for their ways in (`CityFronts.doorways()`), and the map for a closed street's tiles.
##
## **The day's plan grows as she walks**, a unit drawn at a time, so what is put down later is told here (`add()`).
## A plan that is spent takes no ground. Model: no node.

## How much ground stays free round whatever stands, in px.
const CLEAR := 4.0

var _map: CityMap
var _plans: Array[EventPlan] = []
var _near: RectBuckets
var _doorways: Array[Rect2]
var _doorways_near: RectBuckets
## The plans told after the ground was read, and the box round each one's ground when it was told.
var _later: Array[EventPlan] = []
var _later_boxes: Array[Rect2] = []

## The ground of `map` with `plans` standing on it, the ways into its houses before `doorways`.
func _init(map: CityMap, plans: Array[EventPlan], doorways: Array[Rect2]) -> void:
	_map = map
	var boxes: Array[Rect2] = []
	for plan in plans:
		var ground := plan.body_ground()
		if not ground.is_empty():
			_plans.append(plan)
			boxes.append(ground.box())
	_near = RectBuckets.new(boxes)
	_doorways = doorways
	_doorways_near = RectBuckets.new(doorways)

## Has `plan`, put down or moved after the ground was read, take its ground too.
func add(plan: EventPlan) -> void:
	var ground := plan.body_ground()
	if not ground.is_empty():
		_later.append(plan)
		_later_boxes.append(ground.box())

## Whether nothing stands on `ground`, nor within `CLEAR` px of it.
func is_free(ground: Rect2) -> bool:
	var asked := ground.grow(CLEAR)
	for index in _doorways_near.near(asked):
		if _doorways[index].intersects(asked):
			return false
	if _map.fixtures().has_a_pit_under(asked) or _map.fixtures().has_a_foot_under(_as_a_piece(asked)):
		return false
	var body := ShutGround.rect(asked)
	for index in _near.near(asked):
		if _takes(_plans[index], body):
			return false
	for index in _later.size():
		if _later_boxes[index].intersects(asked) and _takes(_later[index], body):
			return false
	return true

static func _takes(plan: EventPlan, body: ShutGround) -> bool:
	return not plan.is_spent() and plan.body_ground().overlaps(body)

func _as_a_piece(ground: Rect2) -> Array[StandingPiece]:
	return [StandingPiece.new(ground.get_center(), GroundShape.rect(ground.size * 0.5), Vector2.RIGHT, _map.grid())]
