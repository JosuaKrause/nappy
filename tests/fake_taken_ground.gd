class_name FakeTakenGround
extends TakenGround
## Ground that is free but where a test takes it, or takes it from what stops her alone, and that notes the plans it is told.

var _taken: Array[Rect2] = []
var _told: Array[EventPlan] = []
var _open_to_a_body := true

func _init(map: CityMap) -> void:
	super(map, [] as Array[EventPlan], [] as Array[Rect2])

func take(ground: Rect2) -> void:
	_taken.append(ground)

## Has no ground let anything stand that stops her.
func keep_bodies_off() -> void:
	_open_to_a_body = false

func told() -> Array[EventPlan]:
	return _told

## Overrides TakenGround.add.
func add(plan: EventPlan) -> void:
	_told.append(plan)

## Overrides TakenGround.is_free.
func is_free(ground: Rect2) -> bool:
	for taken in _taken:
		if taken.intersects(ground):
			return false
	return true

## Overrides TakenGround.lets_a_body_stand.
func lets_a_body_stand(_body: Array[Rect2], _way_past: Rect2) -> bool:
	return _open_to_a_body
