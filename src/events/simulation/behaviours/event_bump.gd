class_name EventBump
extends EventBehaviour
## **Being walked into**: an event's figure who walks (`BodySpec.walked_into()`) is met by her as a
## walker of the crowd is. The two are moved apart, he steps aside over ground he may stand on, never off
## the curb, and goes back to his way once she is past, and he is startled once a contact, at the crowd's own cost.
##
## **He goes no further aside than a walker of the crowd steps** (`Tuning.BUMP_STEP_ASIDE`), however long she
## leans on him: from there on only she is pushed, until she is clear of him. **And he always walks back**, at
## the pace the crowd's walkers do (`LaneMover.STEER_SPEED`): where the ground beside his way ends, at a corner,
## a curb or a wall, his way waits while he comes back to it (`steps_back()`), and he keeps to it until she is
## clear of him.
##
## **He is never solid**: a body that moves would pin her against a building (`docs/EVENTS.md`, "Solid
## things are solid"), so where he has no ground to step onto he walks on through and she is moved.
##
## **Everybody the row draws is met**: those who run behind the first stand where he stood
## (`EventTrail`), so they step aside after him, and one contact lasts until all of them are clear.

## How he moves aside: through the navigator, as what he walks as.
var _navigator: Navigator
var _mover: Mover
## The ground he walks on: which of it is road.
var _map: WorldMap
## Whether he walks a route (`EventRouteWalk`), which he stands beside; one with none walks on from where he was moved.
var _on_a_route := false
## Where the others of the row run behind him (`FigureLook.followers()`), and the ground he covered,
## null for one who walks alone.
var _followers: Array[Vector2] = []
var _trail: EventTrail = null
## How far he stands off his way, and for how long yet he stays off it, in seconds. Not saved: nobody is streamed
## out while she could see where he stands.
var _aside := Vector2.ZERO
var _stays_aside_for := 0.0
## The point of his way he is walking back to, `INF` while he walks along it, and whether he is moved no more until
## she is clear of him: he has gone as far aside as he goes, or has had to come back.
var _back_to := Vector2.INF
var _stands_his_ground := false
## Whether she is in contact with one of them, which began with one startle.
var _touched := false
## His age when he was last startled (`EventInstance.Figure.age()`, which runs on while he stands and
## talks to her), and where from his place the one she walked into stood.
var _startled_when := -INF
var _startled_at := Vector2.ZERO

## Handed, as its event is set up, the figure, how it moves over the ground, the ground itself, whether it walks
## a route, and who runs behind it along which trail.
func _init(figure: EventInstance.Figure, navigator: Navigator, mover: Mover, map: WorldMap, on_a_route: bool,
		followers: Array[Vector2] = [], trail: EventTrail = null) -> void:
	_figure = figure
	_navigator = navigator
	_mover = mover
	_map = map if map != null else WorldMap.open_ground()
	_on_a_route = on_a_route
	_followers = followers
	_trail = trail

## Overrides EventBehaviour.step.
func step(delta: float) -> void:
	_stays_aside_for = maxf(0.0, _stays_aside_for - delta)
	if not _on_a_route:
		_come_nearer_his_way(delta)

## Overrides EventBehaviour.step_leaving.
func step_leaving(delta: float) -> void:
	_stays_aside_for = maxf(0.0, _stays_aside_for - delta)
	_come_nearer_his_way(delta)

func _come_nearer_his_way(delta: float) -> void:
	if _stays_aside_for == 0.0:
		_aside = _aside.move_toward(Vector2.ZERO, LaneMover.STEER_SPEED * delta)

## **Where he stands when his way has reached `on_his_way`**, `delta` seconds on: as far beside it as he has
## stepped, less what he has come back. `INF` where he cannot stand there: he walks back to his way first
## (`steps_back()`).
func beside(on_his_way: Vector2, delta: float) -> Vector2:
	_come_nearer_his_way(delta)
	var at := on_his_way + _aside
	if _aside == Vector2.ZERO or (_may_stand_beside(on_his_way, at, _road_at(on_his_way))
			and _navigator.move_to(_figure.place(), at, _mover) == at):
		return at
	goes_back_to(on_his_way)
	return Vector2.INF

