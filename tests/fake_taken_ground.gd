class_name FakeTakenGround
extends TakenGround
## Ground that is free but where a test takes it, and that notes the plans it is told.

var _taken: Array[Rect2] = []
var _told: Array[EventPlan] = []

func _init(map: CityMap) -> void:
	super(map, [] as Array[EventPlan], [] as Array[Rect2])

func take(ground: Rect2) -> void:
	_taken.append(ground)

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
