class_name EventBump
extends EventBehaviour
## **Being walked into**: an event's figure who walks (`BodySpec.walked_into()`) is met by her as a
## walker of the crowd is. The two are moved apart, he steps aside over ground he may stand on, never off
## the curb, and goes back to his way once she is past, and he is startled once a contact, at the crowd's own cost.
##
## **He is never solid**: a body that moves would pin her against a building (`docs/EVENTS.md`, "Solid
## things are solid"), so where he has no ground to step onto he walks on through and she is moved.
##
## **Everybody the row draws is met**: those who run behind the first stand where he stood
## (`EventTrail`), so they step aside after him, and one contact lasts until all of them are clear.

## How he moves aside: through the navigator, as what he walks as.
var _navigator: Navigator
var _mover: Mover
## Where the others of the row run behind him (`FigureLook.followers()`), and the ground he covered,
## null for one who walks alone.
var _followers: Array[Vector2] = []
var _trail: EventTrail = null
## How far he stands off his way, and for how long yet he stays off it, in seconds.
var _aside := Vector2.ZERO
var _stays_aside_for := 0.0
## Whether she is in contact with one of them, which began with one startle.
var _touched := false
## His age when he was last startled (`EventInstance.Figure.age()`, which runs on while he stands and
## talks to her), and where from his place the one she walked into stood.
var _startled_when := -INF
var _startled_at := Vector2.ZERO

## Handed, as its event is set up, the figure, how it moves over the ground, and who runs behind it
## along which trail.
func _init(figure: EventInstance.Figure, navigator: Navigator, mover: Mover,
		followers: Array[Vector2] = [], trail: EventTrail = null) -> void:
	_figure = figure
	_navigator = navigator
	_mover = mover
	_followers = followers
	_trail = trail

## Overrides EventBehaviour.step.
func step(delta: float) -> void:
	_stays_aside_for = maxf(0.0, _stays_aside_for - delta)
	if _stays_aside_for == 0.0:
		_aside = _aside.move_toward(Vector2.ZERO, LaneMover.STEER_SPEED * delta)

## Overrides EventBehaviour.step_leaving.
func step_leaving(delta: float) -> void:
	step(delta)

## **Where he stands when his way has reached `on_his_way`**: as far beside it as he has stepped, or as
## far as the ground there lets him.
func beside(on_his_way: Vector2) -> Vector2:
	if _aside == Vector2.ZERO:
		return on_his_way
	return _navigator.move_to(on_his_way, on_his_way + _aside, _mover)

## **She is at `her`, after his step**: whoever of them she touches is moved apart from her. Answers her
## share of it, the way she is pushed, zero with no contact; `began` is called as one begins.
func meet(her: Vector2, began: Callable) -> Vector2:
	var nearest := _nearest_to(her)
	var away := _figure.place() + nearest - her
	var overlap := Bump.overlap(away.length(), _touched, Crowd.BUMP_RADIUS)
	if overlap == 0.0:
		_touched = false
		return Vector2.ZERO
	var out := Bump.direction(away, _figure.heading())
	# Only the first steps aside: the ones behind stand where he stood.
	if nearest == Vector2.ZERO:
		var was := _figure.place()
		var on_the_road := _figure.stands_on_the_road()
		_figure.arrive_at(_navigator.step(was, out * overlap * (1.0 - Crowd.BUMP_PLAYER_SHARE), _mover) + was)
		# Not off the curb: the cars would stand for him.
		if _figure.stands_on_the_road() and not on_the_road:
			_figure.arrive_at(was)
		_aside += _figure.place() - was
	_stays_aside_for = Tuning.BUMP_STEP_ASIDE_TIME
	if not _touched:
		_touched = true
		_startled_when = _figure.age()
		_startled_at = nearest
		began.call()
	return -out * overlap

## How much the startle excites the baby at `point`, a second: the crowd's own jolt.
func startle_at(point: Vector2) -> float:
	var left := 1.0 - (_figure.age() - _startled_when) / Crowd.BUMP_DURATION
	if left <= 0.0:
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
