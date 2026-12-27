extends EventInstance
## An event that answers what a man's pose is chosen from with the bits it is set to, so that the pose is asked under
## every set of answers. In the order of the bits the new game's test reads.

var answers := 0


func _init() -> void:
	super(null)


func is_holding_someone() -> bool:
	return answers & 1 != 0


func is_telegraphing() -> bool:
	return answers & 2 != 0


func is_at_her() -> bool:
	return answers & 4 != 0


func is_waiting() -> bool:
	return answers & 8 != 0


func has_stopped_her() -> bool:
	return answers & 16 != 0


func gait_is_moving() -> bool:
	return answers & 32 != 0


func is_on_its_way_out() -> bool:
	return answers & 64 != 0


func is_standing_for_its_notice() -> bool:
	return answers & 128 != 0
