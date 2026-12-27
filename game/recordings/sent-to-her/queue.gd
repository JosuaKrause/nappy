extends RefCounted
## The queue of every day of a run: the rows the dawn could leave her walk are owed, each a few times, and are handed out one
## by one. On the way one row is rigged, and she is sent home.
##
## A line `day` names a question: the day, the seed of the day's stream, what the resistance did, whether the first day's way
## with its lessons is walked, and the rows owed. Each line under it is a thing handed out: how, its row, and the wait that
## was rolled for the next one, as the bits of the number.

const COPIES := 3
const RIGGED_AT := 4
const HOME_AT := 9
const HANDED_OUT := 40


func record(path: String, seeds: int) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), Lattices.game())
	for day in range(1, 15):
		for run_seed in range(1, seeds + 1):
			_ask(file, rows, day, run_seed * 7919, (run_seed + day) % 5, run_seed % 2 == 0)
	file.close()


func _ask(file: FileAccess, rows: EventCatalogue, day: int, day_seed: int, heat: int, has_a_way: bool) -> void:
	var plans: Array[EventPlan] = []
	var ids := PackedStringArray()
	for _i in COPIES:
		for def in rows.of_kind(GameEnums.EventKind.RECURRING, day, heat):
			if def.is_sent_ahead() or def.spawn_mode_on(day) != EventDef.SpawnMode.MAP:
				plans.append(EventPlan.new(def, Vector2.INF))
				ids.append(def.id())
	file.store_line("day\t%d\t%d\t%d\t%d\t%s" % [day, day_seed, heat, int(has_a_way), ",".join(ids)])
	var walk := WalkEvents.new()
	walk.take(plans)
	var stream := RandomNumberGenerator.new()
	stream.seed = day_seed
	var director := EventDirector.new(rows, null, Navigator.new())
	if has_a_way:
		# That there is one is all the queue asks of it.
		var streets: Array[StreetNetwork.Segment] = []
		var junctions: Array[Vector2i] = []
		director.use_tutorial_route(TutorialRoute.new(null, null, streets, junctions, Vector2i.ZERO, Rect2i()))
	director.start_day(day, walk, stream, DaySpec.DirectorSends.THE_DAYS_ROWS, null, heat, 1.0)
	file.store_line("begun\t%d\t%s" % [director.owed(), _wait_of(director)])
	for turn in HANDED_OUT:
		if turn == RIGGED_AT:
			var rigged: Array[String] = ["dog_walker"]
			file.store_line("rigged\t%s" % ",".join(PackedStringArray(director.rig_her_route(rigged, 3, heat))))
		if turn == HOME_AT:
			director.owe_the_return(day, heat)
			file.store_line("home\t%d\t%s" % [director.owed(), _wait_of(director)])
		if director.owed() == 0:
			break
		file.store_line(_hand_out(director, day))


## One turn of `EventDirector.due()` with room for everything.
func _hand_out(director: EventDirector, day: int) -> String:
	var owed: Array[EventDef] = director.get("_owed")
	var next := owed[0]
	var is_a_marble := next == null
	if is_a_marble:
		next = director.call("_next_on_the_route")
		if next == null:
			owed.pop_front()
			return "nothing"
	if is_a_marble and next.spawn_mode_on(day) == EventDef.SpawnMode.MAP and not next.is_sent_ahead():
		director.call("_place_on_her_route", next)
		return "place\t%s\t%s" % [next.id(), _wait_of(director)]
	var handed: EventDef = director.call("_hand_out", next, is_a_marble)
	return "%s\t%s\t%s" % ["marble" if is_a_marble else "row", handed.id(), _wait_of(director)]


func _wait_of(director: EventDirector) -> String:
	var wait: float = director.get("_next_in")
	return PackedFloat64Array([wait]).to_byte_array().hex_encode()
