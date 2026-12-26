class_name EventGrab
extends EventBehaviour
## **The man a van lets out who takes a passer-by instead of coming for her** (`PursuitSpec.after_a_passer_by()`,
## `TakeSpec`; inbox #2013 in downy-owl: "someone getting out grabbing the person and taking them in"). Through
## his raised-hand second he stands as the man who comes for her does (`EventPursuit`), but for one thing:
## **he looks at the one he is after** (inbox #2329 in pebbly-otter, the player: "the police officer should look at its victim"),
## from the frame he is out, turning with them as they walk. They are the nearest passer-by in her view who is
## within `TakeSpec.grabs_within()` of him. Then he runs the way he looked, at `TakeSpec.runs_at()`, and:
##
## - **the one he looks at stays his**: from the first look he keeps to that walker, asked for
##   first on every tick by where it stood a tick ago (`PassersBy.the_one_at()`: in her view or out of it, across
##   a road tile on its way over the street, and whoever else stands nearer him), until he takes it, it is farther
##   than `TakeSpec.grabs_within()` from him, the crowd has given it to another or his time is up; only then is
##   the nearest in her view and in reach his quarry;
## - within `TakeSpec.contact()` of one, the crowd gives that walker up (`PassersBy.take()`) and he
##   holds them, writing one `taken` line, and walks back to the van's door along his own trail
##   (`EventOfficer`, `EventDeparture`);
## - with nobody in reach when his second ends, or nobody reached within `TakeSpec.gives_up_after()`, he
##   turns, walks back and gets in as a man who was shaken off does, with one `taken` line of his own.
##
## **Her running changes nothing**: the man who comes for her cannot be shaken off before he has charged
## for half a second, so a taker who called himself off when she ran would still not look like him.
## **He never chases her, catches her or stops her**; the pursuit leaves him alone once his notice is
## over, and this moves him.

## The stages of his errand.
enum Stage {
	## Standing through his notice, his eyes on the one he is after, and for the frame that ends it.
	WAITING,
	## Running at the passer-by he is after.
	RUNNING,
	## Holding a passer-by on the walk back to the door.
	HOLDING,
	## Over: he has walked back with nobody, or has been let go.
	OVER,
}

## Where the crowd's passers-by are asked for.
var _passers_by: PassersBy
## Where she is, which gives the view a passer-by has to be whole in.
var _row: EventDef
var _take: TakeSpec
var _pursuit: PursuitSpec
var _map: WorldMap
## The ground he runs over, and how he moves over it.
var _navigator: Navigator
var _mover: Mover
## Where his one `taken` line goes (`EventSurroundings.trace()`).
var _trace: RunTrace
## Where a take is told to whoever counts them (`EventReports`, the world's).
var _reports: EventReports

## How far a walker he is after can have moved between two of his ticks, in px: how near the place he last saw
## it is asked for: more than the crowd's fastest walker covers in a tick.
const QUARRY_MOVES_WITHIN := 24.0

var _stage := Stage.WAITING
## Where the walker he is after stood on his last tick, `Vector2.INF` while he is after none. Not saved: a
## run put back picks the nearest in her view again.
var _quarry_at := Vector2.INF
## How long he has run at one, in seconds.
var _runs_for := 0.0
## Whom he holds, or null.
var _held: PasserBy = null
## The row id of the van that let him out, for his one line, `""` for a man no van let out.
var _vehicle_id := ""

## Handed, as his event is set up, the figure he moves, where she is, his row, how he takes, the map
## and ground he runs over, the passers-by he may ask for, where his one run-log line goes and where a
## take is reported.
func _init(figure: EventInstance.Figure, where: WhereSheIs, row: EventDef, map: WorldMap,
		navigator: Navigator, mover: Mover, passers_by: PassersBy, trace: RunTrace,
		reports: EventReports) -> void:
	_figure = figure
	_where = where
	_row = row
	_pursuit = row.pursuit()
	_take = _pursuit.take()
	_map = map
	_navigator = navigator
	_mover = mover
	_passers_by = passers_by
	_trace = trace
	_reports = reports

## Let out of the van whose row is `vehicle_id`, which his line names.
func let_out_of(vehicle_id: String) -> void:
	_vehicle_id = vehicle_id

## Whether he holds a passer-by now.
func is_holding() -> bool:
	return _held != null

## Whom he holds: null for nobody.
func held() -> PasserBy:
	return _held

## Whether he is running at a passer-by now.
func is_running() -> bool:
	return _stage == Stage.RUNNING