## Has him walk back to `on_his_way` from where he stands, and keep to it. False for one who has stepped nowhere.
func goes_back_to(on_his_way: Vector2) -> bool:
	if _aside == Vector2.ZERO:
		return false
	_back_to = on_his_way
	_stands_his_ground = true
	return true

## **One tick of the walk back to his way**, which waits for him. Answers whether he is walking back.
func steps_back(delta: float) -> bool:
	if _back_to == Vector2.INF:
		return false
	var here := _figure.place()
	var reached := _navigator.move_to(here, here.move_toward(_back_to, LaneMover.STEER_SPEED * delta), _mover)
	if reached == here:
		# He is on it, or something put down since stands between, and his route says what then.
		_aside = Vector2.ZERO
		_back_to = Vector2.INF
		return false
	_figure.arrive_at(reached)
	_aside = reached - _back_to
	return true

## **She is at `her`, after his step**: whoever of them she touches is moved apart from her. Answers her
## share of it, the way she is pushed, zero with no contact; `began` is called as one begins.
func meet(her: Vector2, began: Callable) -> Vector2:
	var nearest := _nearest_to(her)
	var away := _figure.place() + nearest - her
	var overlap := Bump.overlap(away.length(), _touched, Crowd.BUMP_RADIUS)
	if overlap == 0.0:
		_touched = false
		_stands_his_ground = _back_to != Vector2.INF
		return Vector2.ZERO
	var out := Bump.direction(away, _figure.heading())
	# Only the first steps aside: the ones behind stand where he stood.
	if nearest == Vector2.ZERO and not _stands_his_ground:
		_step_aside(out * overlap * (1.0 - Crowd.BUMP_PLAYER_SHARE))
	_stays_aside_for = Tuning.BUMP_STEP_ASIDE_TIME
	if not _touched:
		_touched = true
		_startled_when = _figure.age()
		_startled_at = nearest
		began.call()
	return -out * overlap

## Moves him by `by`, no further off his way than he may go and only where he may stand.
func _step_aside(by: Vector2) -> void:
	var here := _figure.place()
	var his_way := here - _aside
	var aside := (_aside + _navigator.step(here, by, _mover)).limit_length(Tuning.BUMP_STEP_ASIDE)
	if _may_stand_beside(his_way, his_way + aside, mini(_road_at(his_way), _road_at(here))):
		_aside = aside
		_figure.arrive_at(his_way + aside)
		_stands_his_ground = aside.length() > Tuning.BUMP_STEP_ASIDE - 0.01

## **Whether he may stand at `at`, beside the point `his_way` of his way**: the ground between is open to him, so
## he can walk back over it, and none of it is more of a road than `road`. The cars would stand for him there.
func _may_stand_beside(his_way: Vector2, at: Vector2, road: int) -> bool:
	if _navigator.move_to(his_way, at, _mover) != at:
		return false
	for part: float in [0.25, 0.5, 0.75, 1.0]:
		if _road_at(his_way.lerp(at, part)) > road:
			return false
	return true

## How much of a road the ground at `at` is: 0 off the road, 1 a crossing, 2 the carriageway.
func _road_at(at: Vector2) -> int:
	var tile := _map.world_to_tile(at)
	if _map.is_crossing(tile):
		return 1
	return 2 if _map.is_street(tile) and _map.is_carriageway(tile) else 0

## How much the startle excites the baby at `point`, a second: the crowd's own jolt.
func startle_at(point: Vector2) -> float:
	var left := Bump.startle_left(Crowd.BUMP_DURATION - (_figure.age() - _startled_when), Crowd.BUMP_DURATION)
	if left == 0.0:
		return 0.0
	return Field.falloff(point.distance_to(_figure.place() + _startled_at),
			Crowd.BUMP_INTENSITY * left, Crowd.BUMP_INNER_RADIUS, Crowd.BUMP_OUTER_RADIUS)

## Where the one of them nearest `her` stands, from his place.
func _nearest_to(her: Vector2) -> Vector2:
	var here := _figure.place()
	var nearest := Vector2.ZERO
	for slot in _followers:
		var behind := _trail.place_back(-slot.x)
		var way := (_trail.place_back(maxf(-slot.x - 1.0, 0.0)) - _trail.place_back(-slot.x + 1.0)).normalized()
		var at := behind + way.orthogonal() * slot.y - here
		if (here + at).distance_squared_to(her) < (here + nearest).distance_squared_to(her):
			nearest = at
	return nearest
