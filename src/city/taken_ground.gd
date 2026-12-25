class_name TakenGround
extends RefCounted
## **Whether a piece of the city's ground is free of everything that stands on it today**: the one question a thing the
## city puts down for looks alone asks before it stands anywhere (`GarbageSacks`). **It keeps no list of what stands**
## and asks whoever owns each kind: a plan of the day for the ground it stands on (`EventPlan.standing_ground()`: a seal,
## a parked vehicle, a stall, a checkpoint's hut, and somebody with no body too, such as the robber waiting in an alley; the
## mouse there runs, so it keeps its garbage), the map's fixtures for their feet and the street trees' pits
## (`CityFixtures`), and it is handed the ground that is kept free of all: the
## ways into the houses (`CityFronts.doorways()`) and what shuts a street, its barriers and the road dug up (`City`).
##
## **What she has to find is asked for by the picture** (`hides_a_mark()`), since a picture reaches up the screen past the
## ground it stands on: the map's chalk marks (`ChalkMarks`), wherever the day's may stand or move to. A sheet on a wall
## hangs higher than anything put down here reaches, and a way into a house has its ground kept free.
##
## **The day's plan grows as she walks**, a unit drawn at a time, so what is put down later is told here (`add()`).
## A plan that is spent takes no ground. Model: no node.

## How much ground stays free round whatever stands, in px.
const CLEAR := 4.0

var _map: CityMap
var _plans: Array[EventPlan] = []
var _near: RectBuckets
var _kept_free: Array[Rect2]
var _kept_free_near: RectBuckets
## The plans told after the ground was read, and the box round each one's ground when it was told.
var _later: Array[EventPlan] = []
var _later_boxes: Array[Rect2] = []

## The ground of `map` with `plans` standing on it, and nothing let onto `kept_free`.
func _init(map: CityMap, plans: Array[EventPlan], kept_free: Array[Rect2]) -> void:
	_map = map
	var boxes: Array[Rect2] = []
	for plan in plans:
		var ground := plan.standing_ground()
		if not ground.is_empty():
			_plans.append(plan)
			boxes.append(ground.box())
	_near = RectBuckets.new(boxes)
	_kept_free = kept_free
	_kept_free_near = RectBuckets.new(kept_free)

## Has `plan`, put down or moved after the ground was read, take its ground too.
func add(plan: EventPlan) -> void:
	var ground := plan.standing_ground()
	if not ground.is_empty():
		_later.append(plan)
		_later_boxes.append(ground.box())

## Whether nothing stands on `ground`, nor within `CLEAR` px of it.
func is_free(ground: Rect2) -> bool:
	var asked := ground.grow(CLEAR)
	for index in _kept_free_near.near(asked):
		if _kept_free[index].intersects(asked):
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

## Whether `picture`, a world rect, would lie over a chalk mark that may stand under it.
func hides_a_mark(picture: Rect2) -> bool:
	return _map.chalk_marks().is_hidden_by(picture)

static func _takes(plan: EventPlan, body: ShutGround) -> bool:
	return not plan.is_spent() and plan.standing_ground().overlaps(body)

func _as_a_piece(ground: Rect2) -> Array[StandingPiece]:
	return [StandingPiece.new(ground.get_center(), GroundShape.rect(ground.size * 0.5), Vector2.RIGHT, _map.grid())]
