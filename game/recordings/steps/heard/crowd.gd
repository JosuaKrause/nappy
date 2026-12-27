extends Crowd
## **The crowd, with what is asked of it, and who of it asks, noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## Overrides Crowd._physics_process.
func _physics_process(delta: float) -> void:
	var before := Notes.enter("Crowd")
	super(delta)
	Notes.leave(before)


## Overrides Crowd._tick_the_car_free_start.
func _tick_the_car_free_start(delta: float) -> void:
	var before := Notes.enter("CarFreeStart")
	super(delta)
	Notes.leave(before)


## Overrides Crowd._hold_walkers_at_doors.
func _hold_walkers_at_doors(delta: float) -> void:
	Notes.tell(2, "huts", [], [_door_holds.size()])
	super(delta)
	Notes.asker = ""
	Notes.which_asker = 0


## The walker looks for a hut and then steps at it, so it asks until the next one looks.
## Overrides Crowd._find_the_hut_in_front_of.
func _find_the_hut_in_front_of(agent: CrowdAgent, lines: Array[Dictionary]) -> void:
	Notes.asker = "walker"
	Notes.which_asker = Notes.walkers.get(agent.get_instance_id(), 0)
	super(agent, lines)


## Overrides Crowd._bump.
func _bump(agent: CrowdAgent, here: Vector2) -> Vector2:
	Notes.asker = "walker"
	Notes.which_asker = Notes.walkers.get(agent.get_instance_id(), 0)
	var its := super(agent, here)
	Notes.asker = ""
	Notes.which_asker = 0
	return its


## Overrides Crowd.recycle_cars_on.
func recycle_cars_on(tiles: Array[Vector2i]) -> void:
	if Notes.part != "":
		for tile in tiles:
			Notes.cleared.append_array([tile.x, tile.y])
	super(tiles)


## Overrides Crowd.give_up_the_walker_at.
func give_up_the_walker_at(at: Vector2, within: float) -> PasserBy:
	var whom := _passer_by_near(at, within, KEPT_ON, Rect2(), false)
	var its: PasserBy = null
	if whom == null:
		return super(at, within)
	var key := Notes.ask(2, "give_up_the_walker", [Notes.walkers.get(whom.get_instance_id(), -1)])
	its = super(at, within)
	Notes.answer(2, key, [0] if its == null else [1, its.place().x, its.place().y, its.coat().to_abgr32()])
	return its


## Overrides Crowd.walker_near.
func walker_near(to: Vector2, within: float, inside: Rect2) -> Vector2:
	var key := Notes.ask(2, "walker_near", [to.x, to.y, within] + Notes.rect(inside))
	var its := super(to, within, inside)
	Notes.answer(2, key, Notes.maybe_place(its))
	return its


## Overrides Crowd.walker_still_near.
func walker_still_near(at: Vector2, within: float) -> Vector2:
	var key := Notes.ask(2, "walker_still_near", [at.x, at.y, within])
	var its := super(at, within)
	Notes.answer(2, key, Notes.maybe_place(its))
	return its


## Overrides Crowd.hold_new_cars.
func hold_new_cars() -> void:
	var key := Notes.ask(2, "hold_new_cars", [0])
	super()
	Notes.answer(2, key, [])


## Overrides Crowd.let_cars_in.
func let_cars_in() -> void:
	var key := Notes.ask(2, "let_cars_in", [])
	super()
	Notes.answer(2, key, [])


## Overrides Crowd.wait_with_a_car_at.
func wait_with_a_car_at(street: StreetNetwork.Segment, junction: Vector2i) -> void:
	var key := Notes.ask(2, "wait_with_a_car_at", [street.a.x, street.a.y, int(not street.horizontal), junction.x, junction.y])
	super(street, junction)
	Notes.answer(2, key, [])


## Overrides Crowd.send_cars_by.
func send_cars_by(another_follows: bool) -> void:
	var key := Notes.ask(2, "send_cars_by", [int(another_follows)])
	super(another_follows)
	Notes.answer(2, key, [])
