extends ResistanceDirector
## The old director with its dawn watched: what it asks of the siting and of the walk while it places what a dawn offers,
## in the order it asks, what it tells and what it writes to the log. It changes no answer. `dawns.gd` stands it in the
## director's place.

const Writer := preload("../facts/city_file.gd")

var _writer := Writer.new()
var watching := false
## Each question of the dawn and its answer, as one JSON value.
var asked: Array[String] = []
var notes: Array[String] = []
var told: Array[int] = []
## What the run held as the dawn chose its step: its save of the resistance.
var run_as_chosen := ""


## A walk is watched from its first step on, not only its dawn (`walks.gd`).
var walking := false


func _begin_step(step: ResistanceSteps.Step, at_dawn: bool) -> void:
	if walking:
		super(step, at_dawn)
		return
	if at_dawn:
		asked.clear()
		notes.clear()
		told.clear()
		run_as_chosen = JSON.stringify(_run.resistance().to_data())
	watching = at_dawn
	super(step, at_dawn)
	watching = false


func _tell_a_contact_is_on_offer() -> void:
	if watching:
		told.append(_step.index)
	super()


func _reachable_from_home(tile: Vector2i) -> bool:
	var answer := super(tile)
	# In a walk only the refusals are kept: the rest is most of what is asked.
	if watching and not (walking and answer):
		asked.append("[\"reach\",[%d,%d],%s]" % [tile.x, tile.y, "true" if answer else "false"])
	return answer


func _guards_along_a_clear_line(feet: Vector2, body: Vector2) -> bool:
	var answer := super(feet, body)
	if watching:
		asked.append("[\"line\",%s,%s]" % [_writer._place(feet), "true" if answer else "false"])
	return answer


func _she_can_be_sent_to(tile: Vector2i, her: Vector2, still_stands: Callable) -> bool:
	var first := not _cleared.has(tile) and tile != NO_TILE and tile != OUT_OF_REACH
	var was := watching
	watching = false
	var answer := super(tile, her, still_stands)
	watching = was
	if watching and first:
		asked.append("[\"way\",[%d,%d],%s]" % [tile.x, tile.y, "true" if answer else "false"])
	return answer


func _tell_the_mark_was_seen() -> void:
	if watching:
		told.append(-_step.index)
	super()


## The tiles the neighbor's walk was drawn from and what stood in its way, as they were last asked in a step.
var starts_offered: Array[Vector2i] = []
var standing: Array = []


func _a_neighbor_start(field: PackedInt32Array, wanted: int, ground: SpawnSiting.Ask) -> Vector2i:
	starts_offered = _neighbor_starts.offered(field, wanted, ground, _player_position())
	standing = _bodies_standing_but_the_door().keys()
	return super(field, wanted, ground)
