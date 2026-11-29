class_name TurnBackWatcher
extends HintWatcher
## **Turn back**: she has pressed into a barrier that closes its street, so the way on is shut and
## the only answer is to go back (day 2's dead end; curly-moose #819, "a hint to turn around").
## It waits for her to be pressed against the barrier rather than near it: a barrier this bubble
## answers to never stands on the day's walk (a seal stands only on a street the walk does not run
## along, a closure never closes a street the walk touches, and a day-1 mouth's seal stands clear of
## the route's junction box), so being stopped by one is the same event at every mouth, and no tile
## of the walk asks *(speckled-elk #1811: "it basically tells the player they are going the wrong
## way even though they are still on the correct path")*.
##
## **The press** applies on every day, whether or not the walk has a tutorial route: a barrier
## this bubble answers to never stands on the day's route tree either (a seal stands only on a
## street the walk does not run along, a closure never closes a street the walk touches), so on a
## later day the correct path is the route tree and being stopped by a barrier is the same event as
## on day 1. It asks once, for `PRESS_SECONDS` without a break, her own circle moved
## `SLACK` px along her heading's larger axis, or the pram's circle in front of her moved the same,
## is held by a barrier (`EventInstance.holds_off()`: the shape of a solid piece of its body, as it
## stops her), so a body standing to her side, or further along the street than that, does not ask.
## The barrier is a closed tile (`CityMap.is_closed()`) under the rectangle `DEPTH` deep in front
## of her body, or a live solid body on a tile that closes its street: a hard seal or a region wall
## (`CityMap.is_barred_at()`), or a soft seal whose far sidewalk is soft-sealed too (a pair thinned
## to one body leaves the far sidewalk open, which is the cross-the-street bubble's case). A body
## on a street held for the catalogue only (a café, a district door's hut), or one that does not
## hold her, is no barrier, and does not hide one behind it: every body on the stretch is asked.
## A region wall across an alley is no street segment and answers nothing (`CityMap.is_barred_at()`).
## Armed again once nothing presses her.
##
## *Proposed, not asked for*, each open to the player's overturn: the press (a poster's tear's own
## numbers, so pushing against a thing means one thing in the game), and its holding on every day.

## How long, in seconds, a barrier must be pressed against, without a break, before the bubble asks.
const PRESS_SECONDS := PosterWalls.PRESS_TO_TEAR
## How far in front of her position, in pixels, the barrier is looked for: where the pram's body
## stops her from a thing's face, and a few pixels past it.
const DEPTH := PosterWalls.PRESS_REACH
## How far, in pixels, past where she stands her circles are tried against a body.
const SLACK := PosterWalls.PRESS_REACH - (Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS)

var _map: CityMap
var _events: EventManager
var _armed := true
var _pressed := 0.0
## The pictures of the body she is against, empty for a closure or for none.
var _subject: Array[StringName] = []

func _init(map: CityMap, events: EventManager) -> void:
	_map = map
	_events = events

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.TURN_BACK

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_armed = true
	_pressed = 0.0
	_subject = []

## The body she is against, as its row's silhouette: empty at a road closure, whose barrier is the fixed picture
## (`HintPictures`), and never a body that closes nothing.
##
## Overrides HintWatcher.subject.
func subject() -> Array[StringName]:
	return _subject

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	if not _pressed_into_a_barrier(frame):
		_pressed = 0.0
		_armed = true
		return false
	_pressed += frame.delta()
	return _armed and _pressed >= PRESS_SECONDS

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false

func _pressed_into_a_barrier(frame: HintFrame) -> bool:
	var step := _step_along(frame.heading())
	if step == Vector2i.ZERO:
		return false
	var at := frame.position()
	var ahead := _rect_ahead(at, step)
	if _closed_under(ahead):
		_subject = []
		return true
	var along := Vector2(step)
	for body in _events.bodies_on(ahead):
		if not _closes_its_street(_map.world_to_tile(body.body_position())):
			continue
		if body.holds_off(at + along * SLACK, Tuning.PLAYER_BODY_RADIUS) \
				or body.holds_off(at + along * (Tuning.PLAYER_BODY_RADIUS + SLACK),
				Stroller.PRAM_BODY_RADIUS):
			_subject = body.silhouette()
			return true
	return false

## The rectangle in front of her body along `step`: `DEPTH` deep, her radius to each side.
static func _rect_ahead(at: Vector2, step: Vector2i) -> Rect2:
	var half := Tuning.PLAYER_BODY_RADIUS
	if step.x != 0:
		var x := at.x if step.x > 0 else at.x - DEPTH
		return Rect2(x, at.y - half, DEPTH, half * 2.0)
	var y := at.y if step.y > 0 else at.y - DEPTH
	return Rect2(at.x - half, y, half * 2.0, DEPTH)

func _closed_under(rect: Rect2) -> bool:
	var first := _map.world_to_tile(rect.position)
	var last := _map.world_to_tile(rect.end - Vector2.ONE * 0.01)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			if _map.is_closed(Vector2i(x, y)):
				return true
	return false

## Whether a body standing on `tile` closes its street to her.
func _closes_its_street(tile: Vector2i) -> bool:
	if _map.is_barred_at(tile):
		return true
	var soft := _map.soft_sealed_tiles()
	if not soft.has(tile):
		return false
	var inward := _map.pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return false
	var far := tile - inward * (Tuning.STREET_WIDTH - Tuning.SIDEWALK_WIDTH)
	return soft.has(far)

## The tile step along `heading`'s larger axis, or zero for no heading.
static func _step_along(heading: Vector2) -> Vector2i:
	if heading.length() < 0.5:
		return Vector2i.ZERO
	if absf(heading.x) >= absf(heading.y):
		return Vector2i(int(signf(heading.x)), 0)
	return Vector2i(0, int(signf(heading.y)))