## **One tick**: through his notice he looks at the one he is after; then they are run at, taken at contact,
## or there is nobody and he walks back.
##
## Overrides EventBehaviour.step.
func step(delta: float) -> void:
	if _stage == Stage.HOLDING or _stage == Stage.OVER:
		return
	if _figure.is_gone() or _figure.is_on_its_way_out():
		return
	if _figure.is_telegraphing():
		look_at_the_one_he_is_after()
		return
	var quarry := _the_one_he_is_after()
	if _stage == Stage.WAITING:
		if quarry == Vector2.INF:
			_give_up("no passer-by in reach")
			return
		_stage = Stage.RUNNING
	_quarry_at = quarry
	_runs_for += delta
	if quarry == Vector2.INF or _runs_for >= _take.gives_up_after():
		_give_up("none reached in time")
		return
	if _figure.place().distance_to(quarry) <= _take.contact():
		_grab(quarry)
		return
	_run_at(quarry, delta)

## **He turns to the one he is after**, choosing them where he is after nobody yet: on the frame he is out
## (`EventPursuit.face_the_one_he_is_after()`) and on every tick his hand is up. With nobody in reach he goes on
## looking the way he looked.
func look_at_the_one_he_is_after() -> void:
	_quarry_at = _the_one_he_is_after()
	if _quarry_at != Vector2.INF and _quarry_at != _figure.place():
		_figure.turn_to((_quarry_at - _figure.place()).normalized())

## Where the walker he is after stands: the one he was after a tick ago, or else the nearest in her view and
## in his reach; `Vector2.INF` for nobody.
func _the_one_he_is_after() -> Vector2:
	var still := _the_one_he_was_after()
	if still != Vector2.INF:
		return still
	return _passers_by.nearest(_figure.place(), _take.grabs_within(), _her_view())

## Where the walker he was after on his last tick stands now, wherever it walks (in her view or out of it,
## and whoever else is nearer him), or `Vector2.INF` when he is after none yet, it is beyond his reach or the
## crowd has none there any more.
func _the_one_he_was_after() -> Vector2:
	if _quarry_at == Vector2.INF:
		return Vector2.INF
	var found := _passers_by.the_one_at(_quarry_at, QUARRY_MOVES_WITHIN)
	if found == Vector2.INF or _figure.place().distance_to(found) > _take.grabs_within():
		return Vector2.INF
	return found

## The world rect her view is, or none where nothing has looked through a camera.
func _her_view() -> Rect2:
	var view := _where.view()
	return view.camera_view() if view != null else Rect2()

func _run_at(quarry: Vector2, delta: float) -> void:
	var toward := quarry - _figure.place()
	var step := minf(_take.runs_at() * delta, toward.length())
	_figure.turn_to(toward.normalized())
	var moved: Vector2 = _navigator.step(_figure.place(), _figure.heading() * step, _mover)
	_figure.step_by(moved)
	_figure.walk_on(moved.length())

## The crowd gives up the walker he reached: he holds them, says so once and walks back.
func _grab(quarry: Vector2) -> void:
	var taken := _passers_by.take(quarry, _take.contact())
	if taken == null:
		_give_up("none reached in time")
		return
	_held = taken
	_stage = Stage.HOLDING
	_trace.note("taken", "'%s' takes a passer-by at %s, %.0fpx from her" % [_vehicle_id,
			RunTrace.tile(_map.world_to_tile(_figure.place())), _distance_from_her()])
	_reports.tell_passer_by_taken()
	_figure.be_done()

## He has nobody: he walks back and gets in as a man who was shaken off does.
func _give_up(why: String) -> void:
	_stage = Stage.OVER
	_trace.note("taken", "'%s' takes nobody at %s: %s" % [_vehicle_id,
			RunTrace.tile(_map.world_to_tile(_figure.place())), why])
	_figure.give_up()

func _distance_from_her() -> float:
	var her: Vector2 = _where.at()
	return _figure.place().distance_to(her) if her != Vector2.INF else 0.0

## His stage, how long he has run and whom he holds.
##
## Overrides EventBehaviour.save.
func save() -> Dictionary:
	var saved := {"stage": int(_stage), "runs_for": _runs_for, "vehicle": _vehicle_id}
	if _held != null:
		saved["held_place"] = _held.place()
		saved["held_coat"] = _held.coat()
	return saved

## Overrides EventBehaviour.restore.
func restore(state: Dictionary) -> void:
	_stage = int(state.get("stage", Stage.WAITING)) as Stage
	_runs_for = float(state.get("runs_for", 0.0))
	_vehicle_id = String(state.get("vehicle", ""))
	_held = null
	if state.has("held_place"):
		_held = PasserBy.standing_at(state["held_place"], state.get("held_coat", Color.WHITE))
